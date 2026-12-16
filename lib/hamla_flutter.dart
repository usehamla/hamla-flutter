/// Hamla in a Flutter app: push from Hamla's campaigns, who the person is,
/// and what they do. A thin layer over Hamla's native iOS and Android SDKs,
/// so pushes, taps and the event queue behave exactly as in a native app.
///
/// ```dart
/// void main() {
///   WidgetsFlutterBinding.ensureInitialized();
///   Hamla.start('<businessId>');
///   runApp(const MyApp());
/// }
///
/// await Hamla.identify(userId: user.id, email: user.email); // after sign-in
/// await Hamla.requestPushPermission();                     // when the person sees why
/// print(await Hamla.doctor());                             // what is missing, and the fix
/// ```
///
/// The native setup (Firebase on Android, the Push capability and the
/// Notification Service Extension on iOS) is in AGENTS.md.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// What `Hamla.doctor()` found: [ok] when push is ready, and [text], the
/// checklist with the exact fix for each line that fails.
class HamlaDoctorReport {
  const HamlaDoctorReport({required this.ok, required this.text});

  final bool ok;
  final String text;

  @override
  String toString() => text;
}

class Hamla {
  Hamla._();

  static const MethodChannel _channel = MethodChannel('io.hamla.sdk');

  static void Function(String url)? _linkHandler;
  static bool _listening = false;

