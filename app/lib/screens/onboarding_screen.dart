import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/auth_service.dart';
import '../theme.dart';
import '../ui/liquid_glass.dart';
import '../ui/motion.dart';
import '../widgets.dart';
import '../ui/app_icons.dart';
import '../savings_goal.dart';
import '../services/analytics.dart';

/// Premier lancement, en trois pages animées : prénom, objectif (ce que l'utilisateur
/// fera de l'argent récupéré), puis code postal (pour comparer aux prix de la région).
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pages = PageController();
  final _name = TextEditingController();
  final _postal = TextEditingController();
  int _page = 0;
  String? _goal;
  int _shake = 0;
  bool _busy = false;
  bool _done = false;

  @override
  void dispose() {
    _pages.dispose();
    _name.dispose();
    _postal.dispose();
    super.dispose();
  }

  void _next() {
    HapticFeedback.selectionClick();
    _pages.nextPage(duration: const Duration(milliseconds: 520), curve: Curves.easeOutCubic);
  }

  Future<void> _save() async {
    final cp = _postal.text.trim();
    if (!RegExp(r'^\d{5}$').hasMatch(cp)) {
      setState(() => _shake++);
      showError(context, 'Le code postal fait 5 chiffres.');
      return;
    }
    setState(() => _busy = true);
    try {
      await AuthService.instance.saveProfile(
        firstName: _name.text.trim().isEmpty ? null : _name.text,
        postalCode: cp,
        savingsGoal: _goal,
      );
      Analytics.log('onboarding_done', {'goal': _goal != null});
      HapticFeedback.heavyImpact();
      if (!mounted) return;
      setState(() {
        _busy = false;
        _done = true;
      });
      await Future<void>.delayed(const Duration(milliseconds: 700));
      widget.onDone();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AuroraBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(
                  children: [
                    AnimatedOpacity(
                      duration: const Duration(milliseconds: 250),
                      opacity: _page > 0 ? 1 : 0,
                      child: GlassIconButton(
                        icon: AppIcons.back,
                        size: 40,
                        onTap: _page > 0
                            ? () => _pages.previousPage(
                                duration: const Duration(milliseconds: 420), curve: Curves.easeOutCubic)
                            : null,
                      ),
                    ),
                    const Spacer(),
                    for (var i = 0; i < 3; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 380),
                        curve: Curves.easeOutBack,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: i == _page ? 26 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          color: i <= _page ? AppColors.green : Colors.white.withValues(alpha: .15),
                        ),
                      ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => AuthService.instance.signOut(),
                      child: const Text('Quitter', style: TextStyle(color: AppColors.muted)),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PageView(
                  controller: _pages,
                  physics: const NeverScrollableScrollPhysics(),
                  onPageChanged: (p) => setState(() => _page = p),
                  children: [
                    _Page(
                      emoji: '👋',
                      title: 'On va faire baisser tes factures',
                      body: 'D’abord, comment veux-tu qu’on t’appelle ?',
                      field: TextField(
                        controller: _name,
                        autofocus: false,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        onSubmitted: (_) => _next(),
                        style: const TextStyle(fontSize: 20, letterSpacing: -0.9, fontWeight: FontWeight.w700),
                        decoration: InputDecoration(
                          hintText: 'Ton prénom (facultatif)',
                          fillColor: Colors.white.withValues(alpha: .05),
                        ),
                      ),
                      button: GradientButton(label: 'Continuer', icon: AppIcons.forward, onTap: _next),
                    ),
                    _Page(
                      emoji: '🎯',
                      title: 'Et avec l’argent récupéré ?',
                      body: 'Choisis ce qui te motive. On te le rappellera à chaque économie.',
                      field: Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final g in SavingsGoal.all)
                            Pressable(
                              onTap: () => setState(() => _goal = _goal == g.key ? null : g.key),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(20),
                                  color: _goal == g.key
                                      ? AppColors.green.withValues(alpha: .22)
                                      : Colors.white.withValues(alpha: .05),
                                  border: Border.all(
                                    color: _goal == g.key ? AppColors.green : Colors.white.withValues(alpha: .12),
                                  ),
                                ),
                                child: Text('${g.emoji}  ${g.label}',
                                    style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
                              ),
                            ),
                        ],
                      ),
                      button: GradientButton(
                        label: _goal == null ? 'Passer' : 'Continuer',
                        icon: AppIcons.forward,
                        onTap: _next,
                      ),
                    ),
                    _Page(
                      emoji: '📍',
                      title: 'Où habites-tu ?',
                      body: 'Pour savoir ce que tu pourrais vraiment payer en moins là où tu vis. '
                          'Ton code postal n’est jamais partagé.',
                      field: Shake(
                        trigger: _shake,
                        child: TextField(
                          controller: _postal,
                          keyboardType: TextInputType.number,
                          maxLength: 5,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          onSubmitted: (_) => _save(),
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: 10),
                          decoration: InputDecoration(
                            hintText: '75001',
                            counterText: '',
                            fillColor: Colors.white.withValues(alpha: .05),
                          ),
                        ),
                      ),
                      button: GradientButton(
                        label: 'Commencer à économiser',
                        icon: AppIcons.rocket,
                        busy: _busy,
                        success: _done,
                        onTap: _save,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Page extends StatelessWidget {
  const _Page({
    required this.emoji,
    required this.title,
    required this.body,
    required this.field,
    required this.button,
  });

  final String emoji;
  final String title;
  final String body;
  final Widget field;
  final Widget button;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Reveal(
            child: Center(
              child: _Wave(emoji: emoji),
            ),
          ),
          const SizedBox(height: 26),
          Reveal(
            index: 1,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: -.8),
            ),
          ),
          const SizedBox(height: 10),
          Reveal(
            index: 2,
            child: Text(
              body,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted, fontSize: 15, height: 1.45),
            ),
          ),
          const SizedBox(height: 30),
          Reveal(
            index: 3,
            child: LiquidGlass(padding: const EdgeInsets.all(16), child: field),
          ),
          const SizedBox(height: 18),
          Reveal(index: 4, child: button),
        ],
      ),
    );
  }
}

/// Emoji qui se balance (la main qui salue, l'épingle qui rebondit).
class _Wave extends StatefulWidget {
  const _Wave({required this.emoji});

  final String emoji;

  @override
  State<_Wave> createState() => _WaveState();
}

class _WaveState extends State<_Wave> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        // Trois balancements rapides puis une pause.
        final t = _controller.value;
        final angle = t < .5 ? .3 * math.sin(t * 2 * math.pi * 3) * (1 - 2 * t) : 0.0;
        return Transform.rotate(angle: angle, alignment: Alignment.bottomRight, child: child);
      },
      child: Container(
        width: 108,
        height: 108,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: .08),
          border: Border.all(color: Colors.white.withValues(alpha: .14)),
        ),
        alignment: Alignment.center,
        child: Text(widget.emoji, style: const TextStyle(fontSize: 52, letterSpacing: -2.3)),
      ),
    ),
    );
  }
}
