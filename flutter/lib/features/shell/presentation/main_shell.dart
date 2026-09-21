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
      bottomNavigationBar: _FaktNavBar(
        currentIndex: _selectedIndex,
        onTap: _selectTab,
      ),
    );
  }
}

/// Barre de navigation basse — dock flottant iOS avec transitions spring.
///
/// Animations fonctionnelles (pas de décoration) :
/// - Sliding indicator : pill qui glisse sous l'onglet actif avec courbe spring
/// - Icône active : micro-bounce (scale 1→1.15→1.0) au tap
/// - Label : fade + slide vertical lors du changement d'état
/// - Couleur : interpolation fluide primary ↔ muted
///
/// Unique BackdropFilter sur le dock entier (sigma=8), pas de blur par item.
/// Reduce-motion : tout passe en instantané, état porté par couleur seule.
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
    final dark = theme.canvas.computeLuminance() < .35;

    // Spring naturel pour le sliding indicator : overshoot léger, pas de slop.
    final springDuration = animate ? const Duration(milliseconds: 450) : Duration.zero;
    final springCurve = animate ? Curves.easeOutBack : Curves.linear;

    // Transition rapide pour icône/label : snappy, pas théâtral.
    final itemDuration = animate ? const Duration(milliseconds: 200) : Duration.zero;

    final dock = Container(
      height: 72,
      decoration: BoxDecoration(
        color: theme.surface.withValues(
          alpha: animate ? (dark ? .62 : .78) : (dark ? .94 : .97),
        ),
        borderRadius: BorderRadius.circular(AppRadius.xxl),
        border: Border.all(
          color: dark
              ? Colors.white.withValues(alpha: .16)
              : Colors.black.withValues(alpha: .07),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? .28 : .10),
            blurRadius: 20,
            spreadRadius: -5,
            offset: const Offset(0, 10),
          ),
          if (dark)
            BoxShadow(
              color: cs.primary.withValues(alpha: .06),
              blurRadius: 24,
              spreadRadius: -8,
              offset: const Offset(0, 4),
            ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          final slotWidth = c.maxWidth / _items.length;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              // ── Sliding indicator (spring) ──────────────────────────────
              // Couleur verte dédiée pour l'onglet Budget (index 1).
              // Opacité renforcée pour assurer le contraste avec le label texte.
              final budgetGreen = const Color(0xFF50B080);
              final indicatorColor = currentIndex == 1
                  ? budgetGreen.withValues(alpha: dark ? .32 : .22)
                  : cs.primary.withValues(alpha: dark ? .24 : .18);
              AnimatedPositioned(
                duration: springDuration,
                curve: springCurve,
                left: slotWidth * currentIndex,
                width: slotWidth,
                top: 0,
                height: c.maxHeight,
                child: IgnorePointer(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: indicatorColor,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                    ),
                  ),
                ),
              ),

              // ── Items ───────────────────────────────────────────────────
              Row(
                children: [
                  for (var i = 0; i < _items.length; i++)
                    Expanded(
                      child: _NavBarItem(
                        index: i,
                        isActive: i == currentIndex,
                        outlinedIcon: _items[i].$1,
                        filledIcon: _items[i].$2,
                        label: _items[i].$3,
                        activeColor: i == 1 ? const Color(0xFF50B080) : cs.primary,
                        inactiveColor: cs.onSurfaceVariant,
                        itemDuration: itemDuration,
                        animate: animate,
                        onTap: () => onTap(i),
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
                borderRadius: BorderRadius.circular(AppRadius.xxl),
                child: BackdropFilter(
                  filter: ImageFilter.blur(
                    sigmaX: FaktGlass.instance.blurSigma,
                    sigmaY: FaktGlass.instance.blurSigma,
                  ),
                  child: dock,
                ),
              )
            : dock,
      ),
    );
  }
}

/// Item individuel de la navbar — icône avec micro-bounce au tap,
/// label avec fade+slide, couleur interpolée.
class _NavBarItem extends StatefulWidget {
  const _NavBarItem({
    required this.index,
    required this.isActive,
    required this.outlinedIcon,
    required this.filledIcon,
    required this.label,
    required this.activeColor,
    required this.inactiveColor,
    required this.itemDuration,
    required this.animate,
    required this.onTap,
  });

  final int index;
  final bool isActive;
  final IconData outlinedIcon;
  final IconData filledIcon;
  final String label;
  final Color activeColor;
  final Color inactiveColor;
  final Duration itemDuration;
  final bool animate;
  final VoidCallback onTap;

  @override
  State<_NavBarItem> createState() => _NavBarItemState();
}

class _NavBarItemState extends State<_NavBarItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bounce;

  @override
  void initState() {
    super.initState();
    _bounce = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
  }

  @override
  void didUpdateWidget(_NavBarItem old) {
    super.didUpdateWidget(old);
    // Micro-bounce uniquement quand l'item DEVIENT actif (pas au rebuild).
    if (!old.isActive && widget.isActive && widget.animate) {
      _bounce.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _bounce.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    // Icône active en primary, mais label actif en text (pas primary) pour
    // éviter le contraste texte vert sur fond d'indicateur vert.
    final iconColor = widget.isActive ? widget.activeColor : widget.inactiveColor;
    final labelColor = widget.isActive ? theme.text : widget.inactiveColor;

    // Bounce curve : 1.0 → 1.18 → 1.0 (overshoot naturel, pas cartoon).
    final bounceScale = widget.animate
        ? TweenSequence<double>([
            TweenSequenceItem(
              tween: Tween(begin: 1.0, end: 1.18),
              weight: 40,
            ),
            TweenSequenceItem(
              tween: Tween(begin: 1.18, end: 1.0),
              weight: 60,
            ),
          ]).animate(
            CurvedAnimation(parent: _bounce, curve: Curves.easeOutCubic),
          )
        : const AlwaysStoppedAnimation(1.0);

    return InkResponse(
      onTap: widget.onTap,
      radius: 36,
      highlightColor: widget.activeColor.withValues(alpha: .06),
      splashColor: widget.activeColor.withValues(alpha: .08),
      child: SizedBox(
        height: double.infinity,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // ── Icône avec bounce + swap outlined/filled ──────────────
            AnimatedBuilder(
              animation: bounceScale,
              builder: (context, child) => Transform.scale(
                scale: bounceScale.value,
                child: child,
              ),
              child: AnimatedSwitcher(
                duration: widget.itemDuration,
                switchInCurve: Curves.easeOut,
                switchOutCurve: Curves.easeIn,
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: ScaleTransition(scale: anim, child: child),
                ),
                child: Icon(
                  key: ValueKey<bool>(widget.isActive),
                  widget.isActive ? widget.filledIcon : widget.outlinedIcon,
                  size: 26,
                  color: iconColor,
                ),
              ),
            ),

            const SizedBox(height: 5),

            // ── Label avec fade + micro-slide ─────────────────────────
            AnimatedSwitcher(
              duration: widget.itemDuration,
              switchInCurve: Curves.easeOut,
              switchOutCurve: Curves.easeIn,
              transitionBuilder: (child, anim) => SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.3),
                  end: Offset.zero,
                ).animate(anim),
                child: FadeTransition(opacity: anim, child: child),
              ),
              child: Text(
                key: ValueKey<bool>(widget.isActive),
                widget.label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: widget.isActive ? FontWeight.w600 : FontWeight.w500,
                  color: labelColor,
                  letterSpacing: .1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
