import 'package:flutter/material.dart';

import '../streak.dart';
import '../theme.dart';
import 'app_icons.dart';
import 'liquid_glass.dart';
import 'motion.dart';

/// Série mensuelle, en une seule ligne : titre, 12 points (un par mois), jokers.
/// Ton encourageant : jamais de menace, une série cassée ne fait rien perdre.
class StreakStrip extends StatelessWidget {
  const StreakStrip({super.key, required this.streak, required this.onScan});

  final Streak streak;
  final VoidCallback onScan;

  String get _title {
    final n = streak.current;
    if (n == 0) return streak.broken ? 'On repart ?' : 'Ta série commence';
    return 'Série de $n mois';
  }

  String get _hint => streak.thisMonthDone ? 'Mois validé' : 'Un scan valide ce mois';

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$_title. $_hint. ${streak.jokers} joker${streak.jokers > 1 ? 's' : ''}.',
      child: Pressable(
        onTap: streak.thisMonthDone ? null : onScan,
        scale: .98,
        child: LiquidGlass(
          radius: 22,
          shadow: false,
          padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _title,
                          style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: AppColors.text),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _hint,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: streak.thisMonthDone ? AppColors.muted : AppColors.greenLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _JokerPill(count: streak.jokers),
                ],
              ),
              const SizedBox(height: 12),
              ExcludeSemantics(child: _MonthDots(months: streak.months)),
            ],
          ),
        ),
      ),
    );
  }
}

/// 12 points, un par mois : plein (scan), cyan (joker), anneau (mois en cours).
class _MonthDots extends StatelessWidget {
  const _MonthDots({required this.months});

  final List<MonthCell> months;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < months.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: Duration(milliseconds: 350 + 45 * i),
              curve: Curves.easeOutBack,
              builder: (context, v, child) => Transform.scale(scale: v.clamp(0.0, 1.2), child: child),
              child: Container(
                height: 8,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  color: switch (months[i].status) {
                    MonthStatus.scanned => AppColors.green,
                    MonthStatus.joker => AppColors.cyan.withValues(alpha: .7),
                    _ => Colors.white.withValues(alpha: .08),
                  },
                  border: months[i].status == MonthStatus.pending
                      ? Border.all(color: AppColors.greenLight.withValues(alpha: .8), width: 1.2)
                      : null,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _JokerPill extends StatelessWidget {
  const _JokerPill({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: Colors.white.withValues(alpha: .07),
        border: Border.all(color: Colors.white.withValues(alpha: .12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIcon(AppIcons.shield, size: 14, color: count > 0 ? AppColors.cyan : AppColors.muted),
          const SizedBox(width: 5),
          Text(
            '$count joker${count > 1 ? 's' : ''}',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: count > 0 ? AppColors.cyan : AppColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}
