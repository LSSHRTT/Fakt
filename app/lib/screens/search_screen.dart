import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide toDouble;

import '../models.dart';
import '../theme.dart';
import '../ui/app_icons.dart';
import '../ui/liquid_glass.dart';
import '../ui/motion.dart';
import '../ui/premium.dart';
import '../widgets.dart';
import 'home_shell.dart' show CategoryBadge;
import 'paywall_screen.dart';

/// Lien utile renvoyé par la recherche (comparateur officiel, carte Arcep…).
class SearchLink {
  const SearchLink(this.label, this.url, this.note);
  final String label, url, note;
}

/// Réponse de l'Edge Function `search-offers`.
class SearchResult {
  const SearchResult({
    required this.headline,
    required this.facts,
    required this.offers,
    required this.total,
    required this.limited,
    required this.links,
    this.reasons = const [],
    this.estimateLabel,
    this.estimateMonthly,
    this.estimateAnnual,
  });

  final String headline;
  final List<String> facts;
  final List<Offer> offers;
  final int total;
  final bool limited;
  final List<SearchLink> links;
  final List<String> reasons;
  final String? estimateLabel;
  final double? estimateMonthly, estimateAnnual;

  /// La « meilleure offre » n'existe que si le serveur l'a désignée (un vrai prix la départage).
  /// Sinon (assurances, gaz : pas de prix publiés) toutes les offres sont listées à égalité.
  Offer? get best => offers.isNotEmpty && offers.first.highlight ? offers.first : null;
  List<Offer> get alternatives => best == null ? offers : offers.sublist(1);

  factory SearchResult.fromJson(Map<String, dynamic> j) {
    final est = j['estimate'] is Map ? Map<String, dynamic>.from(j['estimate'] as Map) : null;
    return SearchResult(
      headline: (j['headline'] as String?) ?? 'Résultats',
      facts: [for (final f in (j['facts'] as List? ?? const [])) f.toString()],
      reasons: [for (final f in (j['reasons'] as List? ?? const [])) f.toString()],
      offers: [
        for (final o in (j['offers'] as List? ?? const []))
          if (o is Map) Offer.fromJson(Map<String, dynamic>.from(o)),
      ],
      total: (j['total'] as num?)?.toInt() ?? 0,
      limited: j['limited'] == true,
      links: [
        for (final l in (j['links'] as List? ?? const []))
          if (l is Map) SearchLink('${l['label']}', '${l['url']}', '${l['note'] ?? ''}'),
      ],
      estimateLabel: est?['label'] as String?,
      estimateMonthly: toDouble(est?['monthly']),
      estimateAnnual: toDouble(est?['annual']),
    );
  }
}

/// Une question, posée seule à l'écran.
class _Question {
  const _Question(this.key, this.title, this.why, this.choices, {this.optional = false});
  final String key, title, why;
  final List<(Object, String, String?)> choices; // valeur, texte, précision
  final bool optional;
}

/// Catégories regroupées par univers, pour que le choix soit immédiat.
const searchGroups = [
  ('Téléphone et internet', [
    ('telecom_mobile', 'Forfait mobile', 'Le meilleur réseau au meilleur prix'),
    ('telecom_internet', 'Box internet', 'Fibre, ADSL, 4G'),
  ]),
  ('Énergie', [
    ('electricite', 'Électricité', 'Toutes les offres de France'),
    ('gaz', 'Gaz', 'Cuisson ou chauffage'),
    ('eau', 'Eau', 'Ta facture estimée'),
  ]),
  ('Assurances', [
    ('assurance_auto', 'Auto', 'Jeune conducteur compris'),
    ('assurance_habitation', 'Habitation', 'Locataire ou propriétaire'),
    ('assurance_sante', 'Mutuelle', 'Pour toi ou ta famille'),
  ]),
];

String labelOf(String category) {
  for (final g in searchGroups) {
    for (final c in g.$2) {
      if (c.$1 == category) return c.$2;
    }
  }
  return category;
}

// Gardé pour les écrans qui listent toutes les catégories à plat.
final searchCategories = [for (final g in searchGroups) for (final c in g.$2) (c.$1, c.$2)];

