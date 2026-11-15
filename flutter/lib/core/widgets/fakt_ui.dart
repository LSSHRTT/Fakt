import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_theme.dart';
import 'fakt_brand.dart';
import 'glass_pane.dart';
import 'motion.dart';
import 'pressable.dart';

/// Kit d'interface Fakt v5 « Bordereau ».
///
/// Rien ici n'est une « carte » : ce sont des blocs imprimés. Les règles :
/// - un filet de 1 px, jamais une ombre floue (l'ombre dure est une exception) ;
/// - le chiffre est à l'encre, seul le signe € est vert ;
/// - les micro-libellés, montants et boutons sont en monospace capitales ;
/// - le bronze est réservé à Premium, le rouge aux hausses et destructions.

// ---------------------------------------------------------------------------
// Fond
// ---------------------------------------------------------------------------

enum FaktBackgroundTone { brand, premium, calm, danger, plain }

/// Fond canonique d'un écran : papier, filets comptables très discrets et un
/// halo directionnel qui donne de la profondeur sans jamais concurrencer la
/// donnée. Le motif disparaît en mode « Réduire la transparence ».
class FaktBackground extends StatelessWidget {
  const FaktBackground({
    super.key,
    required this.child,
    this.tone = FaktBackgroundTone.brand,
    this.padding = EdgeInsets.zero,
    this.ledger = true,
  });

  final Widget child;
  final FaktBackgroundTone tone;
  final EdgeInsetsGeometry padding;

  /// Filets horizontaux façon grand livre.
  final bool ledger;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final glow = switch (tone) {
      FaktBackgroundTone.brand => theme.primary,
      FaktBackgroundTone.premium => theme.premium,
      FaktBackgroundTone.danger => theme.danger,
      FaktBackgroundTone.calm => theme.info,
      FaktBackgroundTone.plain => null,
    };
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.canvas,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            theme.canvas,
            Color.lerp(theme.canvas, theme.surfaceLow, .75)!,
          ],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (ledger && !reduce)
            IgnorePointer(
              child: CustomPaint(
                painter: _LedgerPainter(
                  color: theme.border.withValues(
                    alpha: theme.isDark ? .55 : .75,
                  ),
                ),
              ),
            ),
          if (glow != null && !reduce)
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(-.1, -.85),
                    radius: 1.15,
                    colors: [
                      glow.withValues(alpha: theme.isDark ? .16 : .07),
                      glow.withValues(alpha: 0),
                    ],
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

/// Filets horizontaux discrets — le papier d'un grand livre, rien de plus.
class _LedgerPainter extends CustomPainter {
  _LedgerPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: color.a * .35)
      ..strokeWidth = 1;
    const step = 56.0;
    var y = step;
    while (y < size.height) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
      y += step;
    }
  }

  @override
  bool shouldRepaint(_LedgerPainter old) => old.color != color;
}

// ---------------------------------------------------------------------------
// En-tête d'écran
// ---------------------------------------------------------------------------

/// En-tête éditorial unique pour les quatre onglets et les écrans poussés.
///
/// `eyebrow` = contexte (BUDGET, FACTURES…), `title` = la promesse de l'écran,
/// `trailing` = l'unique action de la zone. Pas de logo répété sur chaque
/// onglet : la marque vit dans l'accueil et le lancement.
class FaktScreenHeader extends StatelessWidget {
  const FaktScreenHeader({
    super.key,
    required this.title,
    this.emphasis,
    this.eyebrow,
    this.subtitle,
    this.trailing,
    this.brand = false,
  });

  final String title;

  /// Dernier mot du titre, en italique vert : la signature éditoriale du
  /// bordereau (« Relevé de tes *économies* »).
  final String? emphasis;
  final String? eyebrow;
  final String? subtitle;
  final Widget? trailing;

