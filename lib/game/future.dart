import 'dart:math' as math;

import 'game_state.dart';

/// The world after real history ends. Everything here is simulated and every
/// number is a game design value.
const _labs = ['OpenAI', 'Anthropic', 'Google DeepMind', 'Meta', 'DeepSeek'];
const _events = [
  // headline, demand factor, GPU price factor, days
  ('GPU supply crunch', 1.0, 1.4, 180),
  ('New chip plants open', 1.0, 0.8, 365),
  ('AI investment boom', 1.2, 1.1, 180),
  ('Public backlash over AI job losses', 0.8, 1.0, 120),
  ('Power shortage near data centers', 1.0, 1.25, 150),
];

class FutureWorld {
  FutureWorld([math.Random? random]) : _random = random ?? math.Random();
  final math.Random _random;

  Map<String, double> rivals = {};
  List<({DateTime date, String title})> news = [];
  double demand = 1, gpu = 1;
  int daysLeft = 0;
  Map<String, int> held = {};
  String? ending;

  /// Share of the AI market by name. The player is keyed 'You'.
  Map<String, double> shares(GameState g) {
    final power = {'You': g.users * (1 + g.risk.stage), ...rivals};
    final total = power.values.fold(0.0, (a, b) => a + b);
    return {for (final e in power.entries) e.key: total == 0 ? 0 : e.value / total};
  }

  void _say(GameState g, String text) {
    news.add((date: g.today, title: '[Simulated] $text'));
    if (news.length > 40) news.removeAt(0);
    // News never auto-pauses; only an ending stops the clock.
    if (ending != null) g.speed = 0;
  }

  /// True once [ok] has been true for [days] days in a row.
  bool _hold(String key, bool ok, int days) {
    held[key] = ok ? (held[key] ?? 0) + 1 : 0;
    return held[key]! >= days;
  }

  void tick(GameState g) {
    if (ending != null) return;
    if (rivals.isEmpty) {
      rivals = {for (final n in _labs) n: 2e6};
      _say(g, 'Real history ends here. The future is now yours to shape.');
    }
    if (daysLeft > 0 && --daysLeft == 0) demand = gpu = 1;
    if (g.today.day == 1) {
      final top = rivals.values.reduce(math.max);
      for (final n in rivals.keys.toList()) {
        // The leader grows a little faster, so a race can be won.
        final bonus = rivals[n] == top ? 0.01 : 0.0;
        rivals[n] = rivals[n]! * (0.97 + _random.nextDouble() * 0.08 + bonus);
      }
      if (daysLeft == 0 && _random.nextInt(4) == 0) {
        final e = _events[_random.nextInt(_events.length)];
        demand = e.$2;
        gpu = e.$3;
        daysLeft = e.$4;
        _say(g, e.$1);
      }
    }
    _judge(g);
  }

  void _judge(GameState g) {
    final asi = _hold('asi', g.risk.stage >= 4 && g.safety < 30, 90);
    final doom = _hold('doom', g.danger >= 90, 90);
    final peace = _hold('peace',
        g.risk.stage >= 3 && g.safety >= 80 && g.trust >= 65 && g.danger < 55,
        365);
    String? leader;
    for (final s in shares(g).entries) {
      if (s.value > 0.6) leader = s.key;
    }
    for (final n in ['You', ..._labs]) {
      // Domination must last five years.
      if (_hold(n, leader == n, 5 * 365)) {
        ending = n == 'You'
            ? 'Victory: your company dominates the world.'
            : 'Defeat: $n dominates the world.';
      }
    }
    if (peace) ending = 'Victory: humans and AI now live and grow together.';
    if (doom) ending = 'The end: the world fell into destruction.';
    if (asi) ending = 'The end: your AI took control.';
    if (ending != null) _say(g, ending!);
  }

  Map<String, dynamic> toJson() => {
        'rivals': rivals,
        'news': [
          for (final n in news) [n.date.toIso8601String(), n.title]
        ],
        'demand': demand,
        'gpu': gpu,
        'left': daysLeft,
        'held': held,
        'end': ending,
      };

  void load(Map<String, dynamic>? j) {
    rivals = {
      for (final e in ((j?['rivals'] ?? {}) as Map).entries)
        e.key as String: (e.value as num).toDouble()
    };
    news = [
      for (final n in (j?['news'] ?? []) as List)
        (date: DateTime.parse(n[0]), title: n[1] as String)
    ];
    demand = (j?['demand'] as num?)?.toDouble() ?? 1;
    gpu = (j?['gpu'] as num?)?.toDouble() ?? 1;
    daysLeft = j?['left'] ?? 0;
    held = Map<String, int>.from(j?['held'] ?? {});
    ending = j?['end'];
  }
}
