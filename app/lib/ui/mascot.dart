import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../config.dart';
import '../services/bill_service.dart';
import '../services/store_platform.dart';
import '../theme.dart';
import '../widgets.dart';
import 'app_icons.dart';
import 'fete.dart';
import 'liquid_glass.dart';
import 'motion.dart';

/// Humeur de la mascotte : elle réagit à ce qui se passe à l'écran.
enum MascotMood { happy, sad, searching, celebrate, sleepy, ok }

/// Verre 3D calculé sur le GPU avec repli sur les six poses PNG.
class Mascot extends StatefulWidget {
  const Mascot({super.key, this.mood = MascotMood.happy, this.size = 120});

  final MascotMood mood;
  final double size;

  @override
  State<Mascot> createState() => _MascotState();
}

class _MascotState extends State<Mascot> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat();

  static Future<ui.FragmentProgram?>? _program;
  ui.FragmentShader? _shader;
  @override
  void initState() {
    super.initState();
    _program ??= ui.FragmentProgram.fromAsset(
      'shaders/fakto.frag',
    ).then<ui.FragmentProgram?>((p) => p).catchError((_) => null);
    _program!.then((program) {
      if (mounted && program != null) {
        setState(() => _shader = program.fragmentShader());
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.stop();
      _c.value = .25;
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _shader?.dispose();
    _c.dispose();
    super.dispose();
  }

  Color get _glow => switch (widget.mood) {
    MascotMood.happy => AppColors.green,
    MascotMood.sad => const Color(0xFF64748B),
    MascotMood.searching => AppColors.cyan,
    MascotMood.celebrate => AppColors.gold,
    MascotMood.sleepy => const Color(0xFF818CF8),
    MascotMood.ok => AppColors.green,
  };

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return RepaintBoundary(
      child: Semantics(
        label: 'Mascotte MyFakt',
        child: SizedBox(
          width: s * 1.7,
          height: s * 1.55,
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final t = _c.value;
              final wave = math.sin(t * 2 * math.pi);
              var dx = 0.0, dy = 0.0, angle = 0.0, scaleX = 1.0, scaleY = 1.0;
              switch (widget.mood) {
                case MascotMood.happy:
                  dy = -wave * s * .05;
                  angle = math.sin(t * 4 * math.pi) * .05;
                case MascotMood.sad:
                  dy = s * .04 + wave * s * .012;
                  angle = -.1 + wave * .015;
                  scaleY = .97;
                case MascotMood.searching:
                  dx = wave * s * .09;
                  angle = wave * .07;
                case MascotMood.celebrate:
                  final p = (t * 2) % 1; // deux sauts par boucle
                  dy = -4 * p * (1 - p) * s * .2;
                  final land = p < .12 ? 1 - p / .12 : (p > .9 ? (p - .9) / .1 : 0.0);
                  scaleX = 1 + land * .1;
                  scaleY = 1 - land * .1;
                  angle = math.sin(t * 4 * math.pi) * .06;
                case MascotMood.sleepy:
                  scaleX = 1 + wave * .025;
                  scaleY = 1 - wave * .025;
                  angle = .06;
                case MascotMood.ok:
                  dy = -wave.abs() * s * .03;
                  angle = math.sin(t * 2 * math.pi) * .035;
              }
              final lift = (-dy / (s * .2)).clamp(0.0, 1.0);
              return Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  // Halo coloré selon l'humeur.
                  Container(
                    width: s * 1.5,
                    height: s * 1.5,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          _glow.withValues(alpha: .30 + wave.abs() * .08),
                          _glow.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                  // Ombre au sol : rétrécit quand elle saute.
                  Positioned(
                    bottom: s * .06,
                    child: Container(
                      width: s * (.62 - lift * .25),
                      height: s * .08,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(s),
                        color: Colors.black.withValues(alpha: .45 - lift * .2),
                      ),
                    ),
                  ),
                  Transform.translate(
                    offset: Offset(dx, dy - s * .04),
                    child: Transform.rotate(
                      angle: angle,
                      child: Transform(
                        alignment: Alignment.bottomCenter,
                        transform: Matrix4.diagonal3Values(scaleX, scaleY, 1),
                        child: _shader == null || _habit != null
                            ? _face(s)
                            : CustomPaint(
                                size: Size.square(s * 1.14),
                                painter: _FaktoPainter(_shader!, t, widget.mood),
                              ),
                      ),
                    ),
                  ),
                  ..._extras(s, t, dx, dy),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  /// Pendant les fêtes, Fakto met son bonnet et son écharpe.
  String? get _habit => Fete.actuelle == null
      ? null
      : switch (widget.mood) {
          MascotMood.happy || MascotMood.ok => 'assets/mascot/noel_happy.png',
          MascotMood.celebrate => 'assets/mascot/noel_celebrate.png',
          _ => null,
        };

  Widget _face(double s) {
    // Fakto, la mascotte en verre aurore : une pose par humeur
    // (fond transparent, sa lueur incluse).
    final habit = _habit;
    return Image.asset(
      habit ?? 'assets/mascot/fakto_${widget.mood.name}.png',
      width: habit == null ? s : s * 1.12,
      height: habit == null ? s : s * 1.12,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      gaplessPlayback: true,
      errorBuilder: (context, error, stack) => AppLogo(size: s),
    );
  }

  List<Widget> _extras(double s, double t, double dx, double dy) {
    switch (widget.mood) {
      case MascotMood.happy:
        return [
          for (var i = 0; i < 3; i++)
            _sparkle(
              s,
              Offset(math.cos(i * 2.1 + .4) * s * .68, math.sin(i * 2.1 + .4) * s * .55 - s * .1),
              ((t + i / 3) % 1),
              AppColors.greenLight,
            ),
        ];
      case MascotMood.celebrate:
        return [
          for (var i = 0; i < 6; i++)
            _sparkle(
              s,
              Offset(
                math.cos(i * math.pi / 3 + t * 2 * math.pi * .25) * s * .78,
                math.sin(i * math.pi / 3 + t * 2 * math.pi * .25) * s * .62 + dy * .3,
              ),
              ((t * 2 + i / 6) % 1),
              i.isEven ? AppColors.gold : AppColors.greenLight,
            ),
        ];
      case MascotMood.sad:
      case MascotMood.searching:
      case MascotMood.ok:
        return const [];
      case MascotMood.sleepy:
        return [
          for (var i = 0; i < 3; i++)
            Builder(
              builder: (context) {
                final p = (t + i / 3) % 1;
                return Positioned(
                  left: s * 1.7 / 2 + s * .35 + p * s * .25,
                  top: s * .3 - p * s * .35,
                  child: Opacity(
                    opacity: math.sin(p * math.pi),
                    child: Text(
                      'z',
                      style: TextStyle(
                        fontSize: s * (.14 + p * .1),
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFFC7D2FE),
                      ),
                    ),
                  ),
                );
              },
            ),
        ];
    }
  }

  Widget _sparkle(double s, Offset at, double phase, Color color) {
    final k = math.sin(phase * math.pi);
    return Transform.translate(
      offset: at,
      child: Transform.scale(
        scale: .4 + k * .8,
        child: Opacity(
          opacity: k.clamp(0.0, 1.0),
          child: AppIcon(AppIcons.magic, size: s * .16, color: color, strokeWidth: 2),
        ),
      ),
    );
  }
}

// ─────────────────────────── États vides ───────────────────────────

/// État vide avec la mascotte : jamais un écran muet.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    required this.body,
    this.mood = MascotMood.sleepy,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
    this.mascotSize = 96,
  });

  final String title;
  final String body;
  final MascotMood mood;
  final String? actionLabel;
  final AppIconData? actionIcon;
  final VoidCallback? onAction;
  final double mascotSize;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Reveal(
          child: Mascot(mood: mood, size: mascotSize),
        ),
        const SizedBox(height: 8),
        Reveal(
          index: 1,
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, letterSpacing: -.3),
          ),
        ),
        const SizedBox(height: 8),
        Reveal(
          index: 2,
          child: Text(
            body,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted, height: 1.45, fontSize: 15),
          ),
        ),
        if (actionLabel != null && onAction != null) ...[
          const SizedBox(height: 22),
          Reveal(
            index: 3,
            child: GradientButton(label: actionLabel!, icon: actionIcon, onTap: onAction),
          ),
        ],
      ],
    );
  }
}

