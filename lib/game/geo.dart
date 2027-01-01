import '../data/game_data.dart';

/// Effects of real events. Weights and durations are game design values,
/// because the event data has no end dates. Only listed countries are hit.
const _weight = {
  'war': 40, 'coup': 30, 'sanctions': 15, 'economic_crisis': 15,
  'protest': 8, 'disaster': 8, 'energy_supply_disruption': 8,
};
const _days = {'major': 365, 'regional': 180, 'minor': 60};
const _factor = {'major': 1.0, 'regional': 0.6, 'minor': 0.3};
const _alias = {
  'Türkiye': 'Turkey', 'Turkiye': 'Turkey', 'Czechia': 'Czech Republic',
};
// Countries that usually impose chip controls are not slowed by them.
const _imposers = {'United States', 'Netherlands', 'Japan', 'United Kingdom'};

String eventName(String country) => _alias[country] ?? country;

Iterable<WorldEvent> activeEvents(List<WorldEvent> events, DateTime day) =>
    events.where((e) =>
        !e.date.isAfter(day) &&
        day.difference(e.date).inDays < (_days[e.severity] ?? 60));

/// Instability per country from 0 (calm) to 100, using only [only] if given.
Map<String, double> pressure(List<WorldEvent> events, DateTime day,
    [Set<String>? only]) {
  final out = <String, double>{};
  for (final e in activeEvents(events, day)) {
    final w = _weight[e.category];
    if (w == null || (only != null && !only.contains(e.category))) continue;
    for (final c in e.countries) {
      final v = (out[c] ?? 0) + w * (_factor[e.severity] ?? 0.3);
      out[c] = v > 100 ? 100 : v;
    }
  }
  return out;
}

Set<String> restricted(List<WorldEvent> events, DateTime day) => {
      for (final e in activeEvents(events, day))
        if (e.category == 'export_control' || e.category == 'sanctions')
          for (final c in e.countries)
            if (!_imposers.contains(c)) c
    };
