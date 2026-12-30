package com.example.flight_tracker

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val LIVE_ACTIVITY_CHANNEL = "com.example.flight_tracker/live_activity"
        private const val WALLET_CHANNEL = "com.example.flight_tracker/wallet"
        private const val GOOGLE_WALLET_PACKAGE = "com.google.android.apps.walletnfcrel"
        private const val GOOGLE_WALLET_WEB_URL = "https://wallet.google.com/wallet/home"
        private const val REQ_POST_NOTIFICATIONS = 4102
        private const val MAX_SHARED_BYTES = 5 * 1024 * 1024 // 5 MB safety limit
    }

    private var pendingPermissionResult: MethodChannel.Result? = null
    private var walletChannel: MethodChannel? = null
    private var pendingSharedPayload: Map<String, Any?>? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        handleIncomingShareIntent(intent, dispatchImmediately = false)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleIncomingShareIntent(intent, dispatchImmediately = true)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            LIVE_ACTIVITY_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "isSupported" -> result.success(true)

                "requestPermission" -> {
                    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
                        result.success(true)
                    } else if (checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
                        PackageManager.PERMISSION_GRANTED
                    ) {
                        result.success(true)
                    } else {
                        pendingPermissionResult?.success(false)
                        pendingPermissionResult = result
                        requestPermissions(
                            arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                            REQ_POST_NOTIFICATIONS,
                        )
                    }
                }

                "startOrUpdate" -> {
                    val args = call.arguments as? Map<*, *>
                    if (args == null) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    val intent = Intent(this, FlightLiveNotificationService::class.java).apply {
                        action = FlightLiveNotificationService.ACTION_START_OR_UPDATE
                        putExtra(
                            FlightLiveNotificationService.EXTRA_DESIGNATOR,
                            args["designator"] as? String ?: "",
                        )
                        putExtra(
                            FlightLiveNotificationService.EXTRA_ROUTE,
                            args["routeLabel"] as? String ?: "",
                        )
                        putExtra(
                            FlightLiveNotificationService.EXTRA_PILL,
                            args["pillLabel"] as? String ?: "",
                        )
                        putExtra(
                            FlightLiveNotificationService.EXTRA_PRIMARY,
                            formatPair(args["primaryLabel"], args["primaryValue"]),
                        )
                        putExtra(
                            FlightLiveNotificationService.EXTRA_SECONDARY,
                            formatPair(args["secondaryLabel"], args["secondaryValue"]),
                        )
                        putExtra(
                            FlightLiveNotificationService.EXTRA_TERTIARY,
                            formatPair(args["tertiaryLabel"], args["tertiaryValue"]),
                        )
                        putExtra(
                            FlightLiveNotificationService.EXTRA_PROGRESS,
                            (args["progressFraction"] as? Number)?.toDouble() ?: 0.0,
                        )
                    }
                    try {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            startForegroundService(intent)
                        } else {
                            startService(intent)
                        }
                        result.success(true)
                    } catch (_: Exception) {
                        result.success(false)
                    }
                }

                "stop" -> {
                    val intent = Intent(this, FlightLiveNotificationService::class.java).apply {
                        action = FlightLiveNotificationService.ACTION_STOP
                    }
                    stopService(intent)
                    result.success(null)
                }

                else -> result.notImplemented()
            }
        }

        walletChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            WALLET_CHANNEL,
        ).also { channel ->
            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "openWallet" -> result.success(launchGoogleWallet())

                    "takePendingSharedPayload" -> {
                        val payload = pendingSharedPayload
                        pendingSharedPayload = null
                        result.success(payload)
                    }

                    else -> result.notImplemented()
                }
            }
        }
    }

    private fun launchGoogleWallet(): Boolean {
        try {
            val launchIntent = packageManager.getLaunchIntentForPackage(GOOGLE_WALLET_PACKAGE)
            if (launchIntent != null) {
                launchIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                startActivity(launchIntent)
                return true
            }
        } catch (_: Exception) {
            // Fall through to web fallback
        }
        return try {
            val fallback = Intent(Intent.ACTION_VIEW, Uri.parse(GOOGLE_WALLET_WEB_URL)).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(fallback)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun handleIncomingShareIntent(intent: Intent?, dispatchImmediately: Boolean) {
        if (intent?.action != Intent.ACTION_SEND) return

        val sharedText = intent.getStringExtra(Intent.EXTRA_TEXT)
        val streamUri: Uri? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
        } else {
            @Suppress("DEPRECATION")
            intent.getParcelableExtra(Intent.EXTRA_STREAM)
        }

        var fileName: String? = null
        var fileBytes: ByteArray? = null
        if (streamUri != null) {
            fileName = queryDisplayName(streamUri)
            try {
                contentResolver.openInputStream(streamUri)?.use { input ->
                    val buffer = input.readBytes()
                    if (buffer.size <= MAX_SHARED_BYTES) {
                        fileBytes = buffer
                    }
                }
            } catch (_: Exception) {
                // Ignore unreadable stream URI
            }
        }

        if (sharedText.isNullOrBlank() && fileBytes == null) return

        val payload = hashMapOf<String, Any?>(
            "text" to sharedText,
            "fileName" to fileName,
            "bytes" to fileBytes,
        )

        if (dispatchImmediately && walletChannel != null) {
            walletChannel?.invokeMethod("onSharedPayload", payload)
        } else {
            pendingSharedPayload = payload
        }
    }

    private fun queryDisplayName(uri: Uri): String? {
        return try {
            contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
                ?.use { cursor ->
                    if (cursor.moveToFirst()) cursor.getString(0) else null
                }
        } catch (_: Exception) {
            uri.lastPathSegment
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQ_POST_NOTIFICATIONS) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingPermissionResult?.success(granted)
            pendingPermissionResult = null
        }
    }

    private fun formatPair(label: Any?, value: Any?): String {
        val l = (label as? String)?.trim().orEmpty()
        val v = (value as? String)?.trim().orEmpty()
        if (l.isEmpty()) return v
        if (v.isEmpty()) return l
        return "$l: $v"
    }
}
