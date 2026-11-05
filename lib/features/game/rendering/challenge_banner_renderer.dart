import 'package:flutter/painting.dart';
import '../systems/runner_session.dart';

/// Compact event-only warning, above the horizon; no input hit target.
class ChallengeBannerRenderer {
  ChallengeBannerRenderer(this.session);
  final RunnerSession session;
  String _text = '';
  double _width = 0;
  TextPainter? _label;
  void render(Canvas canvas, Size size) {
    final value = session.challenge.banner(session.timeAlive);
    if (value.isEmpty) return;
    if (value != _text || _width != size.width) {
      _width = size.width;
      _text = value;
      _label?.dispose();
      _label = TextPainter(
        text: TextSpan(
          text: value,
          style: const TextStyle(
            color: Color(0xFFFFDD80),
            fontSize: 12,
            fontFamily: 'Roboto',
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
        maxLines: 2,
        ellipsis: '…',
      )..layout(maxWidth: (size.width - 40).clamp(1, double.infinity));
    }
    final label = _label!;
    final x = (size.width - label.width) / 2;
    // HUD power/Broken rows reserve the first 140 logical pixels.
    const y = 145.0;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x - 9, y - 5, label.width + 18, label.height + 10),
        const Radius.circular(8),
      ),
      Paint()..color = const Color(0xDC172A39),
    );
    label.paint(canvas, Offset(x, y));
  }

  void dispose() {
    _label?.dispose();
    _label = null;
    _text = '';
  }
}
