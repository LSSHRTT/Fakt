import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart' show PdfGoogleFonts;

import 'package:fakt/features/actions/core/config/supabase_client.dart';
import 'letter_templates.dart';

/// Génère le PDF de la lettre et enregistre une trace dans generated_letters.
///
/// Mise en page « courrier administratif » (docs/05) : bloc expéditeur en haut à
/// gauche, bloc destinataire à droite, date, objet en gras, mention LRAR le cas
/// échéant, corps justifié, signature. Bien plus pro que l'ancien bloc de texte
/// unique. Polices Unicode chargées (repli propre hors-ligne).
class LetterRepository {
  Future<Uint8List> buildPdf(LetterKind kind, Map<String, String> vars) async {
    final spec = LetterTemplates.spec(kind);
    String r(String s) => LetterTemplates.render(s, vars);

    // Polices Unicode (apostrophes courbes, €, tirets longs…). La police PDF par
    // défaut (Helvetica) plante hors WinAnsi -> on charge des TTF, avec repli.
    pw.Font? base, bold;
    try {
      base = await PdfGoogleFonts.openSansRegular();
      bold = await PdfGoogleFonts.openSansBold();
    } catch (_) {
      /* hors-ligne : polices standard en repli */
    }

    final theme = base != null
        ? pw.ThemeData.withFont(base: base, bold: bold)
        : pw.ThemeData.base();
    const accent = PdfColor.fromInt(0xFF0FB981); // menthe MyFakt

    final doc = pw.Document(
      title: LetterTemplates.title(kind),
      author: 'MyFakt',
    );

    pw.Widget para(String text) => pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 11),
      child: pw.Text(
        r(text),
        textAlign: pw.TextAlign.justify,
        style: const pw.TextStyle(fontSize: 11, lineSpacing: 3.2),
      ),
    );

    final providerAddress = r('{{provider_address}}');
    final hasProviderAddress =
        providerAddress.trim().isNotEmpty && providerAddress != '________';

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        theme: theme,
        margin: const pw.EdgeInsets.fromLTRB(56, 54, 56, 48),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // --- Expéditeur (haut gauche) ---
              pw.Text(
                r('{{customer_name}}'),
                style: pw.TextStyle(
                  fontSize: 11,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.Text(
                r('{{customer_address}}'),
                style: const pw.TextStyle(fontSize: 11),
              ),
              pw.Text(
                r('{{postal_code}} {{city}}'),
                style: const pw.TextStyle(fontSize: 11),
              ),

              pw.SizedBox(height: 26),

              // --- Destinataire (bloc à droite) ---
              pw.Align(
                alignment: pw.Alignment.centerRight,
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      r('{{provider_name}}'),
                      style: pw.TextStyle(
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    if (hasProviderAddress)
                      pw.Text(
                        providerAddress,
                        style: const pw.TextStyle(fontSize: 11),
                      ),
                    pw.Text(
                      'Service Résiliations',
                      style: const pw.TextStyle(fontSize: 11),
                    ),
                  ],
                ),
              ),

              pw.SizedBox(height: 26),

              // --- Date (droite) ---
              pw.Align(
                alignment: pw.Alignment.centerRight,
                child: pw.Text(
                  r('À {{city}}, le {{today}}'),
                  style: const pw.TextStyle(fontSize: 11),
                ),
              ),

              pw.SizedBox(height: 22),

              // --- Mention LRAR ---
              if (spec.registeredMail) ...[
                pw.Text(
                  'Lettre recommandée avec accusé de réception',
                  style: pw.TextStyle(
                    fontSize: 10.5,
                    fontWeight: pw.FontWeight.bold,
                    fontStyle: pw.FontStyle.italic,
                  ),
                ),
                pw.SizedBox(height: 12),
              ],

              // --- Objet + référence ---
              pw.Text(
                'Objet : ${r(spec.subject)}',
                style: pw.TextStyle(
                  fontSize: 11.5,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 3),
              pw.Text(
                '${spec.referenceLabel} : ${r('{{contract_number}}')}',
                style: const pw.TextStyle(fontSize: 11),
              ),

              pw.SizedBox(height: 20),

              // --- Corps ---
              pw.Text(
                'Madame, Monsieur,',
                style: const pw.TextStyle(fontSize: 11),
              ),
              pw.SizedBox(height: 12),
              ...spec.paragraphs.map(para),
              pw.SizedBox(height: 4),
              pw.Text(spec.closing, style: const pw.TextStyle(fontSize: 11)),

              pw.SizedBox(height: 34),

              // --- Signature (droite) ---
              pw.Align(
                alignment: pw.Alignment.centerRight,
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Text(
                      'Signature',
                      style: const pw.TextStyle(
                        fontSize: 9,
                        color: PdfColors.grey600,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      r('{{customer_name}}'),
                      style: pw.TextStyle(
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),

              pw.Spacer(),

              // --- Pied de page discret ---
              pw.Divider(color: PdfColors.grey300, thickness: .5),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Généré avec MyFakt — myfakt.fr',
                    style: const pw.TextStyle(
                      fontSize: 8,
                      color: PdfColors.grey500,
                    ),
                  ),
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: pw.BoxDecoration(
                      color: accent,
                      borderRadius: pw.BorderRadius.circular(3),
                    ),
                    child: pw.Text(
                      'MyFakt',
                      style: pw.TextStyle(
                        fontSize: 8,
                        color: PdfColors.white,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
    return doc.save();
  }

  /// Trace la lettre générée (le PDF peut aussi être uploadé dans Storage).
  Future<void> recordGeneratedLetter({
    required LetterKind kind,
    String? billId,
    String? actionId,
  }) async {
    final uid = supabase.auth.currentUser?.id;
    if (uid == null) return;
    await supabase.from('generated_letters').insert({
      'user_id': uid,
      'bill_id': billId,
      'action_id': actionId,
      'letter_type': kind.name,
    });
  }
}
