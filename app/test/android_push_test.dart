import 'package:fakt/services/notification_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('fr.myfakt/fcm');
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('Android sans Firebase ou sans compte : aucune invitation', () async {
    expect(await NotificationService.canAskAndroid('u'), isFalse);
    messenger.setMockMethodCallHandler(channel, (_) async => true);
    expect(await NotificationService.canAskAndroid(null), isFalse);
  });

  test('La vérification ne demande ni autorisation ni jeton', () async {
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return true;
    });
    expect(await NotificationService.canAskAndroid('u'), isTrue);
    expect(calls.single.method, 'canAsk');
    expect(calls.single.arguments, 'u');
  });

  test('Une erreur de la plateforme ne bloque pas la facture', () async {
    messenger.setMockMethodCallHandler(channel, (_) async => throw PlatformException(code: 'disabled'));
    expect(await NotificationService.canAskAndroid('u'), isFalse);
  });
}
