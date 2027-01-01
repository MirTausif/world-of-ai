import 'game_state.dart';
import '../data/game_data.dart';

enum Permit { allowed, needed, banned }

/// Game design values (not real-world prices).
const gpuPrice = 30000.0, gpuWatt = 700.0, officeSqm = 200, permitFee = 20000.0;
const permitDays = 60, permitTrust = 40;

/// Offices, data centers and government permission.
class Expansion {
  final offices = <String>{};
  final building = <String, int>{}; // iso3 -> days left
  final centers = <String>{};
  final waiting = <String, int>{};
  final permits = <String>{};
  int owned = 0;
  Map<String, dynamic> infra = {};

  Map<String, dynamic> _c(String iso) => infra['countries']?[iso] ?? {};

  Permit permit(Country c, GameState g, {bool center = false}) {
    final i = c.iso3, hq = g.headquarters?.iso3;
    // Simplified from collected sanctions and chip export controls.
    if (i == 'PRK' && hq != 'PRK') return Permit.banned;
    if (hq == 'USA' && (i == 'IRN' || i == 'CUB')) return Permit.banned;
    if (center && (i == 'IRN' || i == 'CUB')) return Permit.banned;
    if (center && i == 'RUS' && !g.today.isBefore(DateTime(2022, 2, 24))) {
      return Permit.banned;
    }
    if (i == hq || permits.contains(i)) return Permit.allowed;
    final cases = (infra['restrictions']?[i] as List? ?? const [])
        .where((d) => DateTime.tryParse(d)?.isAfter(g.today) == false)
        .length;
    final chips = center && i == 'CHN' && !g.today.isBefore(DateTime(2022, 10, 7));
    return chips || cases >= 5 || _c(i)['approval'] == true
        ? Permit.needed
        : Permit.allowed;
  }

  // Countries without collected figures use a game estimate.
  double rent(Country c) =>
      (_c(c.iso3)['rent'] as num?)?.toDouble() ??
      8 + (c.scores['cost_level'] ?? 50) * 0.4;
  double officeMonthly(Country c) => rent(c) * officeSqm;
  double officeCost(Country c) =>
      ((_c(c.iso3)['reg'] as num?) ?? 500) + officeMonthly(c) * 3;
  double kwh(Country c) => (_c(c.iso3)['kwh'] as num?)?.toDouble() ?? 0.12;

  /// Building cost of 1 MW (land, grid and GPUs not included).
  double centerCost(Country c, int year) {
    final m = _c(c.iso3)['mw'] as Map? ?? {};
    final known = m.keys.cast<String>().toList()..sort();
    if (known.isEmpty) return 10000000;
    final k = known.lastWhere((y) => int.parse(y) <= year,
        orElse: () => known.first);
    return (m[k] as num).toDouble();
  }

  int buildDays(Country c) => (((_c(c.iso3)['months'] as num?) ?? 15) * 30).round();
  double pue(int year) =>
      (infra['pue']?['${year.clamp(2022, 2026)}'] as num?)?.toDouble() ?? 1.55;
  int slots(int year) => centers.length * (1000000 / (gpuWatt * pue(year))).floor();

  double monthly(GameState g, List<Country> all) {
    var total = 0.0;
    for (final c in all) {
      if (offices.contains(c.iso3)) total += officeMonthly(c);
    }
    // Power of owned GPUs, priced at the first data center's country.
    final at = all.where((c) => centers.contains(c.iso3)).firstOrNull;
    if (at != null) {
      total += owned * gpuWatt / 1000 * pue(g.today.year) * 720 * kwh(at);
    }
    return total;
  }

  double marketBonus(List<Country> all) => all
      .where((c) => offices.contains(c.iso3))
      .fold(1.0, (s, c) => s + (c.scores['market_size'] ?? 50) / 400);

  bool _pay(GameState g, double cost) {
    if (g.money < cost) return false;
    g.money -= cost;
    return true;
  }

  void apply(GameState g, Country c) {
    if (g.trust < permitTrust || waiting.containsKey(c.iso3)) return;
    if (_pay(g, permitFee)) waiting[c.iso3] = permitDays;
    g.refresh();
  }

  void openOffice(GameState g, Country c) {
    if (permit(c, g) != Permit.allowed || offices.contains(c.iso3)) return;
    if (_pay(g, officeCost(c))) offices.add(c.iso3);
    g.refresh();
  }

  void build(GameState g, Country c) {
    final i = c.iso3;
    if (permit(c, g, center: true) != Permit.allowed) return;
    if (centers.contains(i) || building.containsKey(i)) return;
    if (_pay(g, centerCost(c, g.today.year))) building[i] = buildDays(c);
    g.refresh();
  }

  void buy(GameState g, int n) {
    if (owned + n > slots(g.today.year) || !_pay(g, n * gpuPrice)) return;
    owned += n;
    g.refresh();
  }

  void tick() {
    void step(Map<String, int> jobs, Set<String> done) {
      for (final k in jobs.keys.toList()) {
        jobs[k] = jobs[k]! - 1;
        if (jobs[k]! <= 0) {
          jobs.remove(k);
          done.add(k);
        }
      }
    }

    step(building, centers);
    step(waiting, permits);
  }

  Map<String, dynamic> toJson() => {
        'o': offices.toList(),
        'b': building,
        'c': centers.toList(),
        'w': waiting,
        'p': permits.toList(),
        'g': owned,
      };

  void load(Map<String, dynamic>? j) {
    void fill(Set<String> s, String k) => s
      ..clear()
      ..addAll(List<String>.from(j?[k] ?? const []));
    void map(Map<String, int> m, String k) => m
      ..clear()
      ..addAll(Map<String, int>.from(j?[k] ?? const {}));
    fill(offices, 'o');
    fill(centers, 'c');
    fill(permits, 'p');
    map(building, 'b');
    map(waiting, 'w');
    owned = j?['g'] ?? 0;
  }
}
