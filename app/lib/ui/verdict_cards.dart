import 'package:flutter/material.dart';

import '../models.dart' show Bill, euros;
import '../questions.dart';
import '../theme.dart';
import '../verdict.dart';
import '../widgets.dart' show openLink;
import 'app_icons.dart';
import 'liquid_glass.dart';
import 'mascot.dart';
import 'motion.dart';

/// Cartes du résultat. Les phrases viennent de verdict.dart et questions.dart.

const _orange = Color(0xFFFB923C);
const _muted = TextStyle(color: AppColors.muted, fontSize: 15, height: 1.45);

/// Le verdict en deux ou trois mots, ou ce qui est en cours.
class Pill extends StatelessWidget {
  const Pill(this.label, this.color, AppIconData this.icon, {super.key});
  const Pill.busy(this.label, {super.key}) : color = AppColors.cyan, icon = null;

  final String label;
  final Color color;
  final AppIconData? icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(10, 7, 14, 7),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .14),
      borderRadius: BorderRadius.circular(99),
      border: Border.all(color: color.withValues(alpha: .45)),
    ),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      if (icon != null) AppIcon(icon!, size: 17, color: color, strokeWidth: 2)
      else SizedBox.square(dimension: 14, child: CircularProgressIndicator(strokeWidth: 2, color: color)),
      const SizedBox(width: 7),
      Flexible(child: Text(label, style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.w800))),
    ]),
  );
}

/// Où se situe la facture : du moins cher au plus cher, ou autour d'une moyenne.
class PriceBar extends StatelessWidget {
  const PriceBar(this.scale, {super.key});

  final PriceScale scale;

  static const _bubble = TextStyle(color: AppColors.background, fontSize: 13, fontWeight: FontWeight.w800);

  @override
  Widget build(BuildContext context) {
    final s = scale, mid = s.mid;
    Widget end((String, String) t, CrossAxisAlignment side, Color color) {
      final align = side == CrossAxisAlignment.end ? TextAlign.end : TextAlign.start;
      return Column(crossAxisAlignment: side, children: [
        Text(t.$1, textAlign: align, style: const TextStyle(fontSize: 12.5, color: AppColors.muted)),
        if (t.$2.isNotEmpty) Text(t.$2, textAlign: align, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: color)),
      ]);
    }

    return Semantics(
      label: [s.you, ?mid, for (final t in [s.left, s.right]) '${t.$1} ${t.$2}'.trim()].join('. '),
      excludeSemantics: true,
      child: Column(children: [
        LayoutBuilder(builder: (context, box) {
          final width = box.maxWidth;
          // Largeur réelle de la bulle, pour la centrer pile au-dessus du repère.
          final text = TextPainter(
            text: TextSpan(text: s.you, style: DefaultTextStyle.of(context).style.merge(_bubble)),
            textDirection: TextDirection.ltr, textScaler: MediaQuery.textScalerOf(context), maxLines: 1,
          )..layout();
          final bubble = (text.width + 21).clamp(0.0, width);
          text.dispose();
          return TweenAnimationBuilder<double>(
            tween: Tween(begin: mid == null ? 0 : .5, end: s.at),
            duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 1100),
            curve: Curves.easeOutCubic,
            builder: (context, at, _) {
              final x = (width * at).clamp(12.0, width - 12);
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(
                  padding: EdgeInsets.only(left: (x - bubble / 2).clamp(0.0, width - bubble)),
                  child: Container(
                    width: bubble,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(9)),
                    child: FittedBox(fit: BoxFit.scaleDown, child: Text(s.you, maxLines: 1, style: _bubble)),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 20,
                  child: Stack(alignment: Alignment.centerLeft, clipBehavior: Clip.none, children: [
                    Container(
                      height: 9,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(9),
                        gradient: const LinearGradient(colors: [AppColors.green, AppColors.gold, _orange]),
                      ),
                    ),
                    if (mid != null) Center(child: Container(width: 3, height: 19, color: Colors.white.withValues(alpha: .75))),
                    Positioned(
                      left: x - 10,
                      child: Container(
                        width: 20, height: 20,
                        decoration: BoxDecoration(
                          color: Colors.white, shape: BoxShape.circle,
                          border: Border.all(color: AppColors.background, width: 4),
                          boxShadow: const [BoxShadow(color: Colors.white24, blurRadius: 10)],
                        ),
                      ),
                    ),
                  ]),
                ),
              ]);
            },
          );
        }),
        const SizedBox(height: 6),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(flex: 3, child: end(s.left, CrossAxisAlignment.start, mid == null ? AppColors.greenLight : AppColors.text)),
          if (mid != null)
            Expanded(flex: 4, child: Text(mid, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800))),
          Expanded(flex: 3, child: end(s.right, CrossAxisAlignment.end, AppColors.text)),
        ]),
      ]),
    );
  }
}

