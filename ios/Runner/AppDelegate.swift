import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)

    let controller : FlutterViewController = window?.rootViewController as! FlutterViewController
    let channel = FlutterMethodChannel(name: "com.example.earn_tab/notifications",
                                       binaryMessenger: controller.binaryMessenger)

    channel.setMethodCallHandler({
      (call: FlutterMethodCall, result: @escaping FlutterResult) -> Void in
      switch call.method {
      case "startShiftService":
          if let args = call.arguments as? [String: Any],
             let startTimeMillis = args["startTimeMillis"] as? Int64,
             let hourlyRate = args["hourlyRate"] as? Double {
              LiveActivityManager.shared.start(startTimeMillis: startTimeMillis, hourlyRate: hourlyRate)
          }
          result(true)
      case "stopShiftService":
          LiveActivityManager.shared.stop()
          result(true)
      default:
          result(FlutterMethodNotImplemented)
      }
    })

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
