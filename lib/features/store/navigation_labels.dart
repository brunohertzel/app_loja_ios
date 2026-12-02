import 'package:flutter/material.dart';

({String label, double fontSize}) fitDepartmentNavigationLabel({
  required double width,
  required String fullLabel,
  required String shortLabel,
  required TextStyle style,
  required TextScaler scaler,
  required TextDirection direction,
}) {
  final available = (width / 5 - 16).clamp(0.0, double.infinity).toDouble();
  for (final label in [fullLabel, shortLabel]) {
    for (final size in [11.0, 10.0, 9.0, 8.0]) {
      final painter = TextPainter(
        text: TextSpan(text: label, style: style.copyWith(fontSize: size)),
        textDirection: direction,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final fits = painter.width <= available;
      painter.dispose();
      if (fits) return (label: label, fontSize: size);
    }
  }
  return (label: shortLabel, fontSize: 8.0);
}