/// La réponse après un scan : trop cher, bien placé, ou la place face à une moyenne.
class VerdictCard extends StatelessWidget {
  const VerdictCard({super.key, required this.bill, required this.verdict, this.busy});

  final Bill bill;
  final Verdict verdict;

  /// Ce qui est en cours : le montant affiché va changer.
  final String? busy;

  @override
  Widget build(BuildContext context) {
    final t = verdictText(bill, verdict), scale = priceScale(bill, verdict);
    final high = verdict.status == VerdictStatus.overpaying || verdict.status == VerdictStatus.aboveAverage;
    final color = high ? AppColors.gold : AppColors.greenLight;
    final still = MediaQuery.disableAnimationsOf(context);
    final open = t.url == null ? null : () => openLink(context, t.url!);
    return LiquidGlass(
      radius: 28,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Align(
          alignment: Alignment.centerLeft,
          child: busy != null ? Pill.busy(busy!) : Pill(t.pill, high ? AppColors.gold : AppColors.green, switch (verdict.status) {
            VerdictStatus.overpaying => AppIcons.euro,
            VerdictStatus.aboveAverage => AppIcons.stats,
            _ => AppIcons.checkCircle,
          }),
        ),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: CountUp(
                  value: t.value,
                  duration: still ? Duration.zero : const Duration(milliseconds: 900),
                  format: (v) => v.round() == t.value.round() ? t.amount : euros(v, decimals: 0),
                  style: TextStyle(fontSize: 50, height: 1, fontWeight: FontWeight.w900, letterSpacing: -2, color: color),
                ),
              ),
              const SizedBox(height: 4),
              Text(t.unit, style: const TextStyle(fontSize: 18, height: 1.25, fontWeight: FontWeight.w800, letterSpacing: -.3)),
            ]),
          ),
          Mascot(
            mood: verdict.status == VerdictStatus.overpaying ? MascotMood.celebrate
                : verdict.status == VerdictStatus.aboveAverage ? MascotMood.searching : MascotMood.ok,
            size: 82,
          ),
        ]),
        const SizedBox(height: 12),
        Text(t.sentence, style: const TextStyle(fontSize: 15, height: 1.45)),
        for (final line in warningLines(bill, verdict)) ...[
          const SizedBox(height: 12),
          _Warning(line),
        ],
        if (scale != null) ...[const SizedBox(height: 18), PriceBar(scale)],
        if (t.button != null) ...[
          const SizedBox(height: 20),
          t.soft ? GlassButton(label: t.button!, icon: AppIcons.outward, onTap: open)
              : GradientButton(label: t.button!, icon: AppIcons.outward, onTap: open),
        ],
        const SizedBox(height: 20),
        _Note(t.proof, AppIcons.checkCircle, AppColors.green),
        for (final line in assumptionLines(bill, verdict)) ...[
          const SizedBox(height: 8),
          _Note(line, AppIcons.info, AppColors.muted),
        ],
      ]),
    );
  }
}

class _Warning extends StatelessWidget {
  const _Warning(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.gold.withValues(alpha: .1),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.gold.withValues(alpha: .3)),
    ),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Padding(padding: EdgeInsets.only(top: 1), child: AppIcon(AppIcons.calendar, size: 18, color: AppColors.gold)),
      const SizedBox(width: 10),
      Expanded(child: Text(text, style: const TextStyle(fontSize: 14, height: 1.4))),
    ]),
  );
}

class _Note extends StatelessWidget {
  const _Note(this.text, this.icon, this.color);

