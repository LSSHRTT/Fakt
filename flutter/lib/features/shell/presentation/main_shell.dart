import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/share/share_messages.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/pressable.dart';
import '../../../core/billing/billing_service.dart';
import '../../../core/notifications/notification_service.dart';
import '../../../core/notifications/notification_priming.dart';
import '../../../core/notifications/notification_prefs.dart';
import '../../../core/notifications/push_token_service.dart';
import '../../../core/engagement/engagement_nudges.dart';
import '../../../core/engagement/engagement_service.dart';
import '../../../core/premium/premium_service.dart';
import '../../../core/usage/usage_limits.dart' show kFreeScansPerMonth;
import '../../../core/usage/usage_service.dart';
import '../../account/data/account_repository.dart';
import '../../account/data/export_repository.dart';
import '../../account/presentation/settings_screen.dart';
import '../../history/presentation/history_screen.dart';
import '../../home/data/dashboard_repository.dart';
import '../../home/presentation/home_screen.dart';
import '../../premium/presentation/paywall_screen.dart';
import '../../price_watch/data/price_alerts_repository.dart';

/// Coque principale : navigation par onglets (Accueil · Factures · Premium ·
/// Réglages) avec un bouton scan central flottant. Les écrans « poussés »
/// (scan, résultat, lettre…) s'ouvrent par-dessus, sans barre d'onglets.
class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  final _dash = DashboardRepository();
  final _account = AccountRepository();
  final _export = ExportRepository();
  int _index = 0;
  DashboardSummary? _summary;
  bool _isPremium = false;
  int _scansLeft = kFreeScansPerMonth; // -1 = illimité (premium)
  int _loyaltyDays = 0; // jours depuis la 1ʳᵉ ouverture (rétention)
  int _alertCount = 0; // alertes de surveillance non lues (badge)
  int _streak = 0; // série de scans en cours
  bool _openingFlowDone =
      false; // vrai une fois les interruptions d'ouverture passées
  final _alerts = PriceAlertsRepository();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initBilling();
    // Flux d'OUVERTURE séquencé : on ne montre qu'une interruption à la fois
    // (priming/relance Réglages puis deep-link), et on n'autorise les pop-ups
    // de _load (jalon, relance scan) qu'une fois ce flux terminé — évite deux
    // modales superposées au 1er lancement.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        if (!mounted) return;
        await NotificationPriming.maybePrime(context);
        // Relance douce vers les Réglages si l'utilisateur avait accepté mais que
        // la permission système est en fait coupée (sinon no-op).
        if (mounted) await NotificationPriming.maybeNudgeToSettings(context);
        if (!mounted) return;
        // Deep-link : app lancée à froid via un tap de notification locale ou APNs.
        final route =
            NotificationService.instance.consumeLaunchRoute() ??
            PushTokenService.instance.consumeLaunchRoute();
        if (route != null && mounted) context.push(route);
      } finally {
        _openingFlowDone = true;
      }
    });
    // Au retour de session : actualise le fuseau, synchronise les préférences,
    // nettoie les anciens digests locaux et réactive le token APNs.
    unawaited(_syncNotificationContext());
    _load();
  }

  Future<void> _syncNotificationContext() async {
    final prefs = await NotificationPrefs.instance.refreshContextAndSync();
    await NotificationService.instance.applyPreferences(prefs);
    await PushTokenService.instance.refresh();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_syncNotificationContext());
    }
  }

  /// Démarre l'écoute des achats intégrés. Un achat abouti est validé par le
  /// webhook (bascule is_premium) puis on rafraîchit l'UI.
  void _initBilling() {
    final billing = BillingService.instance;
    billing.onPremiumGranted = () {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bienvenue dans Premium ! 🎉 Tout est débloqué.'),
        ),
      );
      _load(); // relit is_premium + quotas
    };
    billing.onError = (msg) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    };
    billing.start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    BillingService.instance.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final s = await _dash.fetch();
      if (mounted) setState(() => _summary = s);
    } catch (_) {
      /* hors-ligne / non connecté : on garde l'état précédent */
    }
    try {
      final prem = await PremiumService.instance.isPremium();
      final left = await UsageService.instance.remainingScans();
      final days = await EngagementService.instance.daysSinceFirstUse();
      final streak = await EngagementService.instance.currentStreak();
      if (mounted) {
        setState(() {
          _isPremium = prem;
          _scansLeft = left;
          _loyaltyDays = days;
          _streak = streak;
        });
      }
    } catch (_) {
      /* non bloquant */
    }
    try {
      final unseen = await _alerts.unseenCount();
      if (mounted) setState(() => _alertCount = unseen);
    } catch (_) {
      /* non bloquant */
    }
    // Pop-ups de _load : seulement après le flux d'ouverture (anti-superposition
    // de modales au 1er lancement), et une seule interruption à la fois.
    if (mounted && _openingFlowDone && _summary != null) {
      await EngagementNudges.maybeCelebrateMilestone(
        context,
        _summary!.totalSavings.round(),
      );
    }
    // Rappel doux « reviens scanner » si inactif depuis un moment (max 1×/sem).
    if (mounted && _openingFlowDone) {
      await EngagementNudges.maybeShowScanReminder(context);
    }
  }

  void _select(int i) => setState(() => _index = i);

  /// Ouvre le feed de surveillance puis rafraîchit le badge au retour.
  Future<void> _openAlerts() async {
    await context.push('/alertes');
    _load();
  }

  /// Partage viral des économies trouvées (feuille de partage native).
  Future<void> _shareSavings() async {
    final savings = _summary?.totalSavings.round() ?? 0;
    try {
      await Share.share(savingsShareMessage(savings));
    } catch (_) {
      /* jamais bloquant */
    }
  }

  Future<void> _openScan() async {
    // Freemium : quota mensuel de scans pour le plan gratuit.
    final can = await UsageService.instance.canScan();
    if (!mounted) return;
    if (!can) {
      _showScanLimitPaywall();
      return;
    }
    await context.push('/scan');
    // On attend le rafraîchissement (qui peut célébrer un jalon) AVANT le
    // pop-up post-scan → pas de deux modales superposées.
    await _load();
    if (mounted) {
      // Pop-up de rétention contextualisé (célébration / premium / note).
      await EngagementNudges.maybeShowPostScan(context);
    }
  }

  /// Paywall bloquant quand le quota gratuit de scans est atteint. On y injecte
  /// les économies déjà repérées (aversion à la perte, honnête).
  void _showScanLimitPaywall() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PaywallScreen(
          savingsFound: _summary?.totalSavings.round(),
          onSubscribe: _subscribe,
          onRestore: BillingService.instance.restore,
        ),
      ),
    );
  }

  Future<void> _subscribe(String plan) async {
    // Lance l'achat via le store. Le déblocage effectif (is_premium) se fait au
    // retour du store, via le purchaseStream -> webhook -> onPremiumGranted.
    final launched = await BillingService.instance.buy(plan);
    if (!mounted || launched) return;
    // Si l'achat n'a pas pu être lancé, onError a déjà informé l'utilisateur.
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(
        summary: _summary,
        onScan: _openScan,
        onGoPremium: () => _select(2),
        isPremium: _isPremium,
        scansLeft: _scansLeft,
        loyaltyDays: _loyaltyDays,
        onRefresh: _load,
        alertCount: _alertCount,
        onAlerts: _openAlerts,
        streak: _streak,
        onShare: _shareSavings,
      ),
      const HistoryScreen(),
      PaywallScreen(
        embedded: true,
        savingsFound: _summary?.totalSavings.round(),
        onSubscribe: _subscribe,
        onRestore: BillingService.instance.restore,
      ),
      SettingsScreen(
        email: _account.email,
        onSignOut: _account.signOut,
        onDeleteAccount: _account.deleteAccount,
        onExportData: _export.exportMyData,
        onPremium: () => _select(2),
        onReferral: () => context.push('/parrainage'),
        onNotifications: () => context.push('/notifications'),
      ),
    ];

    // L'IndexedStack conserve l'état, la recherche et la position de scroll de
    // chaque onglet. Les widgets gardent une position stable dans la liste :
    // Flutter réutilise donc leurs State même lorsque leurs props évoluent.
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: _FaktTabBar(
        index: _index,
        onSelect: _select,
        onScan: _openScan,
      ),
    );
  }
}