List<_Question> _questionsFor(String category, Map<String, Object?> a) {
  switch (category) {
    case 'telecom_mobile':
      return const [
        _Question('priority', 'Ce qui compte le plus pour toi ?', 'On classe les forfaits selon ta priorité.', [
          ('value', 'Le meilleur rapport qualité-prix', 'Bon réseau, bon prix : notre conseil'),
          ('network', 'Le meilleur réseau', 'Mesures officielles de l\'Arcep 2026'),
          ('price', 'Le prix le plus bas', 'Peu importe le réseau'),
        ]),
        _Question('data', 'Combien d\'internet par mois ?', 'Pour ne te proposer que des forfaits qui te suffisent.', [
          (20, '20 Go', 'Réseaux sociaux, messages, GPS'),
          (100, '100 Go', 'Vidéos et musique en déplacement'),
          (200, '200 Go', 'Gros usage, partage de connexion'),
          ('unlimited', 'Illimité', 'Je ne veux jamais y penser'),
        ]),
        _Question('budget', 'Un budget maximum ?', 'Facultatif : on cache ce qui le dépasse.', [
          (10, '10 € par mois', null),
          (15, '15 € par mois', null),
          (20, '20 € par mois', null),
          (30, '30 € par mois', null),
        ], optional: true),
      ];
    case 'telecom_internet':
      return const [
        _Question('fibre', 'La fibre arrive chez toi ?', 'Elle change le débit, le prix et les opérateurs possibles.', [
          ('yes', 'Oui', null),
          ('no', 'Non', null),
          ('unknown', 'Je ne sais pas', 'On compare toutes les technologies'),
        ]),
        _Question('priority', 'Ce qui compte le plus pour toi ?', 'On classe les box selon ta priorité.', [
          ('value', 'Le meilleur rapport débit-prix', 'Bon débit, bon prix : notre conseil'),
          ('speed', 'Le débit le plus rapide', 'Télétravail, jeux, grosse famille'),
          ('price', 'Le prix le plus bas', 'Internet, et c\'est tout'),
        ]),
        _Question('tv', 'Tu veux la TV avec ta box ?', 'Sans TV, les box sont souvent moins chères.', [
          ('yes', 'Oui, avec la TV', null),
          ('no', 'Non, internet suffit', 'Je regarde tout en streaming'),
        ]),
        _Question('budget', 'Un budget maximum ?', 'Facultatif : on cache ce qui le dépasse.', [
          (25, '25 € par mois', null),
          (30, '30 € par mois', null),
          (40, '40 € par mois', null),
          (50, '50 € par mois', null),
        ], optional: true),
      ];
    case 'electricite':
      return const [
        _Question('kwh', 'Tu vis dans quoi ?', 'Pour estimer ta consommation par an.', [
          (2500, 'Un studio', 'Environ 2 500 kWh par an'),
          (4500, 'Un appartement', 'Environ 4 500 kWh par an'),
          (8000, 'Une maison', 'Environ 8 000 kWh par an'),
          (14000, 'Un logement chauffé à l\'électricité', 'Environ 14 000 kWh par an'),
        ]),
        _Question('kva', 'La puissance de ton compteur ?', 'Écrite sur ta facture. Dans le doute, choisis 6 kVA.', [
          (3, '3 kVA', null),
          (6, '6 kVA', 'Le plus courant'),
          (9, '9 kVA', null),
          (12, '12 kVA', null),
        ]),
        _Question('option', 'Ton option tarifaire ?', 'Écrite sur ta facture, à côté de la puissance.', [
          ('base', 'Base', 'Le même prix toute la journée'),
          ('hp_hc', 'Heures pleines / heures creuses', 'Moins cher la nuit'),
          ('unknown', 'Je ne sais pas', 'On prend l\'option la plus courante'),
        ]),
        _Question('green', 'Une électricité verte ?', 'Produite par des énergies renouvelables.', [
          ('no', 'Peu importe', 'Le moins cher d\'abord'),
          ('yes', 'Oui, seulement verte', null),
        ]),
      ];
    case 'gaz':
      return const [
        _Question('kwh', 'Le gaz, tu l\'utilises pour ?', 'Le prix de référence dépend de ton usage.', [
          (2000, 'Cuisiner et l\'eau chaude', null),
          (10000, 'Chauffer un appartement', null),
          (17000, 'Chauffer une maison', null),
        ]),
      ];
    case 'assurance_auto':
      return [
        const _Question('young', 'Tu as ton permis depuis moins de 3 ans ?', 'Les jeunes conducteurs ont des offres dédiées.', [
          (true, 'Oui, je suis jeune conducteur', null),
          (false, 'Non', null),
        ]),
        if (a['young'] == true)
          const _Question('aac', 'Tu as fait la conduite accompagnée ?', 'La loi divise alors ta surprime par deux.', [
            (true, 'Oui', null),
            (false, 'Non', null),
          ]),
      ];
    case 'assurance_habitation':
      return const [
        _Question('status', 'Tu es…', 'Les garanties obligatoires ne sont pas les mêmes.', [
          ('tenant', 'Locataire', null),
          ('owner', 'Propriétaire', null),
        ]),
        _Question('home', 'Tu habites…', 'Le prix dépend du type de logement.', [
          ('flat', 'Un appartement', null),
          ('house', 'Une maison', null),
        ]),
      ];
    case 'assurance_sante':
      return const [
        _Question('persons', 'Combien de personnes à couvrir ?', 'Le prix dépend du nombre de personnes.', [
          (1, 'Moi seul·e', null),
          (2, 'Nous deux', null),
          (3, '3 personnes', null),
          (4, '4 personnes ou plus', null),
        ]),
      ];
    case 'eau':
      return const [
        _Question('m3', 'Combien êtes-vous à la maison ?', 'Pour estimer ta consommation d\'eau.', [
          (55, '1 personne', null),
          (90, '2 personnes', null),
          (120, '3 personnes', null),
          (150, '4 personnes ou plus', null),
        ]),
      ];
    default:
      return const [];
  }
}

