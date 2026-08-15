import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import '../../../core/premium/premium_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/bill_category_style.dart';
import '../../../core/widgets/fakt_brand.dart';
import '../../../core/widgets/fakt_ui.dart';
import '../../../core/widgets/premium_teaser.dart';
import '../../../core/widgets/pressable.dart';
import '../../../core/widgets/reveal.dart';
import '../../../core/widgets/skeleton.dart';
import '../../actions/presentation/letter_screen.dart';
import '../../result/presentation/result_screen.dart';
import '../data/history_repository.dart';
import '../domain/history_logic.dart';

/// Onglet Historique (v5) : un header compact (titre + tri en chip), une
/// recherche à hauteur de pouce, l'ancre de conversion Premium en tête (la
/// re-consultation est incluse dans l'abonnement), puis les factures groupées
/// par mois — chaque groupe porte son en-tête majuscule et son nombre de
/// factures (« MARS 2026 · 4 »). Dans chaque carte, le montant parle en
/// premier (Fraunces titleLarge, chiffres tabulaires) ; fournisseur et
/// catégorie restent au second niveau.
///
/// Premium : chaque facture est re-consultable (on rejoue le résultat depuis
/// le JSON conservé — un squelette remplace le montant pendant le rejeu pour
/// bloquer les double-taps et donner du feedback). Gratuit : la liste reste
/// visible (un cadenas or sur chaque carte explicite le verrou), mais
/// l'ouverture propose de passer premium.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

/// Une ligne de la liste aplatie : en-tête de mois OU facture, avec un
/// éventuel délai d'entrée en cascade (réservé au premier chargement).
final class _HistoryRow {
  const _HistoryRow.header(this.label, this.count, this.entranceDelay)
    : bill = null;
  const _HistoryRow.bill(this.bill, this.entranceDelay)
    : label = null,
      count = 0;

  final String? label; // non nul → en-tête de mois
  final int count;
  final Map<String, dynamic>? bill;
  final Duration? entranceDelay;

  bool get isHeader => label != null;
}

/// Factures consécutives d'un même mois — l'ordre suit le tri actif, on
/// groupe APRÈS `filterAndSortBills` (jamais avant).
final class _MonthGroup {
  _MonthGroup(this.label);
  final String label;
  final List<Map<String, dynamic>> bills = [];
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _repo = HistoryRepository();
  final _search = TextEditingController();
  late Future<List<Map<String, dynamic>>> _future;
  bool _opening = false;
  String? _openingBillKey;
  String _query = '';
  BillSort _sort = BillSort.dateDesc;

  /// Statut d'abonnement (pour l'ancre de conversion et les cadenas des
  /// cartes). `null` = pas encore connu → rendu neutre (ni teaser ni
  /// cadenas), pour ne jamais flasher un verrou à un membre Premium.
  bool? _isPremium;

  /// La cascade d'entrée ne se joue qu'au premier chargement des données —
  /// jamais sur les frappes de recherche ni les changements de tri.
  bool _entrancePlayed = false;

  /// Cartes animées à l'ouverture (délais bornés, reduce-motion via FadeSlideIn).
  static const _entranceCardCount = 5;

  @override
  void initState() {
    super.initState();
    _future = _load();
    // Pré-charge le statut premium (met en cache pour l'affichage des cadenas).
    unawaited(_syncPremium());
  }

  /// Les symboles de date fr sont requis pour formater « MMMM yyyy » (l'app
  /// ne déclare pas de délégués de localisation) — initialisation idempotente.
  Future<List<Map<String, dynamic>>> _load() async {
    await initializeDateFormatting('fr_FR');
    return _repo.list();
  }

