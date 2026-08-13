import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/fakt_ui.dart';
import '../../../core/widgets/visual_signature.dart';
import '../../../core/engagement/engagement_service.dart';
import '../../../core/usage/usage_service.dart';
import '../../extraction/domain/bill.dart';
import '../data/letter_repository.dart';
import '../data/letter_templates.dart';

/// Écran de génération de lettre de résiliation.
/// Pré-remplit depuis la facture, demande les champs manquants, génère le PDF.
class LetterScreen extends StatefulWidget {
  final Bill bill;
  final String? billId;
  final String? customerName;
  const LetterScreen({
    super.key,
    required this.bill,
    this.billId,
    this.customerName,
  });

  @override
  State<LetterScreen> createState() => _LetterScreenState();
}

class _LetterScreenState extends State<LetterScreen> {
  final _repo = LetterRepository();
  late final LetterKind _kind = LetterTemplates.kindFor(widget.bill.category);

  late final _name = TextEditingController(
    text: widget.customerName ?? widget.bill.customer?.name ?? '',
  );
  final _address = TextEditingController();
  late final _city = TextEditingController();
  late final _postal = TextEditingController(
    text: widget.bill.customer?.postalCode ?? '',
  );
  late final _contract = TextEditingController(
    text: widget.bill.customer?.contractNumber ?? '',
  );
  final _providerAddress = TextEditingController();
  bool _generating = false;

  String get _effectiveDate {
    final d = DateTime.now().add(
      Duration(days: LetterTemplates.noticeDays(_kind)),
    );
    return DateFormat('dd/MM/yyyy').format(d);
  }

  /// Hamon et résiliation infra-annuelle n'ouvrent le droit qu'**après 1 an** de
  /// contrat (docs/05 §6). On ne connaît pas toujours la date de souscription :
  /// on avertit explicitement plutôt que d'affirmer à tort « souscrit depuis +1 an ».
  bool get _needsOneYear =>
      _kind == LetterKind.assuranceHamon ||
      _kind == LetterKind.mutuelleInfraAnnuelle;

  Map<String, String> get _vars => {
    'customer_name': _name.text,
    'customer_address': _address.text,
    'postal_code': _postal.text,
    'city': _city.text,
    'provider_name':
        widget.bill.provider?.name ?? widget.bill.provider?.rawName ?? '',
    'provider_address': _providerAddress.text,
    'contract_number': _contract.text,
    'plan_name': widget.bill.contract?.planName ?? '',
    'today': DateFormat('dd/MM/yyyy').format(DateTime.now()),
    'effective_date': _effectiveDate,
  };

  Future<void> _generate() async {
    // Freemium : 1 lettre gratuite / mois, illimité en Premium.
    final can = await UsageService.instance.canGenerateLetter();
    if (!mounted) return;
    if (!can) {
      context.push('/premium');
      return;
    }
    setState(() => _generating = true);
    try {
      final pdf = await _repo.buildPdf(_kind, _vars);
      // Le partage du PDF est l'essentiel -> on le fait AVANT la trace en base.
      await Printing.sharePdf(bytes: pdf, filename: 'resiliation_myfakt.pdf');
      // Rétention : compte la lettre générée (déclenche la demande de note).
      try {
        await EngagementService.instance.recordLetter();
      } catch (_) {
        /* non bloquant */
      }
      // Trace best-effort : ne doit JAMAIS empêcher la génération du PDF.
      try {
        await _repo.recordGeneratedLetter(kind: _kind, billId: widget.billId);
      } catch (_) {
        /* trace optionnelle */
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Impossible de générer le PDF : $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _city.dispose();
    _postal.dispose();
    _contract.dispose();
    _providerAddress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(LetterTemplates.title(_kind))),
      body: FaktBackground(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FaktPageHero(
                eyebrow: 'Document prêt à agir',
                title: 'Une lettre claire, sans page blanche',
                subtitle:
                    'Les données déjà lues préparent le document. Tu vérifies, MyFakt compose le PDF.',
                icon: Icons.edit_document,
                tone: FaktSceneTone.brand,
                trailing: const FaktDocumentVisual(
                  width: 92,
                  height: 118,
                  label: 'PDF',
                ),
                footer: FaktSignalRail(
                  labels: const ['Informations', 'Vérification', 'PDF'],
                  active: _generating ? 2 : 1,
                  color: AppColors.accent,
                ),
              ),
              const SizedBox(height: 18),
              FaktNotice(
                title: 'Prise d\'effet estimée : $_effectiveDate',
                message:
                    'préavis ${LetterTemplates.noticeDays(_kind)} j. Pour les assurances, privilégie l’envoi en recommandé.',
                icon: Icons.event_available_outlined,
              ),
              if (_needsOneYear) ...[
                const SizedBox(height: 14),
                const FaktNotice(
                  title: 'Ancienneté du contrat',
                  message:
                      'Ce cadre n’est valable qu’après 1 an de contrat. Vérifie l’ancienneté de ton contrat avant d’envoyer.',
                  tone: FaktNoticeTone.warning,
                ),
              ],
              const SizedBox(height: 18),
              const FaktSectionHeader(
                eyebrow: 'Informations de la lettre',
                title: 'Vérifie et complète',
              ),
              const SizedBox(height: 12),
              FaktCard(
                child: Column(
                  children: [
                    _field(_name, 'Nom et prénom'),
                    _field(_address, 'Adresse'),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final stacked =
                            constraints.maxWidth < 340 ||
                            MediaQuery.textScalerOf(context).scale(1) > 1.2;
                        final postal = _field(_postal, 'Code postal');
                        final city = _field(_city, 'Ville');
                        if (stacked) {
                          return Column(children: [postal, city]);
                        }
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 2, child: postal),
                            const SizedBox(width: 12),
                            Expanded(flex: 3, child: city),
                          ],
                        );
                      },
                    ),
                    _field(_contract, 'N° de contrat / client'),
                    _field(
                      _providerAddress,
                      'Adresse du fournisseur (optionnel)',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              FaktButton(
                onPressed: _generate,
                loading: _generating,
                icon: Icons.picture_as_pdf_rounded,
                label: 'Générer et partager le PDF',
              ),
              const SizedBox(height: 12),
              Text(
                'MyFakt fournit un modèle. Vérifie ta situation contractuelle avant envoi — ceci n’est pas un conseil juridique.',
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(TextEditingController c, String label) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      controller: c,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
    ),
  );
}