enum _Step { pick, ask, search, result }

/// « Trouver une offre » : parcours guidé, une question à la fois, puis UNE
/// recommandation claire (les autres options restent repliées).
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, this.initialCategory, this.previewResult});

  final String? initialCategory;

  /// Pour les tests et les captures : affiche directement ce résultat.
  @visibleForTesting
  final SearchResult? previewResult;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  String? _category;
  final Map<String, Object?> _answers = {};
  Map<String, dynamic> _saved = {};
  _Step _step = _Step.pick;
  int _q = 0;
  SearchResult? _result;
  bool _failed = false;

  SupabaseClient get _db => Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    if (widget.initialCategory != null) {
      _category = widget.initialCategory;
      _step = _Step.ask;
    }
    if (widget.previewResult != null) {
      _result = widget.previewResult;
      _step = _Step.result;
    }
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    try {
      final uid = _db.auth.currentUser?.id;
      if (uid == null) return;
      final row = await _db.from('profiles').select('search_profile').eq('id', uid).maybeSingle();
      final sp = row?['search_profile'];
      if (sp is Map && mounted) setState(() => _saved = Map<String, dynamic>.from(sp));
    } catch (_) {
      // Colonne absente ou hors ligne : on part de zéro.
    }
  }

  List<_Question> get _questions => _category == null ? const [] : _questionsFor(_category!, _answers);

  void _pick(String category) {
    final prev = _saved[category];
    setState(() {
      _category = category;
      _answers
        ..clear()
        ..addAll(prev is Map ? Map<String, Object?>.from(prev) : const {});
      _q = 0;
      _step = _Step.ask;
    });
  }

  void _answer(Object? value) {
    final q = _questions[_q];
    HapticFeedback.selectionClick();
    setState(() => _answers[q.key] = value);
    Future<void>.delayed(const Duration(milliseconds: 260), () {
      if (!mounted) return;
      _next();
    });
  }

  void _next() {
    final qs = _questions;
    if (_q + 1 < qs.length) {
      setState(() => _q++);
    } else {
      _run();
    }
  }

  Future<void> _run() async {
    setState(() {
      _step = _Step.search;
      _failed = false;
    });
    final started = DateTime.now();
    SearchResult? r;
    try {
      final res = await _db.functions.invoke('search-offers', body: {'category': _category, 'answers': _answers});
      final data = res.data;
      if (data is Map && data['error'] == null) r = SearchResult.fromJson(Map<String, dynamic>.from(data));
    } catch (_) {}
    // Le radar tourne au moins 1,6 s : le temps de comprendre qu'on compare.
    final wait = const Duration(milliseconds: 1600) - DateTime.now().difference(started);
    if (wait > Duration.zero) await Future<void>.delayed(wait);
    if (!mounted) return;
    if (r != null) successHaptic();
    setState(() {
      _result = r;
      _failed = r == null;
      _step = _Step.result;
    });
  }

  void _back() {
    setState(() {
      switch (_step) {
        case _Step.result:
        case _Step.search:
          _step = _Step.ask;
          _q = 0;
        case _Step.ask:
          if (_q > 0) {
            _q--;
          } else if (widget.initialCategory == null) {
            _step = _Step.pick;
          } else {
            Navigator.of(context).pop();
          }
        case _Step.pick:
          Navigator.of(context).pop();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final qs = _questions;
    final progress = switch (_step) {
      _Step.pick => 0.0,
      _Step.ask => qs.isEmpty ? 0.0 : (_q + 1) / (qs.length + 1),
      _ => 1.0,
    };
    return PopScope(
      canPop: _step == _Step.pick || (widget.initialCategory != null && _step == _Step.ask && _q == 0),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        body: AuroraBackground(
          intensity: .75,
          child: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
                  child: Row(
                    children: [
                      GlassIconButton(icon: AppIcons.back, size: 42, onTap: _back),
                      const SizedBox(width: 14),
                      Expanded(
                        child: _step == _Step.pick
                            ? const Text('Trouver une offre', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800))
                            : _ProgressLine(value: progress),
                      ),
                      if (_step != _Step.pick && _category != null) ...[
                        const SizedBox(width: 14),
                        CategoryBadge(category: _category!, size: 34),
                      ],
                    ],
                  ),
                ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 520),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: SlideTransition(
                        position: Tween(begin: const Offset(.08, 0), end: Offset.zero).animate(anim),
                        child: ScaleTransition(scale: Tween(begin: .97, end: 1.0).animate(anim), child: child),
                      ),
                    ),
                    child: switch (_step) {
                      _Step.pick => _CategoryPicker(key: const ValueKey('pick'), onPick: _pick),
                      _Step.ask => qs.isEmpty
                          ? const SizedBox.shrink()
                          : _QuestionView(
                              key: ValueKey('q$_category$_q'),
                              question: qs[_q],
                              selected: _answers[qs[_q].key],
                              onAnswer: _answer,
                              onSkip: qs[_q].optional ? () {
                                setState(() => _answers.remove(qs[_q].key));
                                _next();
                              } : null,
                            ),
                      _Step.search => _Searching(key: const ValueKey('search'), category: _category!),
                      _Step.result => _failed || _result == null
                          ? _Failed(key: const ValueKey('fail'), onRetry: _run)
                          : _ResultView(key: ValueKey('r$_category'), result: _result!, onRestart: () => setState(() {
                                _step = _Step.ask;
                                _q = 0;
                              })),
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProgressLine extends StatelessWidget {
  const _ProgressLine({required this.value});
  final double value;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: Container(
        height: 6,
        color: Colors.white.withValues(alpha: .08),
        alignment: Alignment.centerLeft,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: value),
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeOutCubic,
          builder: (context, v, _) => FractionallySizedBox(
            widthFactor: v.clamp(0.02, 1.0),
            child: Container(decoration: const BoxDecoration(gradient: AppGradients.primary)),
          ),
        ),
      ),
    );
  }
}

