import 'package:flutter/material.dart';

import 'state.dart';
import 'theme.dart';

/// "R$ 1.250,00"
String money(double v) {
  final cents = (v * 100).round();
  final reais = (cents ~/ 100).toString();
  final buf = StringBuffer();
  for (var i = 0; i < reais.length; i++) {
    if (i > 0 && (reais.length - i) % 3 == 0) buf.write('.');
    buf.write(reais[i]);
  }
  return 'R\$ $buf,${(cents % 100).toString().padLeft(2, '0')}';
}

/// Margem lateral de todas as telas.
const gutter = 20.0;

/// Topo roxo das abas de um fut: nome do jogo e data.
AppBar futAppBar(BuildContext context, Fut fut, {List<Widget>? actions}) {
  return AppBar(
    toolbarHeight: 68,
    titleSpacing: 4,
    title: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(fut.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        Text(
          weekdayDate(fut.date),
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: Colors.white),
        ),
      ],
    ),
    actions: actions,
  );
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.count});
  final String title;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.titleMedium;
    return Padding(
      padding: const EdgeInsets.fromLTRB(gutter, 28, gutter, 8),
      child: Row(
        children: [
          Expanded(child: Text(title, style: style)),
          if (count != null)
            Text('$count', style: style?.copyWith(color: inkSoft)),
        ],
      ),
    );
  }
}

/// Faixa cinza que separa os blocos da tela.
class BlockDivider extends StatelessWidget {
  const BlockDivider({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.only(top: 24),
    child: Divider(height: 1, thickness: 1),
  );
}

/// Atalho redondo com o nome embaixo.
class RoundAction extends StatelessWidget {
  const RoundAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.primary = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: primary ? brand : tile,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: primary ? Colors.white : ink),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelLarge
                    ?.copyWith(fontSize: 13.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fileira de atalhos redondos.
class ActionRow extends StatelessWidget {
  const ActionRow({super.key, required this.children});
  final List<RoundAction> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 20, 12, 0),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    ),
  );
}

/// Círculo com um texto curto: posição na lista, inicial do nome ou dia.
class Bubble extends StatelessWidget {
  const Bubble(this.text, {super.key, this.size = 40, this.active = false});
  final String text;
  final double size;
  final bool active;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: active ? brandSoft : tile,
      shape: BoxShape.circle,
    ),
    child: Text(
      text,
      style: Theme.of(context).textTheme.labelLarge?.copyWith(
        color: active ? brand : ink,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    ),
  );
}

/// Contador com − e + (quantidade de times, jogadores por time).
class Stepper2 extends StatelessWidget {
  const Stepper2({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });
  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = IconButton.styleFrom(
      backgroundColor: tile,
      foregroundColor: ink,
      disabledBackgroundColor: tile,
      minimumSize: const Size(44, 44),
    );
    return Row(
      children: [
        Expanded(child: Text(label, style: theme.textTheme.bodyLarge)),
        IconButton(
          style: style,
          tooltip: 'Menos',
          onPressed: value > min ? () => onChanged(value - 1) : null,
          icon: const Icon(Icons.remove),
        ),
        SizedBox(
          width: 44,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        IconButton(
          style: style,
          tooltip: 'Mais',
          onPressed: value < max ? () => onChanged(value + 1) : null,
          icon: const Icon(Icons.add),
        ),
      ],
    );
  }
}
