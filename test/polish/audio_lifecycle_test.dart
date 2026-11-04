import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/models/player_progress.dart';
import 'package:time_skip/models/game_settings.dart';
import 'package:time_skip/services/audio/audio_cue.dart';
import 'package:time_skip/services/audio/feedback_director.dart';
import 'package:time_skip/features/game/input/swipe_input.dart';
import '../app/application_flow_test.dart' show mountApp, home, loadedGame;
import '../game_smoke_test.dart' show advance;
import 'feedback_test.dart' show RecordingAudio, RecordingHaptics;

void main() {
  testWidgets(
    'app loads saved mute settings before Home or gameplay can emit sound/haptics',
    (tester) async {
      final audio = RecordingAudio(), haptics = RecordingHaptics();
      final f = FeedbackDirector(audio, haptics);
      final app = await mountApp(
        tester,
        feedback: f,
        progress: PlayerProgress(
          tutorialCompleted: true,
          settings: const GameSettings(
            music: false,
            sfx: false,
            vibration: false,
          ),
        ),
      );
      await home(tester);
      await tester.pump(const Duration(seconds: 1));
      expect(audio.loads, 1);
      expect(audio.mixes.every((m) => m.isEmpty), true);
      await tester.tap(find.text('RUN'));
      await tester.pump();
      await loadedGame(tester, app.games.single);
      app.games.single.handleSwipe(SwipeDirection.up);
      app.games.single.requestTimeShift();
      await advance(tester, 32);
      expect(audio.cues, isEmpty);
      expect(haptics.cues, isEmpty);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      expect(audio.disposals, 1);
      app.controller.dispose();
    },
  );
  testWidgets(
    'background silences playback and foreground waits for explicit gameplay Resume',
    (tester) async {
      final audio = RecordingAudio(), haptics = RecordingHaptics();
      final f = FeedbackDirector(audio, haptics);
      final app = await mountApp(
        tester,
        feedback: f,
        progress: PlayerProgress(tutorialCompleted: true),
      );
      await home(tester);
      await tester.pump(const Duration(seconds: 1));
      expect(audio.mixes.last[MusicTrack.home], 1);
      await tester.tap(find.text('RUN'));
      await tester.pump();
      await loadedGame(tester, app.games.single);
      await advance(tester, 900);
      expect(audio.mixes.last[MusicTrack.prehistoric], 1);
      app.games.single.handleSwipe(SwipeDirection.up);
      expect(audio.cues, contains(AudioCue.jump));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(audio.mixes.last, isEmpty);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(seconds: 1));
      expect(audio.mixes.last, isEmpty);
      await tester.tap(find.text('RESUME'));
      await advance(tester, 900);
      expect(audio.mixes.last[MusicTrack.prehistoric], 1);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      expect(audio.disposals, 1);
      app.controller.dispose();
    },
  );
}
