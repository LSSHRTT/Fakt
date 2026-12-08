import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_theme.dart';
import 'fakt_brand.dart';
import 'glass_pane.dart';
import 'motion.dart';
import 'pressable.dart';

/// Kit d'interface Fakt v6 « Nuit / Brume ».
///
/// Ce qui a changé depuis la v5 : plus de filets comptables, plus de sections
/// numérotées, plus de monospace, plus d'ombre dure. Ce qui reste : une seule
/// écriture, un seul accent, des montants composés.
///
/// Les règles :
/// - la surface est **douce** (rayon 20–26) et **calme** : verre translucide au
///   repos, ombre large et très basse ;
/// - un montant se compose : entier 700, centimes 500 en retrait, unité
///   discrète, signe coloré en tête ;
/// - une teinte = une famille de données (voir `FaktTheme.hues`) ;
/// - le chiffre monumental s'écrit en 200, les titres en 600, le corps en 400.

// ---------------------------------------------------------------------------
// Fond
// ---------------------------------------------------------------------------

enum FaktBackgroundTone { brand, premium, calm, danger, plain }

/// Fond canonique d'un écran : le canvas, trois **nappes colorées** très
/// floutées posées en haut (menthe, teal, ambre) et rien d'autre.
///
/// C'est ce halo qui donne la profondeur de la v6 : aucun motif, aucun filet,
/// seulement de la lumière. Il disparaît si l'utilisateur réduit les animations.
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

  /// Affiche les nappes colorées.
  final bool ledger;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final lead = switch (tone) {
      FaktBackgroundTone.brand => theme.mint,
      FaktBackgroundTone.premium => theme.amber,
      FaktBackgroundTone.danger => theme.coral,
      FaktBackgroundTone.calm => theme.sky,
      FaktBackgroundTone.plain => null,
    };
    final show = ledger && !context.faktReduceMotion;

    return DecoratedBox(
      decoration: BoxDecoration(color: theme.canvas),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (show) ...[
            _Orb(
              color: lead ?? theme.mint,
              size: 300,
              alignment: const Alignment(-1.05, -1.05),
              opacity: theme.isDark ? .30 : .20,
            ),
            _Orb(
              color: theme.teal,
              size: 250,
              alignment: const Alignment(1.15, -.72),
              opacity: theme.isDark ? .22 : .13,
            ),
            _Orb(
              color: theme.amber,
              size: 220,
              alignment: const Alignment(.35, -1.25),
              opacity: theme.isDark ? .11 : .10,
            ),
          ],
          Padding(padding: padding, child: child),
        ],
      ),
    );
  }
}

/// Une nappe de couleur : un dégradé radial qui s'éteint, jamais un bord net.
class _Orb extends StatelessWidget {
  const _Orb({
    required this.color,
    required this.size,
    required this.alignment,
    required this.opacity,
  });

