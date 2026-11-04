import 'package:flutter/material.dart';

import 'format_run_number.dart';

/// A brief pulse only when this run's count changes; no permanent wallet.
class ShardCounter extends StatelessWidget {
  const ShardCounter({required this.count, super.key});
  final int count;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'SHARD',
        style: TextStyle(
          fontSize: 10,
          letterSpacing: 2,
          color: Color(0xFF8DA7BC),
        ),
      ),
      const SizedBox(height: 3),
      TweenAnimationBuilder<double>(
        key: ValueKey(count),
        tween: Tween(begin: count == 0 ? 1 : 1.18, end: 1),
        duration: const Duration(milliseconds: 180),
        builder: (context, scale, child) => Transform.scale(
          scale: scale,
          alignment: Alignment.centerLeft,
          child: child,
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.diamond_outlined,
                color: Color(0xFF69ECFF),
                size: 19,
              ),
              const SizedBox(width: 5),
              Text(
                formatRunNumber(count),
                key: const ValueKey('hud-shards'),
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF69ECFF),
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}
