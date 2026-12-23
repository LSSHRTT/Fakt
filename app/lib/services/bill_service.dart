import 'dart:convert';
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

  /// Remplacée dans les tests d'écran.
  static BillService instance = BillService._();

  static const _bucket = 'bills';
  static const _maxBytes = 10 * 1024 * 1024;

  SupabaseClient get _db => Supabase.instance.client;

  /// Envoie la photo (JPEG) et crée la ligne `documents`. Renvoie son id.
  Future<String> upload(Uint8List bytes, {String? sourceHash, String? ownerId}) async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null || (ownerId != null && uid != ownerId)) {
      throw const UserFacingError('Reconnecte-toi pour scanner.');
    }
    if (bytes.isEmpty) throw const UserFacingError('Photo vide. Reprends-la.');
    if (bytes.length > _maxBytes) {
      throw const UserFacingError('Photo trop lourde (10 Mo maximum).');
    }
    // Deux PDF peuvent avoir la même couverture mais des factures différentes.
    final hash = sourceHash ?? sha256.convert(bytes).toString();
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
  Future<String> extract(String documentId, {Map<String, dynamic> pages = const {}}) =>
      _read({...pages, 'documentId': documentId});

  /// Complète une facture déjà lue avec d'autres pages (JPEG). Ne compte pas comme un scan.
  Future<void> addPages(String billId, List<Uint8List> pages) =>
      _read({'billId': billId, 'extraPages': [for (final page in pages) base64Encode(page)]});

  Future<String> _read(Map<String, dynamic> body) async {
    try {
      // Le serveur gère les reprises du moteur. Une nouvelle tentative depuis
      // l’interface repasse par upload si le fichier précédent a été supprimé.
      final res = await _db.functions.invoke('extract-bill', body: body);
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
      final rawMessage = details is Map ? details['message'] : null;
      final message = rawMessage is String ? rawMessage.trim() : '';
      if (e.status == 402) {
        throw UserFacingError(
          message.isNotEmpty ? message : 'Tu as utilisé toutes tes analyses de ce mois-ci.',
          kind: ProblemKind.quota,
        );
      }
      if (e.status == 409 || e.status == 503) {
        throw UserFacingError(
          message.isNotEmpty
              ? message
              : 'Beaucoup de factures sont en cours de lecture. Réessaie dans une minute.',
          kind: ProblemKind.server,
        );
      }
      if (e.status == 413 || e.status == 422) {
        final fallback = e.status == 413
            ? 'Le document est trop volumineux. Réduis sa taille ou sélectionne moins de pages.'
            : 'Montant ou période introuvable. Vérifie que le récapitulatif est bien visible.';
        throw UserFacingError(
          message.isNotEmpty ? message : fallback,
          kind: ProblemKind.unreadable,
        );
      }
      throw UserFacingError(
        'La lecture a échoué (erreur ${e.status}). Réessaie dans un instant.',
        kind: ProblemKind.server,
      );
    }
  }

  /// Comparaison au marché. Jamais bloquante : en cas d'échec, « indisponible ».
  Future<Comparison> compare(String billId) async {
    try {
      final res = await _retry(() => _db.functions.invoke(
            'compare-bill',
            // Version 2 : verdict complet. Sans numéro, le serveur répond comme aux apps 1.2.
            body: {'billId': billId, 'v': 2},
          ));
      final data = res.data;
      if (data is Map) return Comparison.fromJson(Map<String, dynamic>.from(data));
    } catch (_) {
      // Indisponible : on affiche quand même la facture.
    }
    return Comparison.unavailable;
  }

  /// Enregistre ce que la personne répond ou corrige (voir `questions.dart`).
  Future<void> answer(String billId, Map<String, dynamic> update) async {
    final rows = await _db.from('bills').update(update).eq('id', billId).select('id');
    if (rows.isEmpty) throw const UserFacingError('Cette facture n’existe plus. Reviens à l’accueil.');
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

  /// La proposition courante, sans cumuler les anciennes comparaisons au marché.
  Future<Map<String, double>> savingsByBill() async {
    final rows = await _db.from('savings_actions')
        .select('bill_id, estimated_savings')
        .eq('action_type', 'verified_offer')
        .eq('status', 'suggested')
        .gt('estimated_savings', 0);
    final out = <String, double>{};
    for (final r in rows) {
      final id = r['bill_id'] as String?;
      final value = toDouble(r['estimated_savings']);
      if (id == null || value == null || value <= 0) continue;
      out[id] = value;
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
