import 'package:flutter/material.dart';

import '../fakto_assistant.dart';
import '../models.dart';
import '../radar.dart';
import '../radar_archive.dart';
import '../theme.dart';
import '../ui/app_icons.dart';
import '../ui/liquid_glass.dart';
import '../ui/mascot.dart';
import '../ui/motion.dart';
import 'home_shell.dart';

const _hint = TextStyle(color: AppColors.muted, fontSize: 13, height: 1.45);
const _strong = TextStyle(fontSize: 16, fontWeight: FontWeight.w700);
const _mint = TextStyle(color: AppColors.greenLight, fontWeight: FontWeight.w700);

class RadarEntry extends StatelessWidget {
  const RadarEntry({
    super.key,
    required this.data,
    required this.hidden,
    required this.onOpenBill,
    required this.onScan,
  });
  final Dashboard data;
  final bool hidden;
  final ValueChanged<Bill> onOpenBill;
  final VoidCallback onScan;
  @override
  Widget build(BuildContext context) {
    final all = Radar(data.bills);
    final archive = data.archive;
    if (archive == null) return _entry(context, all, all);
    return ValueListenableBuilder<Set<String>>(
      valueListenable: archive,
      builder: (context, ids, _) => _entry(context, all, all.excluding(ids)),
    );
  }

  Widget _entry(BuildContext context, Radar all, Radar radar) {
    return Pressable(
      onTap: () {
        if (data.bills.isEmpty) {
          onScan();
          return;
        }
        Navigator.of(context).push(
          smoothRoute<void>(
            RadarScreen(radar: all, archive: data.archive, savings: data.savings, hidden: hidden, onOpenBill: onOpenBill),
          ),
        );
      },
      child: LiquidGlass(
        radius: 22,
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const AppIcon(AppIcons.stats, size: 26, color: AppColors.greenLight),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Radar des abonnements', style: _strong),
                  const SizedBox(height: 4),
                  Text(
                    data.bills.isEmpty
                        ? 'Scanne une facture pour commencer'
                        : radar.contracts.isEmpty
                        ? 'Voir les abonnements archivés'
                        : hidden
                        ? 'Montants masqués · Demander à Fakto'
                        : radar.increases > 0
                        ? '${radar.increases} hausse${radar.increases > 1 ? 's' : ''} à vérifier avec Fakto'
                        : radar.events.isEmpty
                        ? 'Explorer avec Fakto'
                        : '${radar.events.first.label} · ${radar.events.first.date}',
                    style: _hint,
                  ),
                ],
              ),
            ),
            const AppIcon(AppIcons.chevron, size: 18, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}

class RadarScreen extends StatefulWidget {
  const RadarScreen({
    super.key,
    required this.radar,
    this.archive,
    required this.savings,
    required this.onOpenBill,
    this.hidden = false,
  });
  final Radar radar;
  final RadarArchive? archive;
  final Map<String, double> savings;
  final ValueChanged<Bill> onOpenBill;
  final bool hidden;
  @override
  State<RadarScreen> createState() => _RadarScreenState();
}

class _RadarScreenState extends State<RadarScreen> {
  late bool hidden = widget.hidden;
  bool annual = false;
  late final archive = widget.archive ?? RadarArchive.memory();
  Radar get radar => widget.radar.excluding(archive.value);

