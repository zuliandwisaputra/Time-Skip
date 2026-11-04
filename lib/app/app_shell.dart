import '../services/audio/feedback_director.dart';
import '../services/audio/audio_cue.dart';
import '../features/missions/mission_screen.dart';
import '../features/achievements/achievement_screen.dart';
import '../features/objectives/run_objective_tracker.dart';
import '../features/objectives/objective_notifications.dart';
import '../features/game/models/game_event.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import '../features/characters/characters_screen.dart';
import '../features/home/home_screen.dart';
import '../features/home/splash_screen.dart';
import '../features/home/menu_scaffold.dart';
import '../features/stats/player_stats_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/progression/progression_controller.dart';
import '../features/game/models/run_state.dart';
import '../features/game/models/run_result.dart';
import '../features/game/presentation/game_screen.dart';
import '../features/game/presentation/game_over_overlay.dart';
import '../features/game/time_skip_game.dart';
import '../models/character_config.dart';
import '../models/game_settings.dart';
import '../services/save_service.dart';

enum AppPage {
  splash,
  home,
  missions,
  achievements,
  characters,
  stats,
  settings,
  tutorial,
  game,
}

typedef RunnerFactory =
    TimeSkipGame Function(CharacterConfig character, GameSettings settings);

class AppShell extends StatefulWidget {
  const AppShell({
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
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  late final ProgressionController controller =
      widget.controller ??
      ProgressionController(SaveService(PreferencesSaveStorage()));
  late final FeedbackDirector feedback =
      widget.feedback ?? FeedbackDirector.platform();
  void _tap() => feedback.cue(AudioCue.button, haptic: HapticCue.subtle);
  void _navigate(AppPage next) {
    _tap();
    setState(() => page = next);
  }

  AppPage page = AppPage.splash;
  TimeSkipGame? game;
  int? runId;
  RunObjectiveTracker? tracker;
  final notices = ObjectiveNoticeQueue();
  int _checkpointTicks = 0;
  void _noticeSound() {
    final notice = notices.current;
    if (notice != null) {
      feedback.cue(
        notice.title == 'MISSION COMPLETE'
            ? AudioCue.mission
            : AudioCue.achievement,
      );
    }
  }

  void _bindObjectives() {
    tracker = RunObjectiveTracker(controller.progress.objectives);
    notices.clear();
    _checkpointTicks = 0;
    game!.session.events.listener = (event) {
      final completed = tracker!.consume(event);
      notices.addAll(completed);
      if (event.type == GameEventType.progress) _checkpointTicks++;
      if (event.type != GameEventType.runCompleted &&
          (completed.isNotEmpty || _checkpointTicks >= 10)) {
        _checkpointTicks = 0;
        unawaited(_checkpoint());
      }
    };
  }

  Future<void> _checkpoint() async {
    final id = runId, state = tracker?.state;
    if (id != null && state != null) {
      await _perform(
        () => controller.saveObjectiveProgress(id, state),
        playFeedback: false,
      );
    }
  }

  bool starting = false, settling = false;
  RunSettlement? settlement;
  String? bootError, resultError;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    controller.addListener(_changed);
    notices.addListener(_noticeSound);
    unawaited(feedback.initialize());
    _boot();
  }

  void _changed() {
    feedback.settings(controller.progress.settings);
    if (mounted) setState(() {});
  }

  Future<void> _boot() async {
    setState(() => bootError = null);
    try {
      await Future.wait([
        controller.initialize(),
        Future<void>.delayed(widget.splashDuration),
      ]);
      feedback.settings(controller.progress.settings);
      feedback.music(MusicTrack.home);
      if (mounted) setState(() => page = AppPage.home);
    } catch (_) {
      if (mounted) {
        setState(
          () => bootError = 'Could not load your progress. Please try again.',
        );
      }
    }
  }

  Future<void> _perform(
    Future<dynamic> Function() action, {
    bool playFeedback = true,
  }) async {
    if (playFeedback) _tap();
    try {
      await action();
    } catch (_) {
      /* Controller exposes a retryable error. */
    }
  }

  Future<void> _start({bool again = false}) async {
    if (starting || settling || controller.busy) return;
    if (again && settlement == null) return;
    _tap();
    setState(() => starting = true);
    try {
      final id = await controller.beginRun();
      if (!mounted) return;
      runId = id;
      settlement = null;
      resultError = null;
      if (!controller.progress.tutorialCompleted) {
        setState(() => page = AppPage.tutorial);
      } else if (again && game != null) {
        _bindObjectives();
        game!.runAgain();
        setState(() => page = AppPage.game);
      } else {
        _mountRun();
      }
    } catch (_) {
      /* Keep the current page and allow retry. */
    } finally {
      if (mounted) setState(() => starting = false);
    }
  }

  void _mountRun() {
    final factory = widget.gameFactory;
    game = factory == null
        ? TimeSkipGame(
            character: controller.selectedCharacter,
            settings: controller.progress.settings,
          )
        : factory(controller.selectedCharacter, controller.progress.settings);
    game!.attachFeedback(feedback);
    _bindObjectives();
    game!.runState.addListener(_runChanged);
    setState(() => page = AppPage.game);
  }

  Future<void> _tutorialDone() async {
    if (controller.busy) return;
    try {
      await controller.completeTutorial();
      if (mounted) _mountRun();
    } catch (_) {}
  }

  void _runChanged() {
    if (game?.session.state == RunState.gameOver &&
        settlement == null &&
        !settling) {
      _settle();
    }
  }

  Future<void> _settle() async {
    final current = game;
    final result = current?.session.result;
    final id = runId;
    if (settling || settlement != null || result == null || id == null) return;
    setState(() {
      settling = true;
      resultError = null;
    });
    try {
      final receipt = await controller.completeRun(
        id,
        result,
        objectives: tracker?.state,
      );
      if (mounted && identical(game, current)) {
        setState(() => settlement = receipt);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => resultError =
              'Reward not saved yet. Tap RETRY to keep your shards.',
        );
      }
    } finally {
      if (mounted) setState(() => settling = false);
    }
  }

