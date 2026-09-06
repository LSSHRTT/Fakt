import 'dart:convert';
import 'dart:io';

import 'package:share_plus/share_plus.dart';

import 'package:fakt/features/account/core/config/supabase_client.dart';
import 'package:fakt/features/account/domain/data_export.dart';

/// Erreur présentable lors de l'export des données.
class ExportException implements Exception {
  final String message;
  ExportException(this.message);
  @override
  String toString() => message;
}

/// Export RGPD (portabilité) : rassemble les données de l'utilisateur (lisibles
/// sous son propre compte grâce au RLS) et les partage en fichier JSON.
class ExportRepository {
  Future<void> exportMyData() async {
    final user = supabase.auth.currentUser;
    if (user == null) throw ExportException('Tu dois être connecté.');
    try {
      // RLS garantit que chaque requête ne renvoie que les données de l'utilisateur.
      final profile = await supabase
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();
      final bills = await supabase
          .from('bills')
          .select()
          .eq('user_id', user.id);
      final documents = await supabase
          .from('documents')
          .select()
          .eq('user_id', user.id);
      final actions = await supabase
          .from('savings_actions')
          .select()
          .eq('user_id', user.id);
      final letters = await supabase
          .from('generated_letters')
          .select()
          .eq('user_id', user.id);

      final export = buildDataExport(
        userEmail: user.email,
        generatedAt: DateTime.now().toUtc().toIso8601String(),
        profile: profile,
        bills: List<Map<String, dynamic>>.from(bills as List),
        documents: List<Map<String, dynamic>>.from(documents as List),
        savingsActions: List<Map<String, dynamic>>.from(actions as List),
        generatedLetters: List<Map<String, dynamic>>.from(letters as List),
      );

      final pretty = const JsonEncoder.withIndent('  ').convert(export);
      final file = File('${Directory.systemTemp.path}/fakt-export.json');
      await file.writeAsString(pretty);

      await Share.shareXFiles([
        XFile(file.path, mimeType: 'application/json'),
      ], subject: 'Mes données MyFakt');
    } on ExportException {
      rethrow;
    } catch (_) {
      throw ExportException('Export impossible. Réessaie dans un instant.');
    }
  }
}
