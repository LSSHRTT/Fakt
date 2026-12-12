import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide toDouble;

import '../models.dart';
import '../theme.dart';
import '../ui/app_icons.dart';
import '../ui/liquid_glass.dart';
import '../ui/motion.dart';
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
  final String? estimateLabel;
  final double? estimateMonthly, estimateAnnual;

  factory SearchResult.fromJson(Map<String, dynamic> j) {
    final est = j['estimate'] is Map ? Map<String, dynamic>.from(j['estimate'] as Map) : null;
    return SearchResult(
      headline: (j['headline'] as String?) ?? 'Résultats',
      facts: [for (final f in (j['facts'] as List? ?? const [])) f.toString()],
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

/// Une question de la recherche : une ligne de choix (chips).
class _Question {
  const _Question(this.key, this.title, this.why, this.choices);
  final String key, title, why;
  final List<(Object, String)> choices;
}

const searchCategories = [
  ('telecom_mobile', 'Forfait mobile'),
  ('telecom_internet', 'Box internet'),
  ('electricite', 'Électricité'),
  ('gaz', 'Gaz'),
  ('assurance_auto', 'Assurance auto'),
  ('assurance_habitation', 'Assurance habitation'),
  ('assurance_sante', 'Mutuelle'),
  ('eau', 'Eau'),
];

List<_Question> _questionsFor(String category) {
  switch (category) {
    case 'telecom_mobile':
      return const [
        _Question('priority', 'Ce qui compte le plus ?', 'On classe les offres selon ta priorité. Qualité réseau : mesures officielles de l\'Arcep.', [
          ('value', 'Qualité-prix'), ('network', 'Meilleur réseau'), ('price', 'Prix le plus bas'),
        ]),
        _Question('data', 'Combien de Go par mois ?', 'Pour ne te montrer que des forfaits qui te suffisent.', [
          (5, '5 Go'), (20, '20 Go'), (50, '50 Go'), (100, '100 Go'), (200, '200 Go'), ('unlimited', 'Illimité'),
        ]),
        _Question('budget', 'Budget maximum ?', 'Facultatif : on cache ce qui le dépasse.', [
          (10, '10 €'), (15, '15 €'), (20, '20 €'), (30, '30 €'),
        ]),
      ];
    case 'electricite':
      return const [
        _Question('kva', 'Puissance du compteur ?', 'Elle est écrite sur ta facture ou ton contrat. Dans le doute : 6 kVA.', [
          (3, '3 kVA'), (6, '6 kVA'), (9, '9 kVA'), (12, '12 kVA'), (15, '15 kVA'),
        ]),
        _Question('kwh', 'Consommation par an ?', 'Pour calculer le prix réel, abonnement compris.', [
          (2500, 'Studio · 2 500 kWh'), (4500, 'Appartement · 4 500 kWh'), (8000, 'Maison · 8 000 kWh'), (14000, 'Chauffage élec. · 14 000 kWh'),
        ]),
      ];
    case 'gaz':
      return const [
        _Question('kwh', 'Usage du gaz ?', 'Le prix de référence dépend de ton usage.', [
          (2000, 'Cuisson / eau chaude'), (10000, 'Chauffage appartement'), (17000, 'Chauffage maison'),
        ]),
      ];
    case 'assurance_auto':
      return const [
        _Question('young', 'Tu es jeune conducteur ?', 'Permis depuis moins de 3 ans : on te montre les offres dédiées.', [
          (true, 'Oui'), (false, 'Non'),
        ]),
        _Question('aac', 'Conduite accompagnée ?', 'Elle divise la surprime par deux : la loi l\'impose.', [
          (true, 'Oui'), (false, 'Non'),
        ]),
      ];
    case 'assurance_sante':
      return const [
        _Question('persons', 'Combien de personnes à couvrir ?', 'Le prix d\'une mutuelle dépend du nombre de personnes.', [
          (1, '1'), (2, '2'), (3, '3'), (4, '4'), (5, '5+'),
        ]),
      ];
    case 'eau':
      return const [
        _Question('m3', 'Combien de personnes au foyer ?', 'Pour estimer ta consommation d\'eau.', [
          (55, '1'), (90, '2'), (120, '3'), (150, '4+'),
        ]),
      ];
    default:
      return const [];
  }
}

/// « Trouver une offre » : sans facture, on répond à ce que la personne cherche.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, this.initialCategory});

  final String? initialCategory;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  String? _category;
  final Map<String, Object?> _answers = {};
  Map<String, dynamic> _saved = {};
  Future<SearchResult>? _result;

  SupabaseClient get _db => Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    _category = widget.initialCategory;
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    try {
      final uid = _db.auth.currentUser?.id;
      if (uid == null) return;
      final row = await _db.from('profiles').select('search_profile').eq('id', uid).maybeSingle();
      final sp = row?['search_profile'];
      if (sp is Map && mounted) {
        setState(() {
          _saved = Map<String, dynamic>.from(sp);
          _prefill();
        });
      }
    } catch (_) {
      // Colonne absente ou hors ligne : on part de zéro.
    }
  }

  void _prefill() {
    final c = _category;
    if (c == null || _answers.isNotEmpty) return;
    final prev = _saved[c];
    if (prev is Map) _answers.addAll(Map<String, Object?>.from(prev));
    if (c == 'telecom_mobile') _answers.putIfAbsent('priority', () => 'value');
  }

  void _pick(String category) {
    setState(() {
      _category = category;
      _answers.clear();
      _result = null;
      _prefill();
    });
  }

  Future<SearchResult> _search() async {
    final res = await _db.functions.invoke('search-offers', body: {'category': _category, 'answers': _answers});
    final data = res.data;
    if (data is Map && data['error'] == null) return SearchResult.fromJson(Map<String, dynamic>.from(data));
    throw Exception('search-offers');
  }

  void _run() => setState(() => _result = _search());

  @override
  Widget build(BuildContext context) {
    final cat = _category;
    return Scaffold(
      body: AuroraBackground(
        intensity: .7,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Row(
                  children: [
                    GlassIconButton(
                      icon: AppIcons.back,
                      size: 42,
                      onTap: () {
                        if (_result != null) {
                          setState(() => _result = null);
                        } else if (cat != null && widget.initialCategory == null) {
                          setState(() => _category = null);
                        } else {
                          Navigator.of(context).pop();
                        }
                      },
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text('Trouver une offre', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: cat == null
                      ? _CategoryPicker(key: const ValueKey('pick'), onPick: _pick)
                      : _result == null
                          ? _Questions(
                              key: ValueKey('q$cat'),
                              category: cat,
                              answers: _answers,
                              onChanged: () => setState(() {}),
                              onSearch: _run,
                            )
                          : _Results(key: ValueKey('r$cat'), future: _result!, onRetry: _run),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryPicker extends StatelessWidget {
  const _CategoryPicker({super.key, required this.onPick});

  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
      children: [
        const Text('Tu cherches quoi ?', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: -.6)),
        const SizedBox(height: 6),
        const Text('Pas besoin de facture : dis-nous ce qu\'il te faut, on te montre les meilleures offres.',
            style: TextStyle(color: AppColors.muted, fontSize: 14.5, height: 1.35)),
        const SizedBox(height: 18),
        for (final (i, c) in searchCategories.indexed)
          Reveal(
            index: i,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Pressable(
                onTap: () => onPick(c.$1),
                scale: .97,
                child: LiquidGlass(
                  radius: 22,
                  shadow: false,
                  padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
                  child: Row(
                    children: [
                      CategoryBadge(category: c.$1, size: 44),
                      const SizedBox(width: 14),
                      Expanded(child: Text(c.$2, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
                      const AppIcon(AppIcons.chevron, color: AppColors.muted, size: 20),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Questions extends StatelessWidget {
  const _Questions({
    super.key,
    required this.category,
    required this.answers,
    required this.onChanged,
    required this.onSearch,
  });

  final String category;
  final Map<String, Object?> answers;
  final VoidCallback onChanged;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    final label = searchCategories.firstWhere((c) => c.$1 == category).$2;
    final qs = _questionsFor(category)
        .where((q) => q.key != 'aac' || answers['young'] == true)
        .toList();
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
      children: [
        Row(children: [
          CategoryBadge(category: category, size: 48),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: -.5))),
        ]),
        const SizedBox(height: 18),
        for (final q in qs) ...[
          Text(q.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 3),
          Text(q.why, style: const TextStyle(color: AppColors.muted, fontSize: 13, height: 1.3)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (value, text) in q.choices)
                _Choice(
                  text: text,
                  selected: answers[q.key] == value,
                  onTap: () {
                    answers[q.key] = answers[q.key] == value ? null : value;
                    if (q.key == 'young' && value == false) answers.remove('aac');
                    onChanged();
                  },
                ),
            ],
          ),
          const SizedBox(height: 22),
        ],
        const SizedBox(height: 4),
        const Text('Tes réponses sont gardées pour ta prochaine recherche. Tu peux les changer à tout moment.',
            style: TextStyle(color: AppColors.muted, fontSize: 12, height: 1.3)),
        const SizedBox(height: 14),
        Pressable(
          onTap: onSearch,
          scale: .97,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(gradient: AppGradients.primary, borderRadius: BorderRadius.circular(18)),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AppIcon(AppIcons.search, size: 20, color: AppColors.background),
                SizedBox(width: 8),
                Text('Voir les offres', style: TextStyle(color: AppColors.background, fontWeight: FontWeight.w900, fontSize: 16)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({required this.text, required this.selected, required this.onTap});

  final String text;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      scale: .95,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.green.withValues(alpha: .18) : AppColors.surface.withValues(alpha: .55),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: selected ? AppColors.green : AppColors.border, width: selected ? 1.6 : 1),
        ),
        child: Text(text, style: TextStyle(fontWeight: FontWeight.w800, color: selected ? AppColors.green : AppColors.text)),
      ),
    );
  }
}

class _Results extends StatelessWidget {
  const _Results({super.key, required this.future, required this.onRetry});

  final Future<SearchResult> future;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<SearchResult>(
      future: future,
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('Recherche indisponible pour le moment.', textAlign: TextAlign.center,
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                const SizedBox(height: 12),
                TextButton(onPressed: onRetry, child: const Text('Réessayer')),
              ]),
            ),
          );
        }
        final r = snap.data;
        if (r == null) return const Center(child: CircularProgressIndicator());
        return ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
          children: [
            Text(r.headline, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: -.5)),
            const SizedBox(height: 14),
            if (r.estimateAnnual != null)
              LiquidGlass(
                radius: 22,
                shadow: false,
                tint: AppColors.green.withValues(alpha: .12),
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(r.estimateLabel ?? '', style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                  const SizedBox(height: 4),
                  Text('${euros(r.estimateAnnual!, decimals: 0)} / an'
                      '${r.estimateMonthly != null ? '  ·  ${euros(r.estimateMonthly!, decimals: 0)} / mois' : ''}',
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
                ]),
              ),
            if (r.offers.isNotEmpty) ...[
              const SizedBox(height: 14),
              const SectionTitle('Les offres'),
              for (final o in r.offers) SearchOfferTile(offer: o),
            ],
            if (r.limited)
              Pressable(
                onTap: () => showPaywall(context),
                scale: .97,
                child: LiquidGlass(
                  radius: 20,
                  shadow: false,
                  padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
                  child: Row(children: [
                    Expanded(
                      child: Text('Voir les ${r.total - r.offers.length} autres offres avec Premium',
                          style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.green)),
                    ),
                    const AppIcon(AppIcons.chevron, color: AppColors.green, size: 20),
                  ]),
                ),
              ),
            if (r.links.isNotEmpty) ...[
              const SizedBox(height: 14),
              const SectionTitle('Pour aller plus loin'),
              for (final l in r.links)
                SearchOfferTile(offer: Offer(name: l.label, url: l.url, label: l.note)),
            ],
            if (r.facts.isNotEmpty) ...[
              const SizedBox(height: 14),
              const SectionTitle('Bon à savoir'),
              for (final f in r.facts)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: AppIcon(AppIcons.idea, color: AppColors.green, size: 18),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(f, style: const TextStyle(height: 1.35, fontSize: 14))),
                  ]),
                ),
            ],
          ],
        );
      },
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
          tint: offer.highlight ? AppColors.green.withValues(alpha: .14) : null,
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
          child: Row(
            children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Flexible(child: Text(offer.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5))),
                    if (offer.highlight) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(gradient: AppGradients.primary, borderRadius: BorderRadius.circular(20)),
                        child: const Text('Meilleur choix',
                            style: TextStyle(color: AppColors.background, fontSize: 11, fontWeight: FontWeight.w900)),
                      ),
                    ],
                  ]),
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
