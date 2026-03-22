import 'package:flutter/material.dart';
import 'dart:ui' as ui;

import 'package:skribble_clone/models/touch_points.dart';

class MyCustomPainter extends CustomPainter {
  MyCustomPainter({required this.pointsList});

  // Use nullable items as a stroke separator (null = lift pen)
  List<TouchPoints?> pointsList;

  @override
  void paint(Canvas canvas, Size size) {
    Paint background = Paint()..color = Colors.white;
    Rect rect = Rect.fromLTWH(0, 0, size.width, size.height);
    canvas.drawRect(rect, background);
    canvas.clipRect(rect);

    // Draw strokes: consecutive non-null points are joined as lines.
    // Single points (isolated) are rendered as points.
    for (int i = 0; i < pointsList.length; i++) {
      final current = pointsList[i];
      if (current == null) continue; // stroke break

      final next = (i < pointsList.length - 1) ? pointsList[i + 1] : null;

      if (next != null) {
        // line segment
        canvas.drawLine(current.points, next.points, current.paint);
      } else {
        // isolated point (or end of stroke)
        canvas.drawPoints(ui.PointMode.points, [
          current.points,
          Offset(current.points.dx + 0.1, current.points.dy + 0.1),
        ], current.paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