  /// Affiche le sceau Fakt à gauche de la ligne de référence.
  final bool brand;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final hasMeta = eyebrow != null || brand;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (hasMeta || trailing != null) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (brand) ...[
                const FaktMark(size: 22),
                const SizedBox(width: 10),
              ] else if (eyebrow != null) ...[
                Container(width: 5, height: 5, color: theme.primary),
                const SizedBox(width: 7),
              ],
              Expanded(
                child: Text(
                  (eyebrow ?? 'Fakt').toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.mono(
                    size: 9.5,
                    weight: FontWeight.w700,
                    caps: true,
                    color: theme.textSoft,
                  ),
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 12),
        ],
        Semantics(
          container: true,
          header: true,
          label: [eyebrow, title, emphasis, subtitle].whereType<String>().join('. '),
          child: ExcludeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    text: title,
                    children: [
                      if (emphasis != null)
                        TextSpan(
                          text: ' $emphasis',
                          style: TextStyle(
                            fontStyle: FontStyle.italic,
                            color: theme.primary,
                          ),
                        ),
                    ],
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.serif(size: 27, height: 1.12),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 7),
                  Text(
                    subtitle!.toUpperCase(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.mono(
                      size: 9.5,
                      weight: FontWeight.w500,
                      caps: true,
                      color: theme.muted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Container(height: 2, color: theme.text),
      ],
    );
  }
}

/// Monogramme Fakt : délégué au sceau de `fakt_brand.dart` (une seule marque,
/// un seul fichier). Conservé ici uniquement comme ré-export d'usage.
@Deprecated('Utiliser FaktMark de core/widgets/fakt_brand.dart')
typedef FaktSeal = FaktMark;


// ---------------------------------------------------------------------------
// Surfaces
// ---------------------------------------------------------------------------

enum FaktCardTone { neutral, raised, brand, premium, danger }

/// Surface canonique. L'API (tons, padding, margin, onTap, radius) est stable
/// depuis la v2 : seule la matière a changé.
class FaktCard extends StatelessWidget {
  const FaktCard({
    super.key,
    required this.child,
    this.tone = FaktCardTone.neutral,
    this.padding = const EdgeInsets.all(AppSpace.lg),
    this.margin,
    this.onTap,
    this.radius = AppRadius.lg,
    this.shadow = false,
  });

  final Widget child;
  final FaktCardTone tone;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final double radius;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final (tint, accent, border) = switch (tone) {
      FaktCardTone.neutral => (null, null, null),
      FaktCardTone.raised => (theme.surface, null, theme.borderStrong),
      FaktCardTone.brand => (null, theme.primary, null),
      FaktCardTone.premium => (null, theme.premium, null),
      FaktCardTone.danger => (null, theme.danger, null),
    };

    Widget content = GlassPane(
      radius: radius,
      tint: tint,
      accent: accent,
      borderColor: border,
      padding: padding,
      shadow: shadow,
      child: child,
    );

    if (margin != null) {
      content = Padding(padding: margin!, child: content);
    }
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

/// En-tête de section numéroté — le motif signature du bordereau.
///
/// `01 · TOTAL DES ÉCONOMIES` en monospace, souligné d'un filet : la page se
/// lit comme un relevé, pas comme une pile de cartes.
class FaktSectionHeader extends StatelessWidget {
  const FaktSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.index,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  /// Numéro de section : « 01 », « 02 »…
  final String? index;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (index != null) ...[
              Text(
                index!,
                style: context.mono(
                  size: 9.5,
                  weight: FontWeight.w700,
                  letterSpacing: .06,
                  color: theme.primary,
                ),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title.toUpperCase(),
                    style: context.mono(
                      size: 10.5,
                      weight: FontWeight.w700,
                      caps: true,
                      color: theme.text,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      subtitle!,
                      style: context.mono(
                        size: 9.5,
                        color: theme.muted,
                        letterSpacing: .04,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: AppSpace.sm),
              trailing!,
            ],
          ],
        ),
        const SizedBox(height: 5),
        Container(height: 1, color: theme.border),
      ],
    );
  }
}

