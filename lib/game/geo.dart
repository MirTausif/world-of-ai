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

/// Country names in a war side. Armed groups simply match no country.
Set<String> _side(List<String> names) => {
      for (final n in names) eventName(n),
      if (names.contains('European Union')) ..._eu,
    };

/// Links with [hq] from active or past-year events: 1 treaty or same war side,
/// -1 opposite war side, sanctions or export limits, 0 war side not known.
Map<String, int> relations(List<WorldEvent> events, DateTime day, String hq) {
  final out = <String, int>{};
  for (final e in events) {
    if (e.date.isAfter(day) ||
        (!isActive(e, day) && day.difference(e.date).inDays >= 365)) {
      continue;
    }
    final a = _side(e.sideA), b = _side(e.sideB);
    final all = hit(e);
    if (!all.contains(hq)) continue;
    for (final c in all) {
      if (c == hq) continue;
      if ((e.category == 'sanctions' || e.category == 'export_control') &&
          _imposers.contains(c) != _imposers.contains(hq)) {
        out[c] = -1;
      } else if (e.category == 'war' && out[c] != -1) {
        if ((a.contains(hq) && b.contains(c)) ||
            (b.contains(hq) && a.contains(c))) {
          out[c] = -1;
        } else if ((a.contains(hq) && a.contains(c)) ||
            (b.contains(hq) && b.contains(c))) {
          out[c] = 1;
        } else {
          out.putIfAbsent(c, () => 0);
        }
      } else if (e.category == 'treaty') {
        out.putIfAbsent(c, () => 1);
      }
    }
  }
  return out;
}

String eventName(String country) => _alias[country] ?? country;

// Categories whose real end date decides how long the effect lasts.
const _lasting = {
  'war', 'protest', 'sanctions', 'export_control', 'energy_supply_disruption',
};

bool isActive(WorldEvent e, DateTime day) {
  if (e.date.isAfter(day)) return false;
  final end = e.end;
  if (_lasting.contains(e.category)) {
    if (e.ongoing) return true;
    if (end != null && end.isAfter(e.date)) {
      // At least 60 days, so a short clash still has an effect.
      return !day.isAfter(end) || day.difference(e.date).inDays < 60;
    }
  }
  return day.difference(e.date).inDays < (_days[e.severity] ?? 60);
}

Iterable<WorldEvent> activeEvents(List<WorldEvent> events, DateTime day) =>
    events.where((e) => isActive(e, day));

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
