import 'dart:async';

import 'package:flutter/material.dart';

import '../models.dart';
import '../questions.dart';
import '../services/analytics.dart';
import '../services/bill_service.dart';
import '../services/notification_service.dart';
import '../services/scan_service.dart';
import '../theme.dart';
import '../ui/app_icons.dart';
import '../ui/liquid_glass.dart';
import '../ui/mascot.dart';
import '../ui/motion.dart';
import '../ui/verdict_cards.dart';
import '../verdict.dart';
import '../widgets.dart';
import 'correct_sheet.dart';
import 'home_shell.dart' show CategoryBadge, ScanSheet, ScanSource;
import 'paywall_screen.dart';
import 'search_screen.dart';
import 'share_card.dart';

/// Une réponse claire, une question, ou la suite à donner. Puis ce que MyFakt a lu.
class ResultScreen extends StatefulWidget {
  const ResultScreen({
    super.key,
    required this.billId,
    this.bill,
    this.comparison,
    this.onCompared,
    this.onDelete,
    this.onScanAnother,
  });

  final String billId;
  final Bill? bill;
  final Comparison? comparison;
  final void Function(Bill bill, Comparison comparison)? onCompared;

  /// Appelés après la fermeture de l'écran (la suppression propose « Annuler »).
  final ValueChanged<Bill>? onDelete;
  final VoidCallback? onScanAnother;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  final _scroll = ScrollController();
  Timer? _review;
  (Bill, Comparison)? _data;
  Object? _error;

  /// Ce qui est en cours, affiché sur la carte. Null : on attend la personne.
  String? _busy;

  /// Change à chaque résultat : la carte suivante repart de zéro.
  int _round = 0;

  /// Une économie sûre vient d'être trouvée. Jamais en rouvrant une ancienne facture.
  bool _party = false;

  /// Résultat qui suit un scan, pas une facture rouverte plus tard.
  late final bool _fresh = widget.comparison != null;

  @override
  void initState() {
    super.initState();
    final bill = widget.bill, comparison = widget.comparison;
    if (bill == null || comparison == null) {
      _open();
      return;
    }
    _data = (bill, comparison);
    _seen(bill, comparison);
    if (comparison.hasSavings) _celebrate();
  }

