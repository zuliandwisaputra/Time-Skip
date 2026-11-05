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
    final active = value.canShift;
    return Semantics(
      label: 'Time Shift',
      value: label,
      button: true,
      enabled: active,
      child: SizedBox(
        width: 72,
        height: 72,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: active
                ? [
                    BoxShadow(
                      color: const Color(0x8871E6FF),
                      blurRadius: 14 + value.effectStrength * 8,
                    ),
                  ]
                : const [],
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              FilledButton(
                key: const ValueKey('time-shift-button'),
                onPressed: active ? onPressed : null,
                style: FilledButton.styleFrom(
                  padding: EdgeInsets.zero,
                  shape: const CircleBorder(),
                  backgroundColor: const Color(0xE9284577),
                  disabledBackgroundColor: const Color(0xD5323D4D),
                  foregroundColor: const Color(0xFFB4F5FF),
                  disabledForegroundColor: const Color(0xFF8B99A9),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.update_rounded, size: 32),
                    SizedBox(
                      width: 58,
                      height: 20,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: SizedBox(
                          width: 58,
                          child: Text(
                            label,
                            key: const ValueKey('time-shift-status'),
                            maxLines: 2,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 8,
                              height: 1.05,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              IgnorePointer(
                child: Padding(
                  padding: const EdgeInsets.all(3),
                  child: CircularProgressIndicator(
                    key: const ValueKey('shift-cooldown'),
                    value: value.status == TimeShiftStatus.cooldown
                        ? value.cooldownProgress
                        : 1,
                    strokeWidth: 2.5,
                    color: active
                        ? const Color(0xFF9CF4FF)
                        : const Color(0xFF657899),
                    backgroundColor: const Color(0x7742556D),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
