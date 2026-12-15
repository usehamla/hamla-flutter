import Flutter
import Hamla
import UIKit

/// Passes the Dart `Hamla` calls to Hamla's iOS SDK, and the APNs token from
/// the app delegate, so a Flutter app needs no Swift of its own for Hamla.
public final class HamlaSdkPlugin: NSObject, FlutterPlugin {
    public static func register(with registrar: FlutterPluginRegistrar) {
        let instance = HamlaSdkPlugin()
        let channel = FlutterMethodChannel(name: "io.hamla.sdk", binaryMessenger: registrar.messenger())
        registrar.addMethodCallDelegate(instance, channel: channel)
        registrar.addApplicationDelegate(instance)
    }

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        let args = call.arguments as? [String: Any] ?? [:]
        switch call.method {
        case "start":
            guard let businessId = args["businessId"] as? String else {
                return result(FlutterError(code: "bad_arguments", message: "Hamla.start needs a business id", details: nil))
            }
            let debugLogs = args["debugLogs"] as? Bool ?? false
            if let base = (args["apiBase"] as? String).flatMap(URL.init(string:)) {
                Hamla.start(businessId: businessId, apiBase: base, debugLogs: debugLogs)
            } else {
                Hamla.start(businessId: businessId, debugLogs: debugLogs)
            }
            result(nil)
        case "identify":
            Hamla.identify(userId: args["userId"] as? String, email: args["email"] as? String,
                           phone: args["phone"] as? String, name: args["name"] as? String)
            result(nil)
        case "track":
            guard let event = args["event"] as? String else {
                return result(FlutterError(code: "bad_arguments", message: "Hamla.track needs an event name", details: nil))
            }
            Hamla.track(event, properties: args["properties"] as? [String: Any] ?? [:])
            result(nil)
        case "reset":
            Hamla.reset()
            result(nil)
        case "requestPushPermission":
            Hamla.requestPushPermission { granted in result(granted) }
        case "doctor":
            Hamla.doctor { report in result(["ok": report.ok, "text": report.description]) }
        default:
            result(FlutterMethodNotImplemented)
        }
    }

    public func application(_ application: UIApplication,
                            didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        Hamla.setPushToken(deviceToken)
    }
}
