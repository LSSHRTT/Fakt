import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Marque d'un fournisseur, posée dans une tuile blanche.
///
/// Pourquoi une tuile blanche et pas la couleur de catégorie : les marques sont
/// dessinées pour du blanc (cf. docs/13 §4 ter). La **couleur reste le code de
/// la donnée** — la pastille de catégorie, en coin, porte la teinte ; la tuile
/// porte la source.
///
/// Si le fournisseur est inconnu de [assetFor] (petit opérateur local, nom mal
/// extrait), on retombe sur l'icône de la catégorie : jamais de tuile vide.
class ProviderLogo extends StatelessWidget {
  const ProviderLogo({
    super.key,
    this.providerName,
    this.size = 40,
    this.categoryIcon,
    this.categoryHue,
  });

  /// Nom du fournisseur tel que la base le connaît (`providers.name`).
  final String? providerName;
  final double size;

  /// Repli (et pastille de coin) : l'icône de la catégorie de facture.
  final IconData? categoryIcon;
  final Color? categoryHue;

  /// Marques disponibles dans `assets/logos/`. La clé est une sous-chaîne du nom
  /// normalisé (« BNP Paribas » → `bnpparibas`), donc « EDF bleu ciel » ou
  /// « TotalEnergies - offre fixe » tombent juste aussi.
  static const _brands = <String, String>{
    'edf': 'assets/logos/edf.png',
    'free': 'assets/logos/free.png',
    'sosh': 'assets/logos/sosh.png',
    'maif': 'assets/logos/maif.png',
    'veolia': 'assets/logos/veolia.png',
    'bnp': 'assets/logos/bnpparibas.png',
    'harmonie': 'assets/logos/harmonie.png',
    'orange': 'assets/logos/orange.png',
    'engie': 'assets/logos/engie.png',
    'total': 'assets/logos/totalenergies.png',
  };

  static const _accents = <String, String>{
    'à': 'a',
    'â': 'a',
    'ä': 'a',
    'é': 'e',
    'è': 'e',
    'ê': 'e',
    'ë': 'e',
    'î': 'i',
    'ï': 'i',
    'ô': 'o',
    'ö': 'o',
    'ù': 'u',
    'û': 'u',
    'ü': 'u',
    'ç': 'c',
    'œ': 'oe',
  };

  static String _normalize(String raw) {
    var s = raw.toLowerCase();
    _accents.forEach((from, to) => s = s.replaceAll(from, to));
    return s.replaceAll(RegExp(r'[^a-z0-9]'), '');
  }

  /// Chemin de l'asset pour ce nom de fournisseur, ou `null` si inconnu.
  static String? assetFor(String? name) {
    if (name == null) return null;
    final n = _normalize(name);
    if (n.isEmpty) return null;
    for (final entry in _brands.entries) {
      if (n.contains(entry.key)) return entry.value;
    }
    return null;
  }

  /// Vrai si l'app sait afficher la marque de ce fournisseur.
  static bool hasBrand(String? name) => assetFor(name) != null;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final radius = size * .33;
    final asset = assetFor(providerName);
    final hue = categoryHue ?? theme.muted;

    final tile = Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: theme.isDark
              ? Colors.white.withValues(alpha: .10)
              : theme.border,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: theme.isDark ? .34 : .10),
            blurRadius: size * .45,
            offset: Offset(0, size * .16),
          ),
        ],
      ),
      child: asset == null
          ? _fallback(context, hue)
          : Image.asset(
              asset,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.medium,
              errorBuilder: (context, error, stack) => _fallback(context, hue),
            ),
    );

    if (asset == null || categoryIcon == null) return tile;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          tile,
          Positioned(
            right: -size * .10,
            bottom: -size * .10,
            child: Container(
              width: size * .42,
              height: size * .42,
              decoration: BoxDecoration(
                color: hue,
                shape: BoxShape.circle,
                border: Border.all(color: theme.canvas, width: 2.5),
              ),
              alignment: Alignment.center,
              child: Icon(
                categoryIcon,
                size: size * .24,
                color: hue.computeLuminance() > .55
                    ? const Color(0xFF08110D)
                    : Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _fallback(BuildContext context, Color hue) {
    final initial = (providerName ?? '').trim();
    if (initial.isEmpty) {
      return Container(
        color: hue.withValues(alpha: .16),
        alignment: Alignment.center,
        child: Icon(
          categoryIcon ?? Icons.receipt_long_rounded,
          size: size * .48,
          color: hue.computeLuminance() > .55 ? const Color(0xFF08110D) : hue,
        ),
      );
    }
    return Container(
      color: Colors.white,
      alignment: Alignment.center,
      child: Text(
        initial.substring(0, 1).toUpperCase(),
        style: context.mono(
          size: size * .42,
          weight: FontWeight.w800,
          color: const Color(0xFF0A1410),
          height: 1,
        ),
      ),
    );
  }
}
