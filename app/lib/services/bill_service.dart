import 'dart:typed_data';

import 'package:crypto/crypto.dart' show sha256;
import 'package:supabase_flutter/supabase_flutter.dart' hide toDouble;

import '../models.dart';

/// Erreur présentable telle quelle à l'utilisateur.
class UserFacingError implements Exception {
  const UserFacingError(this.message, {this.quota = false});
  final String message;
  final bool quota;
  @override
  String toString() => message;
}

/// Scan → envoi → lecture IA (extract-bill) → comparaison (compare-bill).
class BillService {
  BillService._();
  static final instance = BillService._();

  static const _bucket = 'bills';
  static const _maxBytes = 10 * 1024 * 1024;

  SupabaseClient get _db => Supabase.instance.client;

  /// Envoie la photo (JPEG) et crée la ligne `documents`. Renvoie son id.
  Future<String> upload(Uint8List bytes) async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) throw const UserFacingError('Reconnecte-toi pour scanner.');
    if (bytes.isEmpty) throw const UserFacingError('Photo vide. Reprends-la.');
    if (bytes.length > _maxBytes) {
      throw const UserFacingError('Photo trop lourde (10 Mo maximum).');
    }
    final hash = sha256.convert(bytes).toString();
    try {
      // Même photo déjà envoyée : on réutilise le document (pas de double coût IA).
      final existing = await _db
          .from('documents')
          .select('id')
          .eq('user_id', uid)
          .eq('image_hash', hash)
          .maybeSingle();
      if (existing != null) return existing['id'] as String;

      final path = '$uid/$hash.jpg';
      await _db.storage.from(_bucket).uploadBinary(
            path,
            bytes,
            fileOptions: const FileOptions(upsert: true, contentType: 'image/jpeg'),
          );
      final doc = await _db
          .from('documents')
          .insert({
            'user_id': uid,
            'storage_path': path,
            'image_hash': hash,
            'status': 'uploaded',
          })
          .select('id')
          .single();
      return doc['id'] as String;
    } on StorageException catch (e) {
      throw UserFacingError('Envoi impossible (${e.message}). Vérifie ta connexion.');
    } on PostgrestException catch (e) {
      throw UserFacingError('Envoi impossible (${e.message}).');
    }
  }

  /// Lecture de la facture par l'IA. Renvoie l'id de la facture créée.
  Future<String> extract(String documentId) async {
    try {
      final res = await _retry(() => _db.functions.invoke(
            'extract-bill',
            body: {'documentId': documentId},
          ));
      final data = res.data;
      final billId = data is Map ? data['bill_id'] as String? : null;
      if (billId == null) {
        throw const UserFacingError(
          'Impossible de lire cette facture. Reprends la photo bien à plat, avec le montant visible.',
        );
      }
      return billId;
    } on FunctionException catch (e) {
      final details = e.details;
      final message = details is Map ? details['message'] as String? : null;
      if (e.status == 402) {
        throw UserFacingError(
          message ?? 'Tu as utilisé tes analyses gratuites de ce mois-ci.',
          quota: true,
        );
      }
      throw UserFacingError(
        'La lecture a échoué (erreur ${e.status}). Réessaie dans un instant.',
      );
    }
  }

  /// Comparaison au marché. Jamais bloquante : en cas d'échec, « indisponible ».
  Future<Comparison> compare(String billId) async {
    try {
      final res = await _retry(() => _db.functions.invoke(
            'compare-bill',
            body: {'billId': billId},
          ));
      final data = res.data;
      if (data is Map) return Comparison.fromJson(Map<String, dynamic>.from(data));
    } catch (_) {
      // Indisponible : on affiche quand même la facture.
    }
    return Comparison.unavailable;
  }

  Future<Bill> bill(String id) async {
    final row = await _db.from('bills').select().eq('id', id).single();
    return Bill.fromRow(row);
  }

  Future<List<Bill>> list({int limit = 100}) async {
    final rows = await _db
        .from('bills')
        .select()
        .order('created_at', ascending: false)
        .limit(limit);
    return rows.map(Bill.fromRow).toList();
  }

  /// Économie annuelle estimée par facture (enregistrée par compare-bill),
  /// la plus haute si la comparaison a été relancée.
  Future<Map<String, double>> savingsByBill() async {
    final rows = await _db.from('savings_actions').select('bill_id, estimated_savings');
    final out = <String, double>{};
    for (final r in rows) {
      final id = r['bill_id'] as String?;
      final value = toDouble(r['estimated_savings']);
      if (id == null || value == null || value <= 0) continue;
      if (value > (out[id] ?? 0)) out[id] = value;
    }
    return out;
  }

  /// Réessaie les erreurs réseau passagères, pas les refus métier (4xx).
  Future<T> _retry<T>(Future<T> Function() op, {int attempts = 3}) async {
    for (var i = 1;; i++) {
      try {
        return await op();
      } on FunctionException catch (e) {
        if (e.status < 500 || i >= attempts) rethrow;
      } catch (_) {
        if (i >= attempts) rethrow;
      }
      await Future<void>.delayed(Duration(milliseconds: 600 * i));
    }
  }
}
