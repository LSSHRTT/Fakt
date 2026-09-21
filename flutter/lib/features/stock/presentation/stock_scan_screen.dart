import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'package:fakt/core/theme/app_theme.dart';
import 'package:fakt/core/widgets/glass_pane.dart';
import 'package:fakt/core/widgets/pressable.dart';
import 'package:fakt/features/stock/data/stock_repository.dart';
import 'package:fakt/features/stock/domain/product.dart';
import 'package:fakt/features/stock/presentation/product_form_screen.dart';

/// Écran de scan de codes-barres pour le stock.
///
/// Caméra custom avec overlay de visée. Dès qu'un code est détecté :
/// - Si le produit existe → ouvre le formulaire pré-rempli (quantité uniquement).
/// - Sinon → ouvre le formulaire vide (nom + photo + quantité + catégorie).
///
/// Palette fintech teal/slate cohérente avec ScanScreen.
class StockScanScreen extends StatefulWidget {
  const StockScanScreen({super.key});

  @override
  State<StockScanScreen> createState() => _StockScanScreenState();
}

class _StockScanScreenState extends State<StockScanScreen>
    with WidgetsBindingObserver {
  final _repo = StockRepository();
  final _picker = ImagePicker();
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    facing: CameraFacing.back,
    torchEnabled: false,
  );

  bool _processing = false;
  String? _lastScanned;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Pause/resume caméra selon le cycle de vie (économie batterie).
    if (!mounted) return;
    switch (state) {
      case AppLifecycleState.resumed:
        _controller.start();
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
        _controller.stop();
      default:
        break;
    }
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_processing) return;
    final barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;
    final raw = barcodes.first.rawValue;
    if (raw == null || raw.isEmpty || raw == _lastScanned) return;

    setState(() {
      _processing = true;
      _lastScanned = raw;
    });
    HapticFeedback.mediumImpact();

    try {
      final existing = await _repo.getByBarcode(raw);
      if (!mounted) return;

      final result = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => ProductFormScreen(
            barcode: raw,
            existing: existing,
          ),
        ),
      );
      // Après retour du formulaire, réinitialiser pour scanner un autre produit.
      if (result == true && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(existing != null
                ? 'Quantité mise à jour.'
                : 'Produit enregistré.'),
            backgroundColor: const Color(0xFF0D9488),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur : $e'),
            backgroundColor: const Color(0xFF9A3412),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _processing = false;
          _lastScanned = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scanner un produit'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      backgroundColor: const Color(0xFFF4F6F8),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Flux caméra
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            errorBuilder: (_, error, __) => Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  'Caméra indisponible.\n${error.errorCode}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFF9A3412)),
                ),
              ),
            ),
          ),

          // Overlay de visée
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _ScanOverlayPainter()),
            ),
          ),

          // Indicateur de traitement
          if (_processing)
            Container(
              color: Colors.black54,
              child: const Center(
                child: CircularProgressIndicator(
                  color: Color(0xFF0D9488),
                  strokeWidth: 3,
                ),
              ),
            ),

          // Bouton torche en bas à droite
          Positioned(
            right: 20,
            bottom: 40,
            child: Pressable(
              onTap: () => _controller.toggleTorch(),
              borderRadius: BorderRadius.circular(24),
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.9),
                  shape: BoxShape.circle,
                ),
                child: ValueListenableBuilder<TorchState>(
                  valueListenable: _controller.torchState,
                  builder: (_, state, __) => Icon(
                    state == TorchState.on
                        ? Icons.flash_on_rounded
                        : Icons.flash_off_rounded,
                    color: const Color(0xFF1A2332),
                    size: 24,
                  ),
                ),
              ),
            ),
          ),

          // Hint en haut
          Positioned(
            top: MediaQuery.paddingOf(context).top + 16,
            left: 0,
            right: 0,
            child: Center(
              child: GlassPane(
                radius: AppRadius.md,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: const Text(
                  'Placez le code-barres dans le cadre',
                  style: TextStyle(
                    color: Color(0xFFFFFFFF),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Overlay semi-transparent avec un rectangle de visée central.
class _ScanOverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()
      ..color = Colors.black.withValues(alpha: 0.45)
      ..style = PaintingStyle.fill;

    // Zone de visée : 70% de la largeur, centrée, ratio ~16:9
    final w = size.width * 0.70;
    final h = w * 0.55;
    final rect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2 - 40),
      width: w,
      height: h,
    );

    // Fond sombre autour du rectangle (Path différence)
    final outer = Path()..addRect(Rect.fromLTWH(0, 0, size.width, size.height));
    final inner = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(16)));
    canvas.drawPath(Path.combine(PathOperation.difference, outer, inner), bg);

    // Bordure du rectangle de visée
    final border = Paint()
      ..color = const Color(0xFF0D9488)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(16)),
      border,
    );

    // Coins accentués
    final corner = Paint()
      ..color = const Color(0xFF0D9488)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    const len = 24.0;
    final r = rect;
    // Haut-gauche
    canvas.drawLine(r.topLeft, r.topLeft + const Offset(len, 0), corner);
    canvas.drawLine(r.topLeft, r.topLeft + const Offset(0, len), corner);
    // Haut-droite
    canvas.drawLine(r.topRight, r.topRight + const Offset(-len, 0), corner);
    canvas.drawLine(r.topRight, r.topRight + const Offset(0, len), corner);
    // Bas-gauche
    canvas.drawLine(r.bottomLeft, r.bottomLeft + const Offset(len, 0), corner);
    canvas.drawLine(r.bottomLeft, r.bottomLeft + const Offset(0, -len), corner);
    // Bas-droite
    canvas.drawLine(r.bottomRight, r.bottomRight + const Offset(-len, 0), corner);
    canvas.drawLine(r.bottomRight, r.bottomRight + const Offset(0, -len), corner);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}