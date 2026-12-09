import 'package:fakt/services/notification_links.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('une notification touchée ouvre le bon écran', () {
    expect(targetFor('/scan'), NotificationTarget.scan);
    expect(targetFor('/premium'), NotificationTarget.premium);
    expect(targetFor('/premium?from=push'), NotificationTarget.premium);
    expect(targetFor('/alertes'), NotificationTarget.savings);
    expect(targetFor('/notifications'), NotificationTarget.account);
    expect(targetFor('/'), NotificationTarget.home);
  });

  test('lien absent ou inconnu : accueil', () {
    expect(targetFor(null), NotificationTarget.home);
    expect(targetFor(42), NotificationTarget.home);
    expect(targetFor('/ailleurs'), NotificationTarget.home);
  });

  test('fuseau : heure de Paris reconnue, le reste laissé tel quel', () {
    expect(timezoneFor(const Duration(hours: 1)), 'Europe/Paris');
    expect(timezoneFor(const Duration(hours: 2)), 'Europe/Paris');
    expect(timezoneFor(Duration.zero), isNull);
    expect(timezoneFor(const Duration(hours: -4)), isNull);
  });
}