class _FaktTabBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onSelect;
  final VoidCallback onScan;
  const _FaktTabBar({
    required this.index,
    required this.onSelect,
    required this.onScan,
  });

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return ColoredBox(
      color: AppColors.canvas,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(12, 7, 12, 10),
        child: Container(
          height: 72,
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 6),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppColors.surfaceHigh.withValues(alpha: .96),
                AppColors.surfaceLow.withValues(alpha: .98),
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: AppColors.borderStrong),
            boxShadow: AppShadows.soft,
          ),
          child: Row(
            children: [
              _tab(context, 0, Icons.home_rounded, 'Accueil', reduceMotion),
              _tab(
                context,
                1,
                Icons.receipt_long_rounded,
                'Factures',
                reduceMotion,
              ),
              _scanFab(),
              _tab(
                context,
                2,
                Icons.auto_awesome_rounded,
                'Premium',
                reduceMotion,
              ),
              _tab(context, 3, Icons.tune_rounded, 'Réglages', reduceMotion),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tab(
    BuildContext context,
    int i,
    IconData icon,
    String label,
    bool reduceMotion,
  ) {
    final active = index == i;
    final color = active ? AppColors.accent : AppColors.muted;
    return Expanded(
      child: Semantics(
        button: true,
        selected: active,
        label: label,
        child: Pressable(
          onTap: () => onSelect(i),
          scale: .94,
          haptic: true,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: AnimatedContainer(
            duration: reduceMotion ? Duration.zero : AppMotion.standard,
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              color: active
                  ? AppColors.accent.withValues(alpha: .10)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedContainer(
                  width: active ? 18 : 4,
                  height: 3,
                  duration: reduceMotion ? Duration.zero : AppMotion.standard,
                  curve: AppMotion.enter,
                  decoration: BoxDecoration(
                    color: active ? AppColors.accent : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
                const SizedBox(height: 3),
                AnimatedScale(
                  scale: active && !reduceMotion ? 1.08 : 1,
                  duration: reduceMotion ? Duration.zero : AppMotion.standard,
                  curve: Curves.easeOutBack,
                  child: Icon(icon, color: color, size: 22),
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    color: color,
                    fontSize: 9.5,
                    fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _scanFab() {
    return Expanded(
      child: Semantics(
        button: true,
        label: 'Scanner une facture',
        child: Pressable(
          onTap: onScan,
          scale: .92,
          borderRadius: BorderRadius.circular(20),
          child: Center(
            child: Transform.translate(
              offset: const Offset(0, -8),
              child: Container(
                width: 60,
                height: 60,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.canvas,
                  borderRadius: BorderRadius.circular(23),
                  border: Border.all(color: AppColors.borderStrong),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: AppColors.brandGradient,
                    borderRadius: BorderRadius.circular(19),
                    border: Border.all(
                      color: AppColors.text.withValues(alpha: .18),
                    ),
                    boxShadow: AppShadows.float(AppColors.accent),
                  ),
                  child: const Icon(
                    Icons.document_scanner_rounded,
                    color: AppColors.onAccent,
                    size: 26,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
