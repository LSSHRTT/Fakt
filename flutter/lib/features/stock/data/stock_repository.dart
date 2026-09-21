import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fakt/features/stock/domain/product.dart';

/// Accès aux produits en stock (table `products` + bucket `stock`).
///
/// RLS : chaque utilisateur ne voit/modifie que ses propres produits
/// (`auth.uid() = user_id`). Le bucket `stock` suit la même politique que
/// `bills` (privé, préfixe `<uid>/`).
class StockRepository {
  final _client = Supabase.instance.client;

  String get _userId {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) throw const StockException('Non connecté.');
    return uid;
  }

  /// Récupère un produit par son code-barres, ou null s'il n'existe pas.
  Future<Product?> getByBarcode(String barcode) async {
    final row = await _client
        .from('products')
        .select()
        .eq('barcode', barcode)
        .eq('user_id', _userId)
        .maybeSingle();
    if (row == null) return null;
    return Product.fromJson(row);
  }

  /// Crée ou met à jour un produit. Si le barcode existe déjà, seul `quantity`
  /// (et optionnellement `photoPath`) sont mis à jour.
  Future<Product> upsert(Product product) async {
    final uid = _userId;
    final now = DateTime.now().toUtc().toIso8601String();
    final Map<String, dynamic> payload = {
      'user_id': uid,
      'barcode': product.barcode,
      'name': product.name,
      'quantity': product.quantity,
      'photo_path': product.photoPath,
      'category': product.category,
      'updated_at': now,
    };
    // On tente un upsert sur la contrainte unique (user_id, barcode).
    final result = await _client
        .from('products')
        .upsert(payload, onConflict: 'user_id,barcode')
        .select()
        .single();
    return Product.fromJson(result);
  }

  /// Upload une photo de produit dans le bucket privé `stock`.
  /// Retourne le chemin relatif (`<uid>/<barcode>.<ext>`).
  Future<String> uploadPhoto(File image, String barcode) async {
    final uid = _userId;
    final ext = image.path.split('.').last.toLowerCase();
    final path = '$uid/$barcode.$ext';
    final bytes = await image.readAsBytes();
    await _client.storage.from('stock').uploadBinary(
      path,
      bytes,
      fileOptions: FileOptions(
        contentType: ext == 'png' ? 'image/png' : 'image/jpeg',
        upsert: true,
      ),
    );
    return path;
  }

  /// URL signée temporaire pour afficher la photo (valable 1 h).
  Future<String?> getPhotoUrl(String? photoPath) async {
    if (photoPath == null || photoPath.isEmpty) return null;
    try {
      final response = await _client.storage
          .from('stock')
          .createSignedUrl(photoPath, 3600);
      return response;
    } catch (_) {
      return null;
    }
  }

  /// Liste tous les produits de l'utilisateur (triés par nom).
  Future<List<Product>> listAll() async {
    final rows = await _client
        .from('products')
        .select()
        .eq('user_id', _userId)
        .order('name');
    return rows.map((r) => Product.fromJson(r)).toList();
  }
}

class StockException implements Exception {
  const StockException(this.message);
  final String message;
  @override
  String toString() => message;
}