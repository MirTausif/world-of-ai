import 'package:flutter_test/flutter_test.dart';
import 'package:world_of_ai/game/game_state.dart';

void main() {
  test('a safe and trusted AGI leads to coexistence after a year', () {
    final g = GameState()
      ..today = DateTime(2027, 1, 2)
      ..safety = 90
      ..trust = 70
      ..danger = 40;
    g.risk.stage = 3;
    for (var i = 0; i < 364; i++) {
      g.future.tick(g);
    }
    expect(g.future.ending, isNull);
    g.future.tick(g);
    expect(g.future.ending, contains('together'));
    expect(g.bankrupt, isTrue);
  });
}