/// Ligne de relevé : libellé, conducteurs pointillés, montant aligné à droite.
/// C'est la ligne de facture de Fakt — un tableau imprimé, pas une carte.
class FaktLine extends StatelessWidget {
  const FaktLine({
    super.key,
    required this.label,
    required this.value,
    this.note,
    this.leading,
    this.onTap,
    this.locked = false,
    this.unit = '€',
    this.detail,
  });

  final String label;
  final String value;

  /// Sous-ligne (catégorie, date) en monospace.
  final String? note;
  final Widget? leading;
  final VoidCallback? onTap;
  final bool locked;
  final String? unit;

  /// Bloc optionnel sous la ligne (mesure, action).
  final Widget? detail;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;

    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (leading != null) ...[leading!, const SizedBox(width: 10)],
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: theme.text,
                  letterSpacing: -.01,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: SizedBox(
              height: 1,
              child: CustomPaint(painter: _DottedLeader(color: theme.border)),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: context.mono(
            size: 13.5,
            weight: FontWeight.w500,
            letterSpacing: -.01,
          ),
        ),
        if (unit != null)
          Text(
            ' $unit',
            style: context.mono(size: 9, color: theme.muted, letterSpacing: .04),
          ),
        if (locked)
          Padding(
            padding: const EdgeInsets.only(left: 7),
            child: Icon(Icons.lock_outline_rounded, size: 12, color: theme.premium),
          ),
      ],
    );

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: theme.border.withValues(alpha: .55)),
            ),
          ),
          child: note == null
              ? row
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (leading != null) ...[leading!, const SizedBox(width: 10)],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(child: _labelOnly(theme)),
                              const SizedBox(width: 8),
                              Expanded(
                                child: SizedBox(
                                  height: 1,
                                  child: CustomPaint(
                                    painter: _DottedLeader(color: theme.border),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                value,
                                style: context.mono(
                                  size: 13.5,
                                  weight: FontWeight.w500,
                                ),
                              ),
                              if (unit != null)
                                Text(
                                  ' $unit',
                                  style: context.mono(
                                    size: 9,
                                    color: theme.muted,
                                  ),
                                ),
                              if (locked)
                                Padding(
                                  padding: const EdgeInsets.only(left: 7),
                                  child: Icon(
                                    Icons.lock_outline_rounded,
                                    size: 12,
                                    color: theme.premium,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            note!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.mono(
                              size: 9.5,
                              color: theme.muted,
                              letterSpacing: .04,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
        if (detail != null) detail!,
      ],
    );

    if (onTap == null) return content;
    return Pressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.xs),
      semanticLabel: '$label, $value $unit',
      child: content,
    );
  }

  Widget _labelOnly(FaktTheme theme) => Text(
    label,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w500,
      color: theme.text,
      letterSpacing: -.01,
    ),
  );
}

