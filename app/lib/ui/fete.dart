import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Habillage des fêtes : s'allume et s'éteint tout seul selon la date, du 1er décembre au 6 janvier.
enum Fete {
  noel,
  finAnnee,
  nouvelAn;

  /// Remplacé dans les tests.
  @visibleForTesting
  static DateTime Function() horloge = DateTime.now;

  static Fete? get actuelle => du(horloge());

  static Fete? du(DateTime d) {
    if (d.month == 12) return d.day <= 26 ? noel : finAnnee;
    if (d.month == 1 && d.day <= 6) return nouvelAn;
    return null;
  }

  /// Le grand bonjour change seulement les jours de fête.
  static String? get bonjour {
    final d = horloge();
    if (d.month == 12 && d.day >= 24 && d.day <= 26) return 'Joyeux Noël';
    if (d.month == 1 && d.day <= 6) return 'Bonne année';
    return null;
  }

  /// La petite phrase sous le bonjour, si aucun objectif n'est choisi.
  static String? get phrase => switch (actuelle) {
    noel => 'Et si tu t’offrais une facture en moins ?',
    finAnnee => 'Un dernier tri avant la nouvelle année ?',
    nouvelAn => 'Bonne résolution : ne plus payer trop.',
    null => null,
  };
}

/// Neige légère, entre le ciel et les cartes. Elle suit l'horloge du fond animé : même image, donc
/// pas de calcul en plus, et elle se fige avec lui (défilement, « Réduire les animations »).
class Neige extends StatelessWidget {
  const Neige({super.key, required this.temps});

  /// Secondes écoulées, données par [AuroraBackground].
  final ValueListenable<double> temps;

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _NeigePainter(temps));
}

double _r(int i) {
  final x = math.sin(i * 127.1 + 311.7) * 43758.5453;
  return x - x.floorToDouble();
}

class _Flocon {
  _Flocon(int i) : p = _r(i + 9), x = _r(i + 70), y = _r(i + 40), balance = .5 + _r(i) * .5, phase = i.toDouble() {
    rayon = 1.1 + p * p * 4.2;
    vitesse = 16 + p * 34;
    pinceau = Paint()
      ..color = Colors.white.withValues(alpha: .28 + (1 - p) * .4)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, .4 + p * 1.6);
  }

  /// Proximité : 0 = loin, petit et net ; 1 = près, gros et flou.
  final double p;
  final double x, y, balance, phase;
  late final double rayon, vitesse;
  late final Paint pinceau;
}

class _NeigePainter extends CustomPainter {
  _NeigePainter(this.t) : super(repaint: t);

  final ValueListenable<double> t;
  static final _flocons = List.generate(34, _Flocon.new);

  @override
  void paint(Canvas canvas, Size s) {
    final h = s.height + 40;
    for (final f in _flocons) {
      canvas.drawCircle(
        Offset(
          f.x * s.width + math.sin(t.value * f.balance + f.phase) * (6 + f.p * 12),
          (f.y * h + t.value * f.vitesse) % h - 20,
        ),
        f.rayon,
        f.pinceau,
      );
    }
  }

  @override
  bool shouldRepaint(_NeigePainter old) => old.t != t;
}

/// Neige posée sur le bord haut d'une carte arrondie.
class NeigePosee extends StatelessWidget {
  const NeigePosee({super.key, this.rayon = 30, this.epaisseur = 13, this.graine = 0});

  final double rayon, epaisseur;
  final int graine;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: CustomPaint(size: Size.infinite, painter: _PoseePainter(rayon, epaisseur, graine)),
  );
}

class _PoseePainter extends CustomPainter {
  _PoseePainter(this.r, this.e, this.g);

  final double r, e;
  final int g;