  Future<void> _home() async {
    if (starting || settling || controller.busy) return;
    if (game?.session.state == RunState.gameOver) {
      await _settle();
      if (settlement == null) return;
    } else if (runId != null) {
      try {
        await _checkpoint();
        await controller.abandonRun(runId!);
      } catch (_) {
        return;
      }
    }
    if (!mounted) return;
    game?.runState.removeListener(_runChanged);
    if (game != null) game!.session.events.listener = null;
    notices.clear();
    tracker = null;
    game?.goHome();
    feedback.suspend(false);
    feedback.music(MusicTrack.home);
    setState(() {
      game = null;
      runId = null;
      settlement = null;
      resultError = null;
      page = AppPage.home;
    });
  }

  void _back() {
    _tap();
    switch (page) {
      case AppPage.game:
        if (game!.session.state == RunState.gameOver) {
          _home();
        } else {
          game!.setPaused(true);
        }
      case AppPage.tutorial:
        _home();
      case AppPage.missions:
      case AppPage.achievements:
      case AppPage.characters:
      case AppPage.stats:
      case AppPage.settings:
        setState(() => page = AppPage.home);
      case AppPage.splash:
      case AppPage.home:
        break;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      game?.setPaused(true);
      feedback.suspend(true);
      unawaited(_checkpoint().then((_) => controller.flush()));
    } else if (page != AppPage.game ||
        game?.session.state == RunState.gameOver) {
      feedback.suspend(false);
    }
  }

  Widget _result(RunResult result) => GameOverOverlay(
    result: result,
    progress: settlement?.progress,
    newBest: settlement?.newBest ?? false,
    saving: settling,
    error: resultError,
    onRetry: () => _settle(),
    onRunAgain: settlement == null || starting || controller.busy
        ? null
        : () => _start(again: true),
    onHome: settlement == null || starting || controller.busy
        ? null
        : () => _home(),
  );
  @override
  Widget build(BuildContext context) {
    final Widget content = switch (page) {
      AppPage.splash => SplashScreen(error: bootError, onRetry: _boot),
      AppPage.home => HomeScreen(
        progress: controller.progress,
        character: controller.selectedCharacter,
        busy: starting || controller.busy,
        error: controller.error,
        onRun: _start,
        onMissions: () => _navigate(AppPage.missions),
        onAchievements: () => _navigate(AppPage.achievements),
        onCharacters: () => _navigate(AppPage.characters),
        onStats: () => _navigate(AppPage.stats),
        onSettings: () => _navigate(AppPage.settings),
      ),
      AppPage.missions => MissionScreen(
        controller: controller,
        onBack: _back,
        onClaim: (id, epoch) =>
            _perform(() => controller.claimMission(id, epoch)),
      ),
      AppPage.achievements => AchievementScreen(
        controller: controller,
        onBack: _back,
        onClaim: (type, epoch) =>
            _perform(() => controller.claimAchievement(type, epoch)),
      ),
      AppPage.characters => CharactersScreen(
        controller: controller,
        onBack: _back,
        onUnlock: (id) => _perform(() => controller.unlock(id)),
        onSelect: (id) => _perform(() => controller.select(id)),
      ),
      AppPage.stats => PlayerStatsScreen(
        progress: controller.progress,
        onBack: _back,
      ),
      AppPage.settings => SettingsScreen(
        settings: controller.progress.settings,
        busy: controller.busy,
        error: controller.error,
        onBack: _back,
        onChanged: (settings) =>
            _perform(() => controller.updateSettings(settings)),
        onReset: () => _perform(controller.resetProgress),
      ),
      AppPage.tutorial => MenuScaffold(
        title: 'READY TO RUN?',
        error: controller.error,
        onBack: _back,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 20),
            _tip(
              Icons.swipe_rounded,
              'SWIPE LEFT / RIGHT',
              'Move between lanes',
            ),
            _tip(Icons.arrow_upward_rounded, 'SWIPE UP', 'Jump'),
            _tip(Icons.arrow_downward_rounded, 'SWIPE DOWN', 'Slide'),
            _tip(Icons.swap_horiz_rounded, 'TIME SHIFT', 'Change the timeline'),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: controller.busy ? null : _tutorialDone,
              child: const Text('LET’S RUN'),
            ),
          ],
        ),
      ),
      AppPage.game => GameScreen(
        key: const ValueKey('active-run'),
        game: game!,
        resultBuilder: _result,
        notifications: ObjectiveNotifications(notices),
      ),
    };
    return PopScope(
      canPop: page == AppPage.home,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _back();
      },
      child: content,
    );
  }

  Widget _tip(IconData icon, String title, String description) => ListTile(
    contentPadding: const EdgeInsets.symmetric(vertical: 12),
    leading: Icon(icon, color: const Color(0xFF6CE3D1)),
    title: Text(title),
    subtitle: Text(description),
  );
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    controller.removeListener(_changed);
    game?.runState.removeListener(_runChanged);
    if (game != null) game!.session.events.listener = null;
    notices.removeListener(_noticeSound);
    notices.dispose();
    unawaited(feedback.dispose());
    if (widget.controller == null) controller.dispose();
    super.dispose();
  }
}