// ─────────────────────────── Écrans de panne ───────────────────────────

class _ProblemCopy {
  const _ProblemCopy(this.mood, this.title, this.checks);

  final MascotMood mood;
  final String title;
  final List<String> checks;
}

/// Écran de panne soigné : ce qui s'est passé, quoi vérifier, et toujours
/// une issue (réessayer, revenir, ou écrire au support).
class ProblemView extends StatelessWidget {
  const ProblemView({
    super.key,
    required this.kind,
    this.message,
    this.onRetry,
    this.retryLabel = 'Réessayer',
    this.onBack,
    this.backLabel = 'Retour',
    this.compact = false,
  });

  /// Choisit le bon écran à partir de n'importe quelle erreur.
  factory ProblemView.fromError(
    Object error, {
    Key? key,
    VoidCallback? onRetry,
    VoidCallback? onBack,
    String backLabel = 'Retour',
    bool compact = false,
  }) {
    final kind = problemKindOf(error);
    return ProblemView(
      key: key,
      kind: kind,
      message: error is UserFacingError
          ? error.message
          : (kind == ProblemKind.offline ? null : friendlyError(error)),
      onRetry: kind == ProblemKind.quota ? null : onRetry,
      onBack: onBack,
      backLabel: backLabel,
      compact: compact,
    );
  }

