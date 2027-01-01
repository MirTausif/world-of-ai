import 'package:flutter_test/flutter_test.dart';
import 'package:world_of_ai/data/game_data.dart';
import 'package:world_of_ai/game/geo.dart';

WorldEvent event(String category, List<String> countries) =>
    WorldEvent.fromJson({
      'id': category,
      'title': category,
      'category': category,
      'countries': countries,
      'date': '2022-03-01',
      'severity': 'major',
      'description': '',
      'sources': <String>[],
    });

void main() {
  final day = DateTime(2022, 4, 1);

  test('EU events reach members; imposers are not restricted', () {
    final e = [event('sanctions', ['Russia', 'European Union'])];
    final r = restricted(e, day);
    expect(r, contains('Russia'));
    expect(r, isNot(contains('Germany')));
    expect(relations(e, day, 'Germany')['Russia'], -1);
    expect(relations(e, day, 'Germany')['France'], isNull);
  });

  test('end date and war sides are used', () {
    final war = event('war', ['Russia', 'Ukraine'])
      ..addFields({
        'end_date': 'ongoing',
        'side_a': ['Russia'],
        'side_b': ['Ukraine'],
      });
    expect(isActive(war, DateTime(2026, 1, 1)), isTrue);
    expect(relations([war], day, 'Ukraine')['Russia'], -1);
  });

  test('future events have no effect', () {
    final e = [event('war', ['Russia', 'Ukraine'])];
    expect(pressure(e, DateTime(2022, 1, 1)), isEmpty);
    expect(relations(e, day, 'Ukraine')['Russia'], 0);
  });
}
