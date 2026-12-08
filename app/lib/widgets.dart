import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'theme.dart';

/// Remplace l'écran sombre muet de Flutter quand un widget plante.
class ErrorPanel extends StatelessWidget {
  const ErrorPanel({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: AppColors.background,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: Text(
              'Oups, cet écran a rencontré un problème.\n\n'
              '${message.length > 400 ? message.substring(0, 400) : message}',
              style: const TextStyle(color: AppColors.text, fontSize: 13, height: 1.4),
            ),
          ),
        ),
      ),
    );
  }
}

/// Logo MyFakt (mascotte).
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 72});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * .24),
      child: Image.asset(
        'assets/icon/app_icon.png',
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stack) => Container(
          width: size,
          height: size,
          color: AppColors.green,
          alignment: Alignment.center,
          child: Text(
            '€',
            style: TextStyle(fontSize: size * .5, color: AppColors.background, fontWeight: FontWeight.w800),
          ),
        ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 6),
      child: Text(text.toUpperCase(), style: AppType.label()),
    );
  }
}

/// Message centré (vide, erreur…) avec action facultative.
class MessageView extends StatelessWidget {
  const MessageView({super.key, required this.icon, required this.title, this.body, this.actionLabel, this.onAction});

  final IconData icon;
  final String title;
  final String? body;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 44, color: AppColors.green),
            const SizedBox(height: 16),
            Text(title, textAlign: TextAlign.center, style: AppType.display(26, weight: 400, height: 1.1)),
            if (body != null) ...[
              const SizedBox(height: 8),
              Text(
                body!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted, height: 1.4),
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 22),
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

Future<void> openLink(BuildContext context, String url) async {
  final uri = Uri.tryParse(url);
  final ok = uri != null && await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Impossible d’ouvrir le lien.')));
  }
}

void showError(BuildContext context, Object error) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(friendlyError(error))));
}

/// Message lisible pour les erreurs les plus courantes.
String friendlyError(Object error) {
  final text = error.toString();
  if (text.contains('SocketException') || text.contains('Failed host lookup')) {
    return 'Pas de connexion internet.';
  }
  if (text.contains('Token has expired') || text.contains('otp_expired') || text.contains('invalid')) {
    return 'Code invalide ou expiré. Demande un nouveau code.';
  }
  if (text.contains('rate limit') || text.contains('over_email_send_rate_limit')) {
    return 'Trop de demandes. Patiente une minute et réessaie.';
  }
  return text.replaceFirst('Exception: ', '');
}

// ─────────────────────────── Effets « Rayons X » ───────────────────────────

bool reduceMotion(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// Fond d'aurore : trois halos verts qui dérivent lentement derrière l'écran.
class Aurora extends StatefulWidget {
  const Aurora({super.key, required this.child, this.intensity = 1});

  final Widget child;
  final double intensity;

  @override
  State<Aurora> createState() => _AuroraState();
}

class _AuroraState extends State<Aurora> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 24));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: AppColors.background),
        RepaintBoundary(
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) => CustomPaint(painter: _AuroraPainter(_c.value, widget.intensity)),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _AuroraPainter extends CustomPainter {
  _AuroraPainter(this.t, this.k);

  final double t;
  final double k;

  @override
  void paint(Canvas canvas, Size size) {
    final a = t * 2 * math.pi;
    void blob(Offset c, double r, Color color) {
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: c, radius: r));
      canvas.drawCircle(c, r, paint);
    }

    final w = size.width, h = size.height;
    blob(
      Offset(w * (.1 + .12 * math.sin(a)), h * (.02 + .06 * math.cos(a))),
      w * 1.0,
      AppColors.green.withValues(alpha: .20 * k),
    );
    blob(
      Offset(w * (1.0 - .15 * math.cos(a * 2)), h * (.38 + .08 * math.sin(a))),
      w * .85,
      AppColors.teal.withValues(alpha: .12 * k),
    );
    blob(
      Offset(w * (.4 + .2 * math.sin(a + 1)), h * (1.05 - .05 * math.cos(a))),
      w * .9,
      AppColors.lime.withValues(alpha: .08 * k),
    );
  }

  @override
  bool shouldRepaint(_AuroraPainter old) => old.t != t || old.k != k;
}

/// Petit libellé mono précédé d'un point lumineux.
class Kicker extends StatelessWidget {
  const Kicker(this.text, {super.key, this.color = AppColors.green});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: color, blurRadius: 10)],
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(text.toUpperCase(), style: AppType.label(color: color)),
        ),
      ],
    );
  }
}

/// Un chiffre qui défile jusqu'à sa valeur (affiche la valeur finale si le mouvement est réduit).
class CountUp extends StatelessWidget {
  const CountUp({
    super.key,
    required this.value,
    required this.format,
    required this.style,
    this.duration = const Duration(milliseconds: 1600),
  });

  final double value;
  final String Function(double) format;
  final TextStyle style;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    if (reduceMotion(context)) return Text(format(value), style: style);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: duration,
      curve: Curves.easeOutExpo,
      builder: (context, v, _) => Text(format(v), style: style),
    );
  }
}

