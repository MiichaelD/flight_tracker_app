package com.example.flight_tracker

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val LIVE_ACTIVITY_CHANNEL = "com.example.flight_tracker/live_activity"
        private const val REQ_POST_NOTIFICATIONS = 4102
    }

    private var pendingPermissionResult: MethodChannel.Result? = null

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
