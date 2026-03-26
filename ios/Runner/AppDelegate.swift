import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate {
  private let pushTokenChannelName = "sweet_relationship/push_token"
  private let pushTokenStorageKey = "sweet_relationship.apns_token"
  private var currentApnsToken: String?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    currentApnsToken = UserDefaults.standard.string(forKey: pushTokenStorageKey)

    if let controller = window?.rootViewController as? FlutterViewController {
      let channel = FlutterMethodChannel(
        name: pushTokenChannelName,
        binaryMessenger: controller.binaryMessenger
      )
      channel.setMethodCallHandler { [weak self] call, result in
        guard let self else {
          result(FlutterError(code: "unavailable", message: "AppDelegate released", details: nil))
          return
        }
        switch call.method {
        case "getApnsToken":
          result(self.currentApnsToken)
        case "requestApnsPermissionAndRegister":
          self.requestApnsPermissionAndRegister(application: application) { granted in
            result(granted)
          }
        default:
          result(FlutterMethodNotImplemented)
        }
      }
    }

    requestApnsPermissionAndRegister(application: application, completion: nil)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  override func application(
    _ application: UIApplication,
    didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
  ) {
    let token = deviceToken.map { String(format: "%02x", $0) }.joined()
    currentApnsToken = token
    UserDefaults.standard.set(token, forKey: pushTokenStorageKey)
    super.application(application, didRegisterForRemoteNotificationsWithDeviceToken: deviceToken)
  }

  override func application(
    _ application: UIApplication,
    didFailToRegisterForRemoteNotificationsWithError error: Error
  ) {
    print("APNs register failed: \(error.localizedDescription)")
    super.application(application, didFailToRegisterForRemoteNotificationsWithError: error)
  }

  private func requestApnsPermissionAndRegister(
    application: UIApplication,
    completion: ((Bool) -> Void)?
  ) {
    UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) {
      granted, _ in
      DispatchQueue.main.async {
        if granted {
          application.registerForRemoteNotifications()
        }
        completion?(granted)
      }
    }
  }
}
