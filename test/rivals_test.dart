import 'package:flutter_test/flutter_test.dart';
import 'package:world_of_ai/data/game_data.dart';
import 'package:world_of_ai/game/rivals.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('rivals never show future figures', () async {
    final d = await GameData.load();
    final c = d.companies.firstWhere((c) => c.name == 'OpenAI');
    final f = figure(
        c, DateTime(2022, 6, 1), c.valuationUsd, (s) => s.valuationUsd);
    expect(f.now.value, c.valuationUsd.value);
    expect(f.before, isNull);
    expect(rivalPressure(d.models, DateTime(2023), DateTime(2023)), 0);
  });
}
