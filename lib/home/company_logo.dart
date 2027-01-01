import 'dart:convert';

import 'package:flutter/material.dart';

import 'company_logos.dart';

/// The company's real logo (embedded), otherwise a coloured initial.
Widget companyLogo(String name) {
  final slug = name.toLowerCase().replaceAll(RegExp('[^a-z0-9]'), '');
  final hue = name.codeUnits.fold(0, (a, b) => a * 31 + b) % 360;
  final letter = CircleAvatar(
      backgroundColor: HSLColor.fromAHSL(1, hue.toDouble(), 0.6, 0.45).toColor(),
      foregroundColor: Colors.white,
      child: Text(name.isEmpty ? '?' : name[0]));
  final logo = companyLogos[slug];
  if (logo == null) return letter;
  return ClipRRect(
    borderRadius: BorderRadius.circular(8),
    child: Image.memory(base64Decode(logo),
        width: 40, height: 40, fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => letter),
  );
}
