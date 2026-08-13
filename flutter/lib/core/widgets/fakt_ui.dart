import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_theme.dart';
import 'pressable.dart';

/// Fond canonique d'un écran Fakt.
/// Sur fond sombre, on pose une aurore radiale menthe discrète en haut + un
/// voile à peine perceptible. Aucun « stripe » décoratif permanent : l'identité
/// de l'écran est portée par ses composants.
class FaktBackground extends StatelessWidget {
  const FaktBackground({
    super.key,
    required this.child,
    this.tone = FaktBackgroundTone.brand,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final FaktBackgroundTone tone;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final glowStops = switch (tone) {
      FaktBackgroundTone.brand => [
        theme.primary.withValues(alpha: isDark ? .22 : 0),
        theme.primary.withValues(alpha: 0),
      ],
      FaktBackgroundTone.premium => [
        theme.premium.withValues(alpha: isDark ? .22 : 0),
        theme.premium.withValues(alpha: 0),
      ],
      FaktBackgroundTone.danger => [
        theme.danger.withValues(alpha: isDark ? .18 : 0),
        theme.danger.withValues(alpha: 0),
      ],
      FaktBackgroundTone.calm => [
        theme.info.withValues(alpha: isDark ? .14 : 0),
        theme.info.withValues(alpha: 0),
      ],
      FaktBackgroundTone.plain => [
        Colors.transparent,
        Colors.transparent,
      ],
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.canvas,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [theme.canvas, theme.surfaceLow],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (tone != FaktBackgroundTone.plain)
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0.05, -0.7),
                    radius: 1.25,
                    colors: glowStops,
                    stops: const [0, 1],
                  ),
                ),
              ),
            ),
          Padding(padding: padding, child: child),
        ],
      ),
    );
  }
}

enum FaktBackgroundTone { brand, premium, calm, danger, plain }

/// Cadre responsive : largeur de lecture confortable sur grands téléphones.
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

/// Repère compact pour expliquer un parcours ou montrer l'avancement.
/// Step horizontal ou vertical selon la largeur.
class FaktStepIndicator extends StatelessWidget {
  const FaktStepIndicator({
    super.key,
    required this.labels,
    required this.current,
    this.color,
  });

  final List<String> labels;
  final int current;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    if (labels.isEmpty) return const SizedBox.shrink();
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final theme = context.faktTheme;
    final activeColor = color ?? theme.primary;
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
                            color: i <= active
                                ? activeColor
                                : theme.surfaceTop,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: i <= active
                                  ? activeColor
                                  : theme.borderStrong,
                            ),
                            boxShadow: i == active
                                ? [
                                    BoxShadow(
                                      color: activeColor.withValues(
                                        alpha: .35,
                                      ),
                                      blurRadius: 10,
                                      spreadRadius: -2,
                                    ),
                                  ]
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
                                    ? theme.textSoft
                                    : theme.muted,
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
                            color: i <= active
                                ? activeColor
                                : theme.surfaceTop,
                            borderRadius:
                                BorderRadius.circular(AppRadius.pill),
                            boxShadow: i == active
                                ? [
                                    BoxShadow(
                                      color: activeColor.withValues(
                                        alpha: .35,
                                      ),
                                      blurRadius: 10,
                                      spreadRadius: -2,
                                    ),
                                  ]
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
                                ? theme.textSoft
                                : theme.muted,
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
    this.color,
    this.size = 44,
  });

  final IconData icon;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final badgeColor = color ?? theme.primary;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            badgeColor.withValues(alpha: .22),
            badgeColor.withValues(alpha: .04),
          ],
        ),
        borderRadius: BorderRadius.circular(size * .3),
        border: Border.all(color: badgeColor.withValues(alpha: .35)),
      ),
      child: Icon(icon, color: badgeColor, size: size * .48),
    );
  }
}

enum FaktCardTone { neutral, raised, brand, premium, danger }