// ───────────────────────────── Choix de la catégorie ─────────────────────────────

class _CategoryPicker extends StatelessWidget {
  const _CategoryPicker({super.key, required this.onPick});

  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    var i = 0;
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 36),
      children: [
        const FocusIn(
          child: Text('Tu veux payer moins cher quoi ?',
              style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: -1, height: 1.1)),
        ),
        const SizedBox(height: 8),
        const FocusIn(
          delay: Duration(milliseconds: 80),
          child: Text('Quelques questions, et on te montre la meilleure offre.',
              style: TextStyle(color: AppColors.muted, fontSize: 15)),
        ),
        for (final g in searchGroups) ...[
          const SizedBox(height: 26),
          Reveal(index: i++, child: SectionTitle(g.$1)),
          LayoutBuilder(
            builder: (context, box) {
              final w = (box.maxWidth - 12) / 2;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final c in g.$2)
                    Reveal(
                      index: i++,
                      child: SizedBox(width: w, child: _CategoryTile(category: c.$1, label: c.$2, tagline: c.$3, onTap: () => onPick(c.$1))),
                    ),
                ],
              );
            },
          ),
        ],
      ],
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({required this.category, required this.label, required this.tagline, required this.onTap});

  final String category, label, tagline;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      scale: .94,
      child: LiquidGlass(
        radius: 24,
        shadow: false,
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CategoryBadge(category: category, size: 46),
            const SizedBox(height: 14),
            Text(label, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16.5, letterSpacing: -.3)),
            const SizedBox(height: 2),
            Text(tagline, maxLines: 2, style: const TextStyle(color: AppColors.muted, fontSize: 12.5, height: 1.25)),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────────── Une question ─────────────────────────────

