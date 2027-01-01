import 'dart:math' as math;

import '../data/game_data.dart';
import 'game_state.dart';
import 'rivals.dart';

/// A private funding round. All numbers are game design values.
class Round {
  const Round(this.name, this.floor, this.minArr);
  final String name;
  final double floor, minArr; // lowest pre-money value, yearly revenue needed
}

const rounds = [
  Round('Seed', 4e6, 0),
  Round('Series A', 2e7, 0),
  Round('Series B', 1e8, 1e6),
  Round('Series C', 5e8, 1e7),
  Round('Series D', 2e9, 5e7),
];
const ipoValue = 1e9, ipoArr = 1e8, ipoShare = 0.15;
const roundGap = 180, debtLimit = 60, stakePercent = 0.01, premium = 1.3;

class Finance {
  int stage = 0, debtDays = 0;
  double founderShare = 1;
  bool public = false;
  DateTime? lastRound;
  Map<String, double> stakes = {}; // company -> share owned, 1 = acquired
  double holdings = 0, subsidiaryProfit = 0; // value, monthly

  double arr(GameState g) => g.monthlyIncome * 12;

  double valuation(GameState g) =>
      math.max(0, g.money) +
      arr(g) * 20 +
      g.quality * g.quality * 2000 +
      (g.researchers + g.engineers) * 2e5 +
      holdings;

  double preMoney(GameState g) =>
      math.max(valuation(g), rounds[math.min(stage, rounds.length - 1)].floor);

  /// Why the next round is not possible now, or null if it is.
  String? roundBlock(GameState g) {
    if (public) return 'Public companies cannot raise private rounds.';
    if (stage >= rounds.length) return 'All private rounds are done.';
    if (g.researchers < 1) return 'Investors want at least 1 researcher.';
    if (stage >= 1 && g.model == null) return 'Release a model first.';
    if (arr(g) < rounds[stage].minArr) return 'Yearly revenue is too low.';
    final last = lastRound;
    if (last != null && g.today.difference(last).inDays < roundGap) {
      return 'Wait 6 months after the last round.';
    }
    return null;
  }

  /// Investors pay 25% of the pre-money value and get 20% of the company.
  void raise(GameState g) {
    if (!g.founded || g.bankrupt || roundBlock(g) != null) return;
    g.money += preMoney(g) * 0.25;
    founderShare *= 0.8;
    stage++;
    lastRound = g.today;
    if (g.money >= 0) debtDays = 0;
    g.refresh();
  }

  bool canIpo(GameState g) =>
      !public && valuation(g) >= ipoValue && arr(g) >= ipoArr;

  void ipo(GameState g) {
    if (g.bankrupt || !canIpo(g)) return;
    g.money += valuation(g) * ipoShare;
    founderShare *= 1 - ipoShare;
    public = true;
    g.refresh();
  }

  /// A rival's latest known value on the game date. Null means unknown.
  double? worth(Company c, DateTime day) =>
      figure(c, day, c.valuationUsd, (s) => s.valuationUsd)
          .now
          .value
          ?.toDouble();

  double investPrice(Company c, DateTime day) =>
      (worth(c, day) ?? 0) * stakePercent;

  double buyPrice(Company c, DateTime day) =>
      (worth(c, day) ?? 0) * (1 - (stakes[c.name] ?? 0)) * premium;

  void invest(GameState g, GameData d, Company c) {
    final cost = investPrice(c, g.today), owned = stakes[c.name] ?? 0;
    // Minority stakes stop at 10%.
    if (g.bankrupt || cost <= 0 || g.money < cost || owned >= 0.095) return;
    g.money -= cost;
    stakes[c.name] = owned + stakePercent;
    _done(g, d);
  }

  void sell(GameState g, GameData d, Company c) {
    final owned = stakes[c.name] ?? 0;
    if (g.bankrupt || owned <= 0 || owned >= 1) return;
    g.money += (worth(c, g.today) ?? 0) * owned * 0.9; // 10% sale discount
    stakes.remove(c.name);
    if (g.money >= 0) debtDays = 0;
    _done(g, d);
  }

  void acquire(GameState g, GameData d, Company c) {
    final cost = buyPrice(c, g.today);
    if (g.bankrupt || cost <= 0 || g.money < cost || stakes[c.name] == 1) {
      return;
    }
    g.money -= cost;
    stakes[c.name] = 1;
    _done(g, d);
  }

  void _done(GameState g, GameData d) {
    update(g, d);
    g.refresh();
  }

  /// Recalculates stake values. Acquired firms keep 10% of revenue as profit.
  void update(GameState g, GameData d) {
    holdings = 0;
    subsidiaryProfit = 0;
    for (final c in d.companies) {
      final share = stakes[c.name];
      if (share == null) continue;
      holdings += (worth(c, g.today) ?? 0) * share;
      if (share == 1) {
        final r = figure(c, g.today, c.revenueUsd, (s) => s.revenueUsd);
        subsidiaryProfit += (r.now.value ?? 0) * 0.1 / 12;
      }
    }
  }

  Map<String, dynamic> toJson() => {
        'stage': stage,
        'debt': debtDays,
        'share': founderShare,
        'public': public,
        'last': lastRound?.toIso8601String(),
        'stakes': stakes,
        'hold': holdings,
        'sub': subsidiaryProfit,
      };

  void load(Map<String, dynamic>? j) {
    stage = j?['stage'] ?? 0;
    debtDays = j?['debt'] ?? 0;
    founderShare = (j?['share'] as num?)?.toDouble() ?? 1;
    public = j?['public'] ?? false;
    lastRound = DateTime.tryParse(j?['last'] ?? '');
    stakes = {
      for (final e in (j?['stakes'] as Map? ?? {}).entries)
        e.key as String: (e.value as num).toDouble()
    };
    holdings = (j?['hold'] as num?)?.toDouble() ?? 0;
    subsidiaryProfit = (j?['sub'] as num?)?.toDouble() ?? 0;
  }
}
