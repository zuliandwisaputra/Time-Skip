import 'package:flutter/material.dart';
import '../models/broken_timeline_state.dart';

class BrokenTimelineHud extends StatelessWidget {
  const BrokenTimelineHud(this.state, {super.key});
  final BrokenTimelineState state;
  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: state.phase == BrokenPhase.normal
        ? const SizedBox.shrink()
        : Text(
            state.phase == BrokenPhase.warning
                ? 'TIMELINE UNSTABLE · ${state.warningSeconds}'
                : 'BROKEN TIMELINE',
            key: const ValueKey('broken-indicator'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
              color: Color(0xFFE7BEFF),
              backgroundColor: Color(0xDD17243A),
            ),
          ),
  );
}
