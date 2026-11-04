import '../../presentation/temporal_mark.dart';
import 'package:flutter/material.dart';
import 'menu_scaffold.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({this.error, this.onRetry, super.key});
  final String? error;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: menuBackground,
    body: SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 700),
            builder: (context, value, child) => Opacity(
              opacity: value,
              child: Transform.translate(
                offset: Offset(0, 12 * (1 - value)),
                child: child,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const TemporalMark(size: 100),
                const SizedBox(height: 24),
                const FittedBox(
                  child: Text(
                    'TIME SKIP',
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 6,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Run Through Time.',
                  style: TextStyle(color: Color(0xFF92A3BD), letterSpacing: 2),
                ),
                if (error != null) ...[
                  const SizedBox(height: 28),
                  Text(error!, textAlign: TextAlign.center),
                  TextButton(onPressed: onRetry, child: const Text('RETRY')),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
