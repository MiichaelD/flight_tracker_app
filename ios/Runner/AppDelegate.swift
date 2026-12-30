import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private static let liveActivityChannelName = "com.example.flight_tracker/live_activity"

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
  }
}
