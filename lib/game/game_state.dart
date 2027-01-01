import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../data/game_data.dart';
import 'economy.dart';
import 'expansion.dart';
import 'finance.dart';
import 'future.dart';
import 'geo.dart';
import 'rivals.dart';
import 'risk.dart';

/// A kind of model the player can train. All numbers are game design values.
class Plan {
  const Plan(this.name, this.researchers, this.engineers, this.gpus, this.days,
      this.quality);
  final String name;
  final int researchers, engineers, gpus, days, quality;
}

const plans = [
  Plan('Small model', 1, 1, 8, 90, 30),
  Plan('Medium model', 4, 3, 64, 150, 55),
  Plan('Large model', 12, 8, 512, 210, 80),
];
/// What a trained model is specialised for. [demand] multiplies users.
class Specialization {
  const Specialization(this.name, this.demand, this.note);
  final String name;
  final double demand;
  final String note;
}

const specializations = [
  Specialization('General chat', 1.0, 'Chat, writing and questions'),
  Specialization('Coding', 1.15, 'Writing and fixing code'),
  Specialization('Image', 1.1, 'Making pictures and art'),
  Specialization('Video', 1.2, 'Making videos and clips'),
  Specialization('Audio & music', 0.9, 'Voice, speech and songs'),
  Specialization('Adult (18+)', 1.6, 'Adult content. High demand, less trust'),
  Specialization('Science & research', 0.85, 'Maths, science and discovery'),
  Specialization('Business', 1.25, 'Office work and companies'),
];
const adultSpec = 5; // index of Adult (18+) in specializations

/// One training run in the lab. Several can run side by side.
class Training {
  Training(this.plan, this.spec, [this.days = 0]);
  final int plan; // index in plans
  final int spec; // index in specializations
  int days;
  Map<String, dynamic> toJson() => {'plan': plan, 'spec': spec, 'days': days};
  factory Training.fromJson(Map<String, dynamic> j) =>
      Training(j['plan'] ?? 0, j['spec'] ?? 0, j['days'] ?? 0);
}

/// A model the player has released.
class ReleasedModel {
  const ReleasedModel(this.name, this.spec, this.quality, this.date);
  final String name;
  final int spec, quality;
  final DateTime date;
  Map<String, dynamic> toJson() => {
        'name': name, 'spec': spec, 'quality': quality,
        'date': date.toIso8601String(),
      };
  factory ReleasedModel.fromJson(Map<String, dynamic> j) => ReleasedModel(
      j['name'] ?? '', j['spec'] ?? 0, j['quality'] ?? 0,
      DateTime.tryParse(j['date'] ?? '') ?? GameState.start);
}

const prices = [5, 20, 40]; // USD per user per month
const _demand = [1.8, 1.0, 0.45];

/// Game design value: how many users one quality point squared attracts.
const _reach = 8;

/// Game design values: what one GPU and one engineer can serve.
const usersPerGpu = 1000, usersPerEngineer = 6000;

/// The player's company, the clock and the economy. No UI here.
class GameState extends ChangeNotifier {
  static const startMoney = 500000.0;
  static final start = DateTime(2022, 1, 1);

  Economy economy = const Economy();
  final expansion = Expansion();
  final finance = Finance();
  final risk = Risk();
  final future = FutureWorld();
  double geoDemand = 1, geoGpu = 1;
  List<Country> countries = const [];
  int get totalGpus => gpus + expansion.owned;
  void refresh() => notifyListeners();
  DateTime today = start;
  String? companyName;
  Country? headquarters;
  double money = startMoney;
  int safety = 50, trust = 50, danger = 5;
  int researchers = 0, engineers = 0, gpus = 0, price = 1;
  List<Training> trainings = [];
  List<ReleasedModel> releasedModels = [];
  String? model; // newest released model
  int quality = 0, version = 0;
  DateTime? released;
  double users = 0;
  int speed = 0; // 0 = paused

  bool get founded => companyName != null;
  bool get bankrupt =>
      future.ending != null || risk.shutdown || (money < 0 && finance.debtDays >= debtLimit);

