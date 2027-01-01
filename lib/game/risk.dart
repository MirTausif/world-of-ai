import 'dart:math' as math;

import 'game_state.dart';

/// AI progress, safety, dark choices and lawsuits.
/// Every number here is a game design value, and every case is simulated.
const stages = ['LLM', 'Multimodal and reasoning', 'AI agents', 'AGI', 'ASI'];
const stagePoints = [0, 3000, 20000, 150000, 600000];
const stageYear = [2022, 2023, 2024, 2027, 2028]; // earliest possible
const safetyCost = [0.0, 5000.0, 50000.0]; // USD per month
const _safetyGoal = [20, 60, 90];
// Careful companies earn more public trust over time.
const _trustGoal = [40, 50, 75];
const licenseFee = [50000.0, 500000.0, 5000000.0]; // per training plan
const darkDeals = {
  'Sell user data': 500000.0,
  'Secret military deal': 5000000.0,
  'Smuggle chips': 2000000.0,
};

class Risk {
  Risk([math.Random? random]) : _random = random ?? math.Random();
  final math.Random _random;

  int stage = 0, safetyLevel = 1, strikes = 0;
  double points = 0, heat = 0, _safety = 50, _trust = 50, _danger = 5;
  bool rsi = false, openWeight = false, licensed = true;
  bool unlicensedModel = false, lawsuit = false, shutdown = false;
  int suitDays = 0;
  String? alert;

  double get demand => (0.5 + _trust / 100) * (1 + stage * 0.25) *
      (openWeight ? 1.3 : 1);
  double get incomeShare => openWeight ? 0.6 : 1;

  void _show(GameState g) {
    _safety = _safety.clamp(0, 100).toDouble();
    _trust = _trust.clamp(0, 100).toDouble();
    _danger = _danger.clamp(0, 100).toDouble();
    g.safety = _safety.round();
    g.trust = _trust.round();
    g.danger = _danger.round();
  }

  void _notice(GameState g, String text) {
    alert = text;
    // Notices never auto-pause; only a shutdown stops the clock.
    if (shutdown) g.speed = 0;
  }

  /// Releasing an adult (18+) model: big demand, less public trust.
  void adultRelease(GameState g) {
    _trust -= 8;
    _danger += 3;
    _show(g);
  }

  void tick(GameState g) {
    points += g.researchers * (1 + g.totalGpus / 200) * (rsi ? 2 : 1);
    final next = stage + 1;
    if (next < stages.length &&
        g.model != null &&
        points >= stagePoints[next] &&
        g.today.year >= stageYear[next]) {
      stage = next;
      _notice(g, 'Breakthrough: ${stages[stage]}');
    }
    _safety += (_safetyGoal[safetyLevel] - (rsi ? 20 : 0) - _safety) * 0.02;
    _trust += (_trustGoal[safetyLevel] - _trust) * 0.002;
    final goal = 5 + stage * 10 + (rsi ? 20 : 0) +
        (openWeight ? stage * 5 : 0) + (100 - _safety) * stage / 8;
    _danger += (goal - _danger) * 0.01;
    if (stage >= 3 && _safety < 50 && _random.nextInt(200) == 0) {
      _danger += 5;
      _notice(g, 'Warning: your AI ignored a shutdown test.');
    }
    if (unlicensedModel && !lawsuit && ++suitDays >= 90) {
      lawsuit = true;
      _notice(g, 'Publishers sued you over training data.');
    }
    if (heat > 0) {
      if (_random.nextDouble() < heat / 20000) _caught(g);
      heat = math.max(0, heat - 0.05);
    }
    _show(g);
  }

  void _caught(GameState g) {
    strikes++;
    heat = 0;
    _trust -= 30;
    g.money -= math.max(1e6, g.money * 0.3);
    shutdown = strikes >= 2;
    _notice(g, shutdown
        ? 'The government shut your company down.'
        : 'Investigation: you were fined. Next time means shutdown.');
  }

  void dark(GameState g, String deal) {
    final pay = darkDeals[deal];
    if (pay == null || g.bankrupt || heat >= 100) return;
    g.money += pay;
    heat += 35;
    if (deal == 'Secret military deal') _danger += 8;
    _show(g);
    g.refresh();
  }

  /// Called when training starts. Pays for licensed data if possible.
  void startData(GameState g, int plan) {
    final clean = licensed && g.money >= licenseFee[plan];
    if (clean) g.money -= licenseFee[plan];
    if (!clean) unlicensedModel = true;
  }

  /// choice: 0 fight, 1 settle, 2 partner.
  void answerSuit(GameState g, int choice) {
    if (!lawsuit || g.bankrupt) return;
    final cash = math.max(0.0, g.money);
    if (choice == 0) {
      g.money -= 200000;
      if (_random.nextBool()) {
        alert = 'You won the lawsuit.';
      } else {
        g.money -= math.max(500000, cash * 0.3);
        _trust -= 10;
        alert = 'You lost the lawsuit and paid damages.';
      }
    } else {
      g.money -= math.max(200000, cash * (choice == 1 ? 0.2 : 0.35));
      if (choice == 2) _trust += 10;
      alert = choice == 1 ? 'Case settled.' : 'You are now partners.';
    }
    lawsuit = false;
    unlicensedModel = false;
    suitDays = 0;
    _show(g);
    g.refresh();
  }

  Map<String, dynamic> toJson() => {
        'stage': stage, 'level': safetyLevel, 'strikes': strikes,
        'points': points, 'heat': heat,
        'safety': _safety, 'trust': _trust, 'danger': _danger,
        'rsi': rsi, 'open': openWeight, 'licensed': licensed,
        'dirty': unlicensedModel, 'suit': lawsuit, 'suitDays': suitDays,
        'shut': shutdown, 'alert': alert,
      };

  void load(GameState g, Map<String, dynamic>? j) {
    double n(String k, double d) => (j?[k] as num?)?.toDouble() ?? d;
    stage = j?['stage'] ?? 0;
    safetyLevel = j?['level'] ?? 1;
    strikes = j?['strikes'] ?? 0;
    points = n('points', 0);
    heat = n('heat', 0);
    _safety = n('safety', 50);
    _trust = n('trust', 50);
    _danger = n('danger', 5);
    rsi = j?['rsi'] ?? false;
    openWeight = j?['open'] ?? false;
    licensed = j?['licensed'] ?? true;
    unlicensedModel = j?['dirty'] ?? false;
    lawsuit = j?['suit'] ?? false;
    suitDays = j?['suitDays'] ?? 0;
    shutdown = j?['shut'] ?? false;
    alert = j?['alert'];
    _show(g);
  }
}