/// Surface canonique. Variantes sémantiques qui empèchent les écrans de
/// recréer leurs propres couleurs et ombres.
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
    final theme = context.faktTheme;
    final (background, border, glowColor) = switch (tone) {
      FaktCardTone.neutral => (
        theme.surface,
        theme.border,
        null as Color?,
      ),
      FaktCardTone.raised => (
        theme.surfaceHigh,
        theme.borderStrong,
        null as Color?,
      ),
      FaktCardTone.brand => (
        theme.surface,
        theme.primary.withValues(alpha: .45),
        theme.primary,
      ),
      FaktCardTone.premium => (
        theme.surface,
        theme.premium.withValues(alpha: .55),
        theme.premium,
      ),
      FaktCardTone.danger => (
        theme.surface,
        theme.danger.withValues(alpha: .45),
        theme.danger,
      ),
    };

    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final content = AnimatedContainer(
      duration: reduceMotion ? Duration.zero : AppMotion.standard,
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: border),
        boxShadow: glowColor != null
            ? [
                BoxShadow(
                  color: glowColor.withValues(alpha: .12),
                  blurRadius: 24,
                  spreadRadius: -4,
                  offset: const Offset(0, 8),
                ),
              ]
            : AppShadows.subtle,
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
                  style: TextStyle(
                    color: context.faktTheme.primary,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: AppSpace.sm),
              ],
              Text(
                title,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (subtitle != null) ...[
                const SizedBox(height: AppSpace.xs),
                Text(
                  subtitle!,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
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
    final theme = context.faktTheme;
    final main = color == AppColors.accent ? theme.primary : color;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 9 : 12,
        vertical: compact ? 5 : 7,
      ),
      decoration: BoxDecoration(
        color: main.withValues(alpha: .14),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: main.withValues(alpha: .32)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: compact ? 13 : 16, color: main),
            SizedBox(width: compact ? 5 : 7),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 2,
              softWrap: true,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: main,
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
    final theme = context.faktTheme;
    final (color, fallbackIcon) = switch (tone) {
      FaktNoticeTone.info => (theme.info, Icons.info_outline_rounded),
      FaktNoticeTone.success => (
        theme.success,
        Icons.check_circle_outline_rounded,
      ),
      FaktNoticeTone.warning => (
        theme.warning,
        Icons.warning_amber_rounded,
      ),
      FaktNoticeTone.danger => (
        theme.danger,
        Icons.error_outline_rounded,
      ),
    };
    return Container(
      padding: const EdgeInsets.all(AppSpace.lg),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withValues(alpha: .15),
            color.withValues(alpha: .04),
          ],
        ),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: color.withValues(alpha: .35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .18),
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
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: AppSpace.xs),
                ],
                Text(
                  message,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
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

enum FaktButtonTone { primary, secondary, premium, danger, ghost }

/// Bouton premium. Le primary (mint) reçoit un halo cohéerent avec la signature
/// premium fintech. Le premium (gold) reçoit un halo or.
class FaktButton extends StatelessWidget {
  const FaktButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.loading = false,
    this.tone = FaktButtonTone.primary,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final FaktButtonTone tone;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final action = loading ? null : onPressed;
    final theme = context.faktTheme;
    final spinnerColor = switch (tone) {
      FaktButtonTone.primary => theme.onPrimary,
      FaktButtonTone.premium => theme.onPremium,
      FaktButtonTone.danger => Colors.white,
      FaktButtonTone.secondary => theme.text,
      FaktButtonTone.ghost => theme.primary,
    };
    final child = loading
        ? SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              color: spinnerColor,
            ),
          )
        : Row(
            mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20),
                const SizedBox(width: AppSpace.sm),
              ],
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.1,
                  ),
                ),
              ),
            ],
          );

    switch (tone) {
      case FaktButtonTone.primary:
        return _glowButton(
          theme: theme,
          action: action,
          background: theme.primary,
          foreground: theme.onPrimary,
          glow: theme.primary,
          child: child,
        );
      case FaktButtonTone.premium:
        return _glowButton(
          theme: theme,
          action: action,
          background: theme.premium,
          foreground: theme.onPremium,
          glow: theme.premium,
          child: child,
        );
      case FaktButtonTone.danger:
        return _glowButton(
          theme: theme,
          action: action,
          background: theme.danger,
          foreground: Colors.white,
          glow: theme.danger,
          child: child,
        );
      case FaktButtonTone.secondary:
        return OutlinedButton(
          onPressed: action,
          child: child,
        );
      case FaktButtonTone.ghost:
        return TextButton(
          onPressed: action,
          child: child,
        );
    }
  }

  Widget _glowButton({
    required FaktTheme theme,
    required VoidCallback? action,
    required Color background,
    required Color foreground,
    required Color glow,
    required Widget child,
  }) {
    return FilledButton(
      onPressed: action,
      style: FilledButton.styleFrom(
        backgroundColor: background,
        foregroundColor: foreground,
        disabledBackgroundColor: theme.surfaceTop,
        disabledForegroundColor: theme.muted,
        minimumSize: expand ? const Size.fromHeight(52) : const Size(0, 52),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        elevation: 0,
        shadowColor: glow,
      ).copyWith(
        // Halo subtil sous le bouton pour les actions clés.
        backgroundBuilder: (context, states, child) => Container(
          decoration: BoxDecoration(
            color: states.contains(WidgetState.pressed)
                ? background.withValues(alpha: .85)
                : background,
            borderRadius: BorderRadius.circular(AppRadius.md),
            boxShadow: action == null
                ? const <BoxShadow>[]
                : [
                    BoxShadow(
                      color: glow.withValues(alpha: .35),
                      blurRadius: 24,
                      spreadRadius: -6,
                      offset: const Offset(0, 8),
                    ),
                  ],
          ),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// État vide sobre : icône en gradient dans une coque verre fumé.
class FaktEmptyState extends StatelessWidget {
  const FaktEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.color,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final main = color ?? theme.primary;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    main.withValues(alpha: .3),
                    main.withValues(alpha: .04),
                  ],
                ),
                borderRadius: BorderRadius.circular(AppRadius.xl),
                border: Border.all(color: main.withValues(alpha: .35)),
              ),
              child: Icon(icon, color: main, size: 36),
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
              letterSpacing: 1.4,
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

/// Chiffre tabulaire — utilisé pour les montants d'économie afin que les
/// colonnes restent stables quand le nombre de chiffres change.
class FaktMoneyText extends StatelessWidget {
  const FaktMoneyText(
    this.value, {
    super.key,
    this.style,
    this.color,
    this.suffix,
  });

  final String value;
  final TextStyle? style;
  final Color? color;
  final String? suffix;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Text.rich(
      TextSpan(
        style: (style ?? const TextStyle()).copyWith(
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
        children: [
          TextSpan(text: value),
          if (suffix != null)
            TextSpan(
              text: ' $suffix',
              style: (style ?? const TextStyle()).copyWith(color: color ?? theme.muted),
            ),
        ],
      ),
      style: TextStyle(color: color ?? theme.text),
    );
  }
}

/// Chiffre éditorial monumental : Fraunces, taille chirurgicale, hierarchie
/// dominante sur un écran. Utilisé sur le Dashboard et l'écran Résultat pour
/// faire porter la valeur par UN élément. Pas de gradient/décoration derrière.
class FaktHeroNumber extends StatelessWidget {
  const FaktHeroNumber({
    super.key,
    required this.value,
    this.unit = '€',
    this.suffix,
    this.size = 96,
    this.color,
  });

  /// Chaine principale : ex "247", "240".
  final String value;
  /// Unite a droite, plus petite : ex "€".
  final String unit;
  /// Suffixe le plus a droite (ex "/an"), en.meta-3.
  final String? suffix;
  /// Taille de base (le ratio gere l'echelle via un MediaQuery).
  final double size;
  /// Couleur du chiffre (par defaut primary / sage).
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final base = color ?? theme.primary;
    // Mise a l'echelle responsive : reduit sur tres-petits ecrans.
    final width = MediaQuery.sizeOf(context).width;
    final scale = width < 340 ? 0.78 : (width < 380 ? 0.9 : 1.0);
    final main = size * scale;
    final unitSize = main * 0.34;
    final suffixSize = main * 0.14;
    final mainStyle = GoogleFonts.fraunces(
      color: base,
      fontSize: main,
      height: 0.9,
      fontWeight: FontWeight.w500,
      letterSpacing: main * -0.04,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final unitStyle = GoogleFonts.fraunces(
      color: base,
      fontSize: unitSize,
      height: 1,
      fontWeight: FontWeight.w400,
    );
    final suffixStyle = GoogleFonts.inter(
      color: theme.muted2,
      fontSize: suffixSize,
      height: 1,
      fontWeight: FontWeight.w500,
      letterSpacing: 0,
    );
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: value, style: mainStyle),
          TextSpan(text: ' $unit', style: unitStyle),
          if (suffix != null) TextSpan(text: ' $suffix', style: suffixStyle),
        ],
      ),
      textAlign: TextAlign.center,
    );
  }
}

