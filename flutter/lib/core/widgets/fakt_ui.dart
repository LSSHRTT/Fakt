import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Fond de page MyFakt : profondeur sombre et halos colorés très discrets.
class FaktBackground extends StatelessWidget {
  const FaktBackground({
    super.key,
    required this.child,
    this.showTopGlow = true,
  });

  final Widget child;
  final bool showTopGlow;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AppColors.ambientGradient),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (showTopGlow)
            const Positioned(
              top: -150,
              right: -110,
              child: _AmbientOrb(color: AppColors.accent2, size: 300),
            ),
          const Positioned(
            top: 210,
            left: -150,
            child: _AmbientOrb(color: AppColors.accent, size: 270),
          ),
          child,
        ],
      ),
    );
  }
}

class _AmbientOrb extends StatelessWidget {
  const _AmbientOrb({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color.withValues(alpha: .09), color.withValues(alpha: 0)],
          ),
        ),
      ),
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
        AppColors.surface,
        AppColors.border,
        null,
        const <BoxShadow>[],
      ),
      FaktCardTone.raised => (
        AppColors.surfaceHigh,
        AppColors.borderStrong,
        null,
        AppShadows.soft,
      ),
      FaktCardTone.brand => (
        AppColors.surface,
        AppColors.accent.withValues(alpha: .32),
        LinearGradient(
          colors: [
            AppColors.accent.withValues(alpha: .16),
            AppColors.accent2.withValues(alpha: .05),
            AppColors.surface.withValues(alpha: .96),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        AppShadows.glow(AppColors.accent, strength: .10),
      ),
      FaktCardTone.premium => (
        AppColors.surface,
        AppColors.premium.withValues(alpha: .38),
        LinearGradient(
          colors: [
            AppColors.premium.withValues(alpha: .16),
            AppColors.surface.withValues(alpha: .96),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        AppShadows.glow(AppColors.premium, strength: .10),
      ),
      FaktCardTone.danger => (
        AppColors.surface,
        AppColors.danger.withValues(alpha: .32),
        LinearGradient(
          colors: [
            AppColors.danger.withValues(alpha: .10),
            AppColors.surface.withValues(alpha: .96),
          ],
        ),
        const <BoxShadow>[],
      ),
    };

    final content = AnimatedContainer(
      duration: AppMotion.standard,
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
              if (eyebrow != null) ...[
                Text(
                  eyebrow!.toUpperCase(),
                  style: const TextStyle(
                    color: AppColors.accent,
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
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 9 : 12,
        vertical: compact ? 5 : 7,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: color.withValues(alpha: .28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: compact ? 13 : 16, color: color),
            SizedBox(width: compact ? 5 : 7),
          ],
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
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
    final spinner = SizedBox(
      width: 20,
      height: 20,
      child: CircularProgressIndicator(
        strokeWidth: 2.2,
        color: tone == FaktButtonTone.premium
            ? AppColors.onPremium
            : tone == FaktButtonTone.primary
            ? AppColors.onAccent
            : AppColors.text,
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
      FaktButtonTone.primary => (AppColors.accent, AppColors.onAccent),
      FaktButtonTone.premium => (AppColors.premium, AppColors.onPremium),
      FaktButtonTone.danger => (AppColors.danger, AppColors.canvas),
      FaktButtonTone.secondary => (AppColors.surface, AppColors.text),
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
            style: const TextStyle(
              color: AppColors.muted,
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
