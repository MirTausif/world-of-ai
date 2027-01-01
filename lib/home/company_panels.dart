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
            'Per month: in ${usd(g.totalIncome)}, out ${usd(g.monthlyCost)}'),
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

Widget labPanel(GameState g) {
  var spec = 0; // chosen specialization for the next training
  return _live(g, () => [
        StatefulBuilder(builder: (context, set) {
          final needs = g.trainingNeeds;
          return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (g.releasedModels.isNotEmpty) ...[
                  message('Your models:\n' +
                      g.releasedModels.reversed
                          .map((m) =>
                              '${m.name} (${specializations[m.spec].name}): '
                              'quality ${m.quality}')
                          .join('\n') +
                      '\n${g.users.round()} of ${g.capacity} users served'),
                  Wrap(spacing: 8, children: [
                    for (var i = 0; i < prices.length; i++)
                      ChoiceChip(
                        label: Text('\$${prices[i]} a month'),
                        selected: g.price == i,
                        onSelected: (_) => g.setPrice(i),
                      ),
                  ]),
                ],
                if (g.trainings.isNotEmpty)
                  message('Training now (side by side):\n' +
                      g.trainings
                          .map((t) =>
                              '${plans[t.plan].name} - '
                              '${specializations[t.spec].name}: '
                              '${t.days}/${plans[t.plan].days} days')
                          .join('\n') +
                      '\nTogether they need ${needs.researchers} researchers, '
                      '${needs.engineers} engineers, ${needs.gpus} GPUs. '
                      'You have ${g.researchers}, ${g.engineers}, '
                      '${g.totalGpus}.' +
                      (g.trainingsReady
                          ? ''
                          : '\nStopped: hire or rent more to cover all runs.')),
                const Padding(
                  padding: EdgeInsets.fromLTRB(12, 8, 12, 0),
                  child: Text('Train a new model. First pick what it is for:',
                      style: TextStyle(color: ink)),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Wrap(spacing: 6, children: [
                    for (var i = 0; i < specializations.length; i++)
                      ChoiceChip(
                        label: Text(specializations[i].name),
                        selected: spec == i,
                        onSelected: (_) => set(() => spec = i),
                      ),
                  ]),
                ),
                message(specializations[spec].note),
                for (var i = 0; i < plans.length; i++)
                  ListTile(
                    title: Text(plans[i].name),
                    subtitle: Text('${plans[i].researchers} researchers, '
                        '${plans[i].engineers} engineers, ${plans[i].gpus} GPUs, '
                        '${plans[i].days} days'),
                    trailing: FilledButton(
                      onPressed: () => g.train(i, spec),
                      child: const Text('Train'),
                    ),
                  ),
              ]);
        }),
      ]);
}
