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
}
