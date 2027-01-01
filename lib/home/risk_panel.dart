import 'package:flutter/material.dart';

import '../game/game_state.dart';
import '../game/risk.dart';
import 'ui.dart';

Widget riskPanel(GameState g) => ListenableBuilder(
      listenable: g,
      builder: (context, _) {
        if (!g.founded) return const Text('Found your company first.');
        final r = g.risk;
        void set(VoidCallback f) {
          f();
          g.refresh();
        }

        return ListView(shrinkWrap: true, children: [
          if (r.alert != null)
            Text(r.alert!, style: const TextStyle(color: Colors.red)),
          Text('AI level: ${stages[r.stage]}'
              '${r.stage + 1 < stages.length ? '  (research ${r.points.round()} / ${stagePoints[r.stage + 1]}, from ${stageYear[r.stage + 1]})' : ''}'),
          Wrap(spacing: 6, children: [
            for (var i = 0; i < 3; i++)
              ChoiceChip(
                  label: Text('Safety ${[
                    'none',
                    'basic',
                    'strong'
                  ][i]}: ${usd(safetyCost[i])}/month'),
                  selected: r.safetyLevel == i,
                  onSelected: (_) => set(() => r.safetyLevel = i)),
          ]),
          SwitchListTile(
              title: const Text('Self-improving AI: 2x research, more danger'),
              value: r.rsi,
              onChanged:
                  r.stage >= 2 ? (v) => set(() => r.rsi = v) : null),
          SwitchListTile(
              title: const Text('Open weights: more users, less income'),
              value: r.openWeight,
              onChanged: (v) => set(() => r.openWeight = v)),
          SwitchListTile(
              title: const Text(
                  'Licensed training data: costs money, no lawsuits'),
              value: r.licensed,
              onChanged: (v) => set(() => r.licensed = v)),
          if (r.lawsuit)
            Wrap(spacing: 6, children: [
              for (final c in const ['Fight', 'Settle', 'Partner'].indexed)
                FilledButton(
                    onPressed: () => r.answerSuit(g, c.$1), child: Text(c.$2)),
            ]),
          const Divider(),
          const Text('Dark choices: illegal or risky. You may get caught.'),
          Wrap(spacing: 6, children: [
            for (final d in darkDeals.entries)
              OutlinedButton(
                  onPressed: r.heat < 100 && !g.bankrupt
                      ? () => r.dark(g, d.key)
                      : null,
                  child: Text('${d.key}: +${usd(d.value)}')),
          ]),
        ]);
      },
    );
