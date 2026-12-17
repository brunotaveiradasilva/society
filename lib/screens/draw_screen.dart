import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../draw.dart';
import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';

class DrawScreen extends StatefulWidget {
  const DrawScreen({super.key, required this.state});
  final Fut state;

  @override
  State<DrawScreen> createState() => _DrawScreenState();
}

class _DrawScreenState extends State<DrawScreen> {
  final _scroll = ScrollController();

  Fut get state => widget.state;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Sorteia e volta ao topo, onde os times aparecem.
  void _draw() {
    HapticFeedback.mediumImpact();
    state.draw();
    if (_scroll.hasClients) {
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final draw = state.lastDraw;
    final available = state.presentForLine;
    final spots = state.lineSpots;
    final gk = state.presentGoalkeepers;

    final hasTeams = state.teams.isNotEmpty;
    final waiting = state.waiting;
    final String status;
    final bool warn;
    if (hasTeams) {
      final n = waiting.length;
      status = n == 0
          ? 'Ninguém esperando. Marque quem chegar para sortear o próximo time'
          : '$n esperando para o próximo time'
                '${n < state.perTeam ? ' (time incompleto: precisa de ${state.perTeam})' : ''}';
      warn = false;
    } else if (available < spots) {
      status = 'Faltam ${spots - available} para fechar $spots vagas de linha';
      warn = true;
    } else if (available > spots) {
      status = '${available - spots} ficam de fora e entram na próxima';
      warn = false;
    } else {
      status = 'Times completos, ninguém de fora';
      warn = false;
    }

    return Scaffold(
      appBar: futAppBar(context, state),
      bottomNavigationBar: _DrawBar(
        text: state.players.isEmpty
            ? 'Cole a lista na aba Lista.'
            : state.presentCount == 0
            ? 'Toque nos nomes de quem já chegou.'
            : '${state.presentCount} '
                  '${state.presentCount == 1 ? 'chegou' : 'chegaram'}. $status.',
        warn: warn && state.presentCount > 0,
        label: hasTeams ? 'Sortear próximo time' : 'Sortear times',
        onPressed: (hasTeams ? waiting.isEmpty : state.presentCount == 0)
            ? null
            : _draw,
      ),
      body: ListView(
        controller: _scroll,
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          if (draw != null) ...[
            const SectionHeader(title: 'Times'),
            for (final team in draw.teams) _TeamCard(team: team),
            Padding(
              padding: const EdgeInsets.fromLTRB(gutter, 8, gutter, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _copy(context, draw),
                    icon: const Icon(Icons.copy_all_outlined),
                    label: const Text('Copiar times para o WhatsApp'),
                  ),
                  const SizedBox(height: 4),
                  TextButton(
                    style: TextButton.styleFrom(foregroundColor: danger),
                    onPressed: () => _confirmUndo(context),
                    child: const Text('Desfazer times'),
                  ),
                ],
              ),
            ),
            if (draw.bench.isNotEmpty) ...[
              SectionHeader(title: 'Esperando', count: draw.bench.length),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: gutter),
                child: Text(
                  draw.bench.map((p) => p.name).join(', '),
                  style: theme.textTheme.bodyLarge,
                ),
              ),
            ],
            const BlockDivider(),
          ],
          _Arrivals(state: state),
          const BlockDivider(),
          const SectionHeader(title: 'Como dividir'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: gutter),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stepper2(
                  label: 'Times',
                  value: state.teamCount,
                  min: 2,
                  max: maxTeams,
                  onChanged: state.setTeamCount,
                ),
                const SizedBox(height: 12),
                Stepper2(
                  label: 'Jogadores de linha por time',
                  value: state.perTeam,
                  min: 1,
                  max: 11,
                  onChanged: state.setPerTeam,
                ),
                const SizedBox(height: 4),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: state.fixedGoalkeepers,
                  onChanged: state.setFixedGoalkeepers,
                  title: Text(
                    'Um goleiro por time',
                    style: theme.textTheme.bodyLarge,
                  ),
                  subtitle: Text(
                    gk == 0
                        ? 'Nenhum goleiro chegou'
                        : '$gk ${gk == 1 ? 'goleiro chegou' : 'goleiros chegaram'}',
                  ),
                ),
                const SizedBox(height: 8),
                Text('Cor de cada time', style: theme.textTheme.bodyLarge),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var t = 0; t < state.teamCount; t++)
                      _ColorChip(
                        bib: bibColors[state.colorIndexes[t]],
                        onTap: () => _pickColor(context, t),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmUndo(BuildContext context) async {
    final n = state.teams.length;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Desfazer os times?'),
        content: Text(
          'Os $n times sorteados vão sumir e todo mundo volta a esperar. '
          'Quem chegou continua marcado.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Desfazer times'),
          ),
        ],
      ),
    );
    if (ok == true) state.undoTeams();
  }

  Future<void> _copy(BuildContext context, DrawResult draw) async {
    await Clipboard.setData(
      ClipboardData(
        text: drawToText(
          draw,
          title: '${state.title} – ${shortDate(state.date)}',
        ),
      ),
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Times copiados. É só colar no grupo.')),
    );
  }

  Future<void> _pickColor(BuildContext context, int team) async {
    final picked = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Cor do time ${team + 1}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < bibColors.length; i++)
                  _ColorChip(
                    bib: bibColors[i],
                    selected: state.colorIndexes[team] == i,
                    onTap: () => Navigator.pop(context, i),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
    if (picked != null) state.setTeamColor(team, picked);
  }
}

