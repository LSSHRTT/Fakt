import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';

import '../models.dart';
import '../theme.dart';
import '../ui/app_icons.dart';
import '../ui/liquid_glass.dart';
import '../ui/motion.dart';
import '../widgets.dart';
import '../services/analytics.dart';

/// Aperçu de la carte « économie trouvée » puis partage (stories, messages).
/// Le chiffre affiché est celui du résultat : rien n'est inventé.
Future<void> showShareSavings(BuildContext context, {required Bill bill, required double savings}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ShareSheet(bill: bill, savings: savings),
  );
}

class _ShareSheet extends StatefulWidget {
  const _ShareSheet({required this.bill, required this.savings});

  final Bill bill;
  final double savings;

  @override
  State<_ShareSheet> createState() => _ShareSheetState();
}

class _ShareSheetState extends State<_ShareSheet> {
  final _card = GlobalKey();
  final _button = GlobalKey();
  bool _busy = false;

  String get _text =>
      'J’ai trouvé ${euros(widget.savings, decimals: 0)}/an d’économies sur ma facture '
      '${categoryLabel(widget.bill.category).toLowerCase()} avec MyFakt. Une photo suffit : myfakt.fr';

  Future<void> _share() async {
    setState(() => _busy = true);
    try {
      final boundary = _card.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = File('${Directory.systemTemp.path}/myfakt_economie.png');
      await file.writeAsBytes(bytes!.buffer.asUint8List());
      // Origine du partage : obligatoire sur iPad (feuille en popover).
      final box = _button.currentContext?.findRenderObject() as RenderBox?;
      final origin = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
      await SharePlus.instance.share(ShareParams(
        files: [XFile(file.path, mimeType: 'image/png')],
        text: _text,
        sharePositionOrigin: origin,
      ));
      Analytics.log('share_done');
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: LiquidGlass(
          radius: 32,
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Partage ta trouvaille', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              const Text('Une image prête pour tes stories ou tes messages.',
                  style: TextStyle(color: AppColors.muted, fontSize: 13.5)),
              const SizedBox(height: 16),
              Center(
                child: RepaintBoundary(
                  key: _card,
                  child: _SavingsCard(bill: widget.bill, savings: widget.savings),
                ),
              ),
              const SizedBox(height: 16),
              GradientButton(
                key: _button,
                label: 'Partager',
                icon: AppIcons.share,
                busy: _busy,
                onTap: _busy ? null : _share,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// La carte elle-même (format story 9:16), dessinée en Flutter puis exportée en PNG.
class _SavingsCard extends StatelessWidget {
  const _SavingsCard({required this.bill, required this.savings});

  final Bill bill;
  final double savings;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 216,
      height: 384,
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const RadialGradient(
          center: Alignment(-0.6, -1),
          radius: 1.4,
          colors: [Color(0xFF0D3B26), Color(0xFF031A10), Color(0xFF000302)],
          stops: [0, .4, 1],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Image.asset('assets/icon/logo_mark.png', width: 22, height: 22),
            ),
            const SizedBox(width: 8),
            const Text('MyFakt', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
          ]),
          const Spacer(),
          Text('Ma facture ${categoryLabel(bill.category).toLowerCase()}',
              style: const TextStyle(color: AppColors.muted, fontSize: 12.5, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          const Text('J’ai trouvé', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, height: 1.1)),
          Text(
            '${euros(savings, decimals: 0)}/an',
            style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w900, color: AppColors.green, height: 1.1),
          ),
          const Text('d’économies', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, height: 1.1)),
          const SizedBox(height: 14),
          Image.asset('assets/mascot/fakto_celebrate.png', height: 96),
          const Spacer(),
          const Text('Une photo de ta facture suffit.',
              style: TextStyle(color: AppColors.muted, fontSize: 11.5)),
          const SizedBox(height: 2),
          const Text('myfakt.fr', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}