  @override
  void dispose() {
    _review?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    try {
      final service = BillService.instance;
      final bill = widget.bill ?? await service.bill(widget.billId);
      final comparison = widget.comparison ?? await service.compare(widget.billId);
      if (!mounted) return;
      setState(() => _data = (bill, comparison));
      widget.onCompared?.call(bill, comparison);
      _seen(bill, comparison);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  void _seen(Bill bill, Comparison c, {bool answered = false}) {
    final v = c.verdict;
    Analytics.log('result_viewed', {
      'fresh': _fresh,
      'answered': answered,
      'category': bill.category,
      'savings': c.hasSavings,
      'verdict': v?.status.name,
      'question': v?.status == VerdictStatus.question ? v!.questions.first : null,
      'reason': v?.reason,
    });
  }

  /// Confettis, puis demande d'avis : iOS décide s'il l'affiche, 3 fois par an au maximum.
  void _celebrate() {
    _party = true;
    _review = Timer(const Duration(seconds: 4), NotificationService.askReview);
  }

  /// Enregistre une réponse, une correction ou une page, puis recompare.
  /// Sans rien à enregistrer, relance seulement la comparaison.
  Future<void> _refresh(String label, [Future<void> Function()? save]) async {
    final (bill, before) = _data!;
    if (_busy != null) return;
    setState(() => _busy = label);
    var saved = false;
    try {
      if (save != null) {
        await save();
        saved = true;
        // L'ancien gain ne compte plus dans le lot, même si la suite échoue ou si l'écran est fermé.
        widget.onCompared?.call(bill, Comparison.unavailable);
      }
      final service = BillService.instance;
      final next = await service.bill(bill.id), comparison = await service.compare(bill.id);
      widget.onCompared?.call(next, comparison);
      if (!mounted) return;
      if (save == null && !comparison.available) {
        showError(context, 'La comparaison ne répond pas. Vérifie ta connexion puis réessaie.');
        return;
      }
      setState(() {
        _data = (next, comparison);
        _round++;
        if (comparison.hasSavings && !before.hasSavings) _celebrate();
      });
      _seen(next, comparison, answered: true);
      if (_scroll.hasClients) {
        _scroll.animateTo(0, duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);
      }
    } catch (e) {
      if (!mounted) return;
      if (saved) {
        setState(() {
          _data = (bill, Comparison.unavailable);
          _round++;
        });
      }
      showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _answer(Bill bill, String question, Object value, bool typed) => _refresh(
    'Je recalcule…',
    () => BillService.instance.answer(bill.id, answerUpdate(bill, question, value, typed: typed)),
  );

  Future<void> _correct(Bill bill, Verdict? v) async {
    if (_busy != null) return;
    final changes = await showCorrectSheet(context, editFields(bill, v));
    if (changes == null || changes.isEmpty || !mounted) return;
    await _refresh('Je recalcule…', () => BillService.instance.answer(bill.id, correctionUpdate(bill, changes)));
  }

  /// La page qui manque, photographiée après coup : c'est le même scan.
  Future<void> _addPage(Bill bill) async {
    if (_busy != null) return;
    final source = await showModalBottomSheet<ScanSource>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: .55),
      isScrollControlled: true,
      builder: (_) => const ScanSheet(addPage: true),
    );
    if (source == null || !mounted) return;
    try {
      final photos = await ScanService.capture(fromGallery: source == ScanSource.photos, max: bill.pagesLeft);
      if (photos.isEmpty || !mounted) return;
      await _refresh(photos.length == 1 ? 'Je lis ta page…' : 'Je lis tes pages…', () async {
        final service = BillService.instance, images = await ScanService.prepareExtra(photos);
        try {
          await service.addPages(bill.id, images);
        } catch (_) {
          // Réponse perdue en route, ou page déjà ajoutée au premier envoi : la facture gardée le dit.
          final kept = await service.bill(bill.id).then<Bill?>((b) => b, onError: (_) => null);
          if ((kept?.scan?.additions ?? 0) <= (bill.scan?.additions ?? 0)) rethrow;
        }
      });
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  void _scanAnother() {
    Navigator.of(context).pop();
    widget.onScanAnother?.call();
  }

  @override
  Widget build(BuildContext context) {
    final bill = _data?.$1;
    return Scaffold(
      body: AuroraBackground(
        intensity: .8,
        child: Stack(
          children: [
            SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                    child: Row(
                      children: [
                        GlassIconButton(icon: AppIcons.back, size: 44, tooltip: 'Retour', onTap: () => Navigator.of(context).pop()),
                        const SizedBox(width: 12),
                        const Expanded(child: Text('Résultat', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
                        if (bill != null && widget.onDelete != null)
                          GlassIconButton(
                            icon: AppIcons.delete,
                            size: 44,
                            tooltip: 'Supprimer la facture',
                            onTap: () {
                              Navigator.of(context).pop();
                              widget.onDelete!(bill);
                            },
                          ),
                      ],
                    ),
                  ),
                  Expanded(child: _body()),
                ],
              ),
            ),
            if (_party) const Positioned.fill(child: ConfettiBurst()),
          ],
        ),
      ),
    );
  }

  Widget _body() {
    if (_data case (final bill, final comparison)) return _result(bill, comparison);
    if (_error case final error?) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ProblemView.fromError(
          error,
          onRetry: () {
            setState(() => _error = null);
            _open();
          },
          onBack: () => Navigator.of(context).pop(),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(20),
      children: const [
        Skeleton(height: 60),
        SizedBox(height: 16),
        Skeleton(height: 200, radius: 30),
        SizedBox(height: 16),
        Skeleton(height: 140),
      ],
    );
  }

  Widget _result(Bill bill, Comparison comparison) {
    final v = comparison.verdict, status = v?.status;
    final blocked = v == null || status == VerdictStatus.blocked, asking = status == VerdictStatus.question;
    final rescan = widget.onScanAnother == null ? null : _scanAnother;
    // Pages manquantes, autre devise : corriger une valeur ne changerait rien.
    final correct = bill.partial || bill.currency != 'EUR' ? null : () => _correct(bill, v);
    final changes = status == VerdictStatus.overpaying ? changeRows(bill, v!) : const <FactRow>[];
    final read = readRows(bill, v);
    final notice = noticeText(bill, v);
    // Une question ou une impasse n'est pas surveillée : il n'y a pas encore de prix à comparer.
    final watched = _fresh && !asking && (!blocked || v?.reason == 'no_offer');

    return ListView(
      controller: _scroll,
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
      children: [
        Reveal(child: _Header(bill: bill, verdict: v)),
        const SizedBox(height: 16),
        Reveal(
          key: ValueKey(_round),
          index: 1,
          offset: 40,
          child: asking
              ? QuestionCard(
                  question: questionFor(v!.questions.first, bill, v),
                  remaining: v.questions.length,
                  busy: _busy,
                  onAnswer: (value, typed) => _answer(bill, v.questions.first, value, typed),
                  onAddPage: () => _addPage(bill),
                  onCorrect: () => _correct(bill, v),
                  onRestart: rescan,
                )
              : blocked
              ? NoticeCard(
                  notice: notice,
                  busy: _busy,
                  onStep: switch (notice.step) {
                    NextStep.retry => () => _refresh('Je recalcule…'),
                    NextStep.addPage => () => _addPage(bill),
                    NextStep.correct => correct,
                    NextStep.rescan => rescan,
                    _ => null,
                  },
                  onSearch: (category) => Navigator.of(context).push(smoothRoute<void>(SearchScreen(initialCategory: category))),
                )
              : VerdictCard(bill: bill, verdict: v, busy: _busy),
        ),
        if (changes.isNotEmpty) ...[
          const SizedBox(height: 16),
          Reveal(index: 2, child: FactsCard(title: 'Ce qui change', rows: changes)),
        ],
        if (read.isNotEmpty) ...[
          const SizedBox(height: 16),
          Reveal(index: 3, child: FactsCard(title: 'Ce que j’ai lu', rows: read, onCorrect: correct, footer: bill.scan?.summary)),
        ],
        if (comparison.hasSavings || watched || rescan != null)
          ExpansionTile(
            title: const Text('Autres actions', style: TextStyle(fontSize: 14)),
            childrenPadding: const EdgeInsets.only(bottom: 12),
            children: [
              if (comparison.hasSavings)
                GlassButton(
                  label: 'Partager mon estimation', icon: AppIcons.share,
                  onTap: () => showShareSavings(context, bill: bill, savings: comparison.bestSavings),
                ),
              if (watched) ...[
                const SizedBox(height: 12),
                _AlertOptIn(watchesOffers: const {'telecom_mobile', 'telecom_internet', 'electricite'}.contains(bill.category)),
              ],
              if (rescan != null) ...[
                const SizedBox(height: 12),
                GlassButton(label: 'Scanner une autre facture', icon: AppIcons.scan, onTap: rescan),
              ],
            ],
          ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.bill, required this.verdict});

  final Bill bill;
  final Verdict? verdict;

  @override
  Widget build(BuildContext context) => Row(children: [
    CategoryBadge(category: bill.category, size: 52),
    const SizedBox(width: 14),
    Expanded(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(bill.title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -.6)),
        Text(billSubtitle(bill, verdict), style: const TextStyle(color: AppColors.muted, fontSize: 14)),
      ]),
    ),
  ]);
}

/// Propose les alertes sur les appareils pris en charge.
class _AlertOptIn extends StatefulWidget {
  const _AlertOptIn({required this.watchesOffers});