/// Apparition en fondu + glissement, avec un délai pour enchaîner les blocs.
class Reveal extends StatelessWidget {
  const Reveal({super.key, required this.child, this.delay = 0});

  final Widget child;
  final int delay;

  @override
  Widget build(BuildContext context) {
    if (reduceMotion(context)) return child;
    final total = 700 + delay;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      builder: (context, v, child) {
        final p = ((v * total - delay) / 700).clamp(0.0, 1.0);
        final e = Curves.easeOutCubic.transform(p);
        return Opacity(
          opacity: e,
          child: Transform.translate(offset: Offset(0, 24 * (1 - e)), child: child),
        );
      },
      child: child,
    );
  }
}

/// Ligne de relevé : libellé · · · · · valeur.
class LeaderRow extends StatelessWidget {
  const LeaderRow({
    super.key,
    required this.label,
    required this.value,
    this.valueColor = AppColors.text,
    this.dark = true,
  });

  final String label;
  final String value;
  final Color valueColor;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final ink = dark ? AppColors.muted : AppColors.paperInk;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: LayoutBuilder(
        builder: (context, box) => Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // Le libellé prend la place dont il a besoin (60 % max) ; les pointillés remplissent le reste.
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: box.maxWidth * .6),
              child: Text(label, style: TextStyle(color: ink, fontSize: 14)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: CustomPaint(size: const Size.fromHeight(1.5), painter: _DotsPainter(ink.withValues(alpha: .35))),
              ),
            ),
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: box.maxWidth * .45),
              child: Text(
                value,
                textAlign: TextAlign.right,
                style: AppType.data(color: dark ? valueColor : AppColors.paperInk),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DotsPainter extends CustomPainter {
  _DotsPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color;
    for (double x = 0; x < size.width; x += 5) {
      canvas.drawCircle(Offset(x, size.height / 2), .9, p);
    }
  }

  @override
  bool shouldRepaint(_DotsPainter old) => old.color != color;
}

/// Cadre de scan : coins lumineux + laser qui balaie l'enfant en boucle.
class ScanFrame extends StatefulWidget {
  const ScanFrame({super.key, required this.child, this.active = true, this.radius = 18, this.color = AppColors.green});

  final Widget child;
  final bool active;
  final double radius;
  final Color color;

  @override
  State<ScanFrame> createState() => _ScanFrameState();
}

class _ScanFrameState extends State<ScanFrame> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200));

  void _sync() {
    final run = widget.active && !reduceMotion(context);
    if (run && !_c.isAnimating) _c.repeat(reverse: true);
    if (!run && _c.isAnimating) _c.stop();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(ScanFrame old) {
    super.didUpdateWidget(old);
    _sync();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final showLaser = widget.active && !reduceMotion(context);
    return Stack(
      children: [
        ClipRRect(borderRadius: BorderRadius.circular(widget.radius), child: widget.child),
        Positioned.fill(
          child: IgnorePointer(child: CustomPaint(painter: _CornersPainter(widget.color))),
        ),
        if (showLaser)
          Positioned.fill(
            child: IgnorePointer(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(widget.radius),
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (context, _) => CustomPaint(
                    painter: _LaserPainter(
                      Curves.easeInOutSine.transform(_c.value),
                      _c.status == AnimationStatus.reverse,
                      widget.color,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _CornersPainter extends CustomPainter {
  _CornersPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const l = 22.0, i = 8.0;
    final w = size.width, h = size.height;
    canvas.drawPath(
      Path()
        ..moveTo(i, i + l)
        ..lineTo(i, i)
        ..lineTo(i + l, i),
      p,
    );
    canvas.drawPath(
      Path()
        ..moveTo(w - i - l, i)
        ..lineTo(w - i, i)
        ..lineTo(w - i, i + l),
      p,
    );
    canvas.drawPath(
      Path()
        ..moveTo(i, h - i - l)
        ..lineTo(i, h - i)
        ..lineTo(i + l, h - i),
      p,
    );
    canvas.drawPath(
      Path()
        ..moveTo(w - i - l, h - i)
        ..lineTo(w - i, h - i)
        ..lineTo(w - i, h - i - l),
      p,
    );
  }

  @override
  bool shouldRepaint(_CornersPainter old) => old.color != color;
}

class _LaserPainter extends CustomPainter {
  _LaserPainter(this.t, this.up, this.color);

  final double t;
  final bool up;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height * t;
    const trail = 90.0;
    final from = up ? y + trail : y - trail;
    final rect = Rect.fromLTRB(0, math.min(y, from), size.width, math.max(y, from));
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: up ? Alignment.bottomCenter : Alignment.topCenter,
          end: up ? Alignment.topCenter : Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0), color.withValues(alpha: .28)],
        ).createShader(rect),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, y - 1, size.width, 2),
      Paint()
        ..color = color
        ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 6),
    );
  }

  @override
  bool shouldRepaint(_LaserPainter old) => old.t != t || old.up != up;
}
