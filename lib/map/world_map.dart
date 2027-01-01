import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Visible latitude band in map units (y = 90 - latitude).
const double mapWidth = 360, mapTop = 6, mapHeight = 142;

class CountryShape {
  CountryShape(this.id, this.name, this.path);
  final String id, name;
  final Path path;

  static Future<List<CountryShape>> load([AssetBundle? bundle]) async {
    final text =
        await (bundle ?? rootBundle).loadString('assets/data/map.json');
    return (jsonDecode(text) as List).map((s) {
      final path = Path();
      for (final ring in s['rings'] as List) {
        final p = (ring as List).cast<num>();
        path.addPolygon([
          for (var i = 0; i < p.length; i += 2)
            Offset(p[i].toDouble(), p[i + 1].toDouble()),
        ], true);
      }
      return CountryShape(s['id'] as String, s['name'] as String, path);
    }).toList();
  }
}

/// The country at [point] (map units). Tiny countries are hard to hit, so a
/// near miss within [slack] picks the closest one.
CountryShape? shapeAt(List<CountryShape> shapes, Offset point, double slack) {
  for (final s in shapes.reversed) {
    if (s.path.contains(point)) return s;
  }
  CountryShape? best;
  var bestDistance = double.infinity;
  for (final s in shapes) {
    final r = s.path.getBounds();
    if (math.max(r.width, r.height) > slack * 2) continue;
    final d = (r.center - point).distance;
    if (d < slack && d < bestDistance) {
      best = s;
      bestDistance = d;
    }
  }
  return best;
}

class WorldMap extends StatefulWidget {
  const WorldMap({
    super.key,
    required this.shapes,
    required this.selectedId,
    required this.onTap,
    this.colors = const {},
  });
  final Map<String, Color> colors;
  final List<CountryShape> shapes;
  final String? selectedId;
  final ValueChanged<CountryShape?> onTap;

  @override
  State<WorldMap> createState() => _WorldMapState();
}

class _WorldMapState extends State<WorldMap> {
  final _view = TransformationController();

  @override
  void dispose() {
    _view.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      // Cover the whole screen, never leave empty bands.
      final k = math.max(box.maxWidth / mapWidth, box.maxHeight / mapHeight);
      return InteractiveViewer(
        transformationController: _view,
        constrained: false,
        minScale: 1,
        maxScale: 20,
        child: GestureDetector(
          onTapUp: (details) {
            final p = details.localPosition / k + const Offset(0, mapTop);
            final zoom = _view.value.getMaxScaleOnAxis();
            widget.onTap(shapeAt(widget.shapes, p, 14 / (k * zoom)));
          },
          child: CustomPaint(
            size: Size(mapWidth * k, mapHeight * k),
            painter: _MapPainter(
                widget.shapes, widget.selectedId, k, _view, widget.colors),
          ),
        ),
      );
    });
  }
}

class _MapPainter extends CustomPainter {
  _MapPainter(this.shapes, this.selectedId, this.k, this.view, this.colors)
      : super(repaint: view);
  final List<CountryShape> shapes;
  final String? selectedId;
  final double k;
  final TransformationController view;
  final Map<String, Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF5EC8F2));
    canvas.scale(k);
    canvas.translate(0, -mapTop);
    final land = Paint()..color = const Color(0xFFBFE8A0);
    final chosen = Paint()..color = const Color(0xFFFF9F43);
    // Borders keep the same thickness on screen at every zoom level.
    final border = Paint()
      ..color = const Color(0xFF2D3142)
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 0.8 / (k * view.value.getMaxScaleOnAxis());
    for (final s in shapes) {
      canvas.drawPath(s.path, s.id == selectedId
          ? chosen
          : colors[s.id] == null
              ? land
              : (Paint()..color = colors[s.id]!));
      canvas.drawPath(s.path, border);
    }
  }

  @override
  bool shouldRepaint(_MapPainter old) =>
      old.selectedId != selectedId || old.k != k || old.shapes != shapes || old.colors != colors;
}
