import 'package:flutter/material.dart';

import '../models/chrono_hud.dart';

class ChronoEnergyBar extends StatelessWidget {
  const ChronoEnergyBar({required this.value, super.key});
  final ChronoHud value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: LayoutBuilder(
      builder: (context, constraints) => Row(
        children: [
          const Icon(Icons.bolt_rounded, size: 19, color: Color(0xFFFFCA64)),
          const SizedBox(width: 3),
          if (constraints.maxWidth >= 330)
            const Text(
              'CHRONO',
              style: TextStyle(fontSize: 10, letterSpacing: 1),
            ),
          const SizedBox(width: 8),
          Expanded(
            child: Semantics(
              label: 'Chrono Energy',
              value: '${value.energy.round()} / ${value.maximum.round()}',
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: value.energy / value.maximum),
                duration: const Duration(milliseconds: 160),
                builder: (context, animated, _) => LinearProgressIndicator(
                  key: const ValueKey('energy-bar'),
                  value: animated,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(3),
                  color: const Color(0xFFFFCA64),
                  backgroundColor: const Color(0xFF35465D),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${value.energy.round()}',
            key: const ValueKey('hud-energy'),
            style: const TextStyle(fontSize: 13, color: Color(0xFFFFCA64)),
          ),
          const SizedBox(width: 12),
          Text(
            value.timeline.label,
            key: const ValueKey('hud-timeline'),
            style: const TextStyle(fontSize: 9, letterSpacing: 0.5),
          ),
        ],
      ),
    ),
  );
}