/// Situação e botão de sortear, sempre à mão no rodapé.
class _DrawBar extends StatelessWidget {
  const _DrawBar({
    required this.text,
    required this.warn,
    required this.label,
    required this.onPressed,
  });
  final String text;
  final bool warn;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: line)),
      ),
      padding: const EdgeInsets.fromLTRB(gutter, 12, gutter, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            text,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: warn ? danger : inkSoft),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: onPressed,
            icon: const Icon(Icons.shuffle),
            label: Text(label),
          ),
        ],
      ),
    );
  }
}

class _ColorChip extends StatelessWidget {
  const _ColorChip({
    required this.bib,
    required this.onTap,
    this.selected = false,
  });
  final BibColor bib;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ActionChip(
      onPressed: onTap,
      avatar: Container(
        decoration: BoxDecoration(
          color: bib.color,
          shape: BoxShape.circle,
          border: Border.all(color: scheme.outline),
        ),
      ),
      label: Text(bib.name),
      side: selected
          ? const BorderSide(color: brand, width: 2)
          : BorderSide(color: scheme.outlineVariant),
    );
  }
}

/// Um time: faixa na cor do colete e os nomes em duas colunas.
class _TeamCard extends StatelessWidget {
  const _TeamCard({required this.team});
  final DrawnTeam team;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final bib = team.bib;
    final names = [
      if (team.goalkeeper != null) '${team.goalkeeper!.name} (gol)',
      ...team.players.map((p) => p.name),
    ];
    final half = (names.length + 1) ~/ 2;
    Widget column(Iterable<String> list) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final n in list)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(n, style: text.bodyLarge),
            ),
        ],
      ),
    );
    return Container(
      margin: const EdgeInsets.fromLTRB(gutter, 4, gutter, 12),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: tile,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            decoration: BoxDecoration(
              color: bib.color,
              border: const Border(bottom: BorderSide(color: line)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Time ${bib.name}',
                    style: text.titleMedium?.copyWith(color: bib.onColor),
                  ),
                ),
                Text(
                  '${names.length}',
                  style: text.titleMedium?.copyWith(color: bib.onColor),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            child: names.isEmpty
                ? Text('Sem jogadores', style: text.bodyLarge)
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      column(names.take(half)),
                      const SizedBox(width: 12),
                      column(names.skip(half)),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

/// Marca quem já chegou na quadra. Só quem chegou entra no sorteio.
class _Arrivals extends StatelessWidget {
  const _Arrivals({required this.state});
  final Fut state;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final arrived = state.presentCount;
    final total = state.players.length;
    const groups = [
      (Role.goalkeeper, 'Goleiros'),
      (Role.line, 'Linha'),
      (Role.waitlist, 'Espera'),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(gutter, 20, gutter, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('Quem já chegou', style: text.titleMedium)),
              if (total > 0)
                TextButton(
                  onPressed: () => state.setAllPresent(arrived < total),
                  child: Text(
                    arrived < total ? 'Marcar todos' : 'Desmarcar todos',
                  ),
                ),
            ],
          ),
          Text(
            total == 0
                ? 'Cole a lista na aba Lista para marcar quem chegou.'
                : '$arrived de $total',
            style: total == 0
                ? text.bodyLarge?.copyWith(color: inkSoft)
                : text.headlineSmall,
          ),
          for (final (role, label) in groups)
            if (state.byRole(role).isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.only(top: 16, bottom: 8),
                child: Text(
                  label,
                  style: text.bodyMedium?.copyWith(color: inkSoft),
                ),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final p in state.byRole(role))
                    FilterChip(
                      label: Text(p.name),
                      selected: p.present,
                      onSelected: (v) {
                        HapticFeedback.selectionClick();
                        state.setPresent(p, v);
                      },
                      checkmarkColor: Colors.white,
                      selectedColor: brand,
                      backgroundColor: tile,
                      side: BorderSide.none,
                      labelStyle: text.labelLarge?.copyWith(
                        color: p.present ? Colors.white : ink,
                      ),
                    ),
                ],
              ),
            ],
        ],
      ),
    );
  }
}
