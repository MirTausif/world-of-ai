import 'dart:convert';

import 'package:flutter/services.dart';

import '../game/economy.dart';

/// A collected value. [value] is null when unknown, never guessed.
class Fact {
  const Fact(this.value, this.isEstimate);
  factory Fact.fromJson(Map<String, dynamic> j) =>
      Fact(j['v'] as num?, j['est'] as bool);
  final num? value;
  final bool isEstimate;
}

class Country {
  Country.fromJson(Map<String, dynamic> j)
      : iso3 = j['iso3'] as String,
        name = j['name'] as String,
        tier = j['tier'] as String,
        population = Fact.fromJson(j['population']),
        gdpPerCapita = Fact.fromJson(j['gdpPerCapita']),
        internetPercent = Fact.fromJson(j['internetPercent']),
        // "unknown" scores are left out, so callers use their own fallback.
        scores = {
          for (final e in (j['scores'] as Map<String, dynamic>).entries)
            if (e.value is num) e.key: e.value as num
        };
  final String iso3, name, tier;
  final Fact population, gdpPerCapita, internetPercent;
  final Map<String, num> scores;
}

/// Company figures as known on [date]. A missing figure stays unknown.
class Snapshot {
  Snapshot.fromJson(Map<String, dynamic> j)
      : date = DateTime.parse(j['date']),
        valuationUsd = _fact(j['valuationUsd']),
        revenueUsd = _fact(j['revenueUsd']),
        employees = _fact(j['employees']);
  final DateTime date;
  final Fact valuationUsd, revenueUsd, employees;
  static Fact _fact(Map<String, dynamic>? j) =>
      j == null ? const Fact(null, false) : Fact.fromJson(j);
}

class Company {
  Company.fromJson(Map<String, dynamic> j)
      : name = j['name'] as String,
        asOf = DateTime.parse(j['asOf']),
        employees = Fact.fromJson(j['employees']),
        valuationUsd = Fact.fromJson(j['valuationUsd']),
        revenueUsd = Fact.fromJson(j['revenueUsd']),
        fundingUsd = Fact.fromJson(j['fundingUsd']),
        products = List<String>.from(j['products']),
        history = [
          for (final h in j['history'] as List? ?? const [])
            Snapshot.fromJson(h as Map<String, dynamic>)
        ];
  final List<Snapshot> history;
  final String name;
  final DateTime asOf;
  final Fact employees, valuationUsd, revenueUsd, fundingUsd;
  final List<String> products;
}

class ModelRelease {
  ModelRelease.fromJson(Map<String, dynamic> j)
      : name = j['name'] as String,
        company = j['company'] as String,
        date = DateTime.parse(j['date']),
        type = j['type'] as String,
        access = j['access'] as String,
        officialSource = j['officialSource'] as bool;
  final String name, company, type, access;
  final DateTime date;
  final bool officialSource;
}

/// A released model: what it is used for and its benchmark scores.
class ModelInfo {
  ModelInfo.fromJson(Map<String, dynamic> j)
      : name = j['name'] as String,
        company = j['company'] as String,
        date = DateTime.parse(j['date']),
        type = j['type'] as String,
        uses = List<String>.from(j['uses']),
        benchmarks = [
          for (final b in j['benchmarks'] as List)
            (
              name: b['benchmark'] as String,
              score: b['score'] is num ? b['score'] as num : num.tryParse('${b['score']}') ?? 0,
              by: b['measured_by'] as String,
            )
        ];
  final String name, company, type;
  final DateTime date;
  final List<String> uses;
  final List<({String name, num score, String by})> benchmarks;
}

class WorldEvent {
  WorldEvent.fromJson(Map<String, dynamic> j)
      : id = j['id'] as String,
        title = j['title'] as String,
        category = j['category'] as String,
        countries = List<String>.from(j['countries']),
        date = DateTime.parse(j['date']),
        severity = j['severity'] as String,
        description = j['description'] as String;
  final String id, title, category, severity, description;
  final List<String> countries;
  final DateTime date;

  /// From event-fields.json. [ongoing] means still running at end-2026.
  DateTime? end;
  bool ongoing = false;
  List<String> sideA = const [], sideB = const [];
  String status = 'unknown';

  void addFields(Map<String, dynamic> j) {
    ongoing = j['end_date'] == 'ongoing';
    end = DateTime.tryParse('${j['end_date']}');
    sideA = List<String>.from(j['side_a'] ?? const []);
    sideB = List<String>.from(j['side_b'] ?? const []);
    status = '${j['verification_status'] ?? 'unknown'}';
  }
}

/// All historical data. Pure data access, no UI and no game rules.
class GameData {
  GameData(this.countries, this.companies, this.models, this.events,
      this.economy,
      [this.infra = const {}]);
  final Map<String, dynamic> infra;
  List<dynamic> laws = const [], cases = const [];
  List<ModelInfo> modelInfo = const [];
  final Economy economy;
  final List<Country> countries;
  final List<Company> companies;
  final List<ModelRelease> models;
  final List<WorldEvent> events;

  static Future<GameData> load([AssetBundle? bundle]) async {
    final b = bundle ?? rootBundle;
    Future<List<T>> read<T>(
        String file, T Function(Map<String, dynamic>) make) async {
      final text = await b.loadString('assets/data/$file.json');
      return (jsonDecode(text) as List)
          .map((e) => make(e as Map<String, dynamic>))
          .toList();
    }

    final data = GameData(
      await read('countries', Country.fromJson),
      await read('companies', Company.fromJson),
      await read('models', ModelRelease.fromJson),
      await read('events', WorldEvent.fromJson),
      Economy.fromJson(jsonDecode(
          await b.loadString('assets/data/economy.json'))),
      jsonDecode(await b.loadString('assets/data/infra.json')),
    );
    final fields = {
      for (final f in jsonDecode(
          await b.loadString('assets/data/event-fields.json')) as List)
        f['event_id']: f as Map<String, dynamic>
    };
    for (final e in data.events) {
      final f = fields[e.id];
      if (f != null) e.addFields(f);
    }
    data.modelInfo = await read('model-info', ModelInfo.fromJson);
    data.laws = jsonDecode(await b.loadString('assets/data/ai-laws.json'));
    data.cases = jsonDecode(await b.loadString('assets/data/lawsuits.json'));
    return data;
  }

  /// The game must never show history before its date arrives.
  Iterable<WorldEvent> eventsOn(DateTime day) =>
      events.where((e) => _sameDay(e.date, day));
  Iterable<ModelRelease> releasesOn(DateTime day) =>
      models.where((m) => _sameDay(m.date, day));
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