class _DottedLeader extends CustomPainter {
  _DottedLeader({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1
      ..strokeCap = StrokeCap.round;
    const dash = 1.6;
    const gap = 3.2;
    var x = 0.0;
    while (x < size.width) {
      canvas.drawLine(Offset(x, 0), Offset(x + dash, 0), paint);
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(_DottedLeader old) => old.color != color;
}

/// Sceau « vérifié » — tampon imprimé, légèrement incliné.
class FaktStamp extends StatelessWidget {
  const FaktStamp({
    super.key,
    this.label = 'vérifié',
    this.size = 68,
    this.color,
  });

  final String label;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final base = color ?? theme.primary;
    return Transform.rotate(
      angle: -.2,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: base.withValues(alpha: .7), width: 1.1),
          color: base.withValues(alpha: theme.isDark ? .10 : .05),
        ),
        alignment: Alignment.center,
        child: Container(
          width: size - 8,
          height: size - 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: base.withValues(alpha: .28)),
          ),
          alignment: Alignment.center,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.check_rounded, size: size * .2, color: base),
              const SizedBox(height: 2),
              Text(
                label.toUpperCase(),
                style: context.mono(
                  size: size * .105,
                  weight: FontWeight.w700,
                  caps: true,
                  color: base,
                  height: 1.1,
                ),
              ),
            ],
          ),
        ),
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
      FaktNoticeTone.warning => (theme.warning, Icons.warning_amber_rounded),
      FaktNoticeTone.danger => (theme.danger, Icons.error_outline_rounded),
    };
    return Container(
      padding: const EdgeInsets.all(AppSpace.md),
      decoration: BoxDecoration(
        color: color.withValues(alpha: theme.isDark ? .14 : .08),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: color.withValues(alpha: .28)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon ?? fallbackIcon, color: color, size: 20),
          const SizedBox(width: AppSpace.sm),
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
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                ],
                Text(message, style: Theme.of(context).textTheme.bodyMedium),
                if (action != null) ...[
                  const SizedBox(height: AppSpace.xs),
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

/// Groupe de réglages : eyebrow + carte à séparateurs alignés.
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
    final theme = context.faktTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 6),
          child: Text(
            title.toUpperCase(),
            style: context.mono(
              size: 9.5,
              weight: FontWeight.w700,
              caps: true,
              color: theme.muted,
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
                    Divider(
                      indent: 64,
                      endIndent: 16,
                      color: theme.border.withValues(alpha: .7),
                    ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Chiffres
// ---------------------------------------------------------------------------

/// Le chiffre monumental d'un écran. Fraunces, serré, sans ornement : il est
/// le seul élément à cette échelle, donc il n'a besoin d'aucun effet.
class FaktHeroNumber extends StatelessWidget {
  const FaktHeroNumber({
    super.key,
    required this.value,
    this.unit = '€',
    this.suffix,
    this.size = 84,
    this.color,
    this.animate = false,
  }) : countTo = null;

  /// Variante animée : le nombre monte de 0 vers `countTo` à l'apparition.
  const FaktHeroNumber.count({
    super.key,
    required int this.countTo,
    this.unit = '€',
    this.suffix,
    this.size = 84,
    this.color,
    this.animate = true,
  }) : value = '';

  final String value;
  final String? unit;
  final String? suffix;
  final double size;
  final Color? color;
  final bool animate;
  final int? countTo;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    // Le chiffre est imprimé à l'encre ; seul le signe monétaire est vert.
    final base = color ?? theme.text;
    final width = MediaQuery.sizeOf(context).width;
    final scale = width < 340 ? .74 : (width < 380 ? .88 : 1.0);
    final main = size * scale;

    final mainStyle = GoogleFonts.fraunces(
      color: base,
      fontSize: main,
      height: .85,
      fontWeight: FontWeight.w400,
      letterSpacing: main * -.045,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final unitStyle = GoogleFonts.fraunces(
      color: theme.primary,
      fontSize: main * .3,
      height: 1,
      fontWeight: FontWeight.w400,
    );
    final suffixStyle = TextStyle(
      color: theme.muted,
      fontSize: main * .15,
      height: 1.1,
      fontWeight: FontWeight.w600,
      letterSpacing: 0,
    );

    Widget render(String digits) => Text.rich(
      TextSpan(
        children: [
          TextSpan(text: digits, style: mainStyle),
          if (unit != null)
            TextSpan(text: ' $unit', style: unitStyle),
          if (suffix != null) TextSpan(text: ' $suffix', style: suffixStyle),
        ],
      ),
      textAlign: TextAlign.center,
    );

    final target = countTo;
    if (target == null || !animate || context.faktReduceMotion) {
      return render(target != null ? _group(target) : value);
    }

    return RepaintBoundary(
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: target.toDouble()),
        duration: AppMotion.entrance,
        curve: AppMotion.enter,
        builder: (context, v, _) => render(_group(v.round())),
      ),
    );
  }

  static String _group(int v) {
    final digits = v.abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('\u202F');
      buffer.write(digits[i]);
    }
    return '${v < 0 ? '−' : ''}$buffer';
  }
}

// ---------------------------------------------------------------------------
// Premium
// ---------------------------------------------------------------------------

