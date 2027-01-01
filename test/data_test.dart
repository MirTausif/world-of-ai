import 'package:flutter_test/flutter_test.dart';
import 'package:world_of_ai/data/game_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('all game data loads and is consistent', () async {
    final d = await GameData.load();
    expect(d.countries.length, 197);
    expect(d.companies.length, 20);
    expect(d.countries.map((c) => c.iso3).toSet().length, 197);
    final names = d.companies.map((c) => c.name).toSet();
    expect(d.models.where((m) => !names.contains(m.company)), isEmpty);
    expect(d.events.map((e) => e.id).toSet().length, d.events.length);
    expect(d.releasesOn(DateTime(2022, 1, 27)), isNotEmpty);
    expect(d.modelInfo.length, 479);
    expect(d.modelInfo.where((m) => m.benchmarks.isNotEmpty).length, 407);
    expect(d.modelInfo.every((m) => m.uses.isNotEmpty), isTrue);
  });
}
