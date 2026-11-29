import '../models/broken_timeline_state.dart';
import 'broken_timeline_hud.dart';
import '../models/run_result.dart';
import 'power_up_hud.dart';
import '../models/power_up_state.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../input/swipe_input.dart';
import '../models/chrono_hud.dart';
import '../models/era_type.dart';
import '../models/era_title_state.dart';
import 'era_title_overlay.dart';
import '../models/run_state.dart';
import '../time_skip_game.dart';
import 'game_over_overlay.dart';
import 'runner_hud.dart';
import 'time_shift_button.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({
    this.game,
    this.resultBuilder,
    this.notifications,
    super.key,
  });
  final Widget Function(RunResult)? resultBuilder;
  final TimeSkipGame? game;
  final Widget? notifications;
  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final TimeSkipGame _game = widget.game ?? TimeSkipGame();

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF10162D),
    body: MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: SafeArea(
        child: ValueListenableBuilder<RunState>(
          valueListenable: _game.runState,
          builder: (context, state, _) => Stack(
            fit: StackFit.expand,
            children: [
              SwipeInput(
                enabled: state == RunState.playing,
                onSwipe: _game.handleSwipe,
                child: GameWidget<TimeSkipGame>(game: _game),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: RunnerHud(
                  values: _game.hud,
                  chronoValues: _game.chronoHud,
                  onPause:
                      (state == RunState.playing ||
                          state == RunState.transitioning)
                      ? () => _game.setPaused(true)
                      : null,
                ),
              ),
              Positioned(
                top: 85,
                left: 20,
                right: 16,
                child: ValueListenableBuilder<PowerUpState>(
                  valueListenable: _game.powerUpHud,
                  builder: (context, powers, _) => ValueListenableBuilder<bool>(
                    valueListenable: _game.rewinding,
                    builder: (context, rewinding, _) =>
                        PowerUpHud(state: powers, rewinding: rewinding),
                  ),
                ),
              ),
              Positioned(
                bottom: 26,
                left: 16,
                right: 110,
                child: IgnorePointer(
                  child: ValueListenableBuilder<EraType>(
                    valueListenable: _game.eraState,
                    builder: (context, _, _) => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Dark backing keeps >= 4.5:1 contrast on light roads
                        // and pavements (game-ui-ux accessibility minimum).
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: const Color(0xCC0E1A2B),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                _game.session.era.config.displayName,
                                key: const ValueKey('hud-era'),
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFF3F6FF),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 20,
                right: 16,
                child: ValueListenableBuilder<ChronoHud>(
                  valueListenable: _game.chronoHud,
                  builder: (context, value, _) => TimeShiftButton(
                    value: value,
                    onPressed: _game.requestTimeShift,
                  ),
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: Align(
                    alignment: const Alignment(0, -0.15),
                    child: ValueListenableBuilder<EraTitleState>(
                      valueListenable: _game.eraTitle,
                      builder: (context, value, _) => value.opacity <= 0
                          ? const SizedBox.shrink()
                          : EraTitleOverlay(value: value),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 120,
                left: 16,
                right: 16,
                child: ValueListenableBuilder<BrokenTimelineState>(
                  valueListenable: _game.brokenState,
                  builder: (context, value, _) => BrokenTimelineHud(value),
                ),
              ),
              if (widget.notifications != null && state == RunState.playing)
                Positioned.fill(child: widget.notifications!),
              if (state == RunState.paused)
                Positioned.fill(
                  child: _RunMenu(
                    title: 'PAUSED',
                    action: 'RESUME',
                    onAction: () => _game.setPaused(false),
                  ),
                ),
              if (state == RunState.gameOver)
                // Large-tier impact (game-feel skill): one short red flash,
                // well under the three-flashes-per-second limit.
                Positioned.fill(
                  child: IgnorePointer(
                    child: TweenAnimationBuilder<double>(
                      key: const ValueKey('impact-flash'),
                      tween: Tween(begin: 1, end: 0),
                      duration: const Duration(milliseconds: 380),
                      curve: Curves.easeOut,
                      builder: (context, t, _) => t <= 0
                          ? const SizedBox.shrink()
                          : DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: RadialGradient(
                                  radius: 1.1,
                                  colors: [
                                    Color.fromRGBO(255, 70, 60, .10 * t),
                                    Color.fromRGBO(200, 20, 30, .42 * t),
                                  ],
                                ),
                              ),
                            ),
                    ),
                  ),
                ),
              if (state == RunState.gameOver)
                Positioned.fill(
                  child:
                      widget.resultBuilder?.call(_game.session.result!) ??
                      GameOverOverlay(
                        result: _game.session.result!,
                        onRunAgain: _game.runAgain,
                        onHome: _game.goHome,
                      ),
                ),
              if (state == RunState.menu)
                Positioned.fill(
                  child: _RunMenu(
                    title: 'TIME SKIP',
                    action: 'RUN',
                    onAction: _game.runAgain,
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _RunMenu extends StatelessWidget {
  const _RunMenu({
    required this.title,
    required this.action,
    required this.onAction,
  });
  final String title, action;
  final VoidCallback onAction;
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xDD0B1120),
    child: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                letterSpacing: 4,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(action),
            ),
          ],
        ),
      ),
    ),
  );
}
