import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private static let liveActivityChannelName = "com.example.flight_tracker/live_activity"
  private static let walletChannelName = "com.example.flight_tracker/wallet"

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let channel = FlutterMethodChannel(
      name: AppDelegate.liveActivityChannelName,
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "isSupported":
        result(LiveActivityManager.shared.isSupported())
      case "requestPermission":
        result(LiveActivityManager.shared.isSupported())
      case "startOrUpdate":
        guard let args = call.arguments as? [String: Any] else {
          result(false)
          return
        }
        result(LiveActivityManager.shared.startOrUpdate(args: args))
      case "stop":
        LiveActivityManager.shared.stopAll()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    let walletChannel = FlutterMethodChannel(
      name: AppDelegate.walletChannelName,
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    walletChannel.setMethodCallHandler { call, result in
      switch call.method {
      case "openWallet":
        DispatchQueue.main.async {
          let walletUrl = URL(string: "shoebox://")!
          let fallbackUrl = URL(string: "https://wallet.google.com/wallet/home")!
          if UIApplication.shared.canOpenURL(walletUrl) {
            UIApplication.shared.open(walletUrl, options: [:]) { ok in result(ok) }
          } else {
            UIApplication.shared.open(fallbackUrl, options: [:]) { ok in result(ok) }
          }
        }
      case "takePendingSharedPayload":
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