  /// What the native SDK tells Dart: a tapped link, a slot's new height.
  static void _listen() {
    if (_listening) return;
    _listening = true;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'link' && call.arguments is String) _linkHandler?.call(call.arguments as String);
      if (call.method == 'slotHeight' && call.arguments is Map) {
        final args = call.arguments as Map;
        final id = args['id'];
        final height = args['height'];
        if (id is int && height is num) HamlaSlot._heights[id]?.value = height.toDouble();
      }
    });
  }

  /// Where a tapped push's link goes. A push always opens this app; without a
  /// handler its link opens only a screen of this app that declares it (an
  /// Android intent filter, an iOS URL scheme), never the browser. With a
  /// handler, every link comes to you to route, for example with your router
  /// or an in-app browser. Call before [start], so the tap that launched the
  /// app reaches it too. Pass null to go back to the default.
  static Future<void> setLinkHandler(void Function(String url)? handler) {
    _linkHandler = handler;
    _listen();
    return _channel.invokeMethod('setLinkHandler', {'on': handler != null});
  }

  /// Start Hamla. Call once, before `runApp`.
  ///
  /// [apiBase] is only for testing against another Hamla server.
  /// [debugLogs] prints every request, each line starting "[Hamla]".
  static Future<void> start(String businessId, {String? apiBase, bool debugLogs = false}) =>
      _channel.invokeMethod('start', {
        'businessId': businessId,
        if (apiBase != null) 'apiBase': apiBase,
        'debugLogs': debugLogs,
      });

  /// Who is using the app, as soon as you know (sign-in, sign-up). Pass the
  /// app's own id for the person as [userId] whenever you have it: it is the
  /// strongest link and never merges two people who share an email.
  static Future<void> identify({String? userId, String? email, String? phone, String? name}) {
    final any = [userId, email, phone].any((v) => v != null && v.trim().isNotEmpty);
    if (!any) throw ArgumentError('Hamla.identify needs userId, email or phone');
    return _channel.invokeMethod('identify', {
      if (userId != null) 'userId': userId,
      if (email != null) 'email': email,
      if (phone != null) 'phone': phone,
      if (name != null) 'name': name,
    });
  }

  /// This phone's id for Hamla, or null before [start]. A push meant for one
  /// person reaches this phone only once the business's own server has said
  /// the phone is theirs: after sign-in, send this id to your server, and
  /// your server calls `POST /api/sdk/identify` with your secret key, this id
  /// as `visitorId` and the person's own id as `platformCustomerId`. A new id
  /// starts after [reset].
  static Future<String?> installId() => _channel.invokeMethod<String>('installId');

  /// Something the person did that matters to the business: "signed_up",
  /// "booked", "subscribed". Property values are text, numbers or true/false.
  static Future<void> track(String event, [Map<String, Object> properties = const {}]) {
    final name = event.trim();
    if (name.isEmpty || name.length > 100) {
      throw ArgumentError('Hamla.track needs an event name of 1 to 100 characters');
    }
    for (final entry in properties.entries) {
      final v = entry.value;
      if (v is! String && v is! num && v is! bool) {
        throw ArgumentError('Hamla.track property "${entry.key}" must be text, a number or true/false');
      }
    }
    return _channel.invokeMethod('track', {'event': name, 'properties': properties});
  }

  /// The person opened a screen. [name] says what it is ("Product", "Cart");
  /// [link] is the deep link that opens this same screen ("yourapp://item/42"
  /// or "https://example.com/item/42"). Hamla learns the app's screens from
  /// these and points a push at the one that fits. With named routes,
  /// [Hamla.observer] calls this for you.
  static Future<void> screen(String name, {String? link}) {
    final screen = name.trim();
    if (screen.isEmpty || screen.length > 100) {
      throw ArgumentError('Hamla.screen needs a name of 1 to 100 characters');
    }
    if (link != null && link.length > 2000) throw ArgumentError('Hamla.screen link is longer than 2,000 characters');
    return _channel.invokeMethod('screen', {'name': screen, if (link != null && link.trim().isNotEmpty) 'link': link.trim()});
  }

  /// Reports every named route as a screen: add it to
  /// `MaterialApp(navigatorObservers: [Hamla.observer])`. A route named
  /// "/product/42" is reported with that path as its link; give [linkFor] to
  /// turn a route into the full deep link your app opens ("yourapp://item/42").
  static final NavigatorObserver observer = HamlaNavigatorObserver();

  /// The app's own switch for Hamla's pushes, such as "Offers and news" in
  /// its settings. Off: Hamla stops sending to this phone at once, and the
  /// app's other notifications are untouched. On again: this phone is
  /// registered again (if notifications are allowed). Kept across launches.
  static Future<void> setPushEnabled(bool enabled) => _channel.invokeMethod('setPushEnabled', {'enabled': enabled});

  /// Whether the app's switch for Hamla's pushes is on ([setPushEnabled]).
  static Future<bool> pushEnabled() async => (await _channel.invokeMethod<bool>('pushEnabled')) ?? false;

  /// The person signed out, or hands the phone to someone else. Pushes stop
  /// going to them on this phone, and the phone starts over as no one.
  static Future<void> reset() => _channel.invokeMethod('reset');

  /// Ask the person to allow notifications. Ask when they can see why (after
  /// they book, buy or save something), not on first launch. Returns whether
  /// notifications are allowed now.
  static Future<bool> requestPushPermission() async =>
      (await _channel.invokeMethod<bool>('requestPushPermission')) ?? false;

  /// The app's own look, which Hamla's in-app messages wear so they read as
  /// part of the app: its accent colour and the colour on it, its surface,
  /// text and muted text colours, a font family the phone's web views have
  /// (`system-ui` is the system font) and its corner radius in logical
  /// pixels. Unset values keep the message's own look. Call after the theme
  /// is known, and again when it changes (dark mode):
  ///
  /// ```dart
  /// final scheme = Theme.of(context).colorScheme;
  /// Hamla.setMessageTheme(accent: scheme.primary, onAccent: scheme.onPrimary,
  ///     surface: scheme.surface, text: scheme.onSurface, muted: scheme.onSurfaceVariant, radius: 16);
  /// ```
  static Future<void> setMessageTheme({
    Color? accent,
    Color? onAccent,
    Color? surface,
    Color? text,
    Color? muted,
    String? font,
    double? radius,
  }) {
    return _channel.invokeMethod('setMessageTheme', {
      if (accent != null) 'accent': _hex(accent),
      if (onAccent != null) 'onAccent': _hex(onAccent),
      if (surface != null) 'surface': _hex(surface),
      if (text != null) 'text': _hex(text),
      if (muted != null) 'muted': _hex(muted),
      if (font != null && font.trim().isNotEmpty) 'font': font.trim(),
      if (radius != null && radius.isFinite && radius >= 0) 'radius': '${radius.round()}px',
    });
  }

  static String _hex(Color c) {
    String two(double v) => (v * 255).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
    return '#${two(c.r)}${two(c.g)}${two(c.b)}';
  }

  /// Every condition push needs, with the fix for each one that fails.
  static Future<HamlaDoctorReport> doctor() async {
    final result = await _channel.invokeMapMethod<String, Object?>('doctor');
    return HamlaDoctorReport(ok: result?['ok'] == true, text: (result?['text'] as String?) ?? 'Hamla: no answer from the native SDK.');
  }
}

