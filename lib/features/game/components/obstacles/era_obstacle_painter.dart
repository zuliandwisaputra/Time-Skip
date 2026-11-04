import 'dart:ui';

import '../../models/era_obstacle.dart';

/// Vector placeholders drawn inside the same box used for the logical collider.
/// The presenter adds the common lane/jump/slide symbol above these silhouettes.
class EraObstaclePainter {
  static void paint(Canvas canvas, Rect bounds, EraObstacle definition) {
    if (bounds.isEmpty) return;
    canvas.save();
    canvas.clipRect(bounds);
    canvas.translate(bounds.left, bounds.top);
    canvas.scale(bounds.width, bounds.height);
    final fill = Paint()..color = definition.color;
    final dark = Paint()..color = const Color(0xFF273443);
    final light = Paint()..color = const Color(0x99FFFFFF);
    final outline = Paint()
      ..color = definition.color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.035;
    const box = Rect.fromLTWH(0, 0, 1, 1);
    switch (definition.appearance) {
      case ObstacleAppearance.largeRock:
        final shape = Path()
          ..moveTo(0.02, 0.98)
          ..lineTo(0.08, 0.36)
          ..lineTo(0.3, 0.02)
          ..lineTo(0.74, 0.06)
          ..lineTo(0.96, 0.35)
          ..lineTo(0.99, 0.98)
          ..close();
        canvas.drawPath(shape, fill);
        canvas.drawPath(
          Path()
            ..moveTo(0.3, 0.02)
            ..lineTo(0.44, 0.44)
            ..lineTo(0.12, 0.75),
          outline..color = const Color(0x77657576),
        );
      case ObstacleAppearance.fallenTree:
        canvas.drawRRect(
          RRect.fromRectAndRadius(box, const Radius.circular(0.16)),
          fill,
        );
        for (var i = 0; i < 4; i++) {
          canvas.drawLine(
            Offset(0.18 + i * 0.2, 0.08),
            Offset(0.13 + i * 0.2, 0.92),
            outline..color = const Color(0x66533A28),
          );
        }
      case ObstacleAppearance.lavaCrack:
        canvas.drawRect(box, dark);
        final crack = Path()
          ..moveTo(0, 0.6)
          ..lineTo(0.2, 0.25)
          ..lineTo(0.4, 0.7)
          ..lineTo(0.6, 0.3)
          ..lineTo(0.8, 0.75)
          ..lineTo(1, 0.3);
        canvas.drawPath(crack, outline..strokeWidth = 0.18);
      case ObstacleAppearance.prehistoricPlant:
        canvas.drawRect(const Rect.fromLTWH(0.43, 0, 0.14, 1), fill);
        for (var i = 0; i < 3; i++) {
          final y = 0.1 + i * 0.27;
          canvas.drawOval(Rect.fromLTWH(0, y, 0.53, 0.32), fill);
          canvas.drawOval(Rect.fromLTWH(0.47, y + 0.05, 0.53, 0.32), fill);
        }
      case ObstacleAppearance.dinosaurFoot:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(0.2, 0, 0.6, 0.85),
            const Radius.circular(0.15),
          ),
          fill,
        );
        for (var i = 0; i < 3; i++) {
          canvas.drawOval(Rect.fromLTWH(i * 0.33, 0.62, 0.34, 0.38), fill);
          canvas.drawPath(
            Path()
              ..moveTo(i * 0.33 + 0.06, 0.88)
              ..lineTo(i * 0.33 + 0.27, 0.88)
              ..lineTo(i * 0.33 + 0.16, 1)
              ..close(),
            light,
          );
        }
      case ObstacleAppearance.trafficBarrier:
        canvas.drawRect(box, fill);
        for (var i = 0; i < 4; i++) {
          canvas.drawPath(
            Path()
              ..moveTo(i * 0.3 - 0.2, 1)
              ..lineTo(i * 0.3, 1)
              ..lineTo(i * 0.3 + 0.45, 0)
              ..lineTo(i * 0.3 + 0.25, 0)
              ..close(),
            light,
          );
        }
      case ObstacleAppearance.parkedVehicle:
        canvas.drawRRect(
          RRect.fromRectAndRadius(box, const Radius.circular(0.12)),
          fill,
        );
        canvas.drawRect(const Rect.fromLTWH(0.14, 0.08, 0.72, 0.25), dark);
        canvas.drawRect(const Rect.fromLTWH(0.08, 0.68, 0.2, 0.12), light);
        canvas.drawRect(const Rect.fromLTWH(0.72, 0.68, 0.2, 0.12), light);
        canvas.drawRect(const Rect.fromLTWH(0.22, 0.9, 0.56, 0.06), dark);
      case ObstacleAppearance.constructionCone:
        canvas.drawRect(const Rect.fromLTWH(0, 0.85, 1, 0.15), dark);
        canvas.drawPath(
          Path()
            ..moveTo(0.1, 0.9)
            ..lineTo(0.42, 0)
            ..lineTo(0.58, 0)
            ..lineTo(0.9, 0.9)
            ..close(),
          fill,
        );
        canvas.drawRect(const Rect.fromLTWH(0.28, 0.42, 0.44, 0.15), light);
      case ObstacleAppearance.roadSign:
        canvas.drawRect(box, fill);
        canvas.drawRect(
          const Rect.fromLTWH(0.07, 0.05, 0.86, 0.9),
          outline..color = const Color(0xAAFFFFFF),
        );
        canvas.drawRect(const Rect.fromLTWH(0.12, 0.17, 0.22, 0.1), light);
        canvas.drawRect(const Rect.fromLTWH(0.66, 0.17, 0.22, 0.1), light);
      case ObstacleAppearance.constructionEquipment:
        canvas.drawRect(const Rect.fromLTWH(0.05, 0.7, 0.9, 0.3), dark);
        canvas.drawRect(const Rect.fromLTWH(0.12, 0.05, 0.76, 0.75), fill);
        canvas.drawRect(const Rect.fromLTWH(0.25, 0.12, 0.5, 0.3), dark);
        for (var i = 0; i < 4; i++) {
          canvas.drawOval(
            Rect.fromLTWH(0.06 + i * 0.23, 0.77, 0.2, 0.18),
            fill,
          );
        }
      case ObstacleAppearance.securityDrone:
        canvas.drawOval(const Rect.fromLTWH(0, 0.1, 0.35, 0.75), dark);
        canvas.drawOval(const Rect.fromLTWH(0.65, 0.1, 0.35, 0.75), dark);
        canvas.drawOval(const Rect.fromLTWH(0.15, 0, 0.7, 1), fill);
        canvas.drawRect(const Rect.fromLTWH(0.28, 0.22, 0.44, 0.12), light);
      case ObstacleAppearance.laserGate:
        canvas.drawRect(
          box,
          Paint()..color = definition.color.withValues(alpha: 0.45),
        );
        for (var i = 0; i < 5; i++) {
          canvas.drawRect(Rect.fromLTWH(0, i * 0.22, 1, 0.06), fill);
        }
        canvas.drawRect(const Rect.fromLTWH(0, 0, 0.12, 1), dark);
        canvas.drawRect(const Rect.fromLTWH(0.88, 0, 0.12, 1), dark);
      case ObstacleAppearance.energyBarrier:
        canvas.drawRect(
          box,
          Paint()..color = definition.color.withValues(alpha: 0.6),
        );
        canvas.drawRect(const Rect.fromLTWH(0.05, 0.08, 0.9, 0.84), outline);
        for (var i = 0; i < 3; i++) {
          canvas.drawLine(
            Offset(0.25 + i * 0.25, 0),
            Offset(0.25 + i * 0.25, 1),
            outline,
          );
        }
      case ObstacleAppearance.robot:
        canvas.drawRect(const Rect.fromLTWH(0.16, 0, 0.68, 0.3), fill);
        canvas.drawRect(const Rect.fromLTWH(0.03, 0.34, 0.94, 0.66), fill);
        canvas.drawRect(const Rect.fromLTWH(0.27, 0.1, 0.46, 0.07), light);
        canvas.drawRect(const Rect.fromLTWH(0.44, 0.78, 0.12, 0.22), dark);
      case ObstacleAppearance.hoverVehicle:
        canvas.drawPath(
          Path()
            ..moveTo(0.05, 0.05)
            ..lineTo(0.95, 0.05)
            ..lineTo(1, 0.75)
            ..lineTo(0.8, 0.94)
            ..lineTo(0.2, 0.94)
            ..lineTo(0, 0.75)
            ..close(),
          fill,
        );
        canvas.drawRect(const Rect.fromLTWH(0.18, 0.12, 0.64, 0.24), dark);
        canvas.drawRect(const Rect.fromLTWH(0.12, 0.85, 0.76, 0.08), light);
    }
    // Visible rectangular boundary matches the conservative collider for every shape.
    canvas.drawRect(
      box.deflate(0.015),
      Paint()
        ..color = definition.color.withValues(alpha: 0.65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.03,
    );
    canvas.restore();
  }
}
