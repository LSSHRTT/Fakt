import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models.dart' show frDate, isoDate;
import '../questions.dart';
import '../theme.dart';
import '../ui/app_icons.dart';
import '../ui/motion.dart';
import '../ui/verdict_cards.dart';
import '../verdict.dart' show formatNumber;

/// Corrige ce que MyFakt a lu. Renvoie seulement les champs changés, null si la feuille est fermée.
Future<Map<String, Object?>?> showCorrectSheet(BuildContext context, List<EditField> fields) => showModalBottomSheet<Map<String, Object?>>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: AppColors.surface,
  builder: (_) => _CorrectSheet(fields),
);

class _CorrectSheet extends StatefulWidget {
  const _CorrectSheet(this.fields);

  final List<EditField> fields;

  @override
  State<_CorrectSheet> createState() => _CorrectSheetState();
}

class _CorrectSheetState extends State<_CorrectSheet> {
  late final Map<String, Object?> _picked = {for (final f in widget.fields) f.id: f.value};
  late final Map<String, String> _initial = {
    for (final f in widget.fields)
      if (f.isDate) f.id: frDate(f.value as String?) ?? '' else if (f.input != null) f.id: f.value is num ? formatNumber((f.value! as num).toDouble()) : '',
  };
  late final _texts = {for (final e in _initial.entries) e.key: TextEditingController(text: e.value)};
  Map<String, String> _errors = {};

  @override
  void dispose() {
    for (final c in _texts.values) {
      c.dispose();
    }
    super.dispose();
  }

  /// Champ changé : texte différent, ou choix différent (« Illimité » vide le nombre de Go).
  bool _changed(EditField f) {
    final text = _texts[f.id]?.text.trim();
    if (text != null && text.isNotEmpty) return text != _initial[f.id];
    return text == null || f.choices.isNotEmpty ? _picked[f.id] != f.value : _initial[f.id]!.isNotEmpty;
  }

  void _save() {
    final changes = <String, Object?>{}, errors = <String, String>{};
    for (final f in widget.fields.where(_changed)) {
      final text = _texts[f.id]?.text.trim() ?? '';
      if (text.isEmpty) {
        // Un choix, ou un champ vidé. Une valeur nécessaire au calcul ne s'efface pas.
        final value = f.choices.isEmpty ? null : _picked[f.id];
        if (value == null && !f.optional) errors[f.id] = f.isDate ? 'Indique la date.' : f.input!.rule;
        changes[f.id] = value;
      } else {
        final value = f.isDate ? isoDate(text) : f.input!.parse(text);
        if (value == null) errors[f.id] = f.isDate ? 'Cette date n’existe pas.' : f.input!.rule;
        changes[f.id] = value;
      }
    }
    String? date(String id) => changes.containsKey(id) ? changes[id] as String? : _picked[id] as String?;
    final start = date('period_start'), end = date('period_end');
    if (errors.isEmpty && start != null && end != null && end.compareTo(start) <= 0) errors['period_end'] = 'La fin doit être après le début.';
    setState(() => _errors = errors);
    if (errors.isEmpty) Navigator.of(context).pop(changes);
  }

  Widget _field(EditField f) {
    final text = _texts[f.id];
    final label = Text(f.label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5));
    void changed(String _) => setState(() {
      _errors.remove(f.id);
      // Un nombre tapé remplace « Illimité ».
      if (f.choices.isNotEmpty) _picked[f.id] = null;
    });
    final field = text == null ? null
        : f.isDate
            ? TextField(
                controller: text,
                keyboardType: TextInputType.number,
                inputFormatters: const [_DateFormatter()],
                onTapOutside: (_) => FocusScope.of(context).unfocus(),
                onChanged: changed,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                decoration: InputDecoration(
                  labelText: f.label, hintText: 'JJ/MM/AAAA', errorText: _errors[f.id], errorMaxLines: 3, fillColor: Colors.white.withValues(alpha: .05),
                ),
              )
            : NumberField(input: f.input!, controller: text, error: _errors[f.id], onChanged: changed);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (field == null) ...[label, const SizedBox(height: 8)] else field,
      if (f.choices.isNotEmpty) ...[
        if (field != null) const SizedBox(height: 8),
        ChoiceChips(
          choices: f.choices,
          selected: _picked[f.id],
          onPick: (c) => setState(() {
            _errors.remove(f.id);
            _picked[f.id] = c.value;
            text?.clear();
          }),
        ),
      ],
    ]);
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 8, 4),
        child: Row(children: [
          const Expanded(child: Text('Corriger la lecture', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: -.5))),
          IconButton(tooltip: 'Fermer', onPressed: () => Navigator.of(context).pop(), icon: const AppIcon(AppIcons.close)),
        ]),
      ),
      Flexible(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          children: [
            const Text('Change seulement ce qui est faux. Le résultat se recalcule aussitôt.', style: TextStyle(color: AppColors.muted, height: 1.4)),
            for (final f in widget.fields) ...[const SizedBox(height: 18), _field(f)],
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: GradientButton(label: 'Enregistrer', icon: AppIcons.check, onTap: widget.fields.any(_changed) ? _save : null),
      ),
    ]),
  );
}

/// « 14032026 » s'écrit « 14/03/2026 » sans taper les barres.
class _DateFormatter extends TextInputFormatter {
  const _DateFormatter();

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final all = newValue.text.replaceAll(RegExp(r'\D'), ''), digits = all.length > 8 ? all.substring(0, 8) : all;
    final text = [
      digits.substring(0, digits.length.clamp(0, 2)),
      if (digits.length > 2) digits.substring(2, digits.length.clamp(2, 4)),
      if (digits.length > 4) digits.substring(4),
    ].join('/');
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}
