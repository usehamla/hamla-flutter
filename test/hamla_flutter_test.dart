import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hamla_flutter/hamla_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('io.hamla.sdk');
  final calls = <MethodCall>[];

  setUp(() {
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      switch (call.method) {
        case 'requestPushPermission':
          return true;
        case 'pushEnabled':
          return false;
        case 'installId':
          return 'app-62897166-9beb-43e8-a23e-794ce0e33869';
        case 'doctor':
          return {'ok': false, 'text': 'Hamla: push is not ready yet.\n  ✗ Token: no push token yet'};
      }
      return null;
    });
  });

  test('start passes the business id and options to the native SDK', () async {
    await Hamla.start('cm4abcdefghijklmnopqrstu', debugLogs: true);
    expect(calls.single.method, 'start');
    expect(calls.single.arguments, {'businessId': 'cm4abcdefghijklmnopqrstu', 'debugLogs': true});
  });

  test('identify sends only what it was given, and needs a way to reach the person', () async {
    await Hamla.identify(userId: 'user-7', name: 'Amina');
    expect(calls.single.arguments, {'userId': 'user-7', 'name': 'Amina'});
    expect(() => Hamla.identify(name: 'Only a name'), throwsArgumentError);
  });

  test('installId hands back the native id for the app to send to its own server', () async {
    expect(await Hamla.installId(), 'app-62897166-9beb-43e8-a23e-794ce0e33869');
    expect(calls.single.method, 'installId');
  });

  test('screen sends the name and the deep link, and refuses an empty name', () async {
    await Hamla.screen(' Product ', link: 'yourapp://item/42');
    expect(calls.single.method, 'screen');
    expect(calls.single.arguments, {'name': 'Product', 'link': 'yourapp://item/42'});
    expect(() => Hamla.screen('  '), throwsArgumentError);
  });

  test('the observer reports named pages with their path, and skips unnamed routes', () async {
    final observer = HamlaNavigatorObserver();
    observer.didPush(MaterialPageRoute<void>(builder: (_) => const SizedBox(), settings: const RouteSettings(name: '/product/42')), null);
    observer.didPush(MaterialPageRoute<void>(builder: (_) => const SizedBox()), null);
    await Future<void>.delayed(Duration.zero);
    expect(calls.map((c) => c.arguments), [
      {'name': '/product/42', 'link': '/product/42'},
    ]);
  });

  test('track checks the event name and property values before the native call', () async {
    await Hamla.track(' booked ', {'service': 'Haircut', 'price': 25, 'first': true});
    expect(calls.single.arguments, {
      'event': 'booked',
      'properties': {'service': 'Haircut', 'price': 25, 'first': true},
    });
    expect(() => Hamla.track(''), throwsArgumentError);
    expect(() => Hamla.track('x', {'when': DateTime(2026)}), throwsArgumentError);
  });

  test('permission and doctor read the native answers', () async {
    expect(await Hamla.requestPushPermission(), isTrue);
    final report = await Hamla.doctor();
    expect(report.ok, isFalse);
    expect(report.toString(), contains('no push token yet'));
  });

  test("the app's own switch for Hamla's pushes reaches the native SDK", () async {
    await Hamla.setPushEnabled(false);
    expect(calls.single.method, 'setPushEnabled');
    expect(calls.single.arguments, {'enabled': false});
    expect(await Hamla.pushEnabled(), isFalse);
  });

  test('a link handler turns native routing off and gets every tapped link', () async {
    final links = <String>[];
    await Hamla.setLinkHandler(links.add);
    expect(calls.last.method, 'setLinkHandler');
    expect(calls.last.arguments, {'on': true});

    // The native side hands over a tapped push's link.
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.handlePlatformMessage(
      'io.hamla.sdk',
      const StandardMethodCodec().encodeMethodCall(const MethodCall('link', 'https://example.com/offer')),
      (_) {},
    );
    expect(links, ['https://example.com/offer']);

    await Hamla.setLinkHandler(null);
    expect(calls.last.arguments, {'on': false});
  });

  test('a bad link from linkFor never breaks navigation', () async {
    final tooLong = HamlaNavigatorObserver(linkFor: (_) => 'yourapp://${'x' * 3000}');
    final throwing = HamlaNavigatorObserver(linkFor: (_) => throw StateError('no link'));
    final route = MaterialPageRoute<void>(builder: (_) => const SizedBox(), settings: const RouteSettings(name: '/item'));
    tooLong.didPush(route, null);
    throwing.didPush(route, null);
    await Future<void>.delayed(Duration.zero);
    expect(calls.map((c) => c.arguments), [
      {'name': '/item'},
      {'name': '/item'},
    ]);
  });

  test('setMessageTheme sends the app look as css values', () async {
    await Hamla.setMessageTheme(accent: const Color(0xFFE8590C), onAccent: const Color(0xFFFFFFFF), font: ' system-ui ', radius: 16.4);
    expect(calls.single.method, 'setMessageTheme');
    expect(calls.single.arguments, {'accent': '#e8590c', 'onAccent': '#ffffff', 'font': 'system-ui', 'radius': '16px'});
  });

  testWidgets('HamlaSlot follows the height the native slot reports', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    var created = 0;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform_views, (call) async {
      if (call.method == 'create') created++;
      if (call.method == 'resize') return {'width': (call.arguments as Map)['width'], 'height': (call.arguments as Map)['height']};
      return call.method == 'create' ? 0 : null;
    });
    await tester.pumpWidget(const Directionality(
      textDirection: TextDirection.ltr,
      child: Column(children: [HamlaSlot('home_top'), SizedBox(height: 10)]),
    ));
    expect(tester.getSize(find.byType(HamlaSlot)).height, 0.5);
    final viewId = tester.widget<AndroidView>(find.byType(AndroidView));
    expect(viewId.creationParams, {'name': 'home_top'});
    // The native side reports the message's height for view 0.
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      'io.hamla.sdk',
      const StandardMethodCodec().encodeMethodCall(const MethodCall('slotHeight', {'id': 0, 'height': 96.0})),
      (_) {},
    );
    await tester.pump();
    expect(created, 1);
    expect(tester.getSize(find.byType(HamlaSlot)).height, 96.0);
    debugDefaultTargetPlatformOverride = null;
  });
}
