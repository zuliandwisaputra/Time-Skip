import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/models/player_progress.dart';
import 'package:time_skip/models/game_settings.dart';
import 'package:time_skip/services/audio/audio_cue.dart';
import 'package:time_skip/services/audio/feedback_director.dart';
import '../app/application_flow_test.dart'
    show mountApp, home, back, loadedGame, awardAndDie, captureKey;
import '../game_smoke_test.dart' show advance;
import '../polish/feedback_test.dart' show RecordingAudio, RecordingHaptics;

Future<void> fonts(WidgetTester tester) async {
  if (!const bool.fromEnvironment('CAPTURE_STAGE10')) return;
  await tester.runAsync(() async {
    final bytes = await File(
      '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
    ).readAsBytes();
    for (final family in ['Roboto', 'ReviewFont']) {
      await (FontLoader(
        family,
      )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
}

Future<void> screen(WidgetTester tester, String name) async {
  if (!const bool.fromEnvironment('CAPTURE_STAGE10')) return;
  await tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(captureKey),
    );
    final image = await boundary.toImage();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await File(
      '/tmp/time-skip-final-$name.png',
    ).writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  for (final compact in [false, true]) {
    testWidgets(
      'all final screens ${compact ? '320px / 1.5x text' : '390px'} preserve progress and fit portrait',
      (tester) async {
        await fonts(tester);
        final app = await mountApp(
          tester,
          splash: const Duration(milliseconds: 1000),
          progress: PlayerProgress(
            tutorialCompleted: true,
            chronoShardWallet: 123456789,
            bestScore: 987654321,
            bestDistance: 12345678,
            settings: const GameSettings(reducedCameraShake: true),
          ),
        );
        if (compact) {
          tester.view.physicalSize = const Size(320, 568);
          tester.platformDispatcher.textScaleFactorTestValue = 1.5;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        }
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 750));
        await screen(tester, 'splash-${compact ? 'compact' : 'normal'}');
        await tester.pump(const Duration(milliseconds: 300));
        await home(tester);
        final suffix = compact ? 'compact' : 'normal';
        await screen(tester, 'home-$suffix');
        expect(tester.takeException(), isNull);
        for (final page in [
          'CHARACTERS',
          'MISSIONS',
          'ACHIEVEMENTS',
          'PLAYER STATS',
          'SETTINGS',
        ]) {
          await tester.scrollUntilVisible(
            find.text(page),
            180,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.text(page));
          await tester.pumpAndSettle();
          expect(find.text(page).hitTestable(), findsOneWidget);
          await tester.tap(find.text(page));
          await tester.pumpAndSettle();
          await screen(
            tester,
            '${page.toLowerCase().replaceAll(' ', '-')}-$suffix',
          );
          expect(tester.takeException(), isNull, reason: page);
          await back(tester);
          await tester.pumpAndSettle();
        }
        await tester.scrollUntilVisible(
          find.text('RUN'),
          -180,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('RUN'));
        await loadedGame(tester, app.games.single);
        await screen(tester, 'gameplay-$suffix');
        final game = app.games.single;
        game.setPaused(true);
        await tester.pump();
        await screen(tester, 'pause-$suffix');
        await tester.tap(find.text('RESUME'));
        await advance(tester, 32);
        game.session.energy.restore(0);
        await advance(tester, 32);
        await screen(tester, 'low-energy-$suffix');
        expect(tester.takeException(), isNull);
        final button = tester.getSize(
          find.byKey(const ValueKey('time-shift-button')),
        );
        expect(button, const Size(72, 72));
        await awardAndDie(tester, game);
        await screen(tester, 'game-over-$suffix');
        expect(tester.takeException(), isNull);
        expect(
          app.controller.progress.chronoShardWallet,
          greaterThanOrEqualTo(123456789),
        );
        expect(app.controller.progress.bestScore, 987654321);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        app.controller.dispose();
      },
    );
  }
  testWidgets(
    'late settings and lifecycle callbacks cannot touch disposed audio',
    (tester) async {
      final audio = RecordingAudio(), haptics = RecordingHaptics();
      final feedback = FeedbackDirector(audio, haptics);
      feedback.music(MusicTrack.cyber);
      await tester.pump(const Duration(milliseconds: 200));
      await feedback.dispose();
      final mixes = audio.mixes.length, stops = audio.stops;
      feedback.settings(
        const GameSettings(music: false, sfx: false, vibration: false),
      );
      feedback.suspend(true);
      feedback.suspend(false);
      feedback.music(MusicTrack.home);
      feedback.cue(AudioCue.collision, haptic: HapticCue.heavy);
      await tester.pump(const Duration(seconds: 2));
      expect(audio.mixes.length, mixes);
      expect(audio.stops, stops);
      expect(audio.cues, isEmpty);
      expect(haptics.cues, isEmpty);
      expect(audio.disposals, 1);
    },
  );
}
