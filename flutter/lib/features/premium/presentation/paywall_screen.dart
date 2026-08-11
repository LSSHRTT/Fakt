import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/fakt_brand.dart';
import '../../../core/widgets/fakt_ui.dart';
import '../../../core/widgets/pressable.dart';
import '../../../core/widgets/visual_signature.dart';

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
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _hero(context, hasSavings, savings),
                    const SizedBox(height: 24),
                    const FaktSectionHeader(
                      eyebrow: 'Tout comprendre',
                      title:
                          'Gratuit pour commencer. Premium pour tout automatiser.',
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
                    if (hasSavings) ...[
                      const SizedBox(height: 16),
                      _roi(savings),
                    ],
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
          ),
        ),
      ),
    );
  }

  Widget _hero(BuildContext context, bool hasSavings, int? savings) {
    final title = hasSavings
        ? 'Protège les $savings € déjà repérés'
        : 'Ton budget passe en pilote automatique';
    final subtitle = hasSavings
        ? 'MyFakt a trouvé ce potentiel réel. Premium surveille ensuite chaque contrat pour t’aider à le conserver.'
        : 'Scans, alertes, historique et décisions réunis dans un seul système de vigilance.';

    return FaktPageHero(
      eyebrow: 'MyFakt Premium',
      title: title,
      subtitle: subtitle,
      icon: Icons.auto_awesome_rounded,
      tone: FaktSceneTone.premium,
      trailing: const FaktMascot(size: 72),
      footer: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          const FaktPill(
            label: '7 jours offerts',
            icon: Icons.bolt_rounded,
            color: AppColors.premium,
          ),
          const FaktPill(
            label: 'Annulation libre',
            icon: Icons.check_circle_outline_rounded,
            color: AppColors.accent,
          ),
          if (hasSavings)
            const FaktPill(
              label: 'Potentiel vérifié',
              icon: Icons.verified_outlined,
              color: AppColors.accent2,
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
          gradient: active
              ? LinearGradient(
                  colors: [
                    AppColors.premium.withValues(alpha: .18),
                    AppColors.premium.withValues(alpha: .04),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: active ? null : AppColors.surfaceLow,
          border: Border.all(
            color: active ? AppColors.premium : AppColors.border,
            width: 1.5,
          ),
          borderRadius: BorderRadius.circular(AppRadius.lg),
          boxShadow: active
              ? AppShadows.glow(AppColors.premium, strength: .16)
              : const [],
        ),
        child: Column(
          children: [
            Visibility(
              visible: ribbon != null,
              maintainAnimation: true,
              maintainSize: true,
              maintainState: true,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.premium, AppColors.premiumDeep],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  ribbon ?? 'MEILLEURE OFFRE',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.onPremium,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              price,
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.w800,
                height: 1,
              ),
            ),
            const SizedBox(height: 3),
            Text(per, style: TextStyle(color: AppColors.muted, fontSize: 11)),
            const SizedBox(height: 5),
            Text(
              billed,
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted, fontSize: 10.5),
            ),
          ],
        ),
      ),
    );
  }
}
