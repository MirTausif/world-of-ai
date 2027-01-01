import 'package:flutter/material.dart';

import '../data/game_data.dart';
import '../game/game_state.dart';
import '../game/geo.dart';

/// What affects the headquarters. Nothing dated after today is shown.
Widget worldPanel(GameState g, GameData d) => ListenableBuilder(
      listenable: g,
      builder: (context, _) {
        final hq = g.headquarters;
        if (hq == null) return const Text('Found your company first.');
        final name = eventName(hq.name);
        bool past(Object? date) {
          final t = DateTime.tryParse('$date');
          return t != null && !t.isAfter(g.today);
        }

        const head = TextStyle(fontWeight: FontWeight.bold);
        return ListView(shrinkWrap: true, children: [
          Text('Stability in ${hq.name}: '
              '${(100 - (pressure(d.events, g.today)[name] ?? 0)).round()}/100'),
          if (restricted(d.events, g.today).contains(name))
            const Text('Trade limits: GPUs cost 25% more.',
                style: TextStyle(color: Colors.red)),
          if (g.future.rivals.isNotEmpty) ...[
            const Text('AI market race (simulated)', style: head),
            for (final s in g.future.shares(g).entries)
              Text('${s.key}: ${(s.value * 100).round()}%'),
          ],
          const Text('Active events here', style: head),
          for (final e in activeEvents(d.events, g.today))
            if (hit(e).contains(name)) Text('• ${e.title} (${e.status})'),
          const Text('AI and data laws in force', style: head),
          for (final l in d.laws)
            if (l['country'] == hq.name && past(l['effective_date']))
              Text('• ${l['name']}'),
          const Text('Real AI lawsuits filed', style: head),
          for (final c in d.cases)
            if (past(c['filed_date']))
              Text('• ${c['case_name']} (${c['filed_date']})'),
        ]);
      },
    );
