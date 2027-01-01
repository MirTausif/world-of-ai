class GpuRent {
  const GpuRent(this.year, this.name, this.usd);
  final int year;
  final String name;
  final double usd; // per GPU per hour
}

/// Prices, salaries and demand read from economy.json.
class Economy {
  const Economy(
      {this.rents = const [],
      this.salaries = const {},
      this.curve = const []});

  factory Economy.fromJson(Map<String, dynamic> j) => Economy(
        rents: [
          for (final r in j['gpuRent'] as List)
            GpuRent(r['year'], r['gpu'], (r['usd'] as num).toDouble())
        ],
        salaries: j['salaries2022'] as Map<String, dynamic>,
        curve: [
          for (final p in j['demandDesign'] as List)
            (DateTime.parse(p[0]), (p[1] as num).toDouble())
        ],
      );

  final List<GpuRent> rents;
  final Map<String, dynamic> salaries;
  final List<(DateTime, double)> curve;

  /// The latest price known in [year].
  GpuRent gpu(int year) => rents.lastWhere((r) => r.year <= year,
      orElse: () => const GpuRent(2022, 'A100 40GB', 3.67));

  double? salary(String? iso3, bool researcher) =>
      (salaries[iso3]?[researcher ? 'r' : 'e']?['usd'] as num?)?.toDouble();

  /// How ready people are to pay for AI, from 0 to 1.
  double demand(DateTime day) {
    if (curve.isEmpty) return 1;
    var before = curve.first;
    for (final next in curve) {
      if (next.$1.isAfter(day)) {
        final span = next.$1.difference(before.$1).inDays;
        if (span <= 0) return before.$2;
        final part = day.difference(before.$1).inDays / span;
        return before.$2 + (next.$2 - before.$2) * part;
      }
      before = next;
    }
    return before.$2;
  }
}
