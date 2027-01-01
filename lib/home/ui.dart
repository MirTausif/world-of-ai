import 'package:flutter/material.dart';

import '../data/game_data.dart';

const ink = Color(0xFF2D3142);
const orange = Color(0xFFFF9F43);
const pink = Color(0xFFFF6B9D);

BoxDecoration card([Color color = Colors.white]) => BoxDecoration(
      color: color,
      border: Border.all(color: ink, width: 2),
      borderRadius: BorderRadius.circular(18),
    );

String usd(double v) {
  final sign = v < 0 ? '-' : '';
  final text = v.abs().round().toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+$)'), (_) => ',');
  return '$sign\$$text';
}

String shortFact(Fact f) {
  final v = f.value;
  if (v == null) return 'Unknown';
  final text = v >= 1e12
      ? '${(v / 1e12).toStringAsFixed(2)}T'
      : v >= 1e9
          ? '${(v / 1e9).toStringAsFixed(2)}B'
          : v >= 1e6
              ? '${(v / 1e6).toStringAsFixed(1)}M'
              : v >= 1e3
                  ? '${(v / 1e3).toStringAsFixed(1)}K'
                  : v.toStringAsFixed(0);
  return f.isEstimate ? '$text (est.)' : text;
}
