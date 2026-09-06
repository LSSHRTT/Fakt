import 'package:fakt/features/account/core/config/supabase_client.dart';
import 'package:fakt/features/account/core/notifications/notification_service.dart';
import 'package:fakt/features/account/core/notifications/push_token_service.dart';
import 'package:fakt/features/account/core/premium/premium_service.dart';

/// Erreur présentable à l'utilisateur lors d'une opération sur le compte.
class AccountException implements Exception {
  final String message;
  AccountException(this.message);
  @override
  String toString() => message;
}

/// Gestion du compte : déconnexion et suppression définitive.
/// La suppression (RGPD art.17 + exigence Apple) délègue à l'Edge Function
/// `delete-account`, qui efface Storage + cascade toutes les données.
class AccountRepository {
  String? get email => supabase.auth.currentUser?.email;

  Future<void> signOut() async {
    PremiumService.instance.clear();
    await NotificationService.instance.cancelAll();
    await PushTokenService.instance.disableForCurrentUser();
    await supabase.auth.signOut();
  }

  /// Supprime définitivement le compte et toutes les données associées,
  /// puis déconnecte l'appareil. Irréversible.
  Future<void> deleteAccount() async {
    try {
      final res = await supabase.functions.invoke('delete-account');
      final data = res.data;
      if (data is Map && data['ok'] == true) {
        await NotificationService.instance.cancelAll();
        await PushTokenService.instance.disableForCurrentUser();
        await supabase.auth.signOut();
        return;
      }
      throw AccountException(
        'Suppression impossible. Réessaie dans un instant.',
      );
    } on AccountException {
      rethrow;
    } catch (_) {
      throw AccountException(
        'Suppression impossible. Vérifie ta connexion et réessaie.',
      );
    }
  }
}
