import 'package:flutter_test/flutter_test.dart';
import 'package:world_of_ai/data/game_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('prices and demand follow the date', () async {
    final e = (await GameData.load()).economy;
    expect(e.gpu(2022).usd, 3.67);
    expect(e.gpu(2030).usd, 2.66);
    expect(e.demand(DateTime(2022)), 0.3);
    expect(e.demand(DateTime(2025)), 1);
    expect(e.salary('???', true), isNull);
  });
}
