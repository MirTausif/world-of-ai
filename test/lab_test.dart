import 'package:flutter_test/flutter_test.dart';
import 'package:world_of_ai/data/game_data.dart';
import 'package:world_of_ai/game/game_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('parallel trainings with specializations release side by side',
      () async {
    final d = await GameData.load();
    final g = GameState()
      ..found('Test', d.countries.first)
      ..money = 1e9
      ..researchers = 10
      ..engineers = 10
      ..gpus = 100;
    g.train(0, 1); // Small model, Coding
    g.train(0, adultSpec); // Small model, Adult (18+)
    expect(g.trainings.length, 2);
    expect(g.trainingsReady, isTrue);
    final trustBefore = g.trust;
    for (var i = 0; i < plans[0].days; i++) {
      g.tick(d);
    }
    expect(g.trainings, isEmpty);
    expect(g.releasedModels.length, 2);
    expect(g.releasedModels.map((m) => m.spec), containsAll([1, adultSpec]));
    expect(g.trust, lessThan(trustBefore)); // adult release costs trust
  });

  test('major events and debt do not auto-pause', () async {
    final d = await GameData.load();
    final major = d.events.firstWhere((e) => e.severity == 'major');
    final g = GameState()
      ..found('Test', d.countries.first)
      ..money = 1e9
      ..today = major.date.subtract(const Duration(days: 1))
      ..speed = 4;
    g.tick(d);
    expect(g.today, major.date);
    expect(g.speed, 4);
  });

  test('old saves migrate to trainings and released models', () async {
    final d = await GameData.load();
    final g = GameState();
    g.load({
      'name': 'Old',
      'hq': d.countries.first.iso3,
      'training': 1,
      'trained': 40,
      'model': 'Old-1',
      'quality': 55,
      'version': 1,
      'released': '2022-06-01T00:00:00.000',
    }, d.countries);
    expect(g.trainings.single.plan, 1);
    expect(g.trainings.single.days, 40);
    expect(g.releasedModels.single.name, 'Old-1');
    // And the new save format round-trips.
    final g2 = GameState()..load(g.toJson(), d.countries);
    expect(g2.trainings.single.days, 40);
    expect(g2.releasedModels.single.name, 'Old-1');
  });
}