  Future<void> _syncPremium({bool refresh = false}) async {
    final premium = await PremiumService.instance.isPremium(refresh: refresh);
    if (mounted && premium != _isPremium) {
      setState(() => _isPremium = premium);
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String _billKey(Map<String, dynamic> b) =>
      '${b['id'] ?? b['created_at'] ?? ''}|${b['provider_raw_name'] ?? ''}';

  Future<void> _onTapBill(Map<String, dynamic> billRow) async {
    if (_opening) return;
    final premium = await PremiumService.instance.isPremium();
    if (!mounted) return;

    if (!premium) {
      _showPremiumNudge();
      return;
    }

    setState(() {
      _opening = true;
      _openingBillKey = _billKey(billRow);
    });
    try {
      final outcome = await _repo.replay(billRow);
      if (!mounted) return;
      if (outcome == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Détail indisponible pour cette facture.'),
          ),
        );
        return;
      }
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (resCtx) => ResultScreen(
            bill: outcome.bill,
            comparison: outcome.comparison,
            offers: outcome.offers,
            offersFraming: outcome.offersFraming,
            onGenerateLetter: () => Navigator.of(resCtx).push(
              MaterialPageRoute(
                builder: (_) =>
                    LetterScreen(bill: outcome.bill, billId: outcome.billId),
              ),
            ),
            onChangeProvider: () => Navigator.of(resCtx).push(
              MaterialPageRoute(
                builder: (_) => LetterScreen(bill: outcome.bill, billId: outcome.billId),
              ),
            ),
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Impossible d\'ouvrir cette facture. Réessaie.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _opening = false;
          _openingBillKey = null;
        });
      }
    }
  }

  void _showPremiumNudge() {
    final theme = context.faktTheme;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: theme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: theme.premium.withValues(alpha: .16),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.workspace_premium,
                color: theme.premium,
                size: 30,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Re-consulte toutes tes factures',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: theme.type.titleSm,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Avec Premium, rouvre n\'importe quelle facture scannée : analyse, '
              'comparaison à jour et meilleures offres du moment — autant de fois que tu veux.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: theme.muted,
                fontSize: theme.type.bodyMd,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),
            FaktButton(
              label: 'Découvrir Premium',
              icon: Icons.auto_awesome,
              tone: FaktButtonTone.premium,
              onPressed: () {
                Navigator.of(sheetCtx).pop();
                context.push('/premium');
              },
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.of(sheetCtx).pop(),
              child: Text(
                'Plus tard',
                style: TextStyle(color: theme.muted),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final euro = NumberFormat.currency(
      locale: 'fr_FR',
      symbol: '€',
      decimalDigits: 0,
    );
    return Scaffold(
      backgroundColor: context.faktTheme.canvas,
      body: FaktBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Même header que tous les onglets (pas de padding parasite :
              // FaktBrandHeader gère ses propres marges horizontales).
              FaktBrandHeader(
                status: 'FACTURES',
                onAction: () => context.push('/notifications'),
                actionIcon: Icons.notifications_none_rounded,
                actionTooltip: 'Notifications',
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: _HeaderBlock(
                  sort: _sort,
                  onSortChanged: (s) => setState(() => _sort = s),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
                child: _SearchField(
                  controller: _search,
                  onChanged: (v) => setState(() => _query = v),
                  onCleared: () {
                    _search.clear();
                    setState(() => _query = '');
                  },
                ),
              ),
              Expanded(child: _buildList(euro)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildList(NumberFormat euro) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return _buildSkeleton();
        }
        if (snap.hasError) {
          return _buildError(context);
        }
        final all = snap.data ?? [];
        final items = filterAndSortBills(
          all,
          query: _query,
          sort: _sort,
        );

        // La cascade d'entrée est réservée au tout premier rendu avec
        // données : on pose le drapeau après ce frame, sans setState — les
        // FadeSlideIn déjà montés terminent leur course, les reconstructions
        // suivantes (recherche, tri, tirer-rafraîchir) n'en rajoutent plus.
        if (!_entrancePlayed) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _entrancePlayed = true;
          });
        }

        final reduceMotion =
            MediaQuery.maybeOf(context)?.disableAnimations ?? false;

        // Les frappes de recherche font respirer la liste (fondu court) ;
        // un simple changement de tri reste instantané.
        return RepaintBoundary(
          child: AnimatedSwitcher(
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 220),
            switchInCurve: AppMotion.enter,
            switchOutCurve: AppMotion.exit,
            layoutBuilder: (currentChild, previousChildren) => Stack(
              alignment: Alignment.center,
              children: [
                for (final child in previousChildren)
                  IgnorePointer(child: child),
                // Flutter 3.44+ : `currentChild` est typé `Widget?`.
                if (currentChild != null) currentChild,
              ],
            ),
            child: KeyedSubtree(
              key: ValueKey('factures-list-$_query'),
              child: items.isEmpty
                  ? _buildEmpty(context, hasBills: all.isNotEmpty)
                  : _buildGroupedList(context, euro, items),
            ),
          ),
        );
      },
    );
  }

  /// Squelette de chargement : il annonce la structure à venir (un en-tête
  /// de mois, puis des cartes).
  Widget _buildSkeleton() {
    Widget monthLine() => const Skeleton(
          width: 118,
          height: 10,
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.pill)),
        );
    Widget cardLine() => const Skeleton(
          height: 78,
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.lg)),
        );
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 132),
      children: [
        monthLine(),
        const SizedBox(height: 12),
        cardLine(),
        const SizedBox(height: 10),
        cardLine(),
        const SizedBox(height: 10),
        cardLine(),
        const SizedBox(height: 14),
        monthLine(),
        const SizedBox(height: 12),
        cardLine(),
        const SizedBox(height: 10),
        cardLine(),
      ],
    );
  }

  Widget _buildError(BuildContext context) {
    final theme = context.faktTheme;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 132),
      children: [
        const SizedBox(height: 40),
        FaktEmptyState(
          icon: Icons.cloud_off_rounded,
          title: 'Impossible de charger tes factures',
          message: 'Vérifie ta connexion puis relance le chargement.',
          color: theme.warning,
          action: SizedBox(
            width: 180,
            child: FaktButton(
              label: 'Réessayer',
              icon: Icons.refresh_rounded,
              onPressed: () => setState(() => _future = _repo.list()),
            ),
          ),
        ),
      ],
    );
  }

  /// État vide : la mascotte souhaite la bienvenue (doc design §5.4 — logo
  /// 64 px + une ligne en Fraunces italique + une action unique). La
  /// recherche sans résultat reste sobre, sans mascotte.
  Widget _buildEmpty(BuildContext context, {required bool hasBills}) {
    final theme = context.faktTheme;
    if (hasBills) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 132),
        children: const [
          SizedBox(height: 40),
          FaktEmptyState(
            icon: Icons.search_off_rounded,
            title: 'Aucun résultat',
            message: 'Essaie un autre mot-clé.',
          ),
        ],
      );
    }
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 132),
      children: [
        const SizedBox(height: 28),
        Center(
          child: Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: theme.primary.withValues(alpha: .10),
              shape: BoxShape.circle,
              border: Border.all(
                color: theme.primary.withValues(alpha: .25),
              ),
            ),
            child: const Center(child: FaktLogo(size: 56)),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Ta première facture atterrit ici.',
          textAlign: TextAlign.center,
          style: GoogleFonts.fraunces(
            fontStyle: FontStyle.italic,
            fontSize: theme.type.titleSm,
            fontWeight: FontWeight.w500,
            height: 1.3,
            color: theme.text,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Scanne-la : je te dirai si tu paies trop cher.',
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: theme.muted),
        ),
        const SizedBox(height: 22),
        Center(
          child: SizedBox(
            width: 232,
            child: FaktButton(
              label: 'Scanner une facture',
              icon: Icons.document_scanner_rounded,
              onPressed: () => context.push('/scan'),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGroupedList(
    BuildContext context,
    NumberFormat euro,
    List<Map<String, dynamic>> items,
  ) {
    final theme = context.faktTheme;
    final monthFmt = DateFormat('MMMM yyyy', 'fr_FR');

    // 1. Groupage par occurrence consécutive de mois : l'ordre des groupes
    //    suit fidèlement le tri actif (ne modifie jamais filterAndSortBills).
    final groups = <_MonthGroup>[];
    String? currentKey;
    for (final b in items) {
      final date = DateTime.tryParse('${b['created_at'] ?? ''}');
      final key = date == null ? 'unknown' : '${date.year}-${date.month}';
      if (key != currentKey) {
        groups.add(
          _MonthGroup(date == null ? 'Date inconnue' : monthFmt.format(date)),
        );
        currentKey = key;
      }
      groups.last.bills.add(b);
    }

    // 2. Aplatissement en-têtes + factures, avec la cascade (bornée aux
    //    premières cartes, uniquement au premier chargement).
    final rows = <_HistoryRow>[];
    var cardsSeen = 0;
    Duration? entrance() => !_entrancePlayed && cardsSeen < _entranceCardCount
        ? Duration(milliseconds: (30 + 45 * cardsSeen).clamp(0, 420).toInt())
        : null;
    for (final g in groups) {
      rows.add(_HistoryRow.header(g.label, g.bills.length, entrance()));
      for (final b in g.bills) {
        final delay = entrance();
        rows.add(_HistoryRow.bill(b, delay));
        cardsSeen++;
      }
    }

    return RefreshIndicator(
      onRefresh: () async {
        await _syncPremium(refresh: true);
        if (!mounted) return;
        setState(() => _future = _repo.list());
      },
      color: theme.primary,
      backgroundColor: theme.surfaceHigh,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 132),
        // +1 pour l'ancre de conversion en tête (utilisateur gratuit connu).
        itemCount: rows.length + (_isPremium == false ? 1 : 0),
        itemBuilder: (context, i) {
          // 0 — Ancre de conversion : re-consultation incluse dans Premium.
          if (_isPremium == false) {
            if (i == 0) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: PremiumTeaserCard(
                  headline: 'Re-consulte chaque facture',
                  subtitle:
                      'Analyse, comparaison à jour et meilleures offres — '
                      'autant de fois que tu veux.',
                  benefits: const [
                    'Rouvre toutes tes analyses passées',
                    'Comparaison aux prix du jour',
                    'Lettres de résiliation illimitées',
                  ],
                  onTap: () => context.push('/premium'),
                ),
              );
            }
            i--;
          }
          final row = rows[i];
          final Widget content;
          if (row.isHeader) {
            content = _MonthHeader(
              label: row.label!,
              count: row.count,
              first: i == 0,
            );
          } else {
            final b = row.bill!;
            final date = DateTime.tryParse('${b['created_at'] ?? ''}');
            final amount = b['total_amount_incl_tax'];
            final style = BillCategoryStyle.fromKey(b['category']);
            final provider = b['provider_raw_name'] ?? 'Fournisseur inconnu';
            final amountStr = amount == null ? '—' : euro.format(amount);
            final spokenDate = date == null
                ? ''
                : ', ${DateFormat('dd/MM/yyyy').format(date)}';
            content = Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _HistoryBillCard(
                provider: provider,
                category: style.label,
                categoryColor: style.color,
                date: date,
                amount: amountStr,
                avatar: style.avatar(),
                locked: _isPremium == false,
                opening: _opening && _openingBillKey == _billKey(b),
                onTap: () => _onTapBill(b),
                semanticLabel: _isPremium == false
                    ? '$provider, ${style.label}$spokenDate, $amountStr. '
                          'Réservé à Premium : ouvrir pour en savoir plus.'
                    : '$provider, ${style.label}$spokenDate, $amountStr. Ouvrir la facture.',
              ),
            );
          }
          final delay = row.entranceDelay;
          return delay == null
              ? content
              : FadeSlideIn(
                  delay: delay,
                  duration: AppMotion.standard,
                  offset: 14,
                  child: content,
                );
        },
      ),
    );
  }
}

