import 'package:flutter/material.dart';

import '../data/game_data.dart';
import '../game/game_state.dart';
import '../game/rivals.dart';
import 'ui.dart';

Widget _row(String label, ({Fact now, Fact? before}) f, [String unit = '']) {
  final now = f.now.value, old = f.before?.value;
  final up = now != null && old != null && now > old;
  final down = now != null && old != null && now < old;
  return Row(mainAxisSize: MainAxisSize.min, children: [
    Text('$label ${now == null ? '' : unit}${shortFact(f.now)}',
        style: const TextStyle(color: ink)),
    if (up || down)
      Icon(up ? Icons.arrow_upward : Icons.arrow_downward,
          size: 14, color: up ? Colors.green : Colors.red),
  ]);
}

/// Real companies as they were on the game date, biggest value first.
Widget rivalsPanel(GameState game, GameData data) => ListenableBuilder(
      listenable: game,
      builder: (context, _) {
        final day = game.today;
        final list = [
          for (final c in game.rivals(data))
            (
              c: c,
              value: figure(c, day, c.valuationUsd, (s) => s.valuationUsd),
            )
        ]..sort((a, b) =>
            (b.value.now.value ?? 0).compareTo(a.value.now.value ?? 0));
        return ListView.builder(
          shrinkWrap: true,
          itemCount: list.length,
          itemBuilder: (context, i) {
            final c = list[i].c;
            final m = latestModel(data.models, c.name, day);
            return ListTile(
              dense: true,
              leading:
                  CircleAvatar(backgroundColor: pink, child: Text(c.name[0])),
              title: Text(c.name),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _row('Value', list[i].value, '\$'),
                  _row(
                      'Revenue',
                      figure(c, day, c.revenueUsd, (s) => s.revenueUsd),
                      '\$'),
                  _row('Staff',
                      figure(c, day, c.employees, (s) => s.employees)),
                  if (m != null) Text('Latest model: ${m.name}'),
                ],
              ),
            );
          },
        );
      },
    );