  final ProblemKind kind;
  final String? message;
  final VoidCallback? onRetry;
  final String retryLabel;
  final VoidCallback? onBack;
  final String backLabel;
  final bool compact;

  static _ProblemCopy _copy(ProblemKind kind) => switch (kind) {
        ProblemKind.offline => const _ProblemCopy(MascotMood.sad, 'Pas de connexion', [
            'Le Wi-Fi ou les données mobiles sont activés',
            'Le mode Avion est désactivé',
            'Le réseau fonctionne dans une autre app',
          ]),
        ProblemKind.unreadable => const _ProblemCopy(MascotMood.searching, 'Facture difficile à lire', [
            'La facture est bien à plat, sans pli',
            'La lumière est suffisante, sans reflet',
            'Le montant et le fournisseur sont visibles',
          ]),
        ProblemKind.quota => const _ProblemCopy(MascotMood.sleepy, 'Analyses du mois épuisées', [
            'Tes factures déjà analysées restent consultables',
            'Le compteur repart à zéro le 1er du mois',
          ]),
        ProblemKind.permission =>
          _ProblemCopy(MascotMood.sad, 'Appareil photo bloqué', StorePlatform.current.cameraSteps),
        ProblemKind.server => const _ProblemCopy(MascotMood.sad, 'Petit souci de notre côté', [
            'Ce n’est pas ta faute : nos serveurs ont trébuché',
            'Réessaie dans une minute',
          ]),
        ProblemKind.payment =>
          _ProblemCopy(MascotMood.sad, 'Le paiement n’a pas abouti', StorePlatform.current.paymentChecks),
        ProblemKind.paymentPending => const _ProblemCopy(MascotMood.searching, 'Paiement reçu, activation en cours', [
            'Tu ne seras pas débité une seconde fois',
            'Touche « Restaurer » dans un instant pour activer Premium',
            'Toujours rien ? Écris-nous : on active ton accès à la main',
          ]),
        ProblemKind.generic => _ProblemCopy(MascotMood.sad, 'Oups, ça n’a pas marché', [
            'Ta connexion internet fonctionne',
            StorePlatform.current.appUpToDate,
          ]),
      };

  @override
  Widget build(BuildContext context) {
    final copy = _copy(kind);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Reveal(
          child: Center(
            child: Mascot(mood: copy.mood, size: compact ? 72 : 96),
          ),
        ),
        Reveal(
          index: 1,
          child: Text(
            copy.title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -.3),
          ),
        ),
        if (message != null && message!.trim().isNotEmpty) ...[
          const SizedBox(height: 8),
          Reveal(
            index: 2,
            child: Text(
              message!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted, height: 1.45, fontSize: 15),
            ),
          ),
        ],
        const SizedBox(height: 18),
        Reveal(
          index: 3,
          child: LiquidGlass(
            radius: 22,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            shadow: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'À VÉRIFIER',
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.w800,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 8),
                for (final c in copy.checks)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 1),
                          child: AppIcon(AppIcons.checkCircle, size: 18, color: AppColors.green),
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: Text(c, style: const TextStyle(height: 1.35, fontSize: 14.5))),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        if (onRetry != null)
          Reveal(
            index: 4,
            child: GradientButton(label: retryLabel, icon: AppIcons.refresh, onTap: onRetry),
          ),
        if (onBack != null) ...[
          const SizedBox(height: 10),
          Reveal(
            index: 5,
            child: GlassButton(label: backLabel, icon: AppIcons.back, onTap: onBack),
          ),
        ],
        const SizedBox(height: 6),
        Reveal(
          index: 6,
          child: TextButton.icon(
            onPressed: () => openLink(context, AppConfig.supportUrl),
            icon: const AppIcon(AppIcons.support, size: 18, color: AppColors.green),
            label: const Text(
              'Contacter le support',
              style: TextStyle(color: AppColors.green, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }
}

/// Range une erreur dans une famille de panne.
ProblemKind problemKindOf(Object error) {
  if (error is UserFacingError) return error.kind;
  final text = error.toString();
  if (text.contains('SocketException') ||
      text.contains('Failed host lookup') ||
      text.contains('ClientException') ||
      text.contains('Connection closed') ||
      text.contains('Network is unreachable')) {
    return ProblemKind.offline;
  }
  if (RegExp(r'\b5\d\d\b').hasMatch(text)) return ProblemKind.server;
  return ProblemKind.generic;
}

class _FaktoPainter extends CustomPainter {
  const _FaktoPainter(this.shader, this.phase, this.mood);
  final ui.FragmentShader shader;
  final double phase;
  final MascotMood mood;
  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    shader
      ..setFloat(0, size.width)
      ..setFloat(1, size.height)
      ..setFloat(2, phase * math.pi * 2)
      ..setFloat(3, mood.index.toDouble());
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_FaktoPainter old) => shader != old.shader || phase != old.phase || mood != old.mood;
}
