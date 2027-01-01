import 'package:flutter/material.dart';

import '../data/game_data.dart';
import '../game/game_state.dart';
import 'company_logo.dart';
import 'panels.dart';
import 'ui.dart';

/// Released AI models up to the game date: uses and benchmark scores.
/// Never shows models from the future.
Widget modelsPanel(GameState game, GameData data) {
  final list = data.modelInfo.where((m) => !m.date.isAfter(game.today)).toList()
    ..sort((a, b) => b.date.compareTo(a.date));
  if (list.isEmpty) return message('No models released yet.');
  return ListView.builder(
    shrinkWrap: true,
    itemCount: list.length,
    itemBuilder: (context, i) {
      final m = list[i];
      return ExpansionTile(
        dense: true,
        leading: companyLogo(m.company),
        title: Text(m.name, style: const TextStyle(color: ink)),
        subtitle: Text(
            '${m.company} - ${m.date.year}-${m.date.month.toString().padLeft(2, '0')}-${m.date.day.toString().padLeft(2, '0')} - ${m.type}'),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Used for: ${m.uses.join(', ')}',
                      style: const TextStyle(color: ink)),
                  const SizedBox(height: 4),
                  if (m.benchmarks.isEmpty)
                    const Text('Benchmarks: not published')
                  else
                    for (final b in m.benchmarks)
                      Text('${b.name}: ${b.score} (${b.by})'),
                ]),
          ),
        ],
      );
    },
  );
}
