import 'package:flutter/widgets.dart';

enum SwipeDirection { left, right, up, down }

class SwipeConfig {
  const SwipeConfig({
    this.thresholdFraction = 0.065,
    this.minThreshold = 24,
    this.maxThreshold = 48,
    this.dominanceRatio = 1.25,
    this.maxDuration = const Duration(milliseconds: 600),
  });

  final double thresholdFraction;
  final double minThreshold;
  final double maxThreshold;
  final double dominanceRatio;
  final Duration maxDuration;
}

/// One command per contact, emitted as soon as direction is unambiguous.
class SwipeInput extends StatefulWidget {
  const SwipeInput({
    required this.onSwipe,
    required this.child,
    this.enabled = true,
    this.config = const SwipeConfig(),
    super.key,
  });

  final ValueChanged<SwipeDirection> onSwipe;
  final Widget child;
  final bool enabled;
  final SwipeConfig config;

  @override
  State<SwipeInput> createState() => _SwipeInputState();
}

class _SwipeInputState extends State<SwipeInput> {
  int? _pointer;
  Offset _origin = Offset.zero;
  Duration _started = Duration.zero;
  bool _fired = false;

  @override
  void didUpdateWidget(SwipeInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled != widget.enabled) _pointer = null;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final threshold =
          constraints.biggest.shortestSide * widget.config.thresholdFraction;
      final effectiveThreshold = threshold.clamp(
        widget.config.minThreshold,
        widget.config.maxThreshold,
      );
      return Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (event) {
          if (!widget.enabled || _pointer != null) return;
          _pointer = event.pointer;
          _origin = event.localPosition;
          _started = event.timeStamp;
          _fired = false;
        },
        onPointerMove: (event) {
          if (!widget.enabled || event.pointer != _pointer || _fired) return;
          if (event.timeStamp - _started > widget.config.maxDuration) return;
          final delta = event.localPosition - _origin;
          final dx = delta.dx.abs();
          final dy = delta.dy.abs();
          SwipeDirection? direction;
          if (dx >= effectiveThreshold &&
              dx >= dy * widget.config.dominanceRatio) {
            direction = delta.dx < 0
                ? SwipeDirection.left
                : SwipeDirection.right;
          } else if (dy >= effectiveThreshold &&
              dy >= dx * widget.config.dominanceRatio) {
            direction = delta.dy < 0 ? SwipeDirection.up : SwipeDirection.down;
          }
          if (direction != null) {
            _fired = true;
            widget.onSwipe(direction);
          }
        },
        onPointerUp: (event) {
          if (event.pointer == _pointer) _pointer = null;
        },
        onPointerCancel: (event) {
          if (event.pointer == _pointer) _pointer = null;
        },
        child: widget.child,
      );
    },
  );
}
