import 'dart:typed_data';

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
import '../ui/motion.dart';
import '../widgets.dart';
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
  bool get _busy => _queue.running || _splitting;
  bool get _sameAccount => mounted && AuthService.instance.user?.id == widget.ownerId;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    _queue.stop();
    super.dispose();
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
    void status(String message) {
      if (_sameAccount) setState(() => _status = message);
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
    status('Analyse de $label…');
    final id = await service.extract(doc, pages: input.pages);
    if (!_sameAccount) throw StateError('Session expirée');
    status('Comparaison des tarifs…');
    final comparison = await service.compare(id);
    if (!_sameAccount) throw StateError('Session expirée');
    Bill? bill;
    try {
      bill = await service.bill(id);
    } catch (_) {
      // L’extraction a réussi. Le détail pourra être rechargé sans nouvel envoi.
    }
    if (!_sameAccount) throw StateError('Session expirée');
    if (comparison.available || comparison.reason != null) _comparisons[id] = comparison;
    Analytics.log('scan_succeeded', {'source': 'import', 'category': bill?.category, 'savings': comparison.hasSavings});
    return _entryResult(id, bill, comparison, warning: input.warning);
  }

  ImportResult _entryResult(String id, Bill? bill, Comparison comparison, {String? warning}) {
    if (bill == null) {
      warning ??= 'Facture enregistrée. Ouvre-la pour recharger le détail.';
    } else if (bill.currency != 'EUR') {
      warning ??= 'Comparaison indisponible pour cette devise.';
    } else if (bill.partial || comparison.reason == 'partial') {
      warning ??= 'Lecture partielle. Vérifie le total et la période.';
    } else if (bill.scan?.hasConflict == true) {
      warning ??= 'Les pages se contredisent. Vérifie le détail de la facture.';
    } else if (comparison.reason == 'check_bill') {
      warning ??= 'Vérifie les montants lus avant toute comparaison.';
    }
    return (
      billId: id,
      bill: bill,
      saving: comparison.hasSavings && warning == null ? comparison.bestSavings : 0.0,
      warning: warning,
    );
  }

  Future<void> _run() async {
    if (_busy || _checking) return;
    await _queue.run(
      remaining: _remaining,
      analyze: _analyze,
      changed: () {
        if (mounted) setState(() => _status = 'En cours…');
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
      final chosen = await showModalBottomSheet<List<int>>(
        context: context,
        isScrollControlled: true,
        backgroundColor: AppColors.surface,
        builder: (_) => _PagePicker(
          preview: source.previewPage,
          split: split,
          first: split ? 2 : first,
          last: last,
          initial: split ? const [] : source.selectedPages ?? const [],
        ),
      );
      if (!mounted || chosen == null || chosen.isEmpty) return;
      final index = _queue.entries.indexOf(entry);
      if (split) {
        _queue.entries.replaceRange(index, index + 1, [
          for (final range in invoiceRanges(pages, chosen.toSet()))
            ImportEntry(InvoiceFile(source.file, range: range)),
        ]);
      } else {
        // Une seule nouvelle entrée cochée pour la même facture, même si
        // l’utilisateur vient de corriger un échec du premier essai.
        _queue.entries[index] = ImportEntry(InvoiceFile(
          source.file,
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
      _queue.entries.insert(index, ImportEntry(InvoiceFile(file)));
    });
  }

  @override
  Widget build(BuildContext context) {
    final pending = _queue.entries.any((e) => e.result == null);
    final priority = _queue.priority;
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
                              ? 'Analyse ${_queue.started} sur ${_queue.total}'
                              : pending ? 'Mes fichiers' : 'Analyse terminée',
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_busy) const LinearProgressIndicator(),
                  Expanded(
                    child: ListView.builder(
                      itemCount: _queue.entries.length + 1,
                      itemBuilder: (context, index) {
                        if (index > 0) return _row(_queue.entries[index - 1]);
                        if (!_busy && priority != null) {
                          final result = priority.result!;
                          return LiquidGlass(
                            radius: 20,
                            child: ListTile(
                              title: Text('En priorité · ${euros(result.saving)} sur 12 mois'),
                              subtitle: Text('Économie estimée · ${priority.source.label}'),
                              trailing: const AppIcon(AppIcons.chevron, color: AppColors.green),
                              onTap: () => _open(result),
                            ),
                          );
                        }
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            _queue.running
                                ? 'Garde MyFakt ouvert. Tes résultats restent dans Factures.'
                                : pending
                                    ? 'Une analyse par facture, jusqu’à $maxPdfPages pages. Au-delà, touche « Choisir les pages ». '
                                        'Pour plusieurs factures dans le même PDF, touche « Séparer ».'
                                    : 'Touche une facture pour voir ton résultat. Tu la retrouveras dans Factures.',
                            style: const TextStyle(color: AppColors.muted, height: 1.4),
                          ),
                        );
                      },
                    ),
                  ),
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

  Widget _row(ImportEntry<InvoiceFile> entry) {
    final result = entry.result;
    final active = _queue.current == entry;
    final error = entry.error;
    final label = entry.source.label;
    if (result != null) {
      return ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const AppIcon(AppIcons.checkCircle, color: AppColors.green),
        title: Text(label, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          result.warning ?? (entry.duplicate ? 'Déjà dans le lot' : 'Voir le résultat'),
          style: TextStyle(color: result.warning == null ? AppColors.muted : AppColors.gold),
        ),
        trailing: const AppIcon(AppIcons.chevron),
        onTap: _busy ? null : () => _open(result),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: entry.selected,
          onChanged: _busy ? null : (value) => setState(() => entry.selected = value == true),
          title: Text(label, maxLines: 2, overflow: TextOverflow.ellipsis),
          subtitle: active
              ? Text(_status, style: const TextStyle(color: AppColors.greenLight))
              : error == null
                  ? null
                  : Text(error, style: const TextStyle(color: AppColors.gold)),
        ),
        if (!_busy && entry.source.isPdf)
          Wrap(
            spacing: 8,
            children: [
              TextButton(
                onPressed: () => _configurePdf(entry, split: false),
                child: const Text('Choisir les pages'),
              ),
              if (entry.source.canSplit)
                TextButton(onPressed: () => _configurePdf(entry, split: true), child: const Text('Séparer')),
              if (_canUndoSplit(entry))
                TextButton(onPressed: () => _undoSplit(entry), child: const Text('Regrouper')),
            ],
          ),
      ],
    );
  }

  Widget _footer(bool pending) {
    if (_queue.running) {
      return GlassButton(
        label: _queue.stopping ? 'Arrêt en cours…' : 'Arrêter après cette facture',
        onTap: _queue.stopping ? null : () => setState(_queue.stop),
      );
    }
    if (!pending) {
      return GradientButton(label: 'Terminer', onTap: () => Navigator.pop(context));
    }
    final usage = _usage;
    if (_checking || _splitting) return const Center(child: CircularProgressIndicator());
    if (usage == null) {
      return GlassButton(label: 'Revérifier le compteur', onTap: _refresh);
    }
    final count = _queue.selected;
    final excess = count > usage.left;
    final delta = count - usage.left;
    final note = usage.exhausted
        ? 'Tes analyses reviennent ${firstOfMonthLabel(usage.resetsOn)}.'
        : excess
            ? 'Il te reste ${usage.left} analyse${usage.left > 1 ? 's' : ''}. Décoche $delta facture${delta > 1 ? 's' : ''}.'
            : '${usage.left} analyse${usage.left > 1 ? 's' : ''} disponible${usage.left > 1 ? 's' : ''} ce mois-ci';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_queue.interruption != null && !usage.exhausted)
          Text(_queue.interruption!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.gold)),
        Text(note, textAlign: TextAlign.center, style: TextStyle(color: excess ? AppColors.gold : AppColors.muted)),
        const SizedBox(height: 12),
        GradientButton(
          label: count == 0 ? 'Choisis une facture' : 'Analyser $count facture${count > 1 ? 's' : ''}',
          onTap: count == 0 || excess ? null : _run,
        ),
      ],
    );
  }
}

