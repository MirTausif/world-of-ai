import '../data/game_data.dart';

/// Last day of collected history. Later days are simulation.
final historyEnd = DateTime(2026, 12, 31);
const _competing = {'llm', 'multimodal', 'reasoning'};

/// Quality points a model released on [from] has lost by [today].
/// Game design rule: one point per four competing real releases, and after
/// history ends one point per 30 days.
int rivalPressure(List<ModelRelease> models, DateTime from, DateTime today) {
  final releases = models
      .where((m) =>
          _competing.contains(m.type) &&
          m.date.isAfter(from) &&
          !m.date.isAfter(today))
      .length;
  final start = from.isAfter(historyEnd) ? from : historyEnd;
  final future = today.isAfter(start) ? today.difference(start).inDays : 0;
  return releases ~/ 4 + future ~/ 30;
}

/// The newest known figure up to [today] and the one before it.
({Fact now, Fact? before}) figure(Company c, DateTime today, Fact base,
    Fact Function(Snapshot) pick) {
  var now = base;
  Fact? before;
  for (final s in c.history) {
    final f = pick(s);
    if (s.date.isAfter(today) || f.value == null) continue;
    before = now.value == null ? null : now;
    now = f;
  }
  return (now: now, before: before);
}

ModelRelease? latestModel(
    List<ModelRelease> models, String company, DateTime today) {
  ModelRelease? best;
  for (final m in models) {
    if (m.company != company || m.date.isAfter(today)) continue;
    if (best == null || m.date.isAfter(best.date)) best = m;
  }
  return best;
}
