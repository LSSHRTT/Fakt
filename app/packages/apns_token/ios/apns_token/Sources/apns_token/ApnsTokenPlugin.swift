import Flutter
import UIKit
import UserNotifications

/// Demande l'autorisation des notifications et renvoie le jeton APNs de l'appareil.
/// Le plugin reçoit les rappels d'enregistrement d'iOS via `addApplicationDelegate`.
public class ApnsTokenPlugin: NSObject, FlutterPlugin {
    private var pending: FlutterResult?

    public static func register(with registrar: FlutterPluginRegistrar) {
        let instance = ApnsTokenPlugin()
        let channel = FlutterMethodChannel(name: "apns_token", binaryMessenger: registrar.messenger())
        registrar.addMethodCallDelegate(instance, channel: channel)
        registrar.addApplicationDelegate(instance)
    }

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "requestToken":
            UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, _ in
                DispatchQueue.main.async {
                    guard granted else {
                        result(nil)
                        return
                    }
                    // Une seule demande en attente : l'ancienne reçoit null.
                    self.pending?(nil)
                    self.pending = result
                    UIApplication.shared.registerForRemoteNotifications()
                }
            }
        case "status":
            UNUserNotificationCenter.current().getNotificationSettings { settings in
                let value: String
                switch settings.authorizationStatus {
                case .authorized: value = "authorized"
                case .denied: value = "denied"
                case .provisional: value = "provisional"
                case .ephemeral: value = "ephemeral"
                default: value = "notDetermined"
                }
                DispatchQueue.main.async { result(value) }
            }
        default:
            result(FlutterMethodNotImplemented)
        }
    }

    public func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        let token = deviceToken.map { String(format: "%02x", $0) }.joined()
        pending?(token)
        pending = nil
    }

    public func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        pending?(FlutterError(code: "register_failed", message: error.localizedDescription, details: nil))
        pending = nil
    }
}
