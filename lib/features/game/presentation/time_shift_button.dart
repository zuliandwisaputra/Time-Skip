import 'package:flutter/material.dart';

import '../models/chrono_hud.dart';
import '../systems/time_shift_manager.dart';

class TimeShiftButton extends StatelessWidget {
  const TimeShiftButton({
    required this.value,
    required this.onPressed,
    super.key,
  });
  final ChronoHud value;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) {
    final label = switch (value.status) {
      TimeShiftStatus.ready => 'READY',
      TimeShiftStatus.cooldown => 'COOLDOWN',
      TimeShiftStatus.insufficientEnergy => 'NOT ENOUGH ENERGY',
    };
    // All animation is driven by simulation state; pausing freezes the pulse.
    return Transform.scale(
      scale: 1 + value.effectStrength * 0.04,
      child: SizedBox(
        width: 152,
        height: 84,
        child: FilledButton(
          key: const ValueKey('time-shift-button'),
          onPressed: value.canShift ? onPressed : null,
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            backgroundColor: const Color(0xFF8272CD),
            foregroundColor: Colors.white,
            disabledBackgroundColor: const Color(0xFF34334E),
            disabledForegroundColor: const Color(0xFFB6BDD2),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.swap_horiz_rounded, size: 20),
                    SizedBox(width: 5),
                    Text(
                      'TIME SHIFT',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  key: const ValueKey('time-shift-status'),
                  style: const TextStyle(fontSize: 9),
                ),
              ),
              if (value.status == TimeShiftStatus.cooldown) ...[
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  key: const ValueKey('shift-cooldown'),
                  value: value.cooldownProgress,
                  minHeight: 3,
                  color: const Color(0xFFB8A7FF),
                  backgroundColor: const Color(0xFF242C41),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