  final Color color;
  final double size;
  final Alignment alignment;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Align(
        alignment: alignment,
        child: SizedBox(
          width: size,
          height: size,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  color.withValues(alpha: opacity),
                  color.withValues(alpha: opacity * .35),
                  color.withValues(alpha: 0),
                ],
                stops: const [0, .48, 1],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// En-tête d'écran
// ---------------------------------------------------------------------------

/// En-tête d'écran : un contexte, une phrase, une action.
///
/// v6 : plus de sceau ni de filet de 2 px. Le titre est en 600 et serré ; le mot
/// en `emphasis` prend l'accent ; le contexte est un micro-libellé au-dessus ;
/// le sous-titre est du corps, sous le titre.
class FaktScreenHeader extends StatelessWidget {
  const FaktScreenHeader({
    super.key,
    required this.title,
    this.emphasis,
    this.eyebrow,
    this.subtitle,
    this.trailing,
    this.brand = false,
    this.leading,
  });

  final String title;

  /// Mot (ou fin de phrase) mis en accent, dans le titre.
  final String? emphasis;
  final String? eyebrow;
  final String? subtitle;
  final Widget? trailing;

  /// Affiche la marque à gauche du contexte (écrans à forte identité).
  final bool brand;

  /// Élément menant (avatar de compte).
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final hasMeta = eyebrow != null || brand;

    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (hasMeta) ...[
          Row(
            children: [
              if (brand) ...[
                const FaktMark(size: 22),
                const SizedBox(width: 9),
              ] else
                _Dot(color: theme.primary),
              Flexible(
                child: Text(
                  eyebrow ?? 'Fakt',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.mono(
                    size: 12.5,
                    weight: FontWeight.w500,
                    color: theme.muted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
        ],
        Text.rich(
          TextSpan(
            text: title,
            children: [
              if (emphasis != null)
                TextSpan(
                  text: ' $emphasis',
                  style: TextStyle(color: theme.primary),
                ),
            ],
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: context.faktTitle(size: 26),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 5),
          Text(
            subtitle!,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.mono(size: 12.5, color: theme.muted, height: 1.4),
          ),
        ],
      ],
    );

    return Semantics(
      container: true,
      header: true,
      label: [
        eyebrow,
        title,
        emphasis,
        subtitle,
      ].whereType<String>().join('. '),
      child: ExcludeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 12)],
            Expanded(child: heading),
            if (trailing != null) ...[
              const SizedBox(width: 8),
              trailing!,
            ],
          ],
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 5,
    height: 5,
    margin: const EdgeInsets.only(right: 7),
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

/// Monogramme Fakt : délégué au sceau de `fakt_brand.dart` (une seule marque,
/// un seul fichier). Conservé ici uniquement comme ré-export d'usage.
@Deprecated('Utiliser FaktMark de core/widgets/fakt_brand.dart')
typedef FaktSeal = FaktMark;

// ---------------------------------------------------------------------------
// Surfaces
// ---------------------------------------------------------------------------

enum FaktCardTone { neutral, raised, brand, premium, danger }

/// Surface canonique : un bloc de verre, rayon 20, hairline, ombre large et
/// basse. L'API (tons, padding, margin, onTap, radius, shadow) est stable
/// depuis la v2 : seule la matière a changé.
class FaktCard extends StatelessWidget {
  const FaktCard({
    super.key,
    required this.child,
    this.tone = FaktCardTone.neutral,
    this.padding = const EdgeInsets.all(AppSpace.md),
    this.margin,
    this.onTap,
    this.radius = AppRadius.md,
    this.shadow = true,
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
      FaktCardTone.neutral => (theme.glass, null, null),
      FaktCardTone.raised => (theme.surfaceHigh, null, theme.borderStrong),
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

/// En-tête de section : un titre en 600, une action facultative.
///
/// `index` est conservé pour les appels existants mais **n'est plus affiché** :
/// la numérotation `01 / 02` faisait « devoir à rendre » (cf. docs/13).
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

  /// Obsolète : conservé pour compatibilité, jamais rendu.
  final String? index;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: context.faktTitle(size: 16.5)),
              if (subtitle != null) ...[
                const SizedBox(height: 3),
                Text(
                  subtitle!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.mono(size: 12, color: theme.muted),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: AppSpace.sm), trailing!],
      ],
    );
  }
}

/// Ligne de donnée : une tuile, un libellé, une note, un montant.
///
/// C'est la ligne de facture de Fakt en v6 : la tuile colorée dit la catégorie,
/// le montant est composé, et un bloc optionnel (`detail`) porte la mesure ou
/// l'action sous la ligne.
class FaktLine extends StatelessWidget {
  const FaktLine({
    super.key,
    required this.label,
    this.value,
    this.amount,
    this.note,
    this.leading,
    this.trailing,
    this.onTap,
    this.locked = false,
    this.unit = '€',
    this.cents = true,
    this.detail,
  });

  final String label;

  /// Montant déjà écrit (utilisé si `amount` est nul).
  final String? value;

  /// Montant composé : entier gras, centimes et unité en retrait.
  final num? amount;

  /// Affiche les centimes du montant composé (faux pour un total annualisé).
  final bool cents;
  final String? note;
  final Widget? leading;

  /// Bloc aligné à droite, avant le montant (delta, pastille…).
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool locked;
  final String? unit;

  /// Bloc optionnel sous la ligne (mesure, action).
  final Widget? detail;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;

    final right = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (trailing != null) ...[trailing!, const SizedBox(width: 8)],
        if (amount != null)
          FaktMoney(amount!, size: 15, unit: unit, cents: cents)
        else if (value != null)
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: value,
                  style: context.mono(size: 15, weight: FontWeight.w700),
                ),
                if (unit != null)
                  TextSpan(
                    text: ' $unit',
                    style: context.mono(size: 11, color: theme.muted),
                  ),
              ],
            ),
          ),
        if (locked)
          Padding(
            padding: const EdgeInsets.only(left: 7),
            child: Icon(
              Icons.lock_outline_rounded,
              size: 13,
              color: theme.premium,
            ),
          ),
      ],
    );

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: 11)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.mono(size: 13.5, weight: FontWeight.w600),
                    ),
                    if (note != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        note!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.mono(size: 11.5, color: theme.muted),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              right,
            ],
          ),
        ),
        if (detail != null) detail!,
      ],
    );

    if (onTap == null) return content;
    final spoken = amount != null
        ? '$label, ${FaktMoney.plain(amount!, cents: cents, unit: unit ?? '€')}'
        : '$label${value != null ? ', $value ${unit ?? ''}' : ''}';
    return Pressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.xs),
      semanticLabel: spoken,
      child: content,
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
      FaktNoticeTone.info => (theme.sky, Icons.info_outline_rounded),
      FaktNoticeTone.success => (theme.mint, Icons.check_circle_outline_rounded),
      FaktNoticeTone.warning => (theme.amber, Icons.warning_amber_rounded),
      FaktNoticeTone.danger => (theme.coral, Icons.error_outline_rounded),
    };
    return Container(
      padding: const EdgeInsets.all(AppSpace.md),
      decoration: BoxDecoration(
        color: color.withValues(alpha: theme.isDark ? .10 : .07),
        borderRadius: BorderRadius.circular(AppRadius.xs),
        border: Border.all(color: color.withValues(alpha: .24)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon ?? fallbackIcon, color: color, size: 19),
          const SizedBox(width: AppSpace.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null) ...[
                  Text(
                    title!,
                    style: context.mono(
                      size: 13.5,
                      weight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 3),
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

/// Groupe de réglages : un intitulé au-dessus, une surface à séparateurs.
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
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(title, style: context.faktLabel(size: 11)),
        ),
        FaktCard(
          padding: EdgeInsets.zero,
          radius: AppRadius.md,
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.md),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  children[i],
                  if (i != children.length - 1)
                    Divider(
                      indent: 68,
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
// Montants
// ---------------------------------------------------------------------------

enum FaktMoneyTone { plain, positive, negative }

/// Montant composé : signe coloré, entier gras, centimes et unité en retrait.
///
/// C'est la règle de lecture de l'argent dans Fakt : l'information est dans
/// l'entier, la précision dans les centimes, le contexte dans l'unité. Aucun des
/// trois n'a le même poids — c'est tout le système.
class FaktMoney extends StatelessWidget {
  const FaktMoney(
    this.amount, {
    super.key,
    this.size = 15,
    this.unit = '€',
    this.cents = true,
    this.sign = false,
    this.tone = FaktMoneyTone.plain,
    this.color,
  });

  final num amount;
  final double size;
  final String? unit;
  final bool cents;
  final bool sign;
  final FaktMoneyTone tone;
  final Color? color;

  /// `12 345,60 €` — pour les libellés de lecture d'écran et les messages.
  static String plain(num amount, {bool cents = true, String unit = '€'}) {
    final neg = amount < 0;
    final abs = amount.abs();
    var whole = abs.floor();
    var frac = ((abs - whole) * 100).round();
    if (frac == 100) {
      whole += 1;
      frac = 0;
    }
    final buffer = StringBuffer();
    if (neg) buffer.write('−');
    buffer.write(group(whole));
    if (cents) {
      buffer
        ..write(',')
        ..write(frac < 10 ? '0$frac' : '$frac');
    }
    return '$buffer $unit';
  }

  /// Sépare les milliers par une espace fine insécable.
  static String group(int value) {
    final digits = value.abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('\u202F');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final neg = amount < 0;
    final abs = amount.abs();
    var whole = abs.floor();
    var frac = ((abs - whole) * 100).round();
    if (frac == 100) {
      whole += 1;
      frac = 0;
    }

    final base = switch (tone) {
      FaktMoneyTone.positive => theme.mint,
      FaktMoneyTone.negative => theme.coral,
      FaktMoneyTone.plain => color ?? theme.text,
    };
    final soft = color ?? theme.muted;

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        if (sign)
          Text(
            neg ? '−' : '+',
            style: context.mono(
              size: size,
              weight: FontWeight.w700,
              color: neg ? theme.coral : theme.mint,
            ),
          ),
        Text(
          group(whole),
          style: context.mono(
            size: size,
            weight: FontWeight.w700,
            color: base,
            letterSpacing: size * -.045,
          ),
        ),
        if (cents)
          Text(
            ',${frac < 10 ? '0$frac' : '$frac'}',
            style: context.mono(
              size: size * .68,
              weight: FontWeight.w500,
              color: soft,
            ),
          ),
        if (unit != null)
          Padding(
            padding: const EdgeInsets.only(left: 3),
            child: Text(
              unit!,
              style: context.mono(
                size: size * .72,
                weight: FontWeight.w600,
                color: soft,
              ),
            ),
          ),
      ],
    );
  }
}

/// Le chiffre monumental d'un écran : **rouleau de chiffres**.
///
/// Chaque rang est une colonne 0→9 qui tourne jusqu'à sa valeur, de gauche à
/// droite, avec une arrivée très douce. Les centimes et la pastille € sont posés
/// à côté, hors du rouleau : un rouleau de centimes serait du bruit.
///
/// Un seul élément par écran a droit à cette échelle.
class FaktMoneyHero extends StatelessWidget {
  const FaktMoneyHero({
    super.key,
    required this.amount,
    this.size = 92,
    this.unit = '€',
    this.color,
    this.cents = true,
  });

  final num amount;
  final double size;
  final String unit;
  final Color? color;
  final bool cents;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final width = MediaQuery.sizeOf(context).width;
    final scale = width < 340 ? .60 : (width < 380 ? .74 : 1.0);
    final main = size * scale;

    final abs = amount.abs();
    var whole = abs.floor();
    var frac = ((abs - whole) * 100).round();
    if (frac == 100) {
      whole += 1;
      frac = 0;
    }

    final digitStyle = GoogleFonts.manrope(
      color: color ?? theme.text,
      fontSize: main,
      height: 1,
      fontWeight: FontWeight.w200,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return Semantics(
      container: true,
      label: FaktMoney.plain(amount, cents: cents, unit: unit),
      child: ExcludeSemantics(
        // Alignement en haut, comme la maquette : centimes et pastille sont
        // posés en exposant du chiffre, pas sur sa ligne de base.
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (amount < 0)
              Padding(
                padding: EdgeInsets.only(top: main * .06),
                child: Text(
                  '−',
                  style: digitStyle.copyWith(
                    fontSize: main * .55,
                    color: theme.coral,
                  ),
                ),
              ),
            _DigitReel(
              text: FaktMoney.group(whole),
              style: digitStyle,
              cell: main,
            ),
            if (cents)
              Padding(
                padding: EdgeInsets.only(left: main * .05, top: main * .16),
                child: Text(
                  ',${frac < 10 ? '0$frac' : '$frac'}',
                  style: GoogleFonts.manrope(
                    color: theme.muted,
                    fontSize: main * .28,
                    height: 1,
                    fontWeight: FontWeight.w500,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            Padding(
              padding: EdgeInsets.only(left: main * .09, top: main * .18),
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: main * .1,
                  vertical: main * .05,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  color: theme.primary.withValues(
                    alpha: theme.isDark ? .14 : .10,
                  ),
                ),
                child: Text(
                  unit,
                  style: GoogleFonts.manrope(
                    color: theme.primary,
                    fontSize: main * .16,
                    height: 1,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Une ligne de rouleau : un chiffre par colonne, qui tourne jusqu'à sa valeur.
class _DigitReel extends StatefulWidget {
  const _DigitReel({
    required this.text,
    required this.style,
    required this.cell,
  });

  final String text;
  final TextStyle style;
  final double cell;

  @override
  State<_DigitReel> createState() => _DigitReelState();
}

class _DigitReelState extends State<_DigitReel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: AppMotion.reelDuration,
  );

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (context.faktReduceMotion) {
      _c.value = 1;
    } else {
      _c.forward();
    }
  }

  @override
  void didUpdateWidget(covariant _DigitReel old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text && !context.faktReduceMotion) {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chars = widget.text.split('');
    final digits = chars.where((c) => int.tryParse(c) != null).length;

    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final children = <Widget>[];
        var reelIndex = 0;
        for (final char in chars) {
          final digit = int.tryParse(char);
          if (digit == null) {
            children.add(
              SizedBox(
                width: widget.cell * .26,
                child: Text(char, style: widget.style, maxLines: 1),
              ),
            );
            continue;
          }
          // Décalage par colonne : la gauche part d'abord, comme un compteur.
          final span = digits < 2 ? 0.0 : .58 / (digits - 1);
          final start = (reelIndex * span).clamp(0.0, .5);
          final local = ((_c.value - start) / (1 - start)).clamp(0.0, 1.0);
          final eased = AppMotion.reel.transform(local);
          // Le cylindre défile de la cellule 0 jusqu'à la cellule 10 + chiffre
          // (un tour complet, puis l'arrêt sur le chiffre visé).
          final offset = eased * (10 + digit) * widget.cell;
          children.add(
            SizedBox(
              width: widget.cell * .62,
              height: widget.cell,
              child: ClipRect(
                child: OverflowBox(
                  alignment: Alignment.topCenter,
                  minHeight: 0,
                  maxHeight: double.infinity,
                  child: Transform.translate(
                    offset: Offset(0, -offset),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var n = 0; n <= 19; n++)
                          SizedBox(
                            height: widget.cell,
                            child: Text(
                              '${n % 10}',
                              style: widget.style,
                              maxLines: 1,
                              textAlign: TextAlign.center,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
          reelIndex++;
        }
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Premium
// ---------------------------------------------------------------------------

/// Pastille Premium — l'ambre, jamais employé hors monétisation.
class PremiumBadge extends StatelessWidget {
  const PremiumBadge({
    super.key,
    this.label = 'Premium',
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
        horizontal: compact ? 8 : 10,
        vertical: compact ? 4 : 5,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: theme.premium.withValues(alpha: .40)),
        color: theme.premium.withValues(alpha: theme.isDark ? .10 : .06),
        boxShadow: glow ? AppShadows.glow(theme.premium) : null,
      ),
      child: Text(
        label,
        style: context.mono(
          size: compact ? 10 : 10.5,
          weight: FontWeight.w700,
          color: theme.premium,
          height: 1,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Petites pièces
// ---------------------------------------------------------------------------

/// Tuile d'icône colorée : le repère d'une catégorie, partout la même teinte.
///
/// Dégradé de la teinte vers sa version dense, icône contrastée, halo coloré
/// sous la tuile.
class FaktIconTile extends StatelessWidget {
  const FaktIconTile({
    super.key,
    required this.icon,
    required this.hue,
    this.size = 40,
  });

  final IconData icon;
  final Color hue;
  final double size;

  @override
  Widget build(BuildContext context) {
    final ink = hue.computeLuminance() > .55
        ? const Color(0xFF08110D)
        : Colors.white;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * .35),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(hue, Colors.white, .12)!,
            Color.lerp(hue, Colors.black, .28)!,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: hue.withValues(alpha: .28),
            blurRadius: size * .5,
            offset: Offset(0, size * .2),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: size * .48, color: ink),
    );
  }
}

enum FaktChipTone { trend, ghost, neutral }

/// Pastille d'information : une tendance (`+12,4 %`), un état, une période.
/// Pilule, jamais un rectangle.
class FaktChip extends StatelessWidget {
  const FaktChip({
    super.key,
    required this.label,
    this.tone = FaktChipTone.ghost,
    this.icon,
    this.dot,
    this.leading,
  });

  final String label;
  final FaktChipTone tone;
  final IconData? icon;
  final Color? dot;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final (bg, fg, edge) = switch (tone) {
      FaktChipTone.trend => (
        theme.primary.withValues(alpha: theme.isDark ? .14 : .10),
        theme.primary,
        null,
      ),
      FaktChipTone.ghost => (null, theme.textSoft, theme.border),
      FaktChipTone.neutral => (theme.surfaceHigh, theme.textSoft, null),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: edge == null ? null : Border.all(color: edge),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 5)],
          if (dot != null)
            Container(
              width: 5,
              height: 5,
              margin: const EdgeInsets.only(right: 6),
              decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
            ),
          if (icon != null) ...[
            Icon(icon, size: 12, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: context.mono(size: 12, weight: FontWeight.w600, color: fg),
          ),
        ],
      ),
    );
  }
}

/// Écart signé (`+6 %`, `−4 %`) : corail vers le haut, menthe vers le bas.
class FaktDelta extends StatelessWidget {
  const FaktDelta({super.key, required this.label, required this.up});

  final String label;
  final bool up;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final color = up ? theme.coral : theme.mint;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: theme.isDark ? .14 : .10),
        borderRadius: BorderRadius.circular(AppRadius.xs * .55),
      ),
      child: Text(
        label,
        style: context.mono(size: 11, weight: FontWeight.w700, color: color),
      ),
    );
  }
}

/// Repère chiffré d'un écran : un chiffre en 700, un libellé en dessous.
class FaktRepTile extends StatelessWidget {
  const FaktRepTile({
    super.key,
    required this.value,
    required this.label,
    this.tone,
  });

  final String value;
  final String label;
  final Color? tone;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
      decoration: BoxDecoration(
        color: theme.glass,
        borderRadius: BorderRadius.circular(AppRadius.xs),
        border: Border.all(color: theme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.mono(
              size: 18,
              weight: FontWeight.w700,
              color: tone ?? theme.text,
              letterSpacing: -.6,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 2,
            style: context.mono(size: 11, color: theme.muted, height: 1.3),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Actions
// ---------------------------------------------------------------------------

enum FaktButtonTone { primary, premium, danger, secondary, ghost }

/// Bouton Fakt : pilule, libellé en 600, dégradé pour l'action principale.
///
/// Pas d'ombre dure, pas de capitales : la forme est pleine et le dégradé est
/// réservé au geste qui engage l'utilisateur. Le secondaire se contente d'un
/// filet, le fantôme d'un texte. Même interaction partout ([Pressable]).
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
    final radius = BorderRadius.circular(AppRadius.md);

    final (gradient, foreground, border, glow) = switch (tone) {
      FaktButtonTone.primary => (
        AppGradients.action(theme),
        theme.onPrimary,
        null,
        theme.primary,
      ),
      FaktButtonTone.premium => (
        LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(theme.premium, Colors.white, .34)!,
            theme.premium,
          ],
        ),
        theme.isDark ? const Color(0xFF2A1F0B) : Colors.white,
        null,
        theme.premium,
      ),
      FaktButtonTone.danger => (
        LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [theme.coral, Color.lerp(theme.coral, Colors.black, .18)!],
        ),
        Colors.white,
        null,
        theme.coral,
      ),
      FaktButtonTone.secondary => (null, theme.text, theme.borderStrong, null),
      FaktButtonTone.ghost => (null, theme.textSoft, null, null),
    };

    final content = Container(
      height: 52,
      width: expand ? double.infinity : null,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.md),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: gradient != null
            ? null
            : (tone == FaktButtonTone.ghost
                  ? Colors.transparent
                  : (enabled ? null : theme.surfaceTop)),
        gradient: enabled ? gradient : null,
        borderRadius: radius,
        border: border == null
            ? null
            : Border.all(color: enabled ? border : theme.border),
        boxShadow: glow == null || !enabled
            ? null
            : AppShadows.glow(glow.withValues(alpha: .30)),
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
                  Icon(
                    icon,
                    size: 17,
                    color: enabled ? foreground : theme.muted,
                  ),
                  const SizedBox(width: AppSpace.xs),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: context.mono(
                      size: 14.5,
                      weight: FontWeight.w600,
                      color: enabled ? foreground : theme.muted,
                      letterSpacing: -.2,
                    ),
                  ),
                ),
              ],
            ),
    );

    return Pressable(
      onTap: enabled ? onPressed : null,
      scale: .975,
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