  /// Bord haut de la carte, coins compris : y en fonction de x.
  double _bord(double x, double w) {
    final d = x < r ? r - x : (x > w - r ? x - (w - r) : 0.0);
    return r - math.sqrt(math.max(0, r * r - d * d));
  }

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, x0 = r * .16, x1 = w - r * .16;
    double bosse(double x) => .55 + .45 * math.sin(x * .021 + g) * math.sin(x * .047 + g * 2 + 1);
    double fin(double x) => math.min(1, math.min(x - x0, x1 - x) / 26).clamp(0, 1).toDouble();
    final haut = <Offset>[], bas = <Offset>[];
    for (var x = x0; x <= x1; x += 2) {
      final b = _bord(x, w), f = math.sqrt(fin(x));
      haut.add(Offset(x, b - e * (.35 + .5 * bosse(x)) * f));
      final u = x / 37 + .32 * math.sin(x * .031 + g) + g * .37, c = u % 1, k = _r(u.floor() + g * 7 + 3);
      bas.add(Offset(x, b + e * (.16 + (.12 + .88 * k * k) * math.pow(math.sin(c * math.pi), .7)) * f));
    }
    final p = Path()..moveTo(haut.first.dx, haut.first.dy);
    for (final o in haut.skip(1)) {
      p.lineTo(o.dx, o.dy);
    }
    for (final o in bas.reversed) {
      p.lineTo(o.dx, o.dy);
    }
    p.close();
    canvas.drawPath(
      p.shift(const Offset(0, 3)),
      Paint()
        ..color = const Color(0x66000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawPath(
      p,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Color(0xFFFFFFFF), Color(0xFFEAF7F2), Color(0xFFB9DCD0)],
          stops: const [0, .55, 1],
        ).createShader(Rect.fromLTWH(0, -e, w, r + e)),
    );
    final eclat = Paint()..color = Colors.white;
    for (var i = 0; i < 14; i++) {
      final x = x0 + 20 + _r(i + g) * (x1 - x0 - 40);
      canvas.drawCircle(Offset(x, _bord(x, w) - e * .12 * _r(i + 3)), .7 + _r(i + 5) * .6, eclat);
    }
  }

  @override
  bool shouldRepaint(_PoseePainter old) => old.r != r || old.e != e || old.g != g;
}

/// Petit sapin dessiné, à côté du bonjour.
class Sapin extends StatelessWidget {
  const Sapin({super.key, this.taille = 26});

  final double taille;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: Size(taille * .82, taille), painter: const _SapinPainter()),
  );
}

class _SapinPainter extends CustomPainter {
  const _SapinPainter();

  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * .42, h * .84, w * .16, h * .16), Radius.circular(w * .03)),
      Paint()..color = const Color(0xFF8A5A34),
    );
    final vert = Paint()
      ..shader = const LinearGradient(colors: [Color(0xFF6BFFB4), Color(0xFF12A864)]).createShader(Offset.zero & s)
      ..strokeJoin = StrokeJoin.round;
    for (final (y, d, l) in [(.12, .32, .30), (.30, .32, .40), (.50, .36, .49)]) {
      c.drawPath(
        Path()
          ..moveTo(w * .5, h * y)
          ..lineTo(w * (.5 + l), h * (y + d))
          ..quadraticBezierTo(w * .5, h * (y + d + .07), w * (.5 - l), h * (y + d))
          ..close(),
        vert,
      );
    }
    for (final (x, y, col) in [(.38, .38, 0xFFFF4D5E), (.62, .52, 0xFFFFD65C), (.34, .70, 0xFFFFD65C), (.68, .74, 0xFFFF4D5E), (.5, .62, 0xFFFFFFFF)]) {
      c.drawCircle(Offset(w * x, h * y), w * .055, Paint()..color = Color(col));
    }
    final e = Path();
    for (var i = 0; i < 10; i++) {
      final a = i * math.pi / 5 - math.pi / 2, r = i.isEven ? w * .15 : w * .065;
      final o = Offset(w * .5 + math.cos(a) * r, h * .1 + math.sin(a) * r);
      i == 0 ? e.moveTo(o.dx, o.dy) : e.lineTo(o.dx, o.dy);
    }
    c.drawPath(e..close(), Paint()..color = const Color(0xFFFFD65C));
  }

  @override
  bool shouldRepaint(_SapinPainter old) => false;
}
