import 'package:flutter/material.dart';

import '../data/game_data.dart';
import '../game/geo.dart';

const mapLayers = ['Map', 'Stability', 'Conflicts', 'Trade', 'AI'];

/// Country colours by iso3. Green is good, red is bad.
Map<String, Color> layerColors(String layer, GameData data, DateTime day) {
  if (layer == 'Map') return const {};
  final bad = layer == 'Stability'
      ? pressure(data.events, day)
      : layer == 'Conflicts'
          ? pressure(data.events, day, {'war', 'coup'})
          : const <String, double>{};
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
          : layer == 'Trade'
              ? shade(limits.contains(eventName(c.name)) ? 1 : 0)
              : shade((bad[eventName(c.name)] ?? 0) / 50)
  };
}
