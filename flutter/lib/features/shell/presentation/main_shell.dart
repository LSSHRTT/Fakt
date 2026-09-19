import 'dart:async';
import 'dart:ui' show ImageFilter;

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
import 'package:fakt/core/widgets/fakt_ui.dart';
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

/// Coque principale : destinations en bas, action Scan au centre.
/// Tab bar en verre fumé sur canvas sombre, action scan en FAB menthe glow.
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
      } catch (_) {
        // Non bloquant : libellé de version optionnel.
      }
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
      // Ne laisse plus l'accueil sur un squelette infini : flag d'erreur
      // explicite + motif conservé pour la carte Réessayer.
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
    final compact = MediaQuery.sizeOf(context).width < 360;
    return Scaffold(
      backgroundColor: theme.canvas,
      extendBody: true,
      body: FaktBackground(
        tone: FaktBackgroundTone.brand,
        child: AnimatedSwitcher(
          duration: AppMotion.standard,
          switchInCurve: AppMotion.enter,
          switchOutCurve: AppMotion.exit,
          transitionBuilder: (child, anim) {
            final reduceMotion =
                MediaQuery.maybeOf(context)?.disableAnimations ?? false;
            if (reduceMotion) {
              return FadeTransition(opacity: anim, child: child);
            }
            final incoming = child.key is ValueKey<int>;
            final drift = incoming ? 1.0 : -1.0;
            return SlideTransition(
              position: Tween<Offset>(
                begin: Offset(0, .015 * drift),
                end: Offset.zero,
              ).animate(anim),
              child: FadeTransition(
                opacity: CurveTween(curve: AppMotion.enter).animate(anim),
                child: child,
              ),
            );
          },
          // LayoutBuilder garde l'enfant sortant aligné sur le corps du shell.
          layoutBuilder: (currentChild, previousChildren) => Stack(
            fit: StackFit.expand,
            children: [
              for (final child in previousChildren) IgnorePointer(child: child),
              if (currentChild != null) currentChild,
            ],
          ),
          child: KeyedSubtree(
            key: ValueKey<int>(_selectedIndex),
            child: IndexedStack(index: _selectedIndex, children: _tabs()),
          ),
        ),
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: _ScanButton(
          compact: compact,
          onPressed: () {
            _openScan();
          },
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: _FaktNavBar(
        currentIndex: _selectedIndex,
        onTap: _selectTab,
      ),
    );
  }
}

/// Bouton Scan : cercle plein primaire, icône scanner, ombre douce
/// (alpha ≤ 0.08). Aucun glow, aucun gradient, aucune respiration.
class _ScanButton extends StatelessWidget {
  const _ScanButton({required this.onPressed, required this.compact});
  final VoidCallback onPressed;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Semantics(
      button: true,
      label: 'Scanner une facture',
      child: Container(
        width: compact ? 96 : 112,
        height: 56,
        margin: const EdgeInsets.only(top: 4),
        decoration: BoxDecoration(
          color: theme.primary,
          borderRadius: BorderRadius.circular(999),
          boxShadow: [
            BoxShadow(
              color: theme.primary.withValues(alpha: 0.08),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(999),
            splashColor: theme.onPrimary.withValues(alpha: .12),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.document_scanner_outlined,
                    color: theme.onPrimary,
                    size: 21,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Scan',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: theme.onPrimary,
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                      letterSpacing: -.1,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Barre de navigation basse — dense, utilitaire, sans effet décoratif.
/// Surface pleine + hairline supérieure. Un « thumb » pill plein écran
/// glisse sous le slot actif (sliding thumb), l'icône bascule
/// outlined → filled via AnimatedSwitcher + AnimatedScale. Tout est
/// désactivé quand MediaQuery.disableAnimations est actif : l'état reste
/// alors porté par la couleur seule.
class _FaktNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  const _FaktNavBar({required this.currentIndex, required this.onTap});

  static const _items = [
    (Icons.home_outlined, Icons.home_rounded, 'Accueil'),
    (Icons.trending_up_outlined, Icons.trending_up_rounded, 'Budget'),
    (Icons.document_scanner_outlined, Icons.document_scanner_rounded, 'Scan'),
    (Icons.receipt_long_outlined, Icons.receipt_long_rounded, 'Factures'),
    (Icons.settings_outlined, Icons.settings_rounded, 'Réglages'),
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final theme = context.faktTheme;
    final animate = !MediaQuery.disableAnimationsOf(context);
    final duration = animate ? AppMotion.slow : Duration.zero;
    final dark = theme.canvas.computeLuminance() < .35;

    // Dock flottant en verre dépoli (iOS) : marge latérale, hauteur compacte,
    // flou réel du contenu défilant sous la barre. Repli quasi opaque en
    // reduce-motion (même hiérarchie, aucun coût GPU).
    final glass = Container(
      height: 62,
      decoration: BoxDecoration(
        color: theme.surface.withValues(
          alpha: animate ? (dark ? .55 : .68) : (dark ? .92 : .95),
        ),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(
          color: dark
              ? Colors.white.withValues(alpha: .14)
              : Colors.white.withValues(alpha: .55),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? .32 : .10),
            blurRadius: 22,
            spreadRadius: -6,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          final slotWidth = c.maxWidth / _items.length;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              // Sliding thumb : pill inset glissant sous le slot actif.
              AnimatedPositioned(
                duration: duration,
                curve: AppMotion.emphasized,
                left: slotWidth * currentIndex,
                width: slotWidth,
                top: 0,
                height: c.maxHeight,
                child: IgnorePointer(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: cs.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  for (var i = 0; i < _items.length; i++)
                    Expanded(
                      child: InkResponse(
                        onTap: () => onTap(i),
                        radius: 36,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AnimatedScale(
                              scale: i == currentIndex ? 1.0 : 0.92,
                              duration: duration,
                              curve: AppMotion.enter,
                              child: AnimatedSwitcher(
                                duration: duration,
                                switchInCurve: AppMotion.enter,
                                switchOutCurve: AppMotion.exit,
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
                                  i == currentIndex
                                      ? _items[i].$2
                                      : _items[i].$1,
                                  size: 24,
                                  color: i == currentIndex
                                      ? cs.primary
                                      : cs.onSurfaceVariant,
                                ),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              _items[i].$3,
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    fontSize: 10.5,
                                    fontWeight: i == currentIndex
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                    color: i == currentIndex
                                        ? cs.primary
                                        : cs.onSurfaceVariant,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.md,
        0,
        AppSpace.md,
        AppSpace.md,
      ),
      child: SafeArea(
        top: false,
        child: animate
            ? ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.xl),
                child: BackdropFilter(
                  filter: ImageFilter.blur(
                    sigmaX: FaktGlass.instance.blurSigma,
                    sigmaY: FaktGlass.instance.blurSigma,
                  ),
                  child: glass,
                ),
              )
            : glass,
      ),
    );
  }
}
