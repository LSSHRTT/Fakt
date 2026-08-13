import 'package:flutter_test/flutter_test.dart';
import 'package:fakt/core/referral/referral_code.dart';

void main() {
  group('normalizeReferralCode', () {
    test('retire espaces et met en majuscules', () {
      expect(normalizeReferralCode('  a1b2c3 '), 'A1B2C3');
      expect(normalizeReferralCode('ab 12 cd'), 'AB12CD');
    });
  });

  group('isValidReferralCode', () {
    test('6 hex majuscules valides', () {
      expect(isValidReferralCode('A1B2C3'), isTrue);
      expect(isValidReferralCode('FFFFFF'), isTrue);
    });
    test('rejette les formats invalides', () {
      expect(isValidReferralCode('a1b2c3'), isFalse); // minuscules
      expect(isValidReferralCode('GHIJKL'), isFalse); // non hex
      expect(isValidReferralCode('A1B2C'), isFalse); // trop court
      expect(isValidReferralCode('A1B2C3D'), isFalse); // trop long
    });
  });

  group('referralShareMessage', () {
    test('contient le code et le nombre de jours', () {
      final msg = referralShareMessage('A1B2C3');
      expect(msg, contains('A1B2C3'));
      expect(msg, contains('$kReferralRewardDays jours'));
    });
  });
}
