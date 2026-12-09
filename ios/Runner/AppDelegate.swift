import Flutter
import UIKit
import flutter_local_notifications
import workmanager_apple

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // BGAppRefreshTask handlers must be registered before launch completes.
    // The identifier matches kBackgroundSyncUniqueName in
    // lib/domain/sync/background_sync.dart and Info.plist's
    // BGTaskSchedulerPermittedIdentifiers; the Dart side only submits the
    // request once a logged-in, sync-enabled account exists.
    WorkmanagerPlugin.registerPeriodicTask(
      withIdentifier: "com.dayspark.app.backgroundSync",
      earliestBeginInSeconds: NSNumber(value: 15 * 60)
    )
    // The background isolate boots a headless Flutter engine of its own, so
    // it needs the generated registrant before secure storage / path_provider
    // / drift can open the same database and credentials as the UI isolate.
    WorkmanagerPlugin.setPluginRegistrantCallback { registry in
      GeneratedPluginRegistrant.register(with: registry)
    }
    if #available(iOS 10.0, *) {
      UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    }
    let result = super.application(application, didFinishLaunchingWithOptions: launchOptions)
    if let controller = window?.rootViewController as? FlutterViewController {
      registerWidgetCommandsChannel(messenger: controller.binaryMessenger)
    }
    return result
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    // A notification action tapped while the app is suspended/terminated runs
    // in a headless Flutter engine. Without this registrant the action isolate
    // has no plugins (and the plugin asserts), so Snooze could not open the
    // database or schedule its notification.
    FlutterLocalNotificationsPlugin.setPluginRegistrantCallback { registry in
      GeneratedPluginRegistrant.register(with: registry)
    }
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }

  private func registerWidgetCommandsChannel(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "com.dayspark.app/widget_commands", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      let appGroupId = "group.com.dayspark.app"
      let defaults = UserDefaults(suiteName: appGroupId)
      switch call.method {
      case "getPendingCommands":
        var commands: [[String: String]] = []
        if let dict = defaults?.dictionaryRepresentation() {
          for (key, val) in dict {
            if key.hasPrefix("widget_command_"), let str = val as? String {
              let commandId = String(key.dropFirst("widget_command_".count))
              commands.append([
                "commandId": commandId,
                "raw": str
              ])
            }
          }
        }
        result(commands)
      case "ackCommand":
        guard let args = call.arguments as? [String: Any],
              let commandId = args["commandId"] as? String else {
          result(FlutterError(code: "INVALID_ARGUMENT", message: "commandId required", details: nil))
          return
        }
        defaults?.removeObject(forKey: "widget_command_\(commandId)")
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
