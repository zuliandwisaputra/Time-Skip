import 'package:flutter/material.dart';
import '../models/era_title_state.dart';

class EraTitleOverlay extends StatelessWidget {
  const EraTitleOverlay({required this.value, super.key});
  final EraTitleState value;
  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Opacity(
      opacity: value.opacity,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value.title,
                key: const ValueKey('era-transition-title'),
                style: const TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 3,
                  shadows: [Shadow(blurRadius: 8, color: Colors.black)],
                ),
              ),
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value.subtitle,
                key: const ValueKey('era-transition-subtitle'),
                style: const TextStyle(
                  fontSize: 12,
                  letterSpacing: 2,
                  shadows: [Shadow(blurRadius: 5, color: Colors.black)],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
