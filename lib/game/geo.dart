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
const _eu = {
  'Austria', 'Belgium', 'Bulgaria', 'Croatia', 'Cyprus', 'Czech Republic',
  'Denmark', 'Estonia', 'Finland', 'France', 'Germany', 'Greece', 'Hungary',
  'Ireland', 'Italy', 'Latvia', 'Lithuania', 'Luxembourg', 'Malta',
  'Netherlands', 'Poland', 'Portugal', 'Romania', 'Slovakia', 'Slovenia',
  'Spain', 'Sweden',
};
const _imposers = {
  ..._eu, 'United States', 'Japan', 'United Kingdom', 'Canada', 'Australia',
  'New Zealand', 'South Korea', 'Switzerland', 'Norway', 'Ukraine',
};

/// Countries an event touches. EU-wide events reach every member.
Set<String> hit(WorldEvent e) => {
      ...e.countries,
      if (e.countries.contains('European Union')) ..._eu,
    };

/// Links with [hq] in the past year: 1 treaty, -1 sanctions or export limits
/// across the two sides, 0 both named in a war (data does not say which side).
Map<String, int> relations(List<WorldEvent> events, DateTime day, String hq) {
  final out = <String, int>{};
  for (final e in events) {
    final age = day.difference(e.date).inDays;
    if (e.date.isAfter(day) || age >= 365) continue;
    final all = hit(e);
    if (!all.contains(hq)) continue;
    for (final c in all) {
      if (c == hq) continue;
      if ((e.category == 'sanctions' || e.category == 'export_control') &&
          _imposers.contains(c) != _imposers.contains(hq)) {
        out[c] = -1;
      } else if (e.category == 'war' && out[c] != -1) {
        out[c] = 0;
      } else if (e.category == 'treaty') {
        out.putIfAbsent(c, () => 1);
      }
    }
  }
  return out;
}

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
    for (final c in hit(e)) {
      final v = (out[c] ?? 0) + w * (_factor[e.severity] ?? 0.3);
      out[c] = v > 100 ? 100 : v;
    }
  }
  return out;
}

Set<String> restricted(List<WorldEvent> events, DateTime day) => {
      for (final e in activeEvents(events, day))
        if (e.category == 'export_control' || e.category == 'sanctions')
          for (final c in hit(e))
            if (!_imposers.contains(c)) c
    };