/// Libellé court du tri pour la chip (« Trier · récent ») — les libellés
/// longs restent ceux du menu (history_logic.dart, inchangé).
extension _BillSortChipLabel on BillSort {
  String get shortLabel => switch (this) {
    BillSort.dateDesc => 'récent',
    BillSort.dateAsc => 'ancien',
    BillSort.amountDesc => 'montant ↓',
    BillSort.amountAsc => 'montant ↑',
  };
}

/// Titre + tri. Le contrôle de tri est une chip (« Trier · récent ») qui
/// ouvre le même PopupMenuButton — un seul langage de contrôle sur la page.
class _HeaderBlock extends StatelessWidget {
  const _HeaderBlock({required this.sort, required this.onSortChanged});

  final BillSort sort;
  final ValueChanged<BillSort> onSortChanged;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Semantics(
            container: true,
            header: true,
            label: 'Mes factures. Ton historique en un coup d’œil.',
            child: ExcludeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'MES FACTURES',
                    style: textTheme.labelMedium?.copyWith(
                      color: theme.success,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Ton historique, en un coup d’œil',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        PopupMenuButton<BillSort>(
          tooltip: 'Trier',
          position: PopupMenuPosition.under,
          offset: const Offset(0, 6),
          onSelected: onSortChanged,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(theme.radii.md),
          ),
          itemBuilder: (_) => BillSort.values
              .map(
                (s) => CheckedPopupMenuItem<BillSort>(
                  value: s,
                  checked: s == sort,
                  child: Text(s.label),
                ),
              )
              .toList(),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: theme.surfaceLow.withValues(alpha: .6),
              borderRadius: const BorderRadius.all(
                Radius.circular(AppRadius.pill),
              ),
              border: Border.all(color: theme.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.sort_rounded, size: 14, color: theme.muted),
                const SizedBox(width: 6),
                Text(
                  'Trier · ${sort.shortLabel}',
                  style: textTheme.labelMedium?.copyWith(
                    color: theme.textSoft,
                    fontWeight: FontWeight.w700,
                    letterSpacing: .2,
                  ),
                ),
                const SizedBox(width: 3),
                Icon(
                  Icons.expand_more_rounded,
                  size: 15,
                  color: theme.muted,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// En-tête de section mensuelle : libellé majuscule + nombre de factures du
/// mois. Lecture vocale propre (« Mars 2026, 4 factures »).
class _MonthHeader extends StatelessWidget {
  const _MonthHeader({
    required this.label,
    required this.count,
    required this.first,
  });

  final String label;
  final int count;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final base = Theme.of(context).textTheme.labelMedium?.copyWith(
          color: theme.muted2,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.3,
        );
    final spoken = label.isNotEmpty
        ? '${label[0].toUpperCase()}${label.substring(1)}'
        : label;
    return Padding(
      padding: EdgeInsets.only(top: first ? 2 : 20, bottom: 10, left: 4),
      child: Semantics(
        container: true,
        header: true,
        label: '$spoken, $count ${count > 1 ? 'factures' : 'facture'}',
        child: ExcludeSemantics(
          child: Row(
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: label.toUpperCase()),
                    TextSpan(
                      text: '  ·  $count',
                      style: base?.copyWith(
                        color: theme.muted,
                        fontWeight: FontWeight.w700,
                        letterSpacing: .8,
                      ),
                    ),
                  ],
                ),
                style: base,
              ),
              const SizedBox(width: 12),
              // Filet éditorial allongé : rythme visuel entre les mois.
              Expanded(
                child: Container(
                  height: 1,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        theme.border,
                        theme.border.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.onChanged,
    required this.onCleared,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onCleared;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Rechercher (fournisseur, catégorie)…',
        hintStyle: TextStyle(color: theme.muted2, fontSize: 14),
        prefixIcon: Icon(Icons.search_rounded, color: theme.muted, size: 20),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                icon: const Icon(Icons.close_rounded),
                tooltip: 'Effacer',
                onPressed: onCleared,
              ),
        filled: true,
        fillColor: theme.surfaceLow.withValues(alpha: .6),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 13,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          borderSide: BorderSide(color: theme.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          borderSide: BorderSide(color: theme.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          borderSide: BorderSide(
            color: theme.primary.withValues(alpha: .65),
            width: 1.5,
          ),
        ),
      ),
    );
  }
}

/// Carte de facture, deux niveaux de densité : l'avatar de catégorie et le
/// fournisseur (titleMedium) au premier plan, le montant en Fraunces
/// titleLarge — chiffres tabulaires — comme signal dominant, date et
/// catégorie relégués en bodySmall / pill. Pendant le rejeu (ouverture), le
/// montant devient un squelette : feedback visible et double-tap bloqué.
/// Si [locked] (utilisateur gratuit), la flèche d'ouverture devient un
/// cadenas or : le verrou se comprend avant même le tap (vers l'upsell).
class _HistoryBillCard extends StatelessWidget {
  const _HistoryBillCard({
    required this.provider,
    required this.category,
    required this.categoryColor,
    required this.date,
    required this.amount,
    required this.avatar,
    required this.opening,
    required this.onTap,
    required this.semanticLabel,
    this.locked = false,
  });

  final String provider;
  final String category;
  final Color categoryColor;
  final DateTime? date;
  final String amount;
  final Widget avatar;
  final bool opening;
  final VoidCallback onTap;
  final String semanticLabel;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final theme = context.faktTheme;
    final textTheme = Theme.of(context).textTheme;
    final textScale = MediaQuery.textScalerOf(context).scale(1);

    final amountContent = opening
        ? Skeleton(
            width: 78,
            height: 22,
            borderRadius: const BorderRadius.all(
              Radius.circular(AppRadius.pill),
            ),
          )
        : FaktMoneyText(
            amount,
            style: textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w600,
              color: theme.text,
            ),
          );

    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          provider,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: textTheme.titleMedium,
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 7,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FaktPill(
              label: category,
              color: categoryColor,
              compact: true,
            ),
            if (date != null)
              Text(
                DateFormat('dd/MM/yyyy').format(date!),
                style: textTheme.bodySmall,
              ),
          ],
        ),
      ],
    );

    final trailing = Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        amountContent,
        const SizedBox(width: 5),
        if (locked)
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: theme.premium.withValues(alpha: .14),
              shape: BoxShape.circle,
              border: Border.all(color: theme.premium.withValues(alpha: .4)),
            ),
            child: Icon(
              Icons.lock_rounded,
              color: theme.premium,
              size: 14,
            ),
          )
        else
          Icon(
            Icons.arrow_forward_rounded,
            color: theme.primary,
            size: 18,
          ),
      ],
    );

    return Pressable(
      onTap: opening ? null : onTap,
      borderRadius: BorderRadius.circular(theme.radii.lg),
      semanticLabel: semanticLabel,
      child: FaktCard(
        padding: const EdgeInsets.all(14),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final stacked = constraints.maxWidth < 330 || textScale > 1.25;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                avatar,
                const SizedBox(width: 12),
                Expanded(
                  child: stacked
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            details,
                            const SizedBox(height: 10),
                            trailing,
                          ],
                        )
                      : Row(
                          children: [
                            Expanded(child: details),
                            const SizedBox(width: 12),
                            trailing,
                          ],
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
