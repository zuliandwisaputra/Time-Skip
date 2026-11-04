import '../services/audio/feedback_director.dart';
import 'package:flutter/material.dart';
import '../features/progression/progression_controller.dart';
import 'app_shell.dart';

class TimeSkipApp extends StatelessWidget {
  const TimeSkipApp({
    this.controller,
    this.feedback,
    this.gameFactory,
    this.splashDuration = const Duration(milliseconds: 1800),
    super.key,
  });
  final FeedbackDirector? feedback;
  final ProgressionController? controller;
  final RunnerFactory? gameFactory;
  final Duration splashDuration;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Time Skip',
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark(useMaterial3: true).copyWith(
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          enableFeedback: false,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          enableFeedback: false,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          enableFeedback: false,
        ),
      ),
      iconButtonTheme: const IconButtonThemeData(
        style: ButtonStyle(
          enableFeedback: false,
          minimumSize: WidgetStatePropertyAll(Size(48, 48)),
        ),
      ),
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF6CE3D1),
        brightness: Brightness.dark,
      ),
    ),
    home: AppShell(
      controller: controller,
      feedback: feedback,
      gameFactory: gameFactory,
      splashDuration: splashDuration,
    ),
  );
}