/// Pastille Premium — bronze, jamais employée hors monétisation.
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
        horizontal: compact ? 7 : 9,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.xs),
        border: Border.all(color: theme.premium.withValues(alpha: .5)),
        color: theme.premium.withValues(alpha: theme.isDark ? .10 : .05),
      ),
      child: Text(
        label.toUpperCase(),
        style: context.mono(
          size: compact ? 8.5 : 9.5,
          weight: FontWeight.w700,
          caps: true,
          color: theme.premium,
          height: 1,
        ),
      ),
    );
  }
}


// ---------------------------------------------------------------------------
// Actions
// ---------------------------------------------------------------------------

enum FaktButtonTone { primary, premium, danger, secondary, ghost }

/// Bouton Fakt : rectangle, libellé monospace capitales, ombre dure de 3 px.
///
/// Pas de dégradé ni de pilule : un tampon posé sur le papier. Le primaire est
/// vert (il engage une action sur l'argent), le bronze reste à Premium, le
/// secondaire se contente d'un filet. Même interaction partout ([Pressable]).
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

  const FaktButton.primary({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.loading = false,
    this.expand = true,
  }) : tone = FaktButtonTone.primary;

  const FaktButton.secondary({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.loading = false,
    this.expand = true,
  }) : tone = FaktButtonTone.secondary;

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final FaktButtonTone tone;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final enabled = onPressed != null && !loading;
    final radius = BorderRadius.circular(AppRadius.xs);

    final (background, foreground, border, shadow) = switch (tone) {
      FaktButtonTone.primary => (
        theme.primary,
        AppColors.white,
        theme.primary,
        theme.primary.withValues(alpha: .45),
      ),
      FaktButtonTone.premium => (
        theme.premium,
        theme.isDark ? AppColors.black : AppColors.white,
        theme.premium,
        theme.premium.withValues(alpha: .5),
      ),
      FaktButtonTone.danger => (
        theme.danger,
        AppColors.white,
        theme.danger,
        theme.danger.withValues(alpha: .45),
      ),
      FaktButtonTone.secondary => (
        null,
        theme.text,
        theme.text,
        null,
      ),
      FaktButtonTone.ghost => (null, theme.primary, null, null),
    };

    final content = Container(
      height: 46,
      width: expand ? double.infinity : null,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.md),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background == null
            ? Colors.transparent
            : (enabled ? background : theme.surfaceTop),
        borderRadius: radius,
        border: border == null ? null : Border.all(color: border),
        // Ombre dure de 3 px : un bloc posé sur le papier, pas une surface floue.
        boxShadow: shadow == null || !enabled
            ? null
            : [
                BoxShadow(
                  color: shadow,
                  offset: const Offset(3, 3),
                  blurRadius: 0,
                ),
              ],
      ),
      child: loading
          ? SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: foreground,
              ),
            )
          : Row(
              mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 17, color: enabled ? foreground : theme.muted),
                  const SizedBox(width: AppSpace.xs),
                ],
                Flexible(
                  child: Text(
                    label.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: context.mono(
                      size: 11,
                      weight: FontWeight.w700,
                      caps: true,
                      color: enabled ? foreground : theme.muted,
                    ),
                  ),
                ),
              ],
            ),
    );

    return Pressable(
      onTap: enabled ? onPressed : null,
      scale: .99,
      borderRadius: radius,
      semanticLabel: label,
      child: content,
    );
  }
}

/// Montant animé compact (une ligne), pour les repères et les totaux.
class FaktCountUpText extends StatelessWidget {
  const FaktCountUpText({
    super.key,
    required this.value,
    this.suffix,
    this.style,
    this.color,
    this.duration = AppMotion.entrance,
  });

  final num value;
  final String? suffix;
  final TextStyle? style;
  final Color? color;
  final Duration duration;

  static String formatNumber(num v, {bool group = true}) =>
      FaktCountUp.formatNumber(v, group: group);

  @override
  Widget build(BuildContext context) => FaktCountUp(
    value: value,
    suffix: suffix,
    style: style,
    color: color,
    duration: duration,
    textAlign: TextAlign.right,
  );
}