  final String text;
  final AppIconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Padding(padding: const EdgeInsets.only(top: 1), child: AppIcon(icon, size: 16, color: color)),
    const SizedBox(width: 8),
    Expanded(child: Text(text, style: const TextStyle(fontSize: 12.5, height: 1.4, color: AppColors.muted))),
  ]);
}

/// Une question à la place d'une impasse. La réponse part au toucher.
class QuestionCard extends StatefulWidget {
  const QuestionCard({
    super.key, required this.question, required this.onAnswer, required this.onAddPage, required this.onCorrect,
    this.remaining = 1, this.busy, this.onRestart,
  });

  final Question question;

  /// Questions encore sans réponse, celle-ci comprise.
  final int remaining;
  final String? busy;
  final void Function(Object value, bool typed) onAnswer;
  final VoidCallback onAddPage, onCorrect;
  final VoidCallback? onRestart;

  @override
  State<QuestionCard> createState() => _QuestionCardState();
}

class _QuestionCardState extends State<QuestionCard> {
  late bool _answering = widget.question.known == null;
  late bool _typing = widget.question.choices.isEmpty;
  final _text = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    final value = widget.question.input!.parse(_text.text);
    setState(() => _error = value == null ? widget.question.input!.rule : null);
    if (value == null) return;
    FocusScope.of(context).unfocus();
    widget.onAnswer(value, true);
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.question, check = q.id == 'confirm' || q.correct;
    void answer(Choice c) => widget.onAnswer(c.value, false);
    return LiquidGlass(
      radius: 28,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: widget.busy != null ? Pill.busy(widget.busy!) : Pill(
                check ? 'Petite vérification' : widget.remaining > 1 ? 'Encore ${widget.remaining} questions' : 'Plus qu’une question',
                AppColors.cyan, AppIcons.help,
              ),
            ),
          ),
          const Mascot(mood: MascotMood.searching, size: 64),
        ]),
        const SizedBox(height: 10),
        Text(q.title, style: const TextStyle(fontSize: 26, height: 1.15, fontWeight: FontWeight.w900, letterSpacing: -.8)),
        const SizedBox(height: 8),
        Text(q.why, style: _muted),
        if (q.rows.isNotEmpty) ...[const SizedBox(height: 10), for (final row in q.rows) FactLine(row)],
        const SizedBox(height: 16),
        IgnorePointer(
          ignoring: widget.busy != null,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 200),
            opacity: widget.busy != null ? .4 : 1,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (!_answering) ...[
                GradientButton(label: 'Ajouter une page', icon: AppIcons.camera, onTap: widget.onAddPage),
                const SizedBox(height: 14),
                GlassButton(label: q.known!, onTap: () => setState(() => _answering = true)),
                const SizedBox(height: 6),
              ] else ...[
                if (check)
                  for (final c in q.choices) GradientButton(label: c.label, icon: AppIcons.check, onTap: () => answer(c))
                else if (q.choices.length > 4)
                  ChoiceChips(choices: q.choices, onPick: answer)
                else
                  for (final c in q.choices) ...[
                    if (c != q.choices.first) const SizedBox(height: 10),
                    _ChoiceButton(c, onTap: () => answer(c)),
                  ],
                if (_typing && q.input != null) ...[
                  if (q.choices.isNotEmpty) const SizedBox(height: 16),
                  NumberField(input: q.input!, controller: _text, error: _error, autofocus: q.choices.isNotEmpty || q.known != null, onSubmitted: _submit),
                  const SizedBox(height: 12),
                  GradientButton(label: 'Valider', icon: AppIcons.check, onTap: _submit),
                ],
                if (check && q.correct) ...[
                  const SizedBox(height: 14),
                  GlassButton(label: 'Corriger', icon: AppIcons.edit, onTap: widget.onCorrect),
                ],
                if (q.restart && widget.onRestart != null) ...[
                  const SizedBox(height: 14),
                  GlassButton(label: 'Scanner à nouveau', icon: AppIcons.scan, onTap: widget.onRestart),
                ],
                const SizedBox(height: 4),
                if (!_typing && q.input != null) _Link('Autre réponse', () => setState(() => _typing = true)),
                if (q.unsure case final unsure?) _Link(unsure.label, () => answer(unsure)),
                if (q.page) _Link('Ajouter une page', widget.onAddPage),
              ],
            ]),
          ),
        ),
      ]),
    );
  }
}

