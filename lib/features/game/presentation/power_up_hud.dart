import 'package:flutter/material.dart';
import '../models/power_up_state.dart';

class PowerUpHud extends StatelessWidget {
  const PowerUpHud({required this.state, required this.rewinding, super.key});
  final PowerUpState state;
  final bool rewinding;
  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Wrap(
      spacing: 6,
      runSpacing: 4,
      children: [
        if (state.magnetActive)
          _badge(
            '${state.magnetRemaining.toStringAsFixed(1)}s',
            const Color(0xFF64EBF7),
            'magnet-timer',
          ),
        if (state.boostActive)
          _badge(
            '${state.boostRemaining.toStringAsFixed(1)}s',
            const Color(0xFFFFF2A0),
            'boost-timer',
          ),
        if (state.rewindReady || state.rewindsUsed > 0 || rewinding)
          _badge(
            rewinding
                ? 'REWIND'
                : state.rewindsUsed > 0
                ? 'REWIND USED'
                : 'REWIND READY',
            const Color(0xFFC5A0FF),
            'rewind-status',
          ),
      ],
    ),
  );
  Widget _badge(String text, Color color, String key) => DecoratedBox(
    decoration: BoxDecoration(
      color: const Color(0xDD17243A),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: color.withValues(alpha: .6)),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            key == 'magnet-timer'
                ? Icons.attractions_rounded
                : key == 'boost-timer'
                ? Icons.bolt_rounded
                : Icons.history_rounded,
            color: color,
            size: 15,
          ),
          const SizedBox(width: 3),
          Text(
            text,
            key: ValueKey(key),
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    ),
  );
}
