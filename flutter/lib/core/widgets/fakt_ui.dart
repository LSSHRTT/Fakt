import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Fond Fakt — papier ivoire, respiration et repère vert discret.
/// Calme, chaleureux et lisible, sans texture de dashboard.
class FaktBackground extends StatelessWidget {
  const FaktBackground({
    super.key,
    required this.child,
    this.showTopGlow = true,
    this.accent = AppColors.accent,
  });

  final Widget child;
  final bool showTopGlow;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return DecoratedBox(
      decoration: BoxDecoration(color: theme.canvas),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (showTopGlow)
            Positioned(
              top: 0,
              left: 20,
              right: 20,
              height: 2,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: .42),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
            ),
          child,
        ],
      ),
    );
  }
}

/// Cadre responsive commun : garde une largeur de lecture confortable sur les
/// grands téléphones tout en conservant les marges compactes sur petits écrans.
class FaktPageFrame extends StatelessWidget {
  const FaktPageFrame({
    super.key,
    required this.child,
    this.maxWidth = 620,
    this.padding = const EdgeInsets.symmetric(horizontal: 20),
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Repère visuel compact utilisé pour expliquer un parcours ou matérialiser
/// l'avancement d'un traitement sans spinner anxiogène.
class FaktStepIndicator extends StatelessWidget {
  const FaktStepIndicator({
    super.key,
    required this.labels,
    required this.current,
    this.color = AppColors.accent,
  });

  final List<String> labels;
  final int current;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (labels.isEmpty) return const SizedBox.shrink();
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final active = current.clamp(0, labels.length - 1).toInt();
    final textScale = MediaQuery.textScalerOf(context).scale(1);

    return Semantics(
      container: true,
      label: 'Étape ${active + 1} sur ${labels.length} : ${labels[active]}',
      child: ExcludeSemantics(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final vertical = constraints.maxWidth < 300 || textScale > 1.35;
            if (vertical) {
              return Column(
                children: [
                  for (var i = 0; i < labels.length; i++)
                    Row(
                      children: [
                        AnimatedContainer(
                          duration: reduceMotion
                              ? Duration.zero
                              : AppMotion.standard,
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: i <= active ? color : AppColors.surfaceTop,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: i <= active
                                  ? color
                                  : AppColors.borderStrong,
                            ),
                            boxShadow: i == active
                                ? AppShadows.glow(color, strength: .16)
                                : const [],
                          ),
                        ),
                        const SizedBox(width: AppSpace.md),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            child: Text(
                              labels[i],
                              style: TextStyle(
                                color: i <= active
                                    ? AppColors.textSoft
                                    : AppColors.muted,
                                fontSize: 11.5,
                                fontWeight: i == active
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              );
            }

            return Row(
              children: [
                for (var i = 0; i < labels.length; i++) ...[
                  Expanded(
                    child: Column(
                      children: [
                        AnimatedContainer(
                          duration: reduceMotion
                              ? Duration.zero
                              : AppMotion.standard,
                          curve: AppMotion.enter,
                          height: 4,
                          decoration: BoxDecoration(
                            color: i <= active ? color : AppColors.surfaceTop,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            boxShadow: i == active
                                ? AppShadows.glow(color, strength: .16)
                                : const [],
                          ),
                        ),
                        const SizedBox(height: AppSpace.sm),
                        Text(
                          labels[i],
                          maxLines: 2,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: i <= active
                                ? AppColors.textSoft
                                : AppColors.muted,
                            fontSize: 10.5,
                            height: 1.15,
                            fontWeight: i == active
                                ? FontWeight.w800
                                : FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (i != labels.length - 1)
                    const SizedBox(width: AppSpace.sm),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class FaktIconBadge extends StatelessWidget {
  const FaktIconBadge({
    super.key,
    required this.icon,
    this.color = AppColors.accent,
    this.size = 44,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(size * .32),
        border: Border.all(color: color.withValues(alpha: .25)),
      ),
      child: Icon(icon, color: color, size: size * .48),
    );
  }
}

enum FaktCardTone { neutral, raised, brand, premium, danger }

/// Surface canonique de l'application. Les variantes restent sémantiques pour
/// empêcher les écrans de recréer leurs propres couleurs et ombres.
class FaktCard extends StatelessWidget {
  const FaktCard({
    super.key,
    required this.child,
    this.tone = FaktCardTone.neutral,
    this.padding = const EdgeInsets.all(AppSpace.lg),
    this.margin,
    this.onTap,
    this.radius = AppRadius.lg,
  });

  final Widget child;
  final FaktCardTone tone;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final (background, border, gradient, shadows) = switch (tone) {
      FaktCardTone.neutral => (
        context.faktTheme.surface,
        context.faktTheme.border,
        null,
        const <BoxShadow>[],
      ),
      FaktCardTone.raised => (
        context.faktTheme.surfaceHigh,
        context.faktTheme.border,
        null,
        AppShadows.soft,
      ),
      FaktCardTone.brand => (
        context.faktTheme.surface,
        context.faktTheme.primary.withValues(alpha: .36),
        LinearGradient(
          colors: [
            context.faktTheme.surfaceHigh,
            context.faktTheme.surface.withValues(alpha: .98),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        AppShadows.glow(context.faktTheme.primary, strength: .10),
      ),
      FaktCardTone.premium => (
        context.faktTheme.surface,
        context.faktTheme.premium.withValues(alpha: .42),
        LinearGradient(
          colors: [
            context.faktTheme.surfaceHigh,
            context.faktTheme.surface.withValues(alpha: .98),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        AppShadows.glow(context.faktTheme.premium, strength: .10),
      ),
      FaktCardTone.danger => (
        context.faktTheme.surface,
        context.faktTheme.danger.withValues(alpha: .32),
        LinearGradient(
          colors: [
            context.faktTheme.danger.withValues(alpha: .08),
            context.faktTheme.surface.withValues(alpha: .98),
          ],
        ),
        const <BoxShadow>[],
      ),
    };

    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final content = AnimatedContainer(
      duration: reduceMotion ? Duration.zero : AppMotion.standard,
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: gradient == null ? background : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: border),
        boxShadow: shadows,
      ),
      child: child,
    );

    if (onTap == null) return content;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: content,
      ),
    );
  }
}

class FaktSectionHeader extends StatelessWidget {
  const FaktSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.eyebrow,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final String? eyebrow;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (eyebrow != null) ...[                  Text(
                  eyebrow!.toUpperCase(),
                  style: TextStyle(
                    color: context.faktTheme.primary,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: AppSpace.sm),
              ],
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              if (subtitle != null) ...[
                const SizedBox(height: AppSpace.xs),
                Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: AppSpace.md),
          trailing!,
        ],
      ],
    );
  }
}

class FaktPill extends StatelessWidget {
  const FaktPill({
    super.key,
    required this.label,
    required this.color,
    this.icon,
    this.compact = false,
  });

  final String label;
  final Color color;
  final IconData? icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final foreground = color == AppColors.accent
        ? AppColors.accentMuted
        : color;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 9 : 12,
        vertical: compact ? 5 : 7,
      ),
      decoration: BoxDecoration(
        color: foreground.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: foreground.withValues(alpha: .28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: compact ? 13 : 16, color: foreground),
            SizedBox(width: compact ? 5 : 7),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 2,
              softWrap: true,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: foreground,
                fontSize: compact ? 10.5 : 12.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum FaktNoticeTone { info, success, warning, danger }

class FaktNotice extends StatelessWidget {
  const FaktNotice({
    super.key,
    required this.message,
    this.title,
    this.tone = FaktNoticeTone.info,
    this.icon,
    this.action,
  });

  final String? title;
  final String message;
  final FaktNoticeTone tone;
  final IconData? icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final (color, fallbackIcon) = switch (tone) {
      FaktNoticeTone.info => (AppColors.info, Icons.info_outline_rounded),
      FaktNoticeTone.success => (
        AppColors.success,
        Icons.check_circle_outline_rounded,
      ),
      FaktNoticeTone.warning => (
        AppColors.warning,
        Icons.warning_amber_rounded,
      ),
      FaktNoticeTone.danger => (AppColors.danger, Icons.error_outline_rounded),
    };
    return Container(
      padding: const EdgeInsets.all(AppSpace.lg),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .09),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: color.withValues(alpha: .28)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .14),
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Icon(icon ?? fallbackIcon, color: color, size: 20),
          ),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null) ...[
                  Text(
                    title!,
                    style: TextStyle(color: color, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: AppSpace.xs),
                ],
                Text(message, style: Theme.of(context).textTheme.bodyMedium),
                if (action != null) ...[
                  const SizedBox(height: AppSpace.sm),
                  action!,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

enum FaktButtonTone { primary, secondary, premium, danger }

class FaktButton extends StatelessWidget {
  const FaktButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.loading = false,
    this.tone = FaktButtonTone.primary,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final FaktButtonTone tone;

  @override
  Widget build(BuildContext context) {
    final action = loading ? null : onPressed;
    final theme = context.faktTheme;
    final spinner = SizedBox(
      width: 20,
      height: 20,
      child: CircularProgressIndicator(
        strokeWidth: 2.2,
        color: tone == FaktButtonTone.premium
            ? theme.onPremium
            : tone == FaktButtonTone.primary
            ? theme.onPrimary
            : theme.text,
      ),
    );
    final child = loading
        ? spinner
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20),
                const SizedBox(width: AppSpace.sm),
              ],
              Flexible(child: Text(label, textAlign: TextAlign.center)),
            ],
          );

    if (tone == FaktButtonTone.secondary) {
      return OutlinedButton(onPressed: action, child: child);
    }

    final (background, foreground) = switch (tone) {
      FaktButtonTone.primary => (theme.primary, theme.onPrimary),
      FaktButtonTone.premium => (theme.premium, theme.onPremium),
      FaktButtonTone.danger => (theme.danger, theme.canvas),
      FaktButtonTone.secondary => (theme.surface, theme.text),
    };
    return FilledButton(
      onPressed: action,
      style: FilledButton.styleFrom(
        backgroundColor: background,
        foregroundColor: foreground,
      ),
      child: child,
    );
  }
}

class FaktEmptyState extends StatelessWidget {
  const FaktEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.color = AppColors.accent2,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: color.withValues(alpha: .10),
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(color: color.withValues(alpha: .24)),
              ),
              child: Icon(icon, color: color, size: 34),
            ),
            const SizedBox(height: AppSpace.xl),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpace.sm),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (action != null) ...[
              const SizedBox(height: AppSpace.xl),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

class FaktSettingsGroup extends StatelessWidget {
  const FaktSettingsGroup({
    super.key,
    required this.title,
    required this.children,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: AppSpace.sm),
          child: Text(
            title.toUpperCase(),
            style: TextStyle(
              color: context.faktTheme.muted,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
        ),
        FaktCard(
          padding: EdgeInsets.zero,
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  children[i],
                  if (i != children.length - 1)
                    const Divider(indent: 64, endIndent: 16),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