class _ChoiceButton extends StatelessWidget {
  const _ChoiceButton(this.choice, {required this.onTap});

  final Choice choice;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: Pressable(
      onTap: onTap,
      child: LiquidGlass(
        radius: 21,
        shadow: false,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(choice.label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              if (choice.hint != null) Text(choice.hint!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
            ]),
          ),
        ),
      ),
    ),
  );
}

class _Link extends StatelessWidget {
  const _Link(this.label, this.onTap);

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onTap,
    style: TextButton.styleFrom(minimumSize: const Size(44, 44), foregroundColor: AppColors.greenLight),
    child: Text(label, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
  );
}

/// Réponses courtes côte à côte (Go, kVA, personnes).
class ChoiceChips extends StatelessWidget {
  const ChoiceChips({super.key, required this.choices, required this.onPick, this.selected});

  final List<Choice> choices;
  final Object? selected;
  final ValueChanged<Choice> onPick;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final c in choices)
        Semantics(
          button: true,
          selected: c.value == selected,
          child: Pressable(
            onTap: () => onPick(c),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              constraints: const BoxConstraints(minHeight: 44, minWidth: 48),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                color: c.value == selected ? AppColors.green.withValues(alpha: .22) : Colors.white.withValues(alpha: .05),
                border: Border.all(color: c.value == selected ? AppColors.green : Colors.white.withValues(alpha: .12)),
              ),
              child: Text(c.hint == null ? c.label : '${c.label} · ${c.hint}',
                  textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
            ),
          ),
        ),
    ],
  );
}

/// Nombre tapé avec son unité.
class NumberField extends StatelessWidget {
  const NumberField({super.key, required this.input, required this.controller, this.error, this.autofocus = false, this.onChanged, this.onSubmitted});

  final NumberInput input;
  final TextEditingController controller;
  final String? error;
  final bool autofocus;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    autofocus: autofocus,
    keyboardType: TextInputType.numberWithOptions(decimal: !input.whole),
    // Le clavier numérique d'iOS n'a pas de touche OK : le bouton sous le champ doit rester visible.
    scrollPadding: const EdgeInsets.fromLTRB(20, 20, 20, 110),
    textInputAction: TextInputAction.done,
    onTapOutside: (_) => FocusScope.of(context).unfocus(),
    onChanged: onChanged,
    onSubmitted: onSubmitted == null ? null : (_) => onSubmitted!(),
    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
    decoration: InputDecoration(
      labelText: input.label, suffixText: input.unit, errorText: error, errorMaxLines: 3, fillColor: Colors.white.withValues(alpha: .05),
    ),
  );
}

/// Rien à chiffrer : la raison en clair, et la suite.
class NoticeCard extends StatelessWidget {
  const NoticeCard({super.key, required this.notice, required this.onStep, this.onSearch, this.busy});

  final NoticeText notice;
  final String? busy;

  /// Null : l'action n'est pas possible depuis cet écran.
  final VoidCallback? onStep;
  final ValueChanged<String>? onSearch;

  @override
  Widget build(BuildContext context) => LiquidGlass(
    radius: 28,
    padding: const EdgeInsets.all(20),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (busy != null) Align(alignment: Alignment.centerLeft, child: Pill.busy(busy!)),
      Row(children: [
        Expanded(child: Text(notice.title, style: const TextStyle(fontSize: 22, height: 1.2, fontWeight: FontWeight.w900, letterSpacing: -.5))),
        const SizedBox(width: 8),
        const Mascot(mood: MascotMood.searching, size: 64),
      ]),
      const SizedBox(height: 8),
      Text(notice.body, style: _muted),
      if (notice.step == NextStep.search && onSearch != null) ...[
        const SizedBox(height: 16),
        GlassButton(label: 'Comparer l’électricité', icon: AppIcons.energy, onTap: () => onSearch!('electricite')),
        const SizedBox(height: 10),
        GlassButton(label: 'Comparer le gaz', icon: AppIcons.gas, onTap: () => onSearch!('gaz')),
      ],
      if (notice.button != null && onStep != null) ...[
        const SizedBox(height: 16),
        GradientButton(
          label: notice.button!, onTap: busy == null ? onStep : null,
          icon: switch (notice.step) {
            NextStep.retry => AppIcons.refresh,
            NextStep.correct => AppIcons.edit,
            NextStep.addPage => AppIcons.camera,
            _ => AppIcons.scan,
          },
        ),
        const SizedBox(height: 4),
      ],
    ]),
  );
}

