import 'package:flutter/material.dart';

import '../game/game_state.dart';
import 'panels.dart';
import 'ui.dart';

/// Rebuilds while time passes; asks for a company first.
Widget _live(GameState g, List<Widget> Function() rows) => ListenableBuilder(
      listenable: g,
      builder: (context, _) => g.founded
          ? ListView(shrinkWrap: true, children: rows())
          : message('Tap a country on the map to found your company first.'),
    );

Widget _counter(String label, int value, void Function(int) change,
        [int step = 1]) =>
    Row(children: [
      Expanded(child: Text('$label: $value')),
      IconButton(
          onPressed: value > 0 ? () => change(-step) : null,
          icon: const Icon(Icons.remove_circle)),
      IconButton(
          onPressed: () => change(step), icon: const Icon(Icons.add_circle)),
    ]);

Widget companyPanel(GameState g) {
  var confirm = false;
  return _live(g, () => [
        message('${g.companyName}, ${g.headquarters!.name}\n'
            'Cash ${usd(g.money)}\n'
            'Per month: in ${usd(g.monthlyIncome)}, out ${usd(g.monthlyCost)}'),
        _counter('Researchers (${usd(g.salary(true))} a month)',
            g.researchers, (n) => g.hire(true, n)),
        _counter('Engineers (${usd(g.salary(false))} a month)', g.engineers,
            (n) => g.hire(false, n)),
        StatefulBuilder(
          builder: (context, set) => TextButton(
            onPressed: () {
              if (!confirm) return set(() => confirm = true);
              Navigator.pop(context);
              g.reset();
            },
            child: Text(confirm ? 'Tap again to erase the save' : 'New game'),
          ),
        ),
      ]);
}

Widget serversPanel(GameState g) => _live(g, () => [
      message('Cloud GPU ${g.gpu.name}: ${usd(g.gpu.usd * 24)} a day each.\n'
          'Can serve ${g.capacity} users '
          '(1,000 per GPU, 2,000 per engineer).'),
      _counter('GPUs', g.gpus, g.rent),
      _counter('GPUs, 8 at a time', g.gpus, g.rent, 8),
      _counter('GPUs, 64 at a time', g.gpus, g.rent, 64),
    ]);

Widget labPanel(GameState g) => _live(g, () {
      final t = g.training;
      return [
        if (g.model != null) ...[
          message('${g.model}: quality ${g.quality}, '
              '${g.users.round()} of ${g.capacity} users served'),
          Wrap(spacing: 8, children: [
            for (var i = 0; i < prices.length; i++)
              ChoiceChip(
                label: Text('\$${prices[i]} a month'),
                selected: g.price == i,
                onSelected: (_) => g.setPrice(i),
              ),
          ]),
        ],
        if (t != null)
          message('Training ${plans[t].name}: '
              '${g.trainedDays}/${plans[t].days} days'
              '${g.ready(plans[t]) ? '' : '\nStopped: need more staff or GPUs'}')
        else
          for (var i = 0; i < plans.length; i++)
            ListTile(
              title: Text(plans[i].name),
              subtitle: Text('${plans[i].researchers} researchers, '
                  '${plans[i].engineers} engineers, ${plans[i].gpus} GPUs, '
                  '${plans[i].days} days'),
              trailing: FilledButton(
                onPressed: g.ready(plans[i]) ? () => g.train(i) : null,
                child: const Text('Train'),
              ),
            ),
      ];
    });
