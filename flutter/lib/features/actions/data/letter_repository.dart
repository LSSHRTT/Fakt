import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart' show PdfGoogleFonts;

import '../../../core/config/supabase_client.dart';
import 'letter_templates.dart';

/// Génère le PDF de la lettre et enregistre une trace dans generated_letters.
class LetterRepository {
  Future<Uint8List> buildPdf(LetterKind kind, Map<String, String> vars) async {
    final text = LetterTemplates.render(LetterTemplates.body(kind), vars);
    // Police Unicode : gère TOUT caractère saisi/extrait (apostrophes courbes,
    // tirets longs, symboles…). La police PDF par défaut (Helvetica) plante sur
    // les caractères hors WinAnsi -> on charge une TTF, avec repli si hors-ligne.
    pw.Font? font;
    try {
      font = await PdfGoogleFonts.openSansRegular();
    } catch (_) {/* hors-ligne : police standard en repli */}
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(48),
        build: (_) => pw.Text(
          text,
          style: pw.TextStyle(font: font, fontSize: 11, lineSpacing: 4),
        ),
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
