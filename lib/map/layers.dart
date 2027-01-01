import 'package:flutter/material.dart';

import '../data/game_data.dart';
import '../game/geo.dart';

const mapLayers = [
  'Map', 'Stability', 'Conflicts', 'Economy', 'Relations', 'Trade', 'AI'
];

/// Country colours by iso3. Green is good, red is bad.
Map<String, Color> layerColors(String layer, GameData data, DateTime day,
    [String? hq]) {
  if (layer == 'Map') return const {};
  final bad = layer == 'Stability'
      ? pressure(data.events, day)
      : layer == 'Conflicts'
          ? pressure(data.events, day, {'war', 'coup'})
          : layer == 'Economy'
              ? pressure(data.events, day,
                  {'economic_crisis', 'energy_supply_disruption'})
              : const <String, double>{};
  final home = hq == null ? null : eventName(hq);
  final links = layer == 'Relations' && home != null
      ? relations(data.events, day, home)
      : const <String, int>{};
  Color link(String n) => n == home
      ? const Color(0xFF3B7DDD)
      : switch (links[n]) {
          1 => const Color(0xFF6CCB5F),
          0 => const Color(0xFFF5A33B),
          -1 => const Color(0xFFE8504F),
          _ => const Color(0xFFE6E2D3),
        };
  final limits =
      layer == 'Trade' ? restricted(data.events, day) : const <String>{};
  Color shade(double t) => Color.lerp(const Color(0xFFBFE8A0),
      const Color(0xFFE8504F), t.clamp(0, 1).toDouble())!;
  return {
    for (final c in data.countries)
      c.iso3: layer == 'AI'
          // Present-day country score, not a 2022 figure.
          ? Color.lerp(Colors.white, const Color(0xFF7B5CD6),
              (c.scores['overall'] ?? 0) / 100)!
          : layer == 'Relations'
              ? link(eventName(c.name))
              : layer == 'Trade'
              ? shade(limits.contains(eventName(c.name)) ? 1 : 0)
              : shade((bad[eventName(c.name)] ?? 0) / 50)
  };
}
