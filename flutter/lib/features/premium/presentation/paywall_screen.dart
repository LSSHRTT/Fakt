import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/fakt_brand.dart';
import '../../../core/widgets/fakt_ui.dart';
import '../../../core/widgets/pressable.dart';

/// Écran Premium (paywall) — orienté conversion, mais honnête : l'accroche
/// d'aversion à la perte n'utilise que les **vraies** économies déjà repérées
/// (`savingsFound`). Piloté par `onSubscribe` -> testable sans store.
/// `embedded` : true quand affiché comme onglet (pas de flèche retour).
class PaywallScreen extends StatefulWidget {
  final Future<void> Function(String plan)? onSubscribe;
  final Future<void> Function()? onRestore;
  final bool embedded;
  final int? savingsFound;
  const PaywallScreen({
    super.key,
    this.onSubscribe,
    this.onRestore,
    this.embedded = false,
    this.savingsFound,
  });

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  String _plan = 'year';
  bool _busy = false;

  Future<void> _subscribe() async {
    if (widget.onSubscribe == null) return;
    setState(() => _busy = true);
    try {
      await widget.onSubscribe!(_plan);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final savings = widget.savingsFound;
    final hasSavings = savings != null && savings > 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('MyFakt Premium'),
        automaticallyImplyLeading: !widget.embedded,
      ),
      body: FaktBackground(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _hero(context, hasSavings, savings),
              const SizedBox(height: 24),
              const FaktSectionHeader(
                eyebrow: 'Tout comprendre',
                title: 'Gratuit pour commencer. Premium pour tout automatiser.',
              ),
              const SizedBox(height: 12),
              FaktCard(child: _comparison()),
              const SizedBox(height: 24),
              const FaktSectionHeader(
                eyebrow: 'Ton abonnement',
                title: 'Choisis ton rythme',
                subtitle:
                    '7 jours offerts, puis annulation possible à tout moment.',
              ),
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, constraints) {
                  final stacked =
                      constraints.maxWidth < 350 ||
                      MediaQuery.textScalerOf(context).scale(1) > 1.15;
                  final month = _planCard(
                    'month',
                    '4,99 €',
                    'par mois',
                    'sans engagement',
                    null,
                  );
                  final year = _planCard(
                    'year',
                    '1,66 €',
                    'par mois',
                    'soit 19,99 € / an',
                    'MEILLEURE OFFRE',
                  );
                  if (stacked) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [month, const SizedBox(height: 14), year],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: month),
                      const SizedBox(width: 10),
                      Expanded(child: year),
                    ],
                  );
                },
              ),
              if (hasSavings) ...[const SizedBox(height: 16), _roi(savings)],
              const SizedBox(height: 20),
              FaktButton(
                onPressed: _subscribe,
                loading: _busy,
                icon: Icons.auto_awesome_rounded,
                label: 'Essai gratuit de 7 jours',
                tone: FaktButtonTone.premium,
              ),
              const SizedBox(height: 10),
              Text(
                _plan == 'year'
                    ? 'Puis 19,99 €/an. Annulable en 1 clic, à tout moment.'
                    : 'Puis 4,99 €/mois. Annulable en 1 clic, à tout moment.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              _trust(),
              if (widget.onRestore != null) ...[
                const SizedBox(height: 4),
                TextButton(
                  onPressed: _busy ? null : () => widget.onRestore!(),
                  child: const Text('Restaurer mes achats'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _hero(BuildContext context, bool hasSavings, int? savings) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.premium.withValues(alpha: .18),
            AppColors.accent.withValues(alpha: .08),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.premium.withValues(alpha: .4)),
        boxShadow: [
          BoxShadow(
            color: AppColors.premium.withValues(alpha: .22),
            blurRadius: 30,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: Column(
        children: [
          const FaktMascot(size: 56),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 5),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.premium, Color(0xFFF59E0B)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              '★ PREMIUM',
              style: TextStyle(
                color: Color(0xFF1A1303),
                fontWeight: FontWeight.w800,
                fontSize: 11,
                letterSpacing: .6,
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (hasSavings)
            RichText(
              textAlign: TextAlign.center,
              text: TextSpan(
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  height: 1.25,
                ),
                children: [
                  const TextSpan(text: 'Tu laisses filer '),
                  TextSpan(
                    text: '$savings €',
                    style: const TextStyle(color: AppColors.premium),
                  ),
                  const TextSpan(text: ' par an'),
                ],
              ),
            )
          else
            Text(
              'Économise sur toutes tes factures',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          const SizedBox(height: 6),
          Text(
            hasSavings
                ? 'MyFakt a déjà repéré ces économies. Premium t\'aide à les empocher — et à les garder.'
                : 'Débloque tout le potentiel de MyFakt.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted, fontSize: 13),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.premium.withValues(alpha: .14),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.local_offer_outlined,
                  color: AppColors.premium,
                  size: 15,
                ),
                SizedBox(width: 6),
                Text(
                  '−67% avec l\'abonnement annuel',
                  style: TextStyle(
                    color: AppColors.premium,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _comparison() {
    Widget row(String label, Widget free, Widget prem, {bool last = false}) =>
        Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            border: last
                ? null
                : const Border(bottom: BorderSide(color: AppColors.border)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(color: AppColors.muted, fontSize: 12.5),
                ),
              ),
              SizedBox(width: 64, child: Center(child: free)),
              SizedBox(width: 64, child: Center(child: prem)),
            ],
          ),
        );
    const yes = Icon(Icons.check, color: AppColors.accent, size: 17);
    final no = Icon(
      Icons.close,
      color: AppColors.muted.withValues(alpha: .5),
      size: 16,
    );
    Widget t(String s, {bool premium = false}) => Text(
      s,
      style: TextStyle(
        color: premium ? AppColors.text : AppColors.muted,
        fontSize: 12.5,
        fontWeight: premium ? FontWeight.w700 : FontWeight.w500,
      ),
    );

    return Column(
      children: [
        Row(
          children: [
            const Expanded(child: SizedBox()),
            const SizedBox(
              width: 64,
              child: Center(
                child: Text(
                  'Gratuit',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                ),
              ),
            ),
            SizedBox(
              width: 64,
              child: Center(
                child: Text(
                  'Premium',
                  style: TextStyle(
                    color: AppColors.premium,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        row('Scan & analyse', t('3 / mois'), t('illimité', premium: true)),
        row(
          'Lettres de résiliation',
          t('1 / mois'),
          t('illimité', premium: true),
        ),
        row('Alertes hausse de prix', no, yes),
        row('Surveillance 24/7', no, yes),
        row('Suivi des dépenses', no, yes, last: true),
      ],
    );
  }

  Widget _roi(int savings) => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: AppColors.accent.withValues(alpha: .10),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.accent.withValues(alpha: .3)),
    ),
    child: Row(
      children: [
        const Icon(Icons.verified_outlined, color: AppColors.accent, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: const TextStyle(
                color: AppColors.text,
                fontSize: 12.5,
                height: 1.45,
              ),
              children: [
                const TextSpan(text: 'Premium se rembourse '),
                const TextSpan(
                  text: 'dès ta 1ʳᵉ résiliation',
                  style: TextStyle(
                    color: AppColors.accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                TextSpan(
                  text:
                      ' : 19,99 €/an contre $savings € d\'économies trouvées.',
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _trust() {
    Widget item(IconData i, String s) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(i, color: AppColors.accent, size: 13),
        const SizedBox(width: 4),
        Text(s, style: TextStyle(color: AppColors.muted, fontSize: 10.5)),
      ],
    );
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 13,
      runSpacing: 6,
      children: [
        item(Icons.lock_outline, 'Paiement sécurisé'),
        item(Icons.notifications_outlined, 'Rappel avant la fin'),
        item(Icons.block, 'Sans engagement'),
      ],
    );
  }

  Widget _planCard(
    String id,
    String price,
    String per,
    String billed,
    String? ribbon,
  ) {
    final active = _plan == id;
    return Pressable(
      onTap: () => setState(() => _plan = id),
      scale: 0.97,
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 16, 10, 13),
        decoration: BoxDecoration(
          color: active
              ? AppColors.premium.withValues(alpha: .08)
              : Colors.transparent,
          border: Border.all(
            color: active ? AppColors.premium : AppColors.border,
            width: 1.5,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Column(
              children: [
                Text(
                  price,
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    height: 1,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  per,
                  style: TextStyle(color: AppColors.muted, fontSize: 11),
                ),
                const SizedBox(height: 5),
                Text(
                  billed,
                  style: TextStyle(color: AppColors.muted, fontSize: 10.5),
                ),
              ],
            ),
            if (ribbon != null)
              Positioned(
                top: -27,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.premium, Color(0xFFF59E0B)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      ribbon,
                      style: const TextStyle(
                        color: Color(0xFF1A1303),
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