/// Reports each named route the person lands on through [Hamla.screen].
/// Routes without a name (dialogs, sheets) are not screens and are skipped.
class HamlaNavigatorObserver extends NavigatorObserver {
  HamlaNavigatorObserver({this.linkFor});

  /// Builds the deep link for a route; by default its name when it starts with "/".
  final String? Function(Route<dynamic> route)? linkFor;

  void _report(Route<dynamic>? route) {
    final name = route?.settings.name;
    if (route is! PageRoute || name == null || name.trim().isEmpty || name.length > 100) return;
    // Navigation must never fail because of Hamla: a bad link from [linkFor]
    // (too long, or a throw) reports the screen without it.
    String? link;
    try {
      link = linkFor != null ? linkFor!(route) : (name.startsWith('/') ? name : null);
    } catch (_) {}
    if (link != null && link.length > 2000) link = null;
    Hamla.screen(name, link: link).catchError((Object _) {});
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => _report(route);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) => _report(newRoute);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => _report(previousRoute);
}

/// A place in one of the app's screens where Hamla may show a message, full
/// width, between the app's own blocks. Empty, it takes no space. Add it once
/// where a band fits (under a screen's header, above a list), with a name the
/// app keeps:
///
/// ```dart
/// Column(children: [header, const HamlaSlot('home_top'), list])
/// ```
///
/// Hamla's campaigns then fill it by that name, and the owner moves messages
/// between slots by chat. The message is a native web view (Hamla's iOS and
/// Android SDKs draw it), sized to its content.
class HamlaSlot extends StatefulWidget {
  const HamlaSlot(this.name, {super.key});

  /// Lower-case letters, digits and `_`, starting with a letter, such as `home_top`.
  final String name;

  static const String viewType = 'io.hamla.sdk/slot';
  static final Map<int, ValueNotifier<double>> _heights = {};

  @override
  State<HamlaSlot> createState() => _HamlaSlotState();
}

class _HamlaSlotState extends State<HamlaSlot> {
  final ValueNotifier<double> _height = ValueNotifier<double>(0);
  int? _id;

  @override
  void initState() {
    super.initState();
    Hamla._listen();
  }

  void _created(int id) {
    _id = id;
    HamlaSlot._heights[id] = _height;
  }

  @override
  void dispose() {
    if (_id != null) HamlaSlot._heights.remove(_id);
    _height.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final params = <String, Object?>{'name': widget.name};
    final Widget view;
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      view = UiKitView(
        viewType: HamlaSlot.viewType,
        creationParams: params,
        creationParamsCodec: const StandardMessageCodec(),
        onPlatformViewCreated: _created,
        gestureRecognizers: const <Factory<OneSequenceGestureRecognizer>>{},
      );
    } else if (defaultTargetPlatform == TargetPlatform.android) {
      view = AndroidView(
        viewType: HamlaSlot.viewType,
        creationParams: params,
        creationParamsCodec: const StandardMessageCodec(),
        onPlatformViewCreated: _created,
      );
    } else {
      return const SizedBox.shrink();
    }
    return ValueListenableBuilder<double>(
      valueListenable: _height,
      // The web view must exist to load its message and learn its height, so an
      // empty slot keeps it at a hair's height rather than removing it.
      builder: (context, height, child) => SizedBox(height: height > 0 ? height : 0.5, child: child),
      child: view,
    );
  }
}