AppIconData _factIcon(FactRow row) => switch (row.tone) {
      FactTone.missing => AppIcons.help,
      FactTone.good || FactTone.read => AppIcons.checkCircle,
      FactTone.normal => switch (row.icon) {
        FactIcon.price => AppIcons.receipt,
        FactIcon.plan || FactIcon.option => AppIcons.tag,
        FactIcon.data => AppIcons.data,
        FactIcon.network => AppIcons.signal,
        FactIcon.tech => AppIcons.internet,
        FactIcon.tv => AppIcons.tv,
        FactIcon.speed => AppIcons.speed,
        FactIcon.commitment || FactIcon.period => AppIcons.calendar,
        FactIcon.energy => AppIcons.stats,
        FactIcon.power => AppIcons.energy,
        FactIcon.persons => AppIcons.people,
        FactIcon.water => AppIcons.water,
      },
    };

class FactLine extends StatelessWidget {
  const FactLine(this.row, {super.key});

  final FactRow row;

  @override
  Widget build(BuildContext context) {
    final color = switch (row.tone) { FactTone.good => AppColors.green, FactTone.missing => AppColors.gold, _ => null };
    // Texte agrandi : la valeur passe sous son nom, sinon les mots seraient coupés.
    final stacked = MediaQuery.textScalerOf(context).scale(10) > 12;
    final align = stacked ? TextAlign.start : TextAlign.end;
    final label = Text(row.label, style: const TextStyle(color: AppColors.muted, fontSize: 14.5));
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(children: [
          AppIcon(_factIcon(row), size: 18, color: color ?? (row.tone == FactTone.read ? AppColors.green : AppColors.muted)),
          const SizedBox(width: 12),
          if (!stacked) ...[
            ConstrainedBox(constraints: const BoxConstraints(maxWidth: 160), child: label),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(crossAxisAlignment: stacked ? CrossAxisAlignment.start : CrossAxisAlignment.end, children: [
              if (stacked) label,
              Text(row.value, textAlign: align, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5, color: color)),
              if (row.source != null) Text(row.source!, textAlign: align, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// « Ce que j'ai lu » (corrigeable) ou « Ce qui change ».
class FactsCard extends StatelessWidget {
  const FactsCard({super.key, required this.title, required this.rows, this.onCorrect, this.footer});

  final String title;
  final List<FactRow> rows;
  final VoidCallback? onCorrect;
  final String? footer;

  @override
  Widget build(BuildContext context) => LiquidGlass(
    radius: 24,
    shadow: false,
    padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Row(children: [
          Expanded(child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
          if (onCorrect != null)
            TextButton.icon(
              onPressed: onCorrect,
              style: TextButton.styleFrom(minimumSize: const Size(44, 44), padding: const EdgeInsets.only(left: 10), foregroundColor: AppColors.greenLight),
              icon: const AppIcon(AppIcons.edit, size: 16, color: AppColors.greenLight),
              label: const Text('Corriger', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
            ),
        ]),
      ),
      for (final row in rows) FactLine(row),
      if (footer != null)
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 8),
          child: Text(footer!, style: const TextStyle(fontSize: 12.5, height: 1.4, color: AppColors.muted)),
        ),
    ]),
  );
}

/// Pendant l'analyse : ce qui est lu se coche ligne après ligne.
class ReadingCard extends StatelessWidget {
  const ReadingCard({super.key, required this.rows});

  final List<FactRow> rows;

  @override
  Widget build(BuildContext context) => LiquidGlass(
    radius: 24,
    padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Text('Ce que je lis', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
      const SizedBox(height: 4),
      for (final (i, row) in rows.indexed) Reveal(index: i, offset: 10, child: FactLine(row)),
    ]),
  );
}
