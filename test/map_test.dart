import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:world_of_ai/data/game_data.dart';
import 'package:world_of_ai/map/world_map.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every country has a shape and tapping finds it', () async {
    final data = await GameData.load();
    final shapes = await CountryShape.load();
    final ids = shapes.map((s) => s.id).toSet();
    expect(data.countries.where((c) => !ids.contains(c.iso3)), isEmpty);
    // Dhaka: longitude 90.4, latitude 23.8
    expect(shapeAt(shapes, const Offset(270.4, 66.2), 0.5)?.id, 'BGD');
  });
}
