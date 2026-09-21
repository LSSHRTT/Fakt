import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:fakt/core/theme/app_theme.dart';
import 'package:fakt/core/widgets/glass_pane.dart';
import 'package:fakt/core/widgets/pressable.dart';
import 'package:fakt/features/stock/data/stock_repository.dart';
import 'package:fakt/features/stock/domain/product.dart';

/// Formulaire d'enregistrement / ajustement d'un produit en stock.
///
/// Deux modes :
/// - **Nouveau produit** (`existing == null`) : nom + photo + quantité + catégorie.
/// - **Produit existant** : tout est pré-rempli et non éditable (sauf quantité).
///   L'utilisateur ajuste juste la quantité (+/- ou saisie directe).
class ProductFormScreen extends StatefulWidget {
  const ProductFormScreen({
    super.key,
    required this.barcode,
    this.existing,
  });

  final String barcode;
  final Product? existing;

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _repo = StockRepository();
  final _picker = ImagePicker();
  final _nameCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController();
  final _catCtrl = TextEditingController();

  File? _photoFile;
  String? _existingPhotoPath;
  bool _saving = false;

  bool get isNew => widget.existing == null;

  @override
  void initState() {
    super.initState();
    if (widget.existing != null) {
      _nameCtrl.text = widget.existing!.name;
      _qtyCtrl.text = widget.existing!.quantity.toString();
      _catCtrl.text = widget.existing!.category ?? '';
      _existingPhotoPath = widget.existing!.photoPath;
    } else {
      _qtyCtrl.text = '1';
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _qtyCtrl.dispose();
    _catCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final picked = await _picker.pickImage(
      source: ImageSource.camera,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 85,
    );
    if (picked != null && mounted) {
      setState(() => _photoFile = File(picked.path));
    }
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    final qtyText = _qtyCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Le nom est obligatoire.')),
      );
      return;
    }
    final qty = int.tryParse(qtyText) ?? 0;
    if (qty < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('La quantité ne peut pas être négative.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      String? photoPath = _existingPhotoPath;
      if (_photoFile != null) {
        photoPath = await _repo.uploadPhoto(_photoFile!, widget.barcode);
      }

      final product = Product(
        barcode: widget.barcode,
        name: name,
        quantity: qty,
        photoPath: photoPath,
        category: _catCtrl.text.trim().isEmpty ? null : _catCtrl.text.trim(),
      );

      await _repo.upsert(product);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Enregistrement échoué : $e'),
            backgroundColor: const Color(0xFF9A3412),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isNew ? 'Nouveau produit' : 'Ajuster la quantité'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      backgroundColor: const Color(0xFFF4F6F8),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Code-barres affiché
                GlassPane(
                  radius: AppRadius.md,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.qr_code_scanner_rounded,
                          color: Color(0xFF0D9488), size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          widget.barcode,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1A2332),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Photo
                _PhotoPicker(
                  photoFile: _photoFile,
                  existingPath: _existingPhotoPath,
                  editable: isNew,
                  onPick: _pickPhoto,
                  repo: _repo,
                ),
                const SizedBox(height: 20),

                // Nom
                TextField(
                  controller: _nameCtrl,
                  enabled: isNew,
                  decoration: const InputDecoration(
                    labelText: 'Nom du produit',
                    hintText: 'Ex. Lait demi-écrémé 1L',
                    prefixIcon: Icon(Icons.label_outline_rounded),
                  ),
                  textCapitalization: TextCapitalization.sentences,
                ),
                const SizedBox(height: 16),

                // Catégorie
                TextField(
                  controller: _catCtrl,
                  enabled: isNew,
                  decoration: const InputDecoration(
                    labelText: 'Catégorie (optionnel)',
                    hintText: 'Ex. Épicerie, Hygiène…',
                    prefixIcon: Icon(Icons.category_outlined),
                  ),
                  textCapitalization: TextCapitalization.words,
                ),
                const SizedBox(height: 16),

                // Quantité
                TextField(
                  controller: _qtyCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Quantité',
                    prefixIcon: Icon(Icons.inventory_2_outlined),
                  ),
                ),
                if (!isNew) ...[
                  const SizedBox(height: 8),
                  // Boutons +/- rapides pour ajustement
                  Row(
                    children: [
                      _QtyButton(
                        label: '−1',
                        onTap: () => _adjustQty(-1),
                      ),
                      const SizedBox(width: 8),
                      _QtyButton(
                        label: '+1',
                        onTap: () => _adjustQty(1),
                      ),
                      const SizedBox(width: 8),
                      _QtyButton(
                        label: '+5',
                        onTap: () => _adjustQty(5),
                      ),
                      const SizedBox(width: 8),
                      _QtyButton(
                        label: '−5',
                        onTap: () => _adjustQty(-5),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 32),

                // Bouton enregistrer
                SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0D9488),
                      foregroundColor: const Color(0xFFFDFBF7),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    child: _saving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Color(0xFFFDFBF7),
                            ),
                          )
                        : Text(isNew ? 'Enregistrer le produit' : 'Mettre à jour'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _adjustQty(int delta) {
    final current = int.tryParse(_qtyCtrl.text) ?? 0;
    final next = (current + delta).clamp(0, 99999);
    _qtyCtrl.text = next.toString();
  }
}

// ---------------------------------------------------------------------------
// Photo picker avec aperçu (fichier local OU chemin Storage existant).
// ---------------------------------------------------------------------------

class _PhotoPicker extends StatelessWidget {
  const _PhotoPicker({
    required this.photoFile,
    required this.existingPath,
    required this.editable,
    required this.onPick,
    required this.repo,
  });

  final File? photoFile;
  final String? existingPath;
  final bool editable;
  final VoidCallback onPick;
  final StockRepository repo;

  @override
  Widget build(BuildContext context) {
    Widget content;
    if (photoFile != null) {
      content = ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Image.file(photoFile!, height: 180, fit: BoxFit.cover),
      );
    } else if (existingPath != null) {
      content = FutureBuilder<String?>(
        future: repo.getPhotoUrl(existingPath),
        builder: (_, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return Container(
              height: 180,
              alignment: Alignment.center,
              color: const Color(0xFFE2E8F0),
              child: const CircularProgressIndicator(strokeWidth: 2),
            );
          }
          final url = snap.data;
          if (url == null) {
            return _emptyState();
          }
          return ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: Image.network(url, height: 180, fit: BoxFit.cover),
          );
        },
      );
    } else {
      content = _emptyState();
    }