class _QuestionView extends StatelessWidget {
  const _QuestionView({super.key, required this.question, required this.selected, required this.onAnswer, this.onSkip});

  final _Question question;
  final Object? selected;
  final ValueChanged<Object?> onAnswer;
  final VoidCallback? onSkip;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 36),
      children: [
        FocusIn(
          child: Text(question.title,
              style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: -1, height: 1.1)),
        ),
        const SizedBox(height: 8),
        FocusIn(
          delay: const Duration(milliseconds: 70),
          child: Text(question.why, style: const TextStyle(color: AppColors.muted, fontSize: 15, height: 1.35)),
        ),
        const SizedBox(height: 26),
        for (final (i, c) in question.choices.indexed)
          Reveal(
            index: i + 1,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _ChoiceCard(
                text: c.$2,
                detail: c.$3,
                selected: selected == c.$1,
                onTap: () => onAnswer(c.$1),
              ),
            ),
          ),
        if (onSkip != null)
          Center(
            child: TextButton(
              onPressed: onSkip,
              child: const Text('Passer', style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700)),
            ),
          ),
      ],
    );
  }
}

class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({required this.text, required this.selected, required this.onTap, this.detail});

  final String text;
  final String? detail;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      haptic: false,
      scale: .96,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          color: selected ? AppColors.green.withValues(alpha: .16) : Colors.white.withValues(alpha: .06),
          border: Border.all(
            color: selected ? AppColors.greenLight : Colors.white.withValues(alpha: .12),
            width: selected ? 1.6 : 1,
          ),
          boxShadow: selected
              ? [BoxShadow(color: AppColors.green.withValues(alpha: .25), blurRadius: 22, offset: const Offset(0, 8))]
              : const [],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, letterSpacing: -.2)),
                  if (detail != null) ...[
                    const SizedBox(height: 3),
                    Text(detail!, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                  ],
                ],
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: selected ? AppGradients.primary : null,
                border: selected ? null : Border.all(color: Colors.white.withValues(alpha: .25), width: 1.5),
              ),
              alignment: Alignment.center,
              child: AnimatedScale(
                scale: selected ? 1 : 0,
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutBack,
                child: const AppIcon(AppIcons.check, size: 15, color: AppColors.background),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────────── Recherche en cours ─────────────────────────────

class _Searching extends StatefulWidget {
  const _Searching({super.key, required this.category});
  final String category;

  @override
  State<_Searching> createState() => _SearchingState();
}

class _SearchingState extends State<_Searching> {
  int _i = 0;
  Timer? _t;

  List<String> get _lines => switch (widget.category) {
        'telecom_mobile' => const ['On relève les prix des opérateurs…', 'On compare la qualité des réseaux…', 'On garde le meilleur choix…'],
        'electricite' => const ['On lit toutes les offres du comparateur officiel…', 'On calcule ton prix à l\'année…', 'On garde la moins chère…'],
        'gaz' => const ['On lit les grilles des fournisseurs…', 'On calcule ton prix à l\'année…', 'On garde la moins chère…'],
        'telecom_internet' => const ['On relève les prix des box…', 'On compare débit et options…', 'On garde le meilleur choix…'],
        _ => const ['On regarde les offres du marché…', 'On adapte à ton profil…', 'On prépare ta recommandation…'],
      };

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(milliseconds: 650), (_) {
      if (mounted) setState(() => _i = (_i + 1) % _lines.length);
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const RadarLoader(size: 200),
          const SizedBox(height: 30),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: Text(_lines[_i],
                key: ValueKey(_i),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.text)),
          ),
        ],
      ),
    );
  }
}

class _Failed extends StatelessWidget {
  const _Failed({super.key, required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('La recherche n\'a pas abouti.', textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
          const SizedBox(height: 6),
          const Text('Vérifie ta connexion et réessaie.', style: TextStyle(color: AppColors.muted)),
          const SizedBox(height: 16),
          TextButton(onPressed: onRetry, child: const Text('Réessayer')),
        ]),
      ),
    );
  }
}

