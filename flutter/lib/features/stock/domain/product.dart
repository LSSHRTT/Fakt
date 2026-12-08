import 'package:freezed_annotation/freezed_annotation.dart';

part 'product.freezed.dart';
part 'product.g.dart';

/// Produit en stock / inventaire personnel.
///
/// Identifié par son code-barres (EAN/UPC). La première fois qu'un code est
/// scanné, l'utilisateur renseigne nom + photo + quantité ; les scans suivants
/// pré-remplissent tout et ne demandent que la quantité (ajustement).
@freezed
abstract class Product with _$Product {
  const factory Product({
    /// Code-barres (EAN-13, EAN-8, UPC-A, etc.) — clé unique.
    required String barcode,

    /// Nom tel que saisi/corrigé par l'utilisateur.
    required String name,

    /// Quantité actuelle en stock.
    @Default(0) int quantity,

    /// Chemin Storage Supabase (`stock/<uid>/<barcode>.<ext>`) ou null.
    String? photoPath,

    /// Catégorie libre (optionnel) : « Épicerie », « Hygiène », etc.
    String? category,

    /// Date de dernière modification.
    DateTime? updatedAt,

    /// Date de création.
    DateTime? createdAt,
  }) = _Product;

  factory Product.fromJson(Map<String, dynamic> json) =>
      _$ProductFromJson(json);
}