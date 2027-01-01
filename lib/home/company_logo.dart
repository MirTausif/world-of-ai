import 'package:flutter/material.dart';

/// assets/logos/<slug>.png if present, otherwise a coloured initial.
Widget companyLogo(String name) {
  final slug = name.toLowerCase().replaceAll(RegExp('[^a-z0-9]'), '');
  final hue = name.codeUnits.fold(0, (a, b) => a * 31 + b) % 360;
  final letter = CircleAvatar(
      backgroundColor: HSLColor.fromAHSL(1, hue.toDouble(), 0.6, 0.45).toColor(),
      foregroundColor: Colors.white,
      child: Text(name.isEmpty ? '?' : name[0]));
  return Image.asset('assets/logos/$slug.png',
      width: 40,
      height: 40,
      errorBuilder: (_, __, ___) => letter);
}