// ───────────────────────────── Résultat : UNE recommandation ─────────────────────────────

class _ResultView extends StatefulWidget {
  const _ResultView({super.key, required this.result, required this.onRestart});

  final SearchResult result;
  final VoidCallback onRestart;

  @override
  State<_ResultView> createState() => _ResultViewState();
}

class _ResultViewState extends State<_ResultView> {
  bool _more = false;

  @override
  Widget build(BuildContext context) {
    final r = widget.result;
    final best = r.best;
    final alts = r.alternatives;
    final hidden = r.total - r.offers.length;
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
      children: [
        FocusIn(
          child: Text(r.headline, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: -1, height: 1.1)),
        ),
        const SizedBox(height: 18),
        if (r.estimateAnnual != null) ...[
          FocusIn(delay: const Duration(milliseconds: 80), child: _EstimateCard(result: r)),
          const SizedBox(height: 14),
        ],
        if (best != null)
          FocusIn(delay: const Duration(milliseconds: 160), child: _BestCard(offer: best, reasons: r.reasons)),
        // Pas de meilleure offre désignée (aucun prix public) : la liste s'affiche directement.
        if (best == null && alts.isNotEmpty) ...[
          for (final (i, o) in alts.indexed) Reveal(index: i, child: SearchOfferTile(offer: o)),
          if (r.limited) _PremiumMore(hidden: hidden),
        ],
        if (best != null && (alts.isNotEmpty || hidden > 0)) ...[
          const SizedBox(height: 18),
          Pressable(
            onTap: () => setState(() => _more = !_more),
            scale: .97,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(_more ? 'Masquer les autres options' : 'Voir ${alts.length} autre${alts.length > 1 ? 's' : ''} option${alts.length > 1 ? 's' : ''}',
                    style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.greenLight)),
                const SizedBox(width: 6),
                AnimatedRotation(
                  turns: _more ? .25 : 0,
                  duration: const Duration(milliseconds: 250),
                  child: const AppIcon(AppIcons.chevron, size: 16, color: AppColors.greenLight),
                ),
              ],
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 420),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: !_more
                ? const SizedBox(width: double.infinity)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 14),
                      for (final (i, o) in alts.indexed) Reveal(index: i, child: SearchOfferTile(offer: o)),
                      if (r.limited) _PremiumMore(hidden: hidden),
                    ],
                  ),
          ),
        ],
        if (r.facts.isNotEmpty || r.links.isNotEmpty) ...[
          const SizedBox(height: 26),
          const SectionTitle('Bon à savoir'),
          for (final f in r.facts)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Padding(padding: EdgeInsets.only(top: 2), child: AppIcon(AppIcons.idea, color: AppColors.muted, size: 16)),
                const SizedBox(width: 10),
                Expanded(child: Text(f, style: const TextStyle(color: AppColors.muted, height: 1.35, fontSize: 13.5))),
              ]),
            ),
          for (final l in r.links) SearchOfferTile(offer: Offer(name: l.label, url: l.url, label: l.note)),
        ],
        const SizedBox(height: 8),
        Center(
          child: TextButton(
            onPressed: widget.onRestart,
            child: const Text('Modifier mes réponses', style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700)),
          ),
        ),
      ],
    );
  }
}

class _EstimateCard extends StatelessWidget {
  const _EstimateCard({required this.result});
  final SearchResult result;

  @override
  Widget build(BuildContext context) {
    return LiquidGlass(
      radius: 24,
      shadow: false,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(result.estimateLabel ?? '', style: const TextStyle(color: AppColors.muted, fontSize: 13, height: 1.3)),
        const SizedBox(height: 6),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          CountUp(
            value: result.estimateAnnual!,
            format: (v) => euros(v, decimals: 0),
            style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: -1.2, height: 1),
          ),
          const Padding(
            padding: EdgeInsets.only(left: 6, bottom: 4),
            child: Text('par an', style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700)),
          ),
        ]),
      ]),
    );
  }
}

/// La carte « Notre choix » : grande, vivante, avec les raisons du choix.
class _BestCard extends StatelessWidget {
  const _BestCard({required this.offer, required this.reasons});

  final Offer offer;
  final List<String> reasons;

