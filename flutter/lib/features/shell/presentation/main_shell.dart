import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';
import 'package:fakt/core/billing/billing_service.dart';
import 'package:fakt/core/engagement/engagement_nudges.dart';
import 'package:fakt/core/engagement/engagement_service.dart';
import 'package:fakt/core/notifications/notification_prefs.dart';
import 'package:fakt/core/notifications/notification_priming.dart';
import 'package:fakt/core/notifications/notification_service.dart';
import 'package:fakt/core/notifications/push_token_service.dart';
import 'package:fakt/core/premium/premium_service.dart';
import 'package:fakt/core/share/share_messages.dart';
import 'package:fakt/core/theme/app_theme.dart';
import 'package:fakt/core/theme/theme_controller.dart';
import 'package:fakt/core/usage/usage_limits.dart' show kFreeScansPerMonth;
import 'package:fakt/core/usage/usage_service.dart';
import 'package:fakt/features/account/data/account_repository.dart';
import 'package:fakt/features/account/data/export_repository.dart';
import 'package:fakt/features/account/presentation/settings_screen.dart';
import 'package:fakt/features/history/presentation/history_screen.dart';
import 'package:fakt/features/home/data/dashboard_repository.dart';
import 'package:fakt/features/home/presentation/home_screen.dart';
import 'package:fakt/features/premium/presentation/paywall_screen.dart';
import 'package:fakt/features/price_watch/data/price_alerts_repository.dart';
import 'package:fakt/features/price_watch/presentation/budget_screen.dart';

/// Coque principale avec navigation bottom moderne blanc/vert.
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
  bool _summaryFailed = false;
  String? _summaryError;
  String _appVersion = '';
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
        final info = await PackageInfo.fromPlatform();
        if (mounted) {
          setState(
            () => _appVersion = 'v${info.version} (${info.buildNumber})',
          );
        }
      } catch (_) {}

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
        const SnackBar(
          content: Text('Bienvenue dans Premium ! 🎉 Tout est débloqué.'),
        ),
      );
      _load();
    };
    billing.onError = (message) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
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
      final summary = await _dash.fetch().timeout(
        const Duration(seconds: 20),
        onTimeout: () => throw TimeoutException('dashboard tardif'),
      );
      if (mounted) {
        setState(() {
          _summary = summary;
          _summaryFailed = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _summaryFailed = true;
          _summaryError = e.toString();
        });
      }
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
    } catch (_) {}

    try {
      final unseen = await _alerts.unseenCount();
      if (mounted) setState(() => _alertCount = unseen);
    } catch (_) {}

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
    HapticFeedback.selectionClick();
    setState(() => _selectedIndex = index);
    if (index == 0) _load();
  }

  Future<void> _openPremium() async {
    await context.push('/premium');
    _load();
  }

  Future<void> _shareSavings() async {
    final savings = _summary?.totalSavings.round() ?? 0;
    try {
      await Share.share(savingsShareMessage(savings));
    } catch (_) {}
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

  SettingsScreen _settingsScreen({bool embedded = false}) {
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
      embedded: embedded,
      isPremium: _isPremium,
      scansLeft: _scansLeft,
      streak: _streak,
      loyaltyDays: _loyaltyDays,
      appVersion: _appVersion,
    );
  }

  List<Widget> _tabs() => [
    HomeScreen(
      embedded: true,
      onScan: () {
        _openScan();
      },
      onStockScan: () {
        context.push('/stock-scan');
      },
      onGoPremium: () {
        _openPremium();
      },
      isPremium: _isPremium,
      scansLeft: _scansLeft,
      loyaltyDays: _loyaltyDays,
      onRefresh: _load,
      loadFailed: _summaryFailed && _summary == null,
      loadError: _summaryError,
      appVersion: _appVersion,
      onAlerts: () {
        _selectTab(1);
      },
      alertCount: _alertCount,
      streak: _streak,
      onShare: _shareSavings,
    ),
    BudgetScreen(
      alertCount: _alertCount,
      isPremium: _isPremium,
      onGoPremium: () {
        _openPremium();
      },
    ),
    const HistoryScreen(),
    _settingsScreen(embedded: true),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;

    return Scaffold(
      backgroundColor: theme.canvas,
      body: IndexedStack(
        index: _selectedIndex,
        children: _tabs(),
      ),
      bottomNavigationBar: _ModernNavBar(
        currentIndex: _selectedIndex,
        onTap: _selectTab,
      ),
    );
  }
}

/// Barre de navigation moderne blanc/vert.
class _ModernNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _ModernNavBar({required this.currentIndex, required this.onTap});

  static const _items = [
    (Icons.home_outlined, Icons.home_rounded, 'Accueil'),
    (Icons.trending_up_outlined, Icons.trending_up_rounded, 'Budget'),
    (Icons.document_scanner_outlined, Icons.document_scanner_rounded, 'Scan'),
    (Icons.receipt_long_outlined, Icons.receipt_long_rounded, 'Factures'),
    (Icons.settings_outlined, Icons.settings_rounded, 'Réglages'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final duration = reduceMotion ? Duration.zero : AppMotion.slow;

    return Container(
      height: 72,
      margin: EdgeInsets.fromLTRB(
        AppSpace.md,
        0,
        AppSpace.md,
        AppSpace.md,
      ),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: theme.border),
        boxShadow: AppShadows.soft,
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            for (var i = 0; i < _items.length; i++)
              Expanded(
                child: InkWell(
                  onTap: () => onTap(i),
                  borderRadius: BorderRadius.circular(AppRadius.xl),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedContainer(
                        duration: duration,
                        curve: AppMotion.emphasized,
                        padding: EdgeInsets.symmetric(
                          horizontal: i == currentIndex ? 16 : 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: i == currentIndex
                              ? theme.primary.withValues(alpha: .12)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: AnimatedSwitcher(
                          duration: duration,
                          transitionBuilder: (child, animation) =>
                              FadeTransition(
                            opacity: animation,
                            child: ScaleTransition(
                              scale: animation,
                              child: child,
                            ),
                          ),
                          child: Icon(
                            key: ValueKey<bool>(i == currentIndex),
                            i == currentIndex ? _items[i].$2 : _items[i].$1,
                            size: 24,
                            color: i == currentIndex
                                ? theme.primary
                                : theme.textSoft,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _items[i].$3,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              fontSize: 11,
                              fontWeight: i == currentIndex
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: i == currentIndex
                                  ? theme.primary
                                  : theme.textSoft,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
