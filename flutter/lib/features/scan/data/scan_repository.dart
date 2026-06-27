import 'dart:io';
import 'package:crypto/crypto.dart' show sha256;
import 'package:supabase_flutter/supabase_flutter.dart' show StorageException, FileOptions;
import '../../../core/config/supabase_client.dart';

/// Erreur métier du scan, avec un message présentable à l'utilisateur.
class ScanException implements Exception {
  final String message;
  ScanException(this.message);
  @override
  String toString() => message;
}

/// Gère l'upload de l'image vers Storage et le déclenchement de l'extraction.
class ScanRepository {
  static const _bucket = 'bills';
  static const _maxBytes = 10 * 1024 * 1024; // 10 Mo
  static const _allowedExt = {'jpg', 'jpeg', 'png', 'heic', 'webp'};

  /// Valide puis upload l'image, crée la ligne `documents`, retourne son id.
  Future<String> uploadDocument(File image) async {
    final uid = supabase.auth.currentUser?.id;
    if (uid == null) throw ScanException('Tu dois être connecté pour scanner.');

    // --- Validations avant tout appel réseau ---
    if (!await image.exists()) {
      throw ScanException('Image introuvable. Réessaie le scan.');
    }
    final ext = image.path.split('.').last.toLowerCase();
    if (!_allowedExt.contains(ext)) {
      throw ScanException('Format non supporté ($ext). Utilise une photo JPG ou PNG.');
    }
    final bytes = await image.readAsBytes();
    if (bytes.isEmpty) throw ScanException('Image vide. Reprends la photo.');
    if (bytes.length > _maxBytes) {
      throw ScanException('Image trop lourde (max 10 Mo). Réduis la qualité et réessaie.');
    }

    final hash = sha256.convert(bytes).toString();
    final path = '$uid/$hash.jpg';

    try {
      // Évite la double extraction : si déjà présent, on réutilise le document.
      final existing = await supabase
          .from('documents').select('id').eq('user_id', uid).eq('image_hash', hash).maybeSingle();
      if (existing != null) return existing['id'] as String;

      await supabase.storage.from(_bucket).uploadBinary(
            path, bytes,
            fileOptions: const FileOptions(upsert: true, contentType: 'image/jpeg'),
          );

      final doc = await supabase.from('documents').insert({
        'user_id': uid,
        'storage_path': path,
        'image_hash': hash,
        'status': 'uploaded',
      }).select('id').single();
      return doc['id'] as String;
    } on StorageException catch (e) {
      // Quota dépassé, droits, etc.
      throw ScanException('Envoi impossible (${e.message}). Vérifie ta connexion et réessaie.');
    } catch (e) {
      throw ScanException('Une erreur est survenue pendant l\'envoi. Réessaie.');
    }
  }

  /// Appelle l'Edge Function extract-bill, puis compare-bill.
  /// - L'extraction est critique (retry sur erreur transitoire).
  /// - La comparaison est best-effort : si elle échoue, on affiche quand même
  ///   le résultat d'extraction avec comparison_available=false.
  Future<Map<String, dynamic>> analyze(String documentId) async {
    final extract = await _withRetry(
      () => supabase.functions.invoke('extract-bill', body: {'documentId': documentId}),
    );
    final billId = (extract.data as Map?)?['bill_id'] as String?;
    if (billId == null) {
      throw Exception('Extraction impossible : ${extract.data}');
    }

    Map<String, dynamic> comparison = {'comparison_available': false};
    try {
      final compare = await _withRetry(
        () => supabase.functions.invoke('compare-bill', body: {'billId': billId}),
      );
      if (compare.data is Map) {
        comparison = Map<String, dynamic>.from(compare.data as Map);
      }
    } catch (_) {
      // La comparaison a échoué : on n'empêche pas l'affichage de l'extraction.
      comparison = {'comparison_available': false, 'reason': 'comparison_failed'};
    }

    return {
      'bill_id': billId,
      'extract': extract.data,
      'comparison': comparison,
    };
  }

  /// Réessaie une opération réseau sur erreur transitoire (backoff simple).
  Future<T> _withRetry<T>(Future<T> Function() op, {int attempts = 3}) async {
    Object? lastError;
    for (var i = 0; i < attempts; i++) {
      try {
        return await op();
      } catch (e) {
        lastError = e;
        if (i < attempts - 1) {
          await Future.delayed(Duration(milliseconds: 500 * (i + 1)));
        }
      }
    }
    throw lastError ?? Exception('échec après $attempts tentatives');
  }
}
