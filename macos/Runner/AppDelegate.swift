import Cocoa
import FlutterMacOS
import UserNotifications

@main
class AppDelegate: FlutterAppDelegate {
  private let pushTokenChannelName = "sweet_relationship/push_token"
  private let pushTokenStorageKey = "sweet_relationship.apns_token"
  private var currentApnsToken: String?
  private var pushTokenChannel: FlutterMethodChannel?

  override func applicationDidFinishLaunching(_ notification: Notification) {
    super.applicationDidFinishLaunching(notification)
    currentApnsToken = UserDefaults.standard.string(forKey: pushTokenStorageKey)
    configurePushTokenChannelIfPossible()
    if pushTokenChannel == nil {
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
        self?.configurePushTokenChannelIfPossible()
      }
    }
    requestApnsPermissionAndRegister(completion: nil)
  }

  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return true
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }

  override func application(
    _ application: NSApplication,
    didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
  ) {
    let token = deviceToken.map { String(format: "%02x", $0) }.joined()
    currentApnsToken = token
    UserDefaults.standard.set(token, forKey: pushTokenStorageKey)
  }

  override func application(
    _ application: NSApplication,
    didFailToRegisterForRemoteNotificationsWithError error: Error
  ) {
    print("APNs register failed (macOS): \(error.localizedDescription)")
  }

  private func configurePushTokenChannelIfPossible() {
    guard pushTokenChannel == nil else { return }
    guard
      let window = NSApplication.shared.windows.first,
      let controller = window.contentViewController as? FlutterViewController
    else {
      return
    }

    let channel = FlutterMethodChannel(
      name: pushTokenChannelName,
      binaryMessenger: controller.engine.binaryMessenger
    )
    channel.setMethodCallHandler { [weak self] (call: FlutterMethodCall, result: @escaping FlutterResult) in
      guard let self else {
        result(FlutterError(code: "unavailable", message: "AppDelegate released", details: nil))
        return
      }
      switch call.method {
      case "getApnsToken":
        result(self.currentApnsToken)
      case "requestApnsPermissionAndRegister":
        self.requestApnsPermissionAndRegister { granted in
          result(granted)
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    pushTokenChannel = channel
  }

  private func requestApnsPermissionAndRegister(completion: ((Bool) -> Void)?) {
    UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) {
      granted, _ in
      DispatchQueue.main.async {
        if granted {
          NSApplication.shared.registerForRemoteNotifications()
        }
        completion?(granted)
      }
    }
  }
}