  /// Catégorie où l'on surveille les offres (mobile, box, électricité).
  final bool watchesOffers;

  @override
  State<_AlertOptIn> createState() => _AlertOptInState();
}

class _AlertOptInState extends State<_AlertOptIn> {
  /// La surveillance est réservée à Premium : sans abonnement, la carte mène au paywall.
  late final Future<(bool, bool)> _state = () async {
    final premium = await BillService.instance.usage().then((u) => u.isPremium).catchError((_) => false);
    final canAsk = await NotificationService.canAsk();
    return (premium, canAsk);
  }();
  bool? _done;
  bool _busy = false;

  Future<void> _enable() async {
    setState(() => _busy = true);
    final ok = await NotificationService.enable();
    Analytics.log('alerts_enabled', {'ok': ok});
    if (!mounted) return;
    setState(() {
      _busy = false;
      _done = ok;
    });
  }

  Future<void> _subscribe() async {
    final ok = await showPaywall(context);
    if (!ok || !mounted) return;
    if (await NotificationService.canAsk()) await _enable();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<(bool, bool)>(
      future: _state,
      builder: (context, snap) {
        final state = snap.data;
        if (state == null) return const SizedBox.shrink();
        final (premium, canAsk) = state;
        // Pas de promesse Android sans le canal FCM configuré.
        if (!canAsk && (premium || NotificationService.android)) return const SizedBox.shrink();
        if (_done != null) {
          return Text(
            _done! ? 'C’est noté : on te prévient dès qu’il y a du nouveau.' : 'D’accord, pas de notifications.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted, fontSize: 13),
          );
        }
        return LiquidGlass(
          radius: 24,
          shadow: false,
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                const AppIcon(AppIcons.bell, size: 20, color: AppColors.green),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    widget.watchesOffers ? 'Une offre moins chère sort ?' : 'Laisse MyFakt surveiller ta facture',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
                  ),
                ),
              ]),
              const SizedBox(height: 6),
              Text(
                widget.watchesOffers
                    ? 'On surveille les prix chaque jour et on te prévient si une offre équivalente devient moins chère, '
                        'si ton prix augmente ou si ton engagement se termine.'
                    : 'On te prévient si ton prix augmente et 30 jours avant la fin de ton engagement.',
                style: const TextStyle(color: AppColors.muted, fontSize: 13.5, height: 1.35),
              ),
              const SizedBox(height: 12),
              premium
                  ? GlassButton(label: 'Activer les alertes', icon: AppIcons.bell, onTap: _busy ? null : _enable)
                  : GlassButton(label: 'Activer la surveillance · Premium', icon: AppIcons.bell, onTap: _busy ? null : _subscribe),
            ],
          ),
        );
      },
    );
  }
}