  void _change(VoidCallback f) {
    f();
    notifyListeners();
  }

  void found(String name, Country country) {
    final clean = name.trim();
    if (founded || clean.isEmpty) return;
    _change(() {
      companyName = clean;
      headquarters = country;
    });
  }

  void setSpeed(int s) => _change(() => speed = founded && !bankrupt ? s : 0);

  /// Monthly salary, based on how expensive the headquarters country is.
  /// Collected 2022 figures where known, otherwise a game estimate.
  double salary(bool researcher) =>
      (economy.salary(headquarters?.iso3, researcher) ??
          (30000 + (headquarters?.scores['cost_level'] ?? 50) * 1200) *
              (researcher ? 1.4 : 1)) /
      12;

  GpuRent get gpu => economy.gpu(today.year);

  /// Users the current GPUs and engineers can serve.
  int get capacity =>
      math.min(totalGpus * usersPerGpu, engineers * usersPerEngineer);

  /// Hiring costs one month of salary.
  void hire(bool researcher, int n) => _change(() {
        if (!researcher && n < 0) {
          users = math.min(users,
              math.max(0, engineers + n) * usersPerEngineer.toDouble());
        }
        if (n > 0) {
          if (money < salary(researcher)) return;
          money -= salary(researcher);
        }
        if (researcher) {
          researchers = math.max(0, researchers + n);
        } else {
          engineers = math.max(0, engineers + n);
        }
      });

  void rent(int n) => _change(() {
        gpus = math.max(0, gpus + n);
        users = math.min(users, totalGpus * usersPerGpu.toDouble());
      });
  void setPrice(int i) => _change(() => price = i);
  /// Starts another training run; runs train side by side.
  void train(int i, [int spec = 0]) => _change(() {
        risk.startData(this, i);
        trainings.add(Training(i, spec));
      });

  /// Staff and GPUs all active trainings need together.
  ({int researchers, int engineers, int gpus}) get trainingNeeds => (
        researchers:
            trainings.fold(0, (a, t) => a + plans[t.plan].researchers),
        engineers: trainings.fold(0, (a, t) => a + plans[t.plan].engineers),
        gpus: trainings.fold(0, (a, t) => a + plans[t.plan].gpus),
      );

  /// Trainings only move while staff and GPUs cover every run together.
  bool get trainingsReady {
    final n = trainingNeeds;
    return researchers >= n.researchers &&
        engineers >= n.engineers &&
        totalGpus >= n.gpus;
  }

  bool ready(Plan p) =>
      researchers >= p.researchers &&
      engineers >= p.engineers &&
      totalGpus >= p.gpus;

  double get monthlyIncome => users * prices[price] * risk.incomeShare;
  double get totalIncome => monthlyIncome + finance.subsidiaryProfit;
  double get monthlyCost =>
      researchers * salary(true) +
      engineers * salary(false) +
      gpus * gpu.usd * geoGpu * 24 * 30 +
      expansion.monthly(this, countries) +
      safetyCost[risk.safetyLevel];