/// Pastille or canonique : marque l'appartenance Premium. Entièrement
/// token-driven (theme.premium) pour rester cohérent clair/sombre.
class PremiumBadge extends StatelessWidget {
  const PremiumBadge({
    super.key,
    this.label = 'PREMIUM',
    this.icon = Icons.workspace_premium_rounded,
    this.compact = false,
    this.glow = false,
  });

  final String label;
  final IconData icon;
  final bool compact;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 11,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            theme.premium.withValues(alpha: .22),
            theme.premium.withValues(alpha: .06),
          ],
        ),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: theme.premium.withValues(alpha: .5)),
        boxShadow: glow
            ? [
                BoxShadow(
                  color: theme.premium.withValues(alpha: .3),
                  blurRadius: 14,
                  spreadRadius: -4,
                  offset: const Offset(0, 4),
                ),
              ]
            : const [],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: compact ? 11 : 13, color: theme.premium),
          SizedBox(width: compact ? 4 : 6),
          Text(
            label.toUpperCase(),
            style: TextStyle(
              color: theme.premium,
              fontSize: compact ? 9 : 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

/// Bandeau d'upsell Premium : hairline or, teinte dégradée or→émeraude,
/// glow de relief. Entrée douce bornée (fondu + translation, 260 ms,
/// transform/opacity uniquement, désactivée si reduceMotion).
class PremiumUpsellBanner extends StatelessWidget {
  const PremiumUpsellBanner({
    super.key,
    required this.headline,
    this.subtitle,
    this.icon = Icons.workspace_premium_rounded,
    this.onTap,
    this.showBadge = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
  });

  final String headline;
  final String? subtitle;
  final IconData icon;
  final VoidCallback? onTap;
  final bool showBadge;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    final content = Pressable(
      onTap: onTap,
      scale: .98,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      semanticLabel: headline,
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              theme.premium.withValues(alpha: .16),
              theme.premium.withValues(alpha: .05),
              theme.primary.withValues(alpha: .05),
            ],
            stops: const [0, .6, 1],
          ),
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: theme.premium.withValues(alpha: .5)),
          boxShadow: [
            BoxShadow(
              color: theme.premium.withValues(alpha: .22),
              blurRadius: 22,
              spreadRadius: -8,
              offset: const Offset(0, 12),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: .18),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    theme.premium.withValues(alpha: .28),
                    theme.premium.withValues(alpha: .08),
                  ],
                ),
                borderRadius: BorderRadius.circular(AppRadius.sm),
                border: Border.all(
                  color: theme.premium.withValues(alpha: .4),
                ),
              ),
              child: Icon(icon, color: theme.premium, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          headline,
                          style: TextStyle(
                            color: theme.text,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            height: 1.3,
                          ),
                        ),
                      ),
                      if (showBadge) ...[
                        const SizedBox(width: 8),
                        const PremiumBadge(compact: true),
                      ],
                    ],
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: TextStyle(
                        color: theme.muted,
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right_rounded, color: theme.premium, size: 20),
          ],
        ),
      ),
    );

    if (reduceMotion) return content;
    return RepaintBoundary(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 260),
        curve: AppMotion.enter,
        builder: (context, t, child) => Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, 8 * (1 - t)),
            child: child,
          ),
        ),
        child: content,
      ),
    );
  }
}
