import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/billing/billing_service.dart';
import '../../../core/engagement/engagement_nudges.dart';
import '../../../core/engagement/engagement_service.dart';
import '../../../core/notifications/notification_prefs.dart';
import '../../../core/notifications/notification_priming.dart';
import '../../../core/notifications/notification_service.dart';
import '../../../core/notifications/push_token_service.dart';
import '../../../core/premium/premium_service.dart';
import '../../../core/share/share_messages.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_controller.dart';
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

/// Coque principale : les destinations sont visibles en bas et l'action Scan
/// reste au centre, toujours disponible et immédiatement compréhensible.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  final _dash = DashboardRepository();
  final _account = AccountRepository();
  final _export = ExportRepository();
  final _alerts = PriceAlertsRepository();

  DashboardSummary? _summary;
  bool _isPremium = false;
  int _scansLeft = kFreeScansPerMonth;
  int _loyaltyDays = 0;
  int _alertCount = 0;
  int _streak = 0;
  int _selectedIndex = 0;
  bool _openingFlowDone = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initBilling();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        if (!mounted) return;
        await NotificationPriming.maybePrime(context);
        if (mounted) await NotificationPriming.maybeNudgeToSettings(context);
        if (!mounted) return;
        final route =
            NotificationService.instance.consumeLaunchRoute() ??
            PushTokenService.instance.consumeLaunchRoute();
        if (route != null && mounted) context.push(route);
      } finally {
        _openingFlowDone = true;
      }
    });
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

  void _initBilling() {
    final billing = BillingService.instance;
    billing.onPremiumGranted = () {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bienvenue dans Premium ! 🎉 Tout est débloqué.')),
      );
      _load();
    };
    billing.onError = (message) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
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
      final summary = await _dash.fetch();
      if (mounted) setState(() => _summary = summary);
    } catch (_) {
      // L'accueil reste utilisable hors connexion.
    }
    try {
      final premium = await PremiumService.instance.isPremium();
      final scans = await UsageService.instance.remainingScans();
      final days = await EngagementService.instance.daysSinceFirstUse();
      final streak = await EngagementService.instance.currentStreak();
      if (mounted) {
        setState(() {
          _isPremium = premium;
          _scansLeft = scans;
          _loyaltyDays = days;
          _streak = streak;
        });
      }
    } catch (_) {
      // Non bloquant : les valeurs par défaut restent visibles.
    }
    try {
      final unseen = await _alerts.unseenCount();
      if (mounted) setState(() => _alertCount = unseen);
    } catch (_) {
      // Le badge n'empêche jamais d'utiliser Fakt.
    }
    if (mounted && _openingFlowDone && _summary != null) {
      await EngagementNudges.maybeCelebrateMilestone(
        context,
        _summary!.totalSavings.round(),
      );
    }
    if (mounted && _openingFlowDone) {
      await EngagementNudges.maybeShowScanReminder(context);
    }
  }

  void _selectTab(int index) {
    if (index == _selectedIndex) return;
    setState(() => _selectedIndex = index);
    if (index == 0) _load();
  }

  Future<void> _openPremium() async {
    await context.push('/premium');
    _load();
  }

  Future<void> _openAlerts() async {
    await context.push('/alertes');
    _load();
  }

  Future<void> _shareSavings() async {
    final savings = _summary?.totalSavings.round() ?? 0;
    try {
      await Share.share(savingsShareMessage(savings));
    } catch (_) {
      // Le partage est optionnel.
    }
  }

  Future<void> _openScan() async {
    final canScan = await UsageService.instance.canScan();
    if (!mounted) return;
    if (!canScan) {
      _showScanLimitPaywall();
      return;
    }
    await context.push('/scan');
    await _load();
    if (mounted) await EngagementNudges.maybeShowPostScan(context);
  }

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
    await BillingService.instance.buy(plan);
  }

  SettingsScreen _settingsScreen() {
    return SettingsScreen(
      email: _account.email,
      onSignOut: _account.signOut,
      onDeleteAccount: _account.deleteAccount,
      onExportData: _export.exportMyData,
      onPremium: () {
        _openPremium();
      },
      onReferral: () {
        context.push('/parrainage');
      },
      onNotifications: () {
        context.push('/notifications');
      },
      themeMode: ThemeController.instance.mode,
      onThemeModeChanged: ThemeController.instance.setMode,
    );
  }

  List<Widget> _tabs() => [
        HomeScreen(
          embedded: true,
          onScan: () {
            _openScan();
          },
          onGoPremium: () {
            _openPremium();
          },
          isPremium: _isPremium,
          scansLeft: _scansLeft,
          loyaltyDays: _loyaltyDays,
          onRefresh: _load,
          onAlerts: () {
            _openAlerts();
          },
          alertCount: _alertCount,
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
        _settingsScreen(),
      ];

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: _tabs()),
      floatingActionButton: _ScanButton(onPressed: () {
        _openScan();
      }),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        color: theme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 12,
        shadowColor: Colors.black.withValues(alpha: .16),
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 66,
            child: Row(
              children: [
                Expanded(
                  child: _ShellNavItem(
                    icon: Icons.home_outlined,
                    activeIcon: Icons.home_rounded,
                    label: 'Accueil',
                    selected: _selectedIndex == 0,
                    onTap: () => _selectTab(0),
                  ),
                ),
                Expanded(
                  child: _ShellNavItem(
                    icon: Icons.receipt_long_outlined,
                    activeIcon: Icons.receipt_long_rounded,
                    label: 'Factures',
                    selected: _selectedIndex == 1,
                    onTap: () => _selectTab(1),
                  ),
                ),
                const SizedBox(width: 76),
                Expanded(
                  child: _ShellNavItem(
                    icon: Icons.workspace_premium_outlined,
                    activeIcon: Icons.workspace_premium_rounded,
                    label: 'Premium',
                    selected: _selectedIndex == 2,
                    onTap: () => _selectTab(2),
                  ),
                ),
                Expanded(
                  child: _ShellNavItem(
                    icon: Icons.settings_outlined,
                    activeIcon: Icons.settings_rounded,
                    label: 'Réglages',
                    selected: _selectedIndex == 3,
                    onTap: () => _selectTab(3),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ScanButton extends StatelessWidget {
  const _ScanButton({required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Semantics(
      button: true,
      label: 'Scanner une facture',
      child: SizedBox(
        width: 64,
        height: 64,
        child: FloatingActionButton(
          heroTag: 'main-scan-button',
          tooltip: 'Scanner une facture',
          onPressed: onPressed,
          backgroundColor: theme.primary,
          foregroundColor: theme.onPrimary,
          elevation: 6,
          shape: const CircleBorder(),
          child: const Icon(Icons.document_scanner_outlined, size: 27),
        ),
      ),
    );
  }
}

class _ShellNavItem extends StatelessWidget {
  const _ShellNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge = 0,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final int badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final color = selected ? theme.primary : theme.muted;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(selected ? activeIcon : icon, color: color, size: 22),
                  if (badge > 0)
                    Positioned(
                      right: -9,
                      top: -5,
                      child: Container(
                        constraints: const BoxConstraints(minWidth: 16),
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                        decoration: BoxDecoration(
                          color: theme.danger,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Text(
                          badge > 9 ? '9+' : '$badge',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: theme.onPrimary,
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 10.5,
                  fontWeight: selected ? FontWeight.w900 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
