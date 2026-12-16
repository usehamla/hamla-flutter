import Flutter
import Hamla
import UIKit

/// Passes the Dart `Hamla` calls to Hamla's iOS SDK, and the APNs token from
/// the app delegate, so a Flutter app needs no Swift of its own for Hamla.
public final class HamlaSdkPlugin: NSObject, FlutterPlugin {
    private let channel: FlutterMethodChannel

    init(channel: FlutterMethodChannel) {
        self.channel = channel
    }

    public static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(name: "io.hamla.sdk", binaryMessenger: registrar.messenger())
        let instance = HamlaSdkPlugin(channel: channel)
        registrar.addMethodCallDelegate(instance, channel: channel)
        registrar.addApplicationDelegate(instance)
        registrar.register(SlotFactory(channel: channel), withId: "io.hamla.sdk/slot")
    }

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        let args = call.arguments as? [String: Any] ?? [:]
        switch call.method {
        case "start":
            guard let businessId = args["businessId"] as? String else {
                return result(FlutterError(code: "bad_arguments", message: "Hamla.start needs a business id", details: nil))
            }
            let debugLogs = args["debugLogs"] as? Bool ?? false
            // A Flutter app is one view controller; its pages come from Hamla.observer.
            Hamla.autoScreens = false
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
        case "setLinkHandler":
            // Hamla calls the handler on the main queue, where the channel must be called.
            Hamla.linkHandler = (args["on"] as? Bool ?? false)
                ? { [channel] url in channel.invokeMethod("link", arguments: url.absoluteString) }
                : nil
            result(nil)
        case "screen":
            guard let name = args["name"] as? String else {
                return result(FlutterError(code: "bad_arguments", message: "Hamla.screen needs a name", details: nil))
            }
            Hamla.screen(name, link: args["link"] as? String)
            result(nil)
        case "installId":
            result(Hamla.installId)
        case "reset":
            Hamla.reset()
            result(nil)
        case "setPushEnabled":
            Hamla.setPushEnabled((call.arguments as? [String: Any])?["enabled"] as? Bool ?? true)
            result(nil)
        case "pushEnabled":
            result(Hamla.pushEnabled)
        case "setMessageTheme":
            Hamla.setMessageTheme(accent: args["accent"] as? String, onAccent: args["onAccent"] as? String,
                                  surface: args["surface"] as? String, text: args["text"] as? String,
                                  muted: args["muted"] as? String, font: args["font"] as? String,
                                  radius: args["radius"] as? String)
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

    /// Hamla's silent "check now" push (a message went live or changed).
    /// Returns false for any other push, so the app's other plugins get it.
    public func application(_ application: UIApplication,
                            didReceiveRemoteNotification userInfo: [AnyHashable: Any],
                            fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void) -> Bool {
        guard Hamla.handleRemoteNotification(userInfo) else { return false }
        completionHandler(.noData)
        return true
    }
}

/// `HamlaSlot('name')` in Dart: a native `HamlaSlotView` whose height Dart follows.
final class SlotFactory: NSObject, FlutterPlatformViewFactory {
    private let channel: FlutterMethodChannel

    init(channel: FlutterMethodChannel) {
        self.channel = channel
    }

    func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol { FlutterStandardMessageCodec.sharedInstance() }

    func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?) -> FlutterPlatformView {
        let name = (args as? [String: Any])?["name"] as? String ?? ""
        let slot = HamlaSlotView(name: name)
        slot.frame = frame
        slot.onHeightChange = { [channel] height in
            channel.invokeMethod("slotHeight", arguments: ["id": viewId, "height": Double(height)])
        }
        return SlotPlatformView(slot)
    }
}

final class SlotPlatformView: NSObject, FlutterPlatformView {
    private let slot: HamlaSlotView
    init(_ slot: HamlaSlotView) { self.slot = slot }
    func view() -> UIView { slot }
}