    if (!editable) {
      return GlassPane(
        radius: AppRadius.md,
        padding: EdgeInsets.zero,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: SizedBox(height: 180, child: content),
        ),
      );
    }

    return Pressable(
      onTap: onPick,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: GlassPane(
        radius: AppRadius.md,
        padding: EdgeInsets.zero,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: SizedBox(
            height: 180,
            child: Stack(
              fit: StackFit.expand,
              children: [
                content,
                Container(
                  color: Colors.black.withValues(alpha: 0.25),
                  alignment: Alignment.center,
                  child: const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.camera_alt_rounded,
                          color: Colors.white, size: 32),
                      SizedBox(height: 6),
                      Text(
                        'Ajouter une photo',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _emptyState() => Container(
        height: 180,
        alignment: Alignment.center,
        color: const Color(0xFFE2E8F0),
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.image_outlined, color: Color(0xFF6B7A8D), size: 36),
            SizedBox(height: 8),
            Text(
              'Aucune photo',
              style: TextStyle(color: Color(0xFF6B7A8D), fontSize: 13),
            ),
          ],
        ),
      );
}

class _QtyButton extends StatelessWidget {
  const _QtyButton({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Pressable(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFCCFBF1),
            borderRadius: BorderRadius.circular(8),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: const TextStyle(
              color: Color(0xFF0D9488),
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}