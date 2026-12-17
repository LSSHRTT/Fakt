import 'dart:typed_data';

import 'package:crypto/crypto.dart' show sha256;
import 'package:supabase_flutter/supabase_flutter.dart' hide toDouble;

import '../models.dart';

/// Famille de panne : choisit l'écran d'aide (quoi vérifier, quoi faire).
enum ProblemKind { offline, unreadable, quota, permission, server, generic, payment, paymentPending }

/// Erreur présentable telle quelle à l'utilisateur.
class UserFacingError implements Exception {
  const UserFacingError(this.message, {this.kind = ProblemKind.generic});
  final String message;
  final ProblemKind kind;
  bool get quota => kind == ProblemKind.quota;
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
          .select('id, status')
          .eq('user_id', uid)
          .eq('image_hash', hash)
          .maybeSingle();
      final path = '$uid/$hash.jpg';
      Future<void> send() => _db.storage.from(_bucket).uploadBinary(
            path,
            bytes,
            fileOptions: const FileOptions(upsert: true, contentType: 'image/jpeg'),
          );
      if (existing != null) {
        // Lecture précédente ratée : le serveur a supprimé la photo, on la renvoie.
        if (existing['status'] == 'failed') await send();
        return existing['id'] as String;
      }

      await send();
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
      throw UserFacingError('Envoi impossible (${e.message}).', kind: ProblemKind.offline);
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
          kind: ProblemKind.unreadable,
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
          kind: ProblemKind.quota,
        );
      }
      if (e.status == 503) {
        throw const UserFacingError(
          'Beaucoup de factures sont en cours de lecture. Réessaie dans une minute.',
          kind: ProblemKind.server,
        );
      }
      throw UserFacingError(
        e.status == 422
            ? 'Cette facture est illisible. Reprends-la bien à plat, avec le montant visible.'
            : 'La lecture a échoué (erreur ${e.status}). Réessaie dans un instant.',
        kind: e.status == 422 ? ProblemKind.unreadable : ProblemKind.server,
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

  /// Volume de data du forfait mobile, confirmé par l'utilisateur (prime sur la lecture).
  Future<void> setDataVolume(String billId, {double? go, bool unlimited = false}) async {
    await _db.from('bills').update({
      'data_go': unlimited ? null : go,
      'data_unlimited': unlimited,
      'data_set_by_user': true,
    }).eq('id', billId);
  }

  /// Mutuelle : nombre de personnes couvertes, confirmé par l'utilisateur.
  Future<void> setInsuredPersons(String billId, int persons) async {
    await _db.from('bills').update({'insured_persons': persons}).eq('id', billId);
  }

  /// Corrige la catégorie quand la lecture s'est trompée (box rangée en mobile…).
  Future<void> setCategory(String billId, String category) async {
    await _db.from('bills').update({'category': category}).eq('id', billId);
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

  /// Analyses consommées ce mois-ci (mois UTC, comme le quota serveur).
  Future<ScanUsage> usage() async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) return ScanUsage.free(0);
    final profile = await _db.from('profiles').select('is_premium').eq('id', uid).maybeSingle();
    final now = DateTime.now().toUtc();
    final start = DateTime.utc(now.year, now.month);
    final res = await _db
        .from('scan_usage')
        .select('id')
        .eq('user_id', uid)
        .gte('created_at', start.toIso8601String())
        .count(CountOption.exact);
    return profile?['is_premium'] == true
        ? ScanUsage.premium(res.count)
        : ScanUsage.free(res.count);
  }

  /// Supprime une facture : on supprime son document (la facture et ses
  /// pistes d'économie suivent en cascade). Le quota du mois ne change pas.
  Future<void> deleteBill(String billId) async {
    final row = await _db.from('bills').select('document_id').eq('id', billId).maybeSingle();
    final documentId = row?['document_id'] as String?;
    if (documentId != null) {
      await _db.from('documents').delete().eq('id', documentId);
    }
    // Facture sans document (ancienne) : suppression directe.
    await _db.from('bills').delete().eq('id', billId);
  }

  /// Réessaie les erreurs réseau passagères, pas les refus métier (4xx).
  Future<T> _retry<T>(Future<T> Function() op, {int attempts = 3}) async {
    for (var i = 1;; i++) {
      try {
        return await op();
      } on FunctionException catch (e) {
        // 503 : le serveur a déjà relancé l'IA lui-même, inutile d'insister.
        if (e.status < 500 || e.status == 503 || i >= attempts) rethrow;
      } catch (_) {
        if (i >= attempts) rethrow;
      }
      await Future<void>.delayed(Duration(milliseconds: 600 * i));
    }
  }
}

/// Le compteur du mois est commun aux deux offres, même après un achat.
class ScanUsage {
  const ScanUsage.free(this.used) : isPremium = false;
  const ScanUsage.premium(this.used) : isPremium = true;

  static const freeScansPerMonth = 3;
  static const premiumScansPerMonth = 100;

  final int used;
  final bool isPremium;

  int get limit => isPremium ? premiumScansPerMonth : freeScansPerMonth;
  int get left => (limit - used).clamp(0, limit);
  bool get exhausted => left == 0;

  /// Premier jour du mois suivant, comme sur le serveur.
  DateTime get resetsOn {
    final now = DateTime.now().toUtc();
    return DateTime.utc(now.year, now.month + 1);
  }
}
