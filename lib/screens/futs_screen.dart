import 'package:flutter/material.dart';

import '../main.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'sync_status.dart';

/// Tela inicial: um card por fut, do mais recente para o mais antigo.
class FutsScreen extends StatefulWidget {
  const FutsScreen({super.key, required this.store});
  final FutStore store;

  @override
  State<FutsScreen> createState() => _FutsScreenState();
}

class _FutsScreenState extends State<FutsScreen> {
  late final AppLifecycleListener _lifecycle;

  FutStore get store => widget.store;

  @override
  void initState() {
    super.initState();
    // Só busca mudanças com o app na tela.
    _lifecycle = AppLifecycleListener(
      onShow: store.resume,
      onHide: store.pause,
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final futs = store.futs;
        final main = _mainFut(futs);
        final sub = syncLabel(store);
        return Scaffold(
          appBar: AppBar(
            toolbarHeight: 72,
            titleSpacing: gutter,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Society', style: TextStyle(fontSize: 24)),
                if (sub != null)
                  Text(
                    sub,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: Colors.white),
                  ),
              ],
            ),
            actions: [
              SyncIcon(store: store),
              const SizedBox(width: 8),
            ],
          ),
          body: main == null
              ? _Empty(onCreate: () => _newFut(context))
              : _home(context, main, [
                  for (final f in futs)
                    if (f != main) f,
                ]),
        );
      },
    );
  }

  /// O próximo fut marcado; se não tem nenhum marcado, o último que teve.
  Fut? _mainFut(List<Fut> futs) {
    if (futs.isEmpty) return null;
    final today = dateOnly(DateTime.now());
    return futs.lastWhere(
      (f) => !f.date.isBefore(today),
      orElse: () => futs.first,
    );
  }

  Widget _home(BuildContext context, Fut main, List<Fut> others) {
    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        _MainFut(
          fut: main,
          onOpen: () => _open(context, main),
          onDelete: () => _delete(context, main),
        ),
        ActionRow(
          children: [
            RoundAction(
              icon: Icons.add,
              label: 'Novo fut',
              primary: true,
              onTap: () => _newFut(context),
            ),
            RoundAction(
              icon: Icons.list_alt,
              label: 'Lista',
              onTap: () => _open(context, main),
            ),
            RoundAction(
              icon: Icons.shuffle,
              label: 'Sorteio',
              onTap: () => _open(context, main, FutTab.draw),
            ),
            RoundAction(
              icon: Icons.fact_check_outlined,
              label: 'Chamada',
              onTap: () => _open(context, main, FutTab.checkin),
            ),
          ],
        ),
        const BlockDivider(),
        _Payments(
          fut: main,
          onOpen: () => _open(context, main, FutTab.checkin),
        ),
        if (others.isNotEmpty) ...[
          const Divider(height: 1, thickness: 1),
          const SectionHeader(title: 'Outros futs'),
          for (final f in others)
            _FutRow(
              fut: f,
              onOpen: () => _open(context, f),
              onDelete: () => _delete(context, f),
            ),
        ],
      ],
    );
  }

  void _open(BuildContext context, Fut fut, [FutTab tab = FutTab.list]) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FutScreen(fut: fut, tab: tab),
      ),
    );
  }

  Future<void> _newFut(BuildContext context) async {
    final result = await showModalBottomSheet<(DateTime, bool)>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _NewFutSheet(
        initialDate: store.suggestedDate(),
        previous: store.latest,
      ),
    );
    if (result == null || !context.mounted) return;
    final fut = store.create(
      result.$1,
      copyFrom: result.$2 ? store.latest : null,
    );
    _open(context, fut);
  }

  Future<void> _delete(BuildContext context, Fut fut) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Apagar o fut de ${shortDate(fut.date)}?'),
        content: Text(
          'Some a lista, quem chegou, os times e os pagamentos de '
          '${weekdayDate(fut.date)}.',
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
            child: const Text('Apagar'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    store.delete(fut);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          persist: false,
          duration: const Duration(seconds: 5),
          content: Text('Fut de ${shortDate(fut.date)} apagado'),
          action: SnackBarAction(
            label: 'Desfazer',
            onPressed: () => store.restore(fut),
          ),
        ),
      );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.onCreate});
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(gutter, 32, gutter, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Marque o primeiro fut', style: theme.textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(
            'Cole a lista do WhatsApp, marque quem veio, sorteie os times e '
            'acompanhe quem pagou.',
            style: theme.textTheme.bodyLarge?.copyWith(color: inkSoft),
          ),
          const SizedBox(height: 24),
          FilledButton(onPressed: onCreate, child: const Text('Novo fut')),
        ],
      ),
    );
  }
}

/// Resumo de um fut em uma linha.
String _summary(Fut fut) => [
  '${fut.players.length} na lista',
  if (fut.presentCount > 0)
    '${fut.presentCount} ${fut.presentCount == 1 ? 'veio' : 'vieram'}',
  if (fut.teams.isNotEmpty) '${fut.teams.length} times',
].join(', ');

