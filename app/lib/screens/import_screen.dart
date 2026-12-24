import 'dart:async';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart' show PlatformFile;
import 'package:flutter/material.dart';

import '../models.dart';
import '../services/auth_service.dart';
import '../services/bill_service.dart';
import '../services/import_queue.dart';
import '../services/pdf_import.dart' show maxPdfPages;
import '../services/scan_service.dart';
import '../theme.dart';
import '../ui/app_icons.dart';
import '../ui/liquid_glass.dart';
import '../ui/mascot.dart';
import '../ui/motion.dart';
import '../verdict.dart';
import '../widgets.dart';
import 'analysis_screen.dart' show ScanProgress;
import 'result_screen.dart';
import '../services/analytics.dart';

/// L’accueil ouvre lui-même le résultat et attend sa fermeture avant de
/// rafraîchir le tableau de bord, corrections de contrat comprises.
typedef SingleImport = ({String billId, Bill? bill, Comparison? comparison});

/// Sélection explicite avant tout envoi, y compris pour un PDF regroupé.
class ImportScreen extends StatefulWidget {
  const ImportScreen({
    super.key,
    required this.files,
    required this.ownerId,
  });
  final List<InvoiceFile> files;
  final String ownerId;

  @override
  State<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends State<ImportScreen> {
  late final _queue = ImportQueue(widget.files);
  final _comparisons = <String, Comparison>{};
  ScanUsage? _usage;
  bool _checking = true;
  bool _splitting = false;
  String _status = 'En cours…';
  int _step = 0;

  /// Ce que l’app a vu de chaque fichier avant l’analyse, sur le téléphone.
  final _pages = <PlatformFile, int>{};
  final _problems = <PlatformFile, String>{};
  final _thumbs = <(PlatformFile, int), Uint8List>{};
  bool get _busy => _queue.running || _splitting;
  bool get _sameAccount => mounted && AuthService.instance.user?.id == widget.ownerId;

  @override
  void initState() {
    super.initState();
    _refresh();
    _peekAll();
  }

  @override
  void dispose() {
    _queue.stop();
    super.dispose();
  }

  /// Un fichier à la fois, et jamais pendant une analyse : un PDF ouvert suffit en mémoire.
  Future<void> _peekAll() async {
    for (final entry in List.of(_queue.entries)) {
      final source = entry.source, file = source.file;
      if (!mounted || _queue.running) return;
      if (_pages.containsKey(file) || _problems.containsKey(file)) continue;
      try {
        final seen = await source.peek();
        if (!mounted) return;
        setState(() {
          _pages[file] = seen.pages;
          if (seen.image != null) _thumbs[(file, source.firstPage)] = seen.image!;
          if (_tooLong(entry)) entry.selected = false;
        });
      } catch (e) {
        if (!mounted) return;
        setState(() {
          _problems[file] = e is UserFacingError ? e.message : 'Impossible d’ouvrir ce fichier.';
          entry.selected = false;
        });
      }
    }
  }

  bool _tooLong(ImportEntry<InvoiceFile> entry) {
    final total = _pages[entry.source.file];
    return total != null && entry.source.isPdf && entry.source.pagesRead(total) > maxPdfPages;
  }

  Future<int> _remaining() async {
    if (!_sameAccount) throw StateError('Session expirée');
    final usage = await BillService.instance.usage();
    if (!_sameAccount) throw StateError('Session expirée');
    setState(() => _usage = usage);
    return usage.left;
  }

  Future<void> _refresh() async {
    setState(() => _checking = true);
    try {
      await _remaining();
    } catch (_) {
      if (mounted) setState(() => _usage = null);
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<ImportResult> _analyze(InvoiceFile file) async {
    final service = BillService.instance;
    final ownerId = widget.ownerId;
    Analytics.log('scan_started', {'source': 'import'});
    void status(String message, [int step = 0]) {
      if (_sameAccount) {
        setState(() {
          _status = message;
          _step = step;
        });
      }
    }

    final input = await file.prepare(
      onProgress: (page, total) => status('Préparation du PDF · $page sur $total'),
    );
    if (!_sameAccount) throw StateError('Session expirée');
    final count = (input.pages['pageNumbers'] as List<int>?)?.length ?? 1;
    final label = count == 1 ? 'la facture' : '$count pages';
    status('Envoi de la facture…');
    final doc = await service.upload(input.jpeg, sourceHash: input.hash, ownerId: ownerId);
    if (AuthService.instance.user?.id != ownerId) throw StateError('Session expirée');
    status('Analyse de $label…', 1);
    final id = await service.extract(doc, pages: input.pages);
    if (!_sameAccount) throw StateError('Session expirée');
    status('Comparaison des tarifs…', 2);
    final comparison = await service.compare(id);
    if (!_sameAccount) throw StateError('Session expirée');
    Bill? bill;
    try {
      bill = await service.bill(id);
    } catch (_) {
      // L’extraction a réussi. Le détail pourra être rechargé sans nouvel envoi.
    }
    if (!_sameAccount) throw StateError('Session expirée');
    if (comparison.available) _comparisons[id] = comparison;
    Analytics.log('scan_succeeded', {'source': 'import', 'category': bill?.category, 'savings': comparison.hasSavings});
    return _entryResult(id, bill, comparison, warning: input.warning);
  }

  ImportResult _entryResult(String id, Bill? bill, Comparison comparison, {String? warning}) {
    final v = comparison.verdict;
    warning ??= bill == null ? 'Facture enregistrée. Ouvre-la pour recharger le détail.'
        : v?.status == VerdictStatus.question ? 'Il me manque une réponse. Ouvre la facture.'
        : v == null || v.status == VerdictStatus.blocked ? noticeText(bill, v).title
        : null;
    return (billId: id, bill: bill, saving: warning == null ? comparison.bestSavings : 0.0, warning: warning);
  }

  Future<void> _run() async {
    if (_busy || _checking) return;
    await _queue.run(
      remaining: _remaining,
      analyze: _analyze,
      changed: () {
        if (mounted) {
          setState(() {
            _status = 'En cours…';
            _step = 0;
          });
        }
      },
    );
    if (!mounted) return;
    if (_queue.entries.length == 1 && _sameAccount) {
      final result = _queue.entries.single.result;
      if (result != null) {
        Navigator.of(context).pop<SingleImport>((
          billId: result.billId,
          bill: result.bill,
          comparison: _comparisons.remove(result.billId),
        ));
        return;
      }
    }
    await _refresh();
  }

  /// Une facture seule qui a échoué est décochée par la file : on la reprend.
  void _runSingle() {
    _queue.entries.single.selected = true;
    _run();
  }

  Future<void> _configurePdf(ImportEntry<InvoiceFile> entry, {required bool split}) async {
    if (_busy) return;
    setState(() => _splitting = true);
    try {
      final source = entry.source;
      final pages = await source.pageCount();
      if (!mounted) return;
      if (split && pages < 2) throw const UserFacingError('Ce PDF n’a qu’une seule page.');
      final first = source.range?.first ?? 1;
      final last = source.range?.last ?? pages;
      if (last > pages) throw const UserFacingError('Le PDF a changé. Importe-le à nouveau.');
      _pages[source.file] = pages;
      final chosen = await showModalBottomSheet<List<int>>(
        context: context,
        isScrollControlled: true,
        backgroundColor: AppColors.surface,
        builder: (_) => _PagePicker(
          source: source,
          split: split,
          first: split ? 1 : first,
          last: last,
          initial: split ? const [] : source.selectedPages ?? const [],
          known: {for (final e in _thumbs.entries) if (e.key.$1 == source.file) e.key.$2: e.value},
          onThumb: (page, image) => _thumbs[(source.file, page)] = image,
        ),
      );
      if (!mounted || chosen == null || chosen.isEmpty) return;
      final index = _queue.entries.indexOf(entry);
      if (split) {
        _queue.entries.replaceRange(index, index + 1, [
          for (final range in invoiceRanges(pages, chosen.toSet()))
            ImportEntry(source.only(range: range)),
        ]);
      } else {
        // Une seule nouvelle entrée cochée pour la même facture, même si
        // l’utilisateur vient de corriger un échec du premier essai.
        _queue.entries[index] = ImportEntry(source.only(
          range: source.range,
          selectedPages: chosen.length == last - first + 1 ? null : chosen,
        ));
      }
    } on UserFacingError catch (e) {
      if (mounted) showError(context, e);
    } catch (_) {
      if (mounted) showError(context, 'Impossible d’ouvrir ce PDF. Vérifie que le fichier est accessible.');
    } finally {
      if (mounted) setState(() => _splitting = false);
    }
  }

  void _open(ImportResult result) {
    if (_busy || !_sameAccount) return;
    final comparison = _comparisons.remove(result.billId);
    Navigator.of(context).push(smoothRoute<void>(ResultScreen(
      billId: result.billId,
      bill: comparison == null ? null : result.bill,
      comparison: comparison,
      onCompared: (bill, updated) {
        if (!_sameAccount) return;
        setState(() => _queue.updateResult(_entryResult(bill.id, bill, updated)));
      },
    )));
  }

  bool _canUndoSplit(ImportEntry<InvoiceFile> entry) =>
      entry.source.range?.first == 1 &&
      !_queue.entries.any((e) => identical(e.source.file, entry.source.file) && e.result != null);

  void _undoSplit(ImportEntry<InvoiceFile> entry) {
    if (_busy || !_canUndoSplit(entry)) return;
    final file = entry.source.file;
    final index = _queue.entries.indexOf(entry);
    setState(() {
      _queue.entries.removeWhere((e) => identical(e.source.file, file));
      final whole = ImportEntry(entry.source.only());
      if (_tooLong(whole)) whole.selected = false;
      _queue.entries.insert(index, whole);
    });
  }

  bool get _single => _queue.entries.length == 1 && _queue.entries.single.result == null;

  @override
  Widget build(BuildContext context) {
    final pending = _queue.entries.any((e) => e.result == null);
    final single = _single;
    return PopScope(
      canPop: !_queue.running,
      child: Scaffold(
        body: AuroraBackground(
          intensity: .7,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      GlassIconButton(
                        icon: AppIcons.back,
                        tooltip: 'Retour',
                        onTap: _queue.running ? null : () => Navigator.pop(context),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          _queue.running
                              ? single ? 'Analyse en cours' : 'Analyse ${_queue.started} sur ${_queue.total}'
                              : single ? 'Ta facture' : pending ? 'Tes factures' : 'Analyse terminée',
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Expanded(child: single ? _one(_queue.entries.single) : _many(pending)),
                  const SizedBox(height: 10),
                  _footer(pending),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Uint8List? _thumb(InvoiceFile source) => _thumbs[(source.file, source.firstPage)];

  int _pagesRead(InvoiceFile source) => source.pagesRead(_pages[source.file] ?? 1);

  bool _hasPages(InvoiceFile source) => source.isPdf && (_pages[source.file] ?? 1) > 1;

  void _enlarge(InvoiceFile source) => _showPage(context, 'Page ${source.firstPage}', source.previewPage(source.firstPage));

  // ---------- une seule facture : on la voit en grand ----------

  Widget _one(ImportEntry<InvoiceFile> entry) {
    final source = entry.source, thumb = _thumb(source), problem = _problems[source.file];
    if (_queue.running) {
      return ScanProgress(
        pages: List.filled(_pagesRead(source).clamp(1, maxPdfPages), thumb ?? Uint8List(0)),
        step: _step,
      );
    }
    final waiting = !_pages.containsKey(source.file) && problem == null;
    final notice = problem ?? entry.error ??
        (_tooLong(entry)
            ? 'Ce PDF a ${_pagesRead(source)} pages. Choisis celles de ta facture, $maxPdfPages au maximum.'
            : null);
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Reveal(
                child: Center(
                  child: SizedBox(
                    height: (box.maxHeight * (_hasPages(source) || notice != null ? .46 : .62)).clamp(170.0, 420.0),
                    child: _Preview(
                      image: thumb,
                      waiting: waiting,
                      pages: _pagesRead(source),
                      onTap: thumb == null ? null : () => _enlarge(source),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Text(
                source.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, letterSpacing: -.3),
              ),
              const SizedBox(height: 4),
              Text(
                waiting ? 'Je regarde ton fichier…' : source.detail(_pages[source.file]),
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600),
              ),
              if (notice != null) ...[
                const SizedBox(height: 16),
                _Notice(notice),
              ],
              if (_hasPages(source) && (source.canSplit || !_tooLong(entry))) ...[
                const SizedBox(height: 18),
                LiquidGlass(
                  radius: 22,
                  shadow: false,
                  child: Column(
                    children: [
                      // Trop de pages : le bouton du bas les demande déjà.
                      if (!_tooLong(entry))
                        _Option(
                          icon: AppIcons.document,
                          title: 'Choisir les pages',
                          subtitle: source.selectedPages == null
                              ? 'Je lis les ${_pagesRead(source)} pages'
                              : 'Je lis seulement ${_pagesRead(source) == 1 ? 'la' : 'les'} ${source.detail(null).toLowerCase()}',
                          onTap: () => _configurePdf(entry, split: false),
                        ),
                      if (source.canSplit) ...[
                        if (!_tooLong(entry)) Divider(height: 1, indent: 56, color: Colors.white.withValues(alpha: .08)),
                        _Option(
                          icon: AppIcons.receipt,
                          title: 'Séparer les factures',
                          subtitle: 'Si ce PDF en contient plusieurs',
                          onTap: () => _configurePdf(entry, split: true),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AppIcon(AppIcons.shield, size: 17, color: AppColors.greenLight),
                  SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Rien n’est envoyé avant que tu lances l’analyse.',
                      style: TextStyle(color: AppColors.muted, fontSize: 13, height: 1.35),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- plusieurs factures : une carte chacune ----------

  Widget _many(bool pending) {
    final priority = _queue.priority;
    return ListView.builder(
      itemCount: _queue.entries.length + 1,
      itemBuilder: (context, index) {
        if (index > 0) {
          return Padding(padding: const EdgeInsets.only(bottom: 10), child: _card(_queue.entries[index - 1]));
        }
        if (!_busy && priority != null) {
          final result = priority.result!;
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: LiquidGlass(
              radius: 22,
              tint: AppColors.green,
              child: Material(
                type: MaterialType.transparency,
                child: ListTile(
                  title: Text('En priorité · ${euros(result.saving)} sur 12 mois', style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text('Économie estimée · ${priority.source.title}'),
                  trailing: const AppIcon(AppIcons.chevron, color: AppColors.green),
                  onTap: () => _open(result),
                ),
              ),
            ),
          );
        }
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Text(
            _queue.running
                ? 'Garde MyFakt ouvert. Tes résultats restent dans Factures.'
                : pending
                    ? 'Garde cochées celles à analyser.'
                    : 'Touche une facture pour voir son résultat.',
            style: const TextStyle(color: AppColors.muted, height: 1.4),
          ),
        );
      },
    );
  }

  Widget _card(ImportEntry<InvoiceFile> entry) {
    final source = entry.source, result = entry.result;
    final active = _queue.current == entry;
    final problem = result == null ? _problems[source.file] : null;
    final long = result == null && _tooLong(entry);
    final (String line, Color color) = result != null
        ? result.warning != null
            ? (result.warning!, AppColors.gold)
            : entry.duplicate
                ? ('Déjà dans le lot', AppColors.muted)
                : result.saving > 0
                    ? ('Économie estimée · ${euros(result.saving)} sur 12 mois', AppColors.greenLight)
                    : ('Voir le résultat', AppColors.muted)
        : active
            ? (_status, AppColors.greenLight)
            : problem != null
                ? (problem, AppColors.gold)
                : entry.error != null
                    ? (entry.error!, AppColors.gold)
                    : long
                        ? ('${_pagesRead(source)} pages : choisis-en $maxPdfPages au maximum', AppColors.gold)
                        : (source.detail(_pages[source.file]), AppColors.muted);
    final VoidCallback? tap = _busy
        ? null
        : result != null
            ? () => _open(result)
            : problem != null
                ? null
                : long
                    ? () => _configurePdf(entry, split: false)
                    : () => setState(() => entry.selected = !entry.selected);
    final checked = result == null && entry.selected;
    return LiquidGlass(
      radius: 22,
      shadow: false,
      tint: checked || active ? AppColors.green.withValues(alpha: .09) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            checked: result == null && problem == null && !long ? checked : null,
            child: Pressable(
              onTap: tap,
              scale: .985,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    _Page(image: _thumb(source), width: 50, height: 68, waiting: !_pages.containsKey(source.file) && problem == null),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(source.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                          const SizedBox(height: 3),
                          Text(line, style: TextStyle(color: color, fontSize: 13.5, height: 1.35, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox.square(
                      dimension: 28,
                      child: result != null
                          ? const Center(child: AppIcon(AppIcons.chevron, color: AppColors.muted))
                          : active
                              ? const Padding(padding: EdgeInsets.all(3), child: CircularProgressIndicator(strokeWidth: 2.6))
                              : problem != null || long
                                  ? const Center(child: AppIcon(AppIcons.info, color: AppColors.gold))
                                  : _Check(checked),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (!_busy && result == null && problem == null && (_hasPages(source) || _canUndoSplit(entry)))
            Padding(
              padding: const EdgeInsets.fromLTRB(68, 0, 8, 6),
              child: Wrap(
                spacing: 2,
                children: [
                  if (source.range == null || _pagesRead(source) > 1 || source.selectedPages != null)
                    _link('Choisir les pages', () => _configurePdf(entry, split: false)),
                  if (source.canSplit) _link('Séparer', () => _configurePdf(entry, split: true)),
                  if (_canUndoSplit(entry)) _link('Regrouper', () => _undoSplit(entry)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _link(String label, VoidCallback onTap) => TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10), minimumSize: const Size(44, 44)),
        child: Text(label, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
      );

  // ---------- bas de l'écran ----------

  Widget _footer(bool pending) {
    if (_queue.running) {
      return _single
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('Garde MyFakt ouvert quelques secondes.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)),
            )
          : GlassButton(
              label: _queue.stopping ? 'Arrêt en cours…' : 'Arrêter après cette facture',
              onTap: _queue.stopping ? null : () => setState(_queue.stop),
            );
    }
    if (!pending) {
      return GradientButton(label: 'Terminer', onTap: () => Navigator.pop(context));
    }
    final alone = _single ? _queue.entries.single : null;
    if (alone != null && _problems.containsKey(alone.source.file)) {
      return GradientButton(label: 'Choisir un autre fichier', onTap: () => Navigator.pop(context));
    }
    final usage = _usage;
    if (_checking || _splitting) return const Center(child: CircularProgressIndicator());
    if (usage == null) {
      return GlassButton(label: 'Revérifier le compteur', onTap: _refresh);
    }
    final count = alone == null ? _queue.selected : 1;
    final excess = count > usage.left;
    final delta = count - usage.left;
    final note = usage.exhausted
        ? 'Tes analyses reviennent ${firstOfMonthLabel(usage.resetsOn)}.'
        : excess
            ? 'Il te reste ${usage.left} analyse${usage.left > 1 ? 's' : ''}. Décoche $delta facture${delta > 1 ? 's' : ''}.'
            : 'Il te reste ${usage.left} analyse${usage.left > 1 ? 's' : ''} ce mois-ci';
    final long = alone != null && _tooLong(alone);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_queue.interruption != null && !usage.exhausted)
          Text(_queue.interruption!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.gold)),
        Text(note, textAlign: TextAlign.center, style: TextStyle(color: excess ? AppColors.gold : AppColors.muted, fontSize: 13.5)),
        const SizedBox(height: 12),
        GradientButton(
          label: long
              ? 'Choisir les pages'
              : alone != null
                  ? alone.error == null ? 'Analyser ma facture' : 'Réessayer'
                  : count == 0 ? 'Choisis une facture' : 'Analyser $count facture${count > 1 ? 's' : ''}',
          onTap: long
              ? () => _configurePdf(alone, split: false)
              : count == 0 || excess ? null : alone != null ? _runSingle : _run,
        ),
      ],
    );
  }
}

/// Une page en vraie grandeur, dans une fenêtre où l’on peut zoomer.
Future<void> _showPage(BuildContext context, String title, Future<Uint8List> image) => showDialog<void>(
      context: context,
      builder: (dialog) => Dialog(
        insetPadding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(title),
              trailing: IconButton(
                tooltip: 'Fermer',
                onPressed: () => Navigator.pop(dialog),
                icon: const AppIcon(AppIcons.close),
              ),
            ),
            Flexible(
              child: FutureBuilder<Uint8List>(
                future: image,
                builder: (_, snapshot) {
                  if (snapshot.hasError) {
                    return const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('Aperçu indisponible pour cette page.'),
                    );
                  }
                  if (!snapshot.hasData) {
                    return const Padding(
                      padding: EdgeInsets.all(28),
                      child: CircularProgressIndicator(),
                    );
                  }
                  return InteractiveViewer(
                    maxScale: 5,
                    child: Image.memory(snapshot.data!, fit: BoxFit.contain),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );

/// La feuille de papier, ou un repère discret tant qu’elle n’est pas lue.
class _Page extends StatelessWidget {
  const _Page({required this.image, this.width, this.height, this.waiting = false, this.radius = 8});
  final Uint8List? image;
  final double? width;
  final double? height;
  final bool waiting;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final picture = image;
    final empty = Center(
      child: waiting
          ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.4))
          : const AppIcon(AppIcons.document, size: 24, color: AppColors.muted),
    );
    return Container(
      width: width,
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: picture == null ? AppColors.surfaceHigh : Colors.white,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Colors.white.withValues(alpha: .14)),
      ),
      child: picture == null
          ? empty
          : Image.memory(
              picture,
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              gaplessPlayback: true,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => empty,
            ),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({required this.image, required this.waiting, required this.pages, this.onTap});
  final Uint8List? image;
  final bool waiting;
  final int pages;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: .73,
        child: Stack(
          clipBehavior: Clip.none,
          fit: StackFit.expand,
          children: [
            // Le reste du paquet, derrière la première page.
            for (final (angle, shift) in [if (pages > 2) (.07, 12.0), if (pages > 1) (.035, 6.0)])
              Transform.translate(
                offset: Offset(shift, shift * .4),
                child: Transform.rotate(
                  angle: angle,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0xFFD5DDD8),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.black.withValues(alpha: .18)),
                    ),
                  ),
                ),
              ),
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(color: AppColors.green.withValues(alpha: .28), blurRadius: 44),
                  BoxShadow(color: Colors.black.withValues(alpha: .45), blurRadius: 26, offset: const Offset(0, 14)),
                ],
              ),
              child: Semantics(
                label: 'Aperçu de la facture, toucher pour agrandir',
                button: onTap != null,
                child: Pressable(onTap: onTap, child: _Page(image: image, waiting: waiting, radius: 16)),
              ),
            ),
            if (image != null)
              Positioned(
                left: 10,
                bottom: 10,
                child: IgnorePointer(
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: AppColors.background.withValues(alpha: .78), shape: BoxShape.circle),
                    child: const AppIcon(AppIcons.search, size: 17),
                  ),
                ),
              ),
            // À côté de la page : le montant reste visible.
            const Positioned(right: -62, bottom: -12, child: IgnorePointer(child: ExcludeSemantics(child: Mascot(size: 80)))),
          ],
        ),
      );
}

class _Notice extends StatelessWidget {
  const _Notice(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.gold.withValues(alpha: .1),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.gold.withValues(alpha: .35)),
        ),
        child: Row(
          children: [
            const AppIcon(AppIcons.info, color: AppColors.gold),
            const SizedBox(width: 12),
            Expanded(child: Text(text, style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.w600, height: 1.4))),
          ],
        ),
      );
}

class _Option extends StatelessWidget {
  const _Option({required this.icon, required this.title, required this.subtitle, required this.onTap});
  final AppIconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        type: MaterialType.transparency,
        child: ListTile(
          onTap: onTap,
          minTileHeight: 62,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
          leading: AppIcon(icon, color: AppColors.greenLight),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)),
          subtitle: Text(subtitle, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
          trailing: const AppIcon(AppIcons.chevron, size: 20, color: AppColors.muted),
        ),
      );
}

class _Check extends StatelessWidget {
  const _Check(this.on);
  final bool on;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
        duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 160),
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: on ? AppColors.green : AppColors.background.withValues(alpha: .5),
          border: Border.all(color: on ? AppColors.green : Colors.white.withValues(alpha: .4), width: 1.8),
        ),
        child: on ? const Center(child: AppIcon(AppIcons.check, size: 17, color: AppColors.background)) : null,
      );
}

/// Les pages en images : on touche celles d’une facture, ou la première de chacune.
class _PagePicker extends StatefulWidget {
  const _PagePicker({
    required this.source,
    required this.first,
    required this.last,
    required this.split,
    required this.initial,
    required this.known,
    required this.onThumb,
  });
  final InvoiceFile source;
  final int first;
  final int last;
  final bool split;
  final List<int> initial;
  final Map<int, Uint8List> known;
  final void Function(int page, Uint8List image) onThumb;

  @override
  State<_PagePicker> createState() => _PagePickerState();
}

class _PagePickerState extends State<_PagePicker> {
  late final Set<int> _checked = widget.initial.toSet();
  late final _images = Map.of(widget.known);
  StreamSubscription<void>? _reading;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _reading = widget.source.thumbnails(widget.first, widget.last).listen(
      (thumb) {
        widget.onThumb(thumb.page, thumb.image);
        setState(() => _images[thumb.page] = thumb.image);
      },
      onError: (_) => setState(() => _done = true),
      onDone: () => setState(() => _done = true),
      cancelOnError: true,
    );
  }

  @override
  void dispose() {
    _reading?.cancel();
    super.dispose();
  }

  Widget _tile(int page, List<int> starts, bool full) {
    final locked = widget.split && page == 1;
    final on = locked || _checked.contains(page);
    final bill = starts.indexOf(page) + 1;
    return Column(
      children: [
        Expanded(
          child: Semantics(
            label: 'Page $page${widget.split && on ? ', début de la facture $bill' : ''}',
            button: true,
            selected: on,
            excludeSemantics: true,
            onTap: locked || (full && !on) ? null : () => _toggle(page),
            child: Opacity(
              opacity: full && !on ? .4 : 1,
              child: Pressable(
                onTap: locked || (full && !on) ? null : () => _toggle(page),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _Page(image: _images[page], waiting: !_done, radius: 12),
                    if (on)
                      DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          color: AppColors.green.withValues(alpha: .12),
                          border: Border.all(color: AppColors.greenDark, width: 3),
                        ),
                      ),
                    if (!widget.split) Positioned(right: 7, top: 7, child: _Check(on)),
                    if (widget.split && on)
                      Positioned(
                        left: 6, right: 6, top: 6,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                            decoration: BoxDecoration(color: AppColors.green, borderRadius: BorderRadius.circular(20)),
                            child: Text('Facture $bill', style: const TextStyle(color: AppColors.background, fontWeight: FontWeight.w800, fontSize: 12)),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        // Agrandir : vérifier une page avant de la garder.
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _showPage(context, 'Page $page', widget.source.previewPage(page)),
          child: Semantics(
            label: 'Agrandir la page $page',
            button: true,
            excludeSemantics: true,
            child: SizedBox(
              height: 44,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('$page', style: const TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(width: 6),
                    const AppIcon(AppIcons.search, size: 16, color: AppColors.muted),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _toggle(int page) => setState(() => _checked.contains(page) ? _checked.remove(page) : _checked.add(page));

  @override
  Widget build(BuildContext context) {
    final chosen = _checked.toList()..sort();
    final full = !widget.split && chosen.length >= maxPdfPages;
    final starts = [1, ...chosen];
    return FractionallySizedBox(
      heightFactor: .9,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 5,
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: .25), borderRadius: BorderRadius.circular(3)),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                widget.split ? 'Où commence chaque facture ?' : 'Quelles pages garder ?',
                style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, letterSpacing: -.4),
              ),
              const SizedBox(height: 6),
              Text(
                widget.split
                    ? 'Touche la première page de chaque facture.'
                    : 'Garde le total et le détail de ta facture. $maxPdfPages pages au maximum.',
                style: const TextStyle(color: AppColors.muted, height: 1.4),
              ),
              const SizedBox(height: 14),
              Expanded(
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 130, mainAxisExtent: 196, crossAxisSpacing: 12,
                  ),
                  itemCount: widget.last - widget.first + 1,
                  itemBuilder: (_, index) => _tile(widget.first + index, starts, full),
                ),
              ),
              const SizedBox(height: 10),
              GradientButton(
                label: chosen.isEmpty
                    ? widget.split ? 'Touche une page' : 'Choisis une page'
                    : widget.split
                        ? 'Séparer en ${chosen.length + 1} factures'
                        : 'Valider ${chosen.length} page${chosen.length > 1 ? 's' : ''}',
                onTap: chosen.isEmpty ? null : () => Navigator.pop(context, chosen),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
