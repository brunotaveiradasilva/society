import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';

class CheckinScreen extends StatefulWidget {
  const CheckinScreen({super.key, required this.state});
  final Fut state;

  @override
  State<CheckinScreen> createState() => _CheckinScreenState();
}

class _CheckinScreenState extends State<CheckinScreen> {
  bool _onlyUnpaid = false;
  Fut get state => widget.state;

  @override
  Widget build(BuildContext context) {
    final filtered = state.players.where(
      (p) => !_onlyUnpaid || (p.present && !p.paid),
    );
    // Lista de espera por último, mantendo a ordem da lista.
    final visible = [
      ...filtered.where((p) => p.role != Role.waitlist),
      ...filtered.where((p) => p.role == Role.waitlist),
    ];

    return Scaffold(
      appBar: futAppBar(
        context,
        state,
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'reset') _confirmReset(context);
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'reset',
                child: Text('Limpar marcações (nova semana)'),
              ),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          _Balance(state: state, onEditPrice: () => _editPrice(context)),
          const Divider(height: 1, thickness: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(gutter, 20, gutter, 12),
            child: SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Todos')),
                ButtonSegment(value: true, label: Text('Falta pagar')),
              ],
              selected: {_onlyUnpaid},
              onSelectionChanged: (s) => setState(() => _onlyUnpaid = s.first),
              showSelectedIcon: false,
            ),
          ),
          if (visible.isEmpty)
            Padding(
              padding: const EdgeInsets.all(gutter),
              child: Text(
                state.players.isEmpty
                    ? 'A lista está vazia. Cole a lista na aba Lista.'
                    : state.presentCount == 0
                    ? 'Ninguém marcado ainda. Em Todos, toque em "Veio".'
                    : 'Todo mundo que veio já pagou.',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
          for (final p in visible) _CheckRow(state: state, player: p),
          if (state.players.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(gutter, 24, gutter, 0),
              child: OutlinedButton.icon(
                onPressed: () => _copyUnpaid(context),
                icon: const Icon(Icons.copy_all_outlined),
                label: const Text('Copiar quem falta pagar'),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _editPrice(BuildContext context) async {
    final price = state.pricePerPerson;
    final controller = TextEditingController(
      text: price?.toStringAsFixed(2).replaceAll('.', ','),
    );
    final text = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Valor por pessoa'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
          ],
          style: Theme.of(context).textTheme.headlineSmall,
          decoration: const InputDecoration(prefixText: 'R\$ '),
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
    if (text == null) return;
    // Aceita "25,50" e "25.50".
    final normalized = text.contains(',')
        ? text.replaceAll('.', '').replaceAll(',', '.')
        : text;
    state.setPrice(double.tryParse(normalized));
  }

  Future<void> _copyUnpaid(BuildContext context) async {
    final names = state.players
        .where((p) => p.present && !p.paid)
        .map((p) => p.name)
        .toList();
    final price = state.pricePerPerson;
    final text = names.isEmpty
        ? '✅ Todo mundo pagou!'
        : [
            '💰 Falta pagar${price != null ? ' (${money(price)})' : ''}:',
            for (var i = 0; i < names.length; i++) '${i + 1}. ${names[i]}',
          ].join('\n');
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Lista de quem falta pagar copiada')),
    );
  }

  Future<void> _confirmReset(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Limpar marcações?'),
        content: const Text(
          'Desmarca "Pagou" de todo mundo, desmarca quem chegou e apaga o último sorteio. A lista de nomes continua.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Limpar'),
          ),
        ],
      ),
    );
    if (ok == true) state.resetChecks();
  }
}

/// Quanto já entrou e quanto falta, como o saldo no topo de uma conta.
class _Balance extends StatelessWidget {
  const _Balance({required this.state, required this.onEditPrice});
  final Fut state;
  final VoidCallback onEditPrice;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final came = state.presentCount;
    final paid = state.paidCount;
    final price = state.pricePerPerson;
    final missing = price == null || came == paid
        ? ''
        : ', falta ${money(price * (came - paid))}';
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: gutter),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  price == null ? 'Pagaram' : 'Recebido',
                  style: text.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  price == null ? '$paid de $came' : money(price * paid),
                  style: text.headlineLarge?.copyWith(
                    letterSpacing: -0.5,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: came == 0 ? 0 : paid / came,
                    minHeight: 8,
                    backgroundColor: tile,
                    color: paidGreen,
                    semanticsLabel: 'Pagamentos recebidos',
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  '$came ${came == 1 ? 'veio' : 'vieram'}, $paid '
                  '${paid == 1 ? 'pagou' : 'pagaram'}$missing',
                  style: text.bodyLarge?.copyWith(color: inkSoft),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          ListTile(
            contentPadding: const EdgeInsets.fromLTRB(gutter, 0, 16, 0),
            title: Text('Valor por pessoa', style: text.bodyLarge),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  price == null ? 'Definir' : money(price),
                  style: text.titleMedium?.copyWith(
                    color: price == null ? brand : ink,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right, color: inkSoft),
              ],
            ),
            onTap: onEditPrice,
          ),
        ],
      ),
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({required this.state, required this.player});
  final Fut state;
  final Player player;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(gutter, 6, gutter, 6),
      child: Row(
        children: [
          Bubble(
            player.name.characters.first.toUpperCase(),
            active: player.present,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  player.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleMedium?.copyWith(
                    color: player.present ? ink : inkSoft,
                  ),
                ),
                if (player.role != Role.line)
                  Text(
                    player.role.label,
                    style: text.bodySmall?.copyWith(color: inkSoft),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _CheckPill(
            label: 'Veio',
            who: player.name,
            value: player.present,
            color: brand,
            onChanged: (v) => state.setPresent(player, v),
          ),
          const SizedBox(width: 8),
          _CheckPill(
            label: 'Pagou',
            who: player.name,
            value: player.paid,
            color: paidGreen,
            onChanged: (v) => state.setPaid(player, v),
          ),
        ],
      ),
    );
  }
}

/// Check grande em pílula: cinza desmarcado, colorido com ✓ marcado.
class _CheckPill extends StatelessWidget {
  const _CheckPill({
    required this.label,
    required this.who,
    required this.value,
    required this.color,
    required this.onChanged,
  });
  final String label;
  final String who;
  final bool value;
  final Color color;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    void toggle() {
      HapticFeedback.selectionClick();
      onChanged(!value);
    }

    final fg = value ? Colors.white : inkSoft;
    return Semantics(
      container: true,
      checked: value,
      label: '$who: $label',
      onTap: toggle,
      excludeSemantics: true,
      child: Material(
        color: value ? color : tile,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: toggle,
          child: SizedBox(
            width: label.length > 4 ? 88 : 76,
            height: 44,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (value) ...[
                  Icon(Icons.check, size: 18, color: fg),
                  const SizedBox(width: 4),
                ],
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelLarge
                      ?.copyWith(color: fg),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