class _PagePicker extends StatefulWidget {
  const _PagePicker({
    required this.preview,
    required this.first,
    required this.last,
    required this.split,
    required this.initial,
  });
  final int first;
  final int last;
  final Future<Uint8List> Function(int) preview;
  final bool split;
  final List<int> initial;

  @override
  State<_PagePicker> createState() => _PagePickerState();
}

class _PagePickerState extends State<_PagePicker> {
  late final Set<int> _checked = widget.initial.toSet();

  Future<void> _preview(int page) async {
    final image = widget.preview(page);
    await showDialog<void>(
      context: context,
      builder: (dialog) => Dialog(
        insetPadding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text('Page $page'),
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
  }

  @override
  Widget build(BuildContext context) {
    final chosen = _checked.toList()..sort();
    final full = !widget.split && chosen.length >= maxPdfPages;
    return FractionallySizedBox(
      heightFactor: .85,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.split ? 'Où commence chaque facture ?' : 'Les pages d’une seule facture',
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(
                widget.split
                    ? 'La première commence en page 1. Coche seulement la première page de chaque facture suivante.'
                    : 'Une seule analyse pour 1 à $maxPdfPages pages, même non consécutives. '
                        'Seules ces pages seront lues. Inclus le total TTC, la période et le détail du contrat ou de la consommation.',
                style: const TextStyle(color: AppColors.muted, height: 1.4),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: widget.last - widget.first + 1,
                  itemBuilder: (context, index) {
                    final page = widget.first + index;
                    final checked = _checked.contains(page);
                    return CheckboxListTile(
                      title: Text('Page $page'),
                      secondary: IconButton(
                        tooltip: 'Aperçu de la page $page',
                        icon: const AppIcon(AppIcons.search),
                        onPressed: () => _preview(page),
                      ),
                      value: checked,
                      onChanged: full && !checked
                          ? null
                          : (value) => setState(() {
                              if (value == true) {
                                _checked.add(page);
                              } else {
                                _checked.remove(page);
                              }
                            }),
                    );
                  },
                ),
              ),
              if (!widget.split && chosen.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    '${chosen.length} / $maxPdfPages · p. ${chosen.join(', ')}',
                    textAlign: TextAlign.center,
                  ),
                ),
              GradientButton(
                label: chosen.isEmpty
                    ? 'Choisis une page'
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
