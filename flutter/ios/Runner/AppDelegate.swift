import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private static let pushChannelName = "fr.myfakt/push_notifications"
  private static let pushTokenKey = "myfakt.apnsToken"
  private static let pushLaunchRouteKey = "myfakt.pushLaunchRoute"
  private var pushChannel: FlutterMethodChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // flutter_local_notifications reste responsable des notifications locales.
    if #available(iOS 10.0, *) {
      UNUserNotificationCenter.current().delegate = self
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let channel = FlutterMethodChannel(
      name: Self.pushChannelName,
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    pushChannel = channel
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self else {
        result(nil)
        return
      }
      switch call.method {
      case "requestRegistration":
        // registerForRemoteNotifications ne déclenche pas le prompt d'alertes :
        // celui-ci reste contextuel et piloté côté Flutter après le premier scan.
        UIApplication.shared.registerForRemoteNotifications()
        result(UserDefaults.standard.string(forKey: Self.pushTokenKey))
      case "getToken":
        result(UserDefaults.standard.string(forKey: Self.pushTokenKey))
      case "getTimeZone":
        result(TimeZone.current.identifier)
      case "getLaunchRoute":
        result(UserDefaults.standard.string(forKey: Self.pushLaunchRouteKey))
      case "acknowledgeLaunchRoute":
        UserDefaults.standard.removeObject(forKey: Self.pushLaunchRouteKey)
        result(nil)
      case "unregister":
        UIApplication.shared.unregisterForRemoteNotifications()
        UserDefaults.standard.removeObject(forKey: Self.pushTokenKey)
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    didReceive response: UNNotificationResponse,
    withCompletionHandler completionHandler: @escaping () -> Void
  ) {
    if let route = response.notification.request.content.userInfo["deep_link"] as? String,
       route.hasPrefix("/") {
      UserDefaults.standard.set(route, forKey: Self.pushLaunchRouteKey)
      pushChannel?.invokeMethod("notificationOpened", arguments: route)
    }
    super.userNotificationCenter(
      center,
      didReceive: response,
      withCompletionHandler: completionHandler
    )
  }

  override func application(
    _ application: UIApplication,
    didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
  ) {
    super.application(
      application,
      didRegisterForRemoteNotificationsWithDeviceToken: deviceToken
    )
    let token = deviceToken.map { String(format: "%02x", $0) }.joined()
    UserDefaults.standard.set(token, forKey: Self.pushTokenKey)
    pushChannel?.invokeMethod("tokenRefreshed", arguments: token)
  }

  override func application(
    _ application: UIApplication,
    didFailToRegisterForRemoteNotificationsWithError error: Error
  ) {
    // L'absence d'APNs (notamment sur certains simulateurs) ne doit jamais
    // empêcher les notifications locales ni le démarrage de l'application.
    super.application(
      application,
      didFailToRegisterForRemoteNotificationsWithError: error
    )
  }
}
