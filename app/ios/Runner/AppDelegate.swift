import Flutter
import UIKit
import UserNotifications

private final class ReminderDelegate: NSObject, UNUserNotificationCenterDelegate {
  func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completion: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    completion([.banner, .sound])
  }
}

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let reminderDelegate = ReminderDelegate()

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    UNUserNotificationCenter.current().delegate = reminderDelegate
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let channel = FlutterMethodChannel(
      name: "dev.ermert.mediflow/reminders",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      guard let args = call.arguments as? [String: Any], let key = args["key"] as? String else {
        result(FlutterError(code: "invalid", message: nil, details: nil))
        return
      }
      let center = UNUserNotificationCenter.current()
      if call.method == "status" {
        center.getNotificationSettings { settings in
          center.getPendingNotificationRequests { requests in
            let authorized =
              settings.authorizationStatus == .authorized ||
              settings.authorizationStatus == .provisional
            DispatchQueue.main.async {
              result([
                "available": true,
                "permissionGranted": authorized,
                "scheduled": requests.contains { $0.identifier == key },
                "problem": authorized ? NSNull() as Any : "permission" as Any,
              ])
            }
          }
        }
        return
      }
      if call.method == "cancel" {
        center.removePendingNotificationRequests(withIdentifiers: [key])
        center.removeDeliveredNotifications(withIdentifiers: [key])
        result(nil)
        return
      }
      guard call.method == "schedule", let time = args["time"] as? NSNumber else {
        result(FlutterMethodNotImplemented)
        return
      }
      center.requestAuthorization(options: [.alert, .sound]) { granted, error in
        let delay = time.doubleValue / 1000 - Date().timeIntervalSince1970
        guard granted, error == nil, delay > 0 else {
          DispatchQueue.main.async {
            result(FlutterError(code: granted ? "past" : "denied", message: nil, details: nil))
          }
          return
        }
        let content = UNMutableNotificationContent()
        content.title = "MediFlow"
        content.body = "Bitte den Terminplan prüfen."
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: delay, repeats: false)
        let request = UNNotificationRequest(identifier: key, content: content, trigger: trigger)
        center.add(request) { error in
          DispatchQueue.main.async {
            if error == nil {
              result(nil)
            } else {
              result(FlutterError(code: "schedule", message: nil, details: nil))
            }
          }
        }
      }
    }
  }
}