  Future<void> toggle(Contract c) async {
    final saved = archive.toggle(c.groupId);
    setState(() {});
    final persisted = await saved;
    if (!mounted) return;
    if (!persisted || archive.pendingSync) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(persisted
              ? 'Enregistré sur cet appareil. Actualise l’accueil pour synchroniser les alertes et tes autres appareils.'
              : 'Enregistrement impossible. Modification temporaire.'),
        ),
      );
    }
  }

  void open(Bill b) {
    Navigator.of(context).pop();
    widget.onOpenBill(b);
  }

  Future<void> ask([Contract? contract]) async {
    final source = await Navigator.of(context).push(
      smoothRoute<Bill>(FaktoChat(assistant: FaktoAssistant(radar, widget.savings), contract: contract)),
    );
    if (mounted && source != null) open(source);
  }

  @override
  Widget build(BuildContext context) {
    final radar = this.radar;
    final archived = widget.radar.contracts.where((c) => archive.value.contains(c.groupId)).toList();
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Mon radar'),
          actions: [
            IconButton(
              tooltip: hidden ? 'Afficher les montants' : 'Masquer les montants',
              onPressed: () => setState(() => hidden = !hidden),
              icon: Icon(hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Abonnements'),
              Tab(text: 'Calendrier'),
            ],
          ),
        ),
        body: AuroraBackground(
          intensity: .32,
          child: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: TabBarView(
                    children: [
                      ListView(
                        padding: const EdgeInsets.all(18),
                        children: [
                          LiquidGlass(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  annual ? 'Projection sur 12 mois' : 'Abonnements détectés',
                                  style: _strong,
                                ),
                                const SizedBox(height: 10),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    hidden
                                        ? '••••'
                                        : radar.contracts.isEmpty
                                        ? 'Aucun actif'
                                        : radar.priced == 0
                                        ? 'Non renseigné'
                                        : euros(radar.monthly * (annual ? 12 : 1) / 100),
                                    style: const TextStyle(
                                      fontSize: 38,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -1.6,
                                      color: AppColors.greenLight,
                                    ),
                                  ),
                                ),
                                Wrap(
                                  spacing: 8,
                                  children: [
                                    for (final year in [false, true])
                                      ChoiceChip(
                                        showCheckmark: false,
                                        label: Text(year ? '12 mois' : 'Mois'),
                                        selected: annual == year,
                                        onSelected: (_) => setState(() => annual = year),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  radar.contracts.isEmpty
                                      ? 'Tu peux restaurer un abonnement ci-dessous.'
                                      : '${radar.priced} sur ${radar.contracts.length} avec montant en euros. ${Radar.caveat}',
                                  style: _hint,
                                ),
                              ],
                            ),
                          ),
                          if (radar.contracts.any((c) => c.inferred))
                            const Padding(
                              padding: EdgeInsets.only(top: 16),
                              child: Text(
                                'Sans numéro de contrat, les factures sont regroupées par fournisseur, catégorie et offre. Vérifie les lignes similaires.',
                                style: _hint,
                              ),
                            ),
                          const SizedBox(height: 14),
                          for (final c in radar.contracts)
                            Padding(
                              key: ValueKey(c.groupId),
                              padding: const EdgeInsets.only(bottom: 12),
                              child: LiquidGlass(
                                radius: 22,
                                shadow: false,
                                child: Material(
                                  type: MaterialType.transparency,
                                  child: ExpansionTile(
                                    tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                                    childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                                    leading: CategoryBadge(category: c.bill.category, size: 34),
                                    title: Text(c.bill.title, style: _strong),
                                    subtitle: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(categoryLabel(c.bill.category), style: _hint),
                                        if (!hidden && c.bill.planName?.isNotEmpty == true)
                                          Text(c.bill.planName!, style: _hint),
                                        Text(
                                          hidden
                                              ? '••••'
                                              : c.cents == null
                                              ? 'Mensualité inconnue'
                                              : '${euros(c.cents! * (annual ? 12 : 1) / 100)} / ${annual ? 'an' : 'mois'}',
                                          style: _mint,
                                        ),
                                        if (!hidden && c.change != null && c.change != 0)
                                          Text(
                                            '${c.change! > 0 ? '+' : ''}${euros(c.change! / 100)} / mois',
                                            style: TextStyle(
                                              color: c.change! > 0 ? AppColors.gold : AppColors.greenLight,
                                            ),
                                          ),
                                      ],
                                    ),
                                    children: [
                                      if (c.inferred) const Text('Regroupement estimé', style: _hint),
                                      if (!hidden)
                                        TextButton(
                                          onPressed: () => ask(c),
                                          child: const Text('Analyser avec Fakto'),
                                        ),
                                      if (!hidden)
                                        TextButton.icon(
                                          onPressed: () => toggle(c),
                                          icon: const Icon(Icons.archive_outlined),
                                          label: const Text('Archiver'),
                                        ),
                                      for (final b in c.history)
                                        _Source(bill: b, hidden: hidden, onTap: () => open(b)),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          if (archived.isNotEmpty)
                            LiquidGlass(
                              radius: 22,
                              child: Material(
                                type: MaterialType.transparency,
                                child: ExpansionTile(
                                  title: Text('Archivés (${archived.length})', style: _strong),
                                  children: [
                                    const Padding(
                                      padding: EdgeInsets.symmetric(horizontal: 16),
                                      child: Text(
                                        'Exclus du Radar et des économies possibles. Tes factures restent dans l’historique.',
                                        style: _hint,
                                      ),
                                    ),
                                    for (final c in archived)
                                      ListTile(
                                        title: Text(hidden ? c.bill.title : c.label),
                                        subtitle: Text(categoryLabel(c.bill.category), style: _hint),
                                        trailing: IconButton(
                                          tooltip: 'Restaurer',
                                          onPressed: () => toggle(c),
                                          icon: const Icon(Icons.unarchive_outlined),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                      ListView(
                        padding: const EdgeInsets.all(20),
                        children: [
                          const Text(
                            'Dates indiquées sur tes factures. Une échéance ne confirme ni un débit ni un impayé.',
                            style: _hint,
                          ),
                          if (radar.events.isEmpty)
                            const Padding(
                              padding: EdgeInsets.only(top: 36),
                              child: Text('Aucune date à venir repérée.', style: _strong),
                            ),
                          for (final event in radar.events)
                            Padding(
                              padding: const EdgeInsets.only(top: 16),
                              child: LiquidGlass(
                                radius: 20,
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(event.date, style: _mint),
                                    Text(event.label, style: _strong),
                                    _Source(bill: event.bill, hidden: hidden, onTap: () => open(event.bill)),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: hidden ? () => setState(() => hidden = false) : radar.contracts.isEmpty ? null : () => ask(),
                      icon: Icon(hidden ? Icons.visibility_outlined : Icons.chat_bubble_outline),
                      label: Text(
                        hidden ? 'Afficher les montants' : 'Demander à Fakto',
                        style: const TextStyle(fontFamily: 'Sora'),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Source extends StatelessWidget {
  const _Source({required this.bill, required this.onTap, this.hidden = false});
  final Bill bill;
  final VoidCallback onTap;
  final bool hidden;
  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: hidden ? null : onTap,
      title: Text(bill.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
      subtitle: Text(
        [
          bill.period ?? 'Date inconnue',
          if (!hidden && bill.total != null && bill.currency == 'EUR') 'Total ${euros(bill.total!)}',
        ].join(' · '),
        style: _hint,
      ),
      trailing: hidden ? null : const Icon(Icons.chevron_right, size: 19),
    ),
  );
}

class FaktoChat extends StatefulWidget {
  const FaktoChat({super.key, required this.assistant, this.contract});
  final FaktoAssistant assistant;
  final Contract? contract;
  @override
  State<FaktoChat> createState() => _FaktoChatState();
}

class _FaktoChatState extends State<FaktoChat> {
  final input = TextEditingController();
  final scroll = ScrollController();
  final messages = <(String, Answer)>[];
  @override
  void dispose() {
    input.dispose();
    scroll.dispose();
    super.dispose();
  }

  void send(String value) {
    final text = value.trim();
    if (text.isEmpty) return;
    final reply = widget.assistant.reply(text, selected: widget.contract);
    setState(() {
      messages.insert(0, (text, reply));
      if (messages.length > 30) messages.removeLast();
    });
    input.clear();
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Fakto'),
      actions: [
        if (messages.isNotEmpty)
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Effacer la conversation',
            onPressed: () {
              input.clear();
              setState(messages.clear);
            },
          ),
      ],
    ),
    body: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              children: [
                SizedBox(
                  width: 78,
                  child: FittedBox(
                    child: Mascot(size: 96, mood: messages.isEmpty ? MascotMood.happy : MascotMood.ok),
                  ),
                ),
                Expanded(
                  child: Text(widget.contract?.label ?? 'Toutes tes factures chargées', style: _strong),
                ),
              ],
            ),
          ),
          Expanded(
            child: messages.isEmpty
                ? ListView(
                    padding: const EdgeInsets.all(20),
                    children: const [
                      Text(
                        'Qu’est-ce que tu veux vérifier ?',
                        style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
                      ),
                      SizedBox(height: 12),
                      Text(
                        'Je compare les montants, la consommation et les échéances. Tes questions restent sur cet appareil et sont effacées en quittant cet écran.',
                        style: _hint,
                      ),
                    ],
                  )
                : ListView.builder(
                    reverse: true,
                    controller: scroll,
                    padding: const EdgeInsets.all(16),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final (question, answer) = messages[index];
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Align(
                            alignment: Alignment.centerRight,
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.greenLight,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                question,
                                style: const TextStyle(
                                  color: AppColors.background,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          LiquidGlass(
                            radius: 20,
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Semantics(
                                  liveRegion: index == 0,
                                  child: Text(answer.text, style: const TextStyle(height: 1.5)),
                                ),
                                if (answer.sources.isNotEmpty)
                                  Material(
                                    type: MaterialType.transparency,
                                    child: ExpansionTile(
                                      tilePadding: EdgeInsets.zero,
                                      title: Text(
                                        'Factures sources (${answer.sources.length})',
                                        style: _mint,
                                      ),
                                      children: [
                                        for (final b in answer.sources)
                                          _Source(bill: b, onTap: () => Navigator.of(context).pop(b)),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 22),
                        ],
                      );
                    },
                  ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                for (final q in FaktoAssistant.suggestions)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ActionChip(label: Text(q), onPressed: () => send(q)),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
            child: TextField(
              controller: input,
              textInputAction: TextInputAction.send,
              onSubmitted: send,
              maxLength: 240,
              enableSuggestions: false,
              autocorrect: false,
              decoration: InputDecoration(
                counterText: '',
                hintText: 'Ta question…',
                suffixIcon: IconButton(
                  tooltip: 'Envoyer',
                  icon: const Icon(Icons.arrow_upward),
                  onPressed: () => send(input.text),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