  void tick(GameData data) {
    if (!founded || bankrupt) return;
    today = DateTime(today.year, today.month, today.day + 1);
    expansion.tick();
    if (trainings.isNotEmpty && trainingsReady) {
      for (final t in [...trainings]) {
        if (++t.days < plans[t.plan].days) continue;
        trainings.remove(t);
        version++;
        model = '$companyName-$version';
        quality =
            plans[t.plan].quality + math.min(10, researchers - plans[t.plan].researchers);
        released = today;
        releasedModels.add(ReleasedModel(model!, t.spec, quality, today));
        if (t.spec == adultSpec) risk.adultRelease(this);
      }
    }
    if (released != null) {
      final q = math.max(0, quality - rivalPressure(data.models, released!, today));
      final market = 0.5 + (headquarters!.scores['market_size'] ?? 50) / 100;
      final target = q *
          q *
          _reach *
          _demand[price] *
          market *
          expansion.marketBonus(countries) *
          economy.demand(today) *
          risk.demand *
          (releasedModels.isEmpty
              ? 1
              : specializations[releasedModels.last.spec].demand) *
          geoDemand;
      users += (target - users) * 0.05;
      // Users who cannot be served leave at once.
      users = math.min(users, capacity.toDouble());
    }
    risk.tick(this);
    final here = eventName(headquarters!.name);
    geoDemand = 1 - 0.3 * (pressure(data.events, today)[here] ?? 0) / 100;
    geoGpu = restricted(data.events, today).contains(here) ? 1.25 : 1;
    if (today.isAfter(historyEnd)) future.tick(this);
    geoDemand *= future.demand;
    geoGpu *= future.gpu;
    finance.update(this, data);
    money += (totalIncome - monthlyCost) / 30;
    finance.debtDays = money < 0 ? finance.debtDays + 1 : 0;
    // No auto-pause for events, debt or finished training. The clock only
    // stops by itself at bankruptcy, shutdown or an ending.
    if (bankrupt) speed = 0;
    notifyListeners();
  }

  void reset() => _change(() => load(const {}, const []));

  Map<String, dynamic> toJson() => {
        'day': today.toIso8601String(),
        'name': companyName,
        'hq': headquarters?.iso3,
        'money': money,
        'r': researchers,
        'e': engineers,
        'gpus': gpus,
        'price': price,
        'trainings': [for (final t in trainings) t.toJson()],
        'models': [for (final m in releasedModels) m.toJson()],
        'model': model,
        'quality': quality,
        'version': version,
        'released': released?.toIso8601String(),
        'users': users,
        'ex': expansion.toJson(),
        'fin': finance.toJson(),
        'risk': risk.toJson(),
        'fw': future.toJson(),
      };

  void load(Map<String, dynamic> j, List<Country> countries) {
    today = DateTime.tryParse(j['day'] ?? '') ?? start;
    headquarters = countries.where((c) => c.iso3 == j['hq']).firstOrNull;
    companyName = headquarters == null ? null : j['name'] as String?;
    money = (j['money'] as num?)?.toDouble() ?? startMoney;
    researchers = j['r'] ?? 0;
    engineers = j['e'] ?? 0;
    gpus = j['gpus'] ?? 0;
    price = j['price'] ?? 1;
    trainings = [
      for (final t in j['trainings'] as List? ?? const [])
        Training.fromJson(t as Map<String, dynamic>),
      // Old saves had one training run.
      if (j['training'] != null)
        Training(j['training'], 0, j['trained'] ?? 0),
    ];
    releasedModels = [
      for (final m in j['models'] as List? ?? const [])
        ReleasedModel.fromJson(m as Map<String, dynamic>),
    ];
    model = j['model'];
    quality = j['quality'] ?? 0;
    version = j['version'] ?? 0;
    released = DateTime.tryParse(j['released'] ?? '');
    if (releasedModels.isEmpty && j['model'] != null && released != null) {
      releasedModels = [
        ReleasedModel(j['model'], 0, j['quality'] ?? 0, released!)
      ];
    }
    users = (j['users'] as num?)?.toDouble() ?? 0;
    expansion.load(j['ex']);
    finance.load(j['fin']);
    risk.load(this, j['risk']);
    future.load(j['fw']);
    speed = 0;
  }

  /// Only rivals that already exist on the game date.
  List<Company> rivals(GameData data) =>
      data.companies.where((c) => !c.asOf.isAfter(today)).toList();

  /// News up to the game date, newest first. Never shows the future.
  List<({DateTime date, String title, String detail})> news(GameData data) => [
        for (final e in data.events)
          if (!e.date.isAfter(today))
            (date: e.date, title: e.title, detail: e.description),
        for (final m in data.models)
          if (!m.date.isAfter(today))
            (date: m.date, title: '${m.company} released ${m.name}', detail: ''),
        for (final n in future.news)
          (date: n.date, title: n.title, detail: ''),
      ]..sort((a, b) => b.date.compareTo(a.date));
}