  @override
  Widget build(BuildContext context) {
    final url = offer.url;
    return SpinningBorder(
      child: ShimmerSweep(
        radius: 28,
        child: Container(
          decoration: const BoxDecoration(gradient: AppGradients.hero),
          child: LiveBlobs(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(gradient: AppGradients.primary, borderRadius: BorderRadius.circular(20)),
                    child: const Row(mainAxisSize: MainAxisSize.min, children: [
                      AppIcon(AppIcons.magic, size: 13, color: AppColors.background),
                      SizedBox(width: 5),
                      Text('Notre choix pour toi',
                          style: TextStyle(color: AppColors.background, fontSize: 12, fontWeight: FontWeight.w900)),
                    ]),
                  ),
                  const SizedBox(height: 14),
                  Text(offer.name, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: -.8, height: 1.1)),
                  if (offer.monthlyPrice != null) ...[
                    const SizedBox(height: 8),
                    Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      CountUp(
                        value: offer.monthlyPrice!,
                        format: (v) => euros(v),
                        style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w900, letterSpacing: -1.6, height: 1),
                      ),
                      const Padding(
                        padding: EdgeInsets.only(left: 6, bottom: 5),
                        child: Text('par mois', style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700)),
                      ),
                    ]),
                  ] else if (offer.label != null) ...[
                    const SizedBox(height: 6),
                    Text(offer.label!, style: const TextStyle(color: AppColors.muted, fontSize: 14, height: 1.35)),
                  ],
                  if (reasons.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    for (final (i, why) in reasons.indexed)
                      Reveal(
                        index: i + 3,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 9),
                          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Container(
                              width: 20,
                              height: 20,
                              margin: const EdgeInsets.only(top: 1),
                              decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.green.withValues(alpha: .22)),
                              alignment: Alignment.center,
                              child: const AppIcon(AppIcons.check, size: 12, color: AppColors.greenLight),
                            ),
                            const SizedBox(width: 10),
                            Expanded(child: Text(why, style: const TextStyle(fontSize: 14, height: 1.35))),
                          ]),
                        ),
                      ),
                  ],
                  if (url != null) ...[
                    const SizedBox(height: 10),
                    GradientButton(
                      label: offer.monthlyPrice != null ? 'Voir l\'offre chez ${offer.name}' : 'Y aller',
                      icon: AppIcons.outward,
                      onTap: () => openLink(context, url),
                    ),
                    if (offer.partner) ...[
                      const SizedBox(height: 8),
                      const Text(
                        'Lien partenaire : MyFakt peut toucher une commission, sans surcoût pour toi. Le classement n\'en tient pas compte.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.muted, fontSize: 11.5, height: 1.3),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Une offre ou un lien : nom, détail, prix mensuel et flèche si on peut l'ouvrir.
class SearchOfferTile extends StatelessWidget {
  const SearchOfferTile({super.key, required this.offer});

  final Offer offer;

  @override
  Widget build(BuildContext context) {
    final url = offer.url;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Pressable(
        onTap: url == null ? null : () => openLink(context, url),
        scale: .97,
        child: LiquidGlass(
          radius: 22,
          shadow: false,
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
          child: Row(
            children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(offer.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                  if (offer.label != null) ...[
                    const SizedBox(height: 3),
                    Text(offer.label!, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                  ],
                ]),
              ),
              if (offer.monthlyPrice != null) ...[
                const SizedBox(width: 8),
                Text('${euros(offer.monthlyPrice!)}/mois', style: const TextStyle(fontWeight: FontWeight.w900)),
              ],
              if (url != null) ...[
                const SizedBox(width: 4),
                const AppIcon(AppIcons.outward, color: AppColors.green, size: 20),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Ligne « N autres avec Premium » (ouvre l'abonnement).
class _PremiumMore extends StatelessWidget {
  const _PremiumMore({required this.hidden});

  final int hidden;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: () => showPaywall(context),
      scale: .97,
      child: LiquidGlass(
        radius: 20,
        shadow: false,
        padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
        child: Row(children: [
          const AppIcon(AppIcons.magic, size: 18, color: AppColors.gold),
          const SizedBox(width: 10),
          Expanded(
            child: Text('$hidden autre${hidden > 1 ? 's' : ''} avec Premium',
                style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.gold)),
          ),
          const AppIcon(AppIcons.chevron, color: AppColors.gold, size: 18),
        ]),
      ),
    );
  }
}