/// O fut em destaque, no topo da tela inicial.
class _MainFut extends StatelessWidget {
  const _MainFut({
    required this.fut,
    required this.onOpen,
    required this.onDelete,
  });
  final Fut fut;
  final VoidCallback onOpen;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final days = fut.date.difference(dateOnly(DateTime.now())).inHours / 24;
    final label = switch (days.round()) {
      0 => 'Fut de hoje',
      1 => 'Fut de amanhã',
      > 1 => 'Próximo fut',
      _ => 'Último fut',
    };
    return InkWell(
      onTap: onOpen,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(gutter, 16, 8, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(label, style: text.titleMedium)),
                _FutMenu(onDelete: onDelete),
              ],
            ),
            Text(
              weekdayDate(fut.date),
              style: text.headlineMedium?.copyWith(letterSpacing: -0.5),
            ),
            const SizedBox(height: 4),
            Text(
              fut.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.bodyLarge,
            ),
            Text(
              _summary(fut),
              style: text.bodyLarge?.copyWith(color: inkSoft),
            ),
          ],
        ),
      ),
    );
  }
}

/// Quanto falta receber do fut em destaque.
class _Payments extends StatelessWidget {
  const _Payments({required this.fut, required this.onOpen});
  final Fut fut;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final came = fut.presentCount;
    final unpaid = came - fut.paidCount;
    final price = fut.pricePerPerson;
    final done = came > 0 && unpaid == 0;
    final (value, detail) = switch ((came, unpaid, price)) {
      (0, _, _) => ('Ninguém marcado', 'Marque quem veio para cobrar.'),
      (_, 0, _) => ('Tudo pago', 'Todo mundo que veio já pagou.'),
      (_, _, final double p) => (
        money(p * unpaid),
        '$unpaid de $came ainda não ${unpaid == 1 ? 'pagou' : 'pagaram'}.',
      ),
      _ => ('$unpaid de $came', 'Defina o valor por pessoa na chamada.'),
    };
    return InkWell(
      onTap: onOpen,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(gutter, 24, 16, 24),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    done || came == 0 ? 'Pagamentos' : 'Falta receber',
                    style: text.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    value,
                    style: text.headlineSmall?.copyWith(
                      color: done ? paidGreen : ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    detail,
                    style: text.bodyMedium?.copyWith(color: inkSoft),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: inkSoft),
          ],
        ),
      ),
    );
  }
}

class _FutRow extends StatelessWidget {
  const _FutRow({
    required this.fut,
    required this.onOpen,
    required this.onDelete,
  });
  final Fut fut;
  final VoidCallback onOpen;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ListTile(
      contentPadding: const EdgeInsets.fromLTRB(gutter, 4, 8, 4),
      leading: Bubble(two(fut.date.day), size: 48),
      title: Text(weekdayDate(fut.date), style: text.titleMedium),
      subtitle: Text(
        '${fut.title}\n${_summary(fut)}',
        style: text.bodyMedium?.copyWith(color: inkSoft),
      ),
      trailing: _FutMenu(onDelete: onDelete),
      onTap: onOpen,
    );
  }
}

class _FutMenu extends StatelessWidget {
  const _FutMenu({required this.onDelete});
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => PopupMenuButton<String>(
    tooltip: 'Opções',
    iconColor: inkSoft,
    onSelected: (_) => onDelete(),
    itemBuilder: (_) => const [
      PopupMenuItem(value: 'delete', child: Text('Apagar fut')),
    ],
  );
}

class _NewFutSheet extends StatefulWidget {
  const _NewFutSheet({required this.initialDate, this.previous});
  final DateTime initialDate;
  final Fut? previous;

  @override
  State<_NewFutSheet> createState() => _NewFutSheetState();
}

class _NewFutSheetState extends State<_NewFutSheet> {
  late DateTime _date = widget.initialDate;
  late bool _copy = widget.previous != null;

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: 'Data do fut',
    );
    if (picked != null) setState(() => _date = picked);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final prev = widget.previous;
    return Padding(
      padding: const EdgeInsets.fromLTRB(gutter, 0, gutter, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Novo fut', style: theme.textTheme.titleLarge),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _pickDate,
            icon: const Icon(Icons.event),
            label: Text(weekdayDate(_date)),
          ),
          if (prev != null) ...[
            const SizedBox(height: 20),
            Text('Lista', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            _Option(
              selected: _copy,
              title: 'Repetir a lista de ${shortDate(prev.date)}',
              subtitle:
                  '${prev.players.length} nomes, mesmos times e cores. '
                  'Chegadas e pagamentos começam zerados.',
              onTap: () => setState(() => _copy = true),
            ),
            const SizedBox(height: 8),
            _Option(
              selected: !_copy,
              title: 'Colar uma lista nova',
              subtitle: 'Começa vazio para colar a lista do grupo.',
              onTap: () => setState(() => _copy = false),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () => Navigator.pop(context, (_date, _copy)),
            child: Text('Criar fut de ${shortDate(_date)}'),
          ),
        ],
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.selected,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final bool selected;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: selected ? brandSoft : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: selected ? brand : line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected ? brand : inkSoft,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
