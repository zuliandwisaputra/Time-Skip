import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/features/game/models/cyber_hazard_motion.dart';
import 'package:time_skip/features/game/models/era_type.dart';
import 'package:time_skip/features/game/models/power_up_type.dart';
import 'package:time_skip/features/game/models/timeline_variant.dart';
import 'package:time_skip/features/game/models/run_state.dart';
import 'package:time_skip/features/game/polish/game_feedback.dart';
import 'package:time_skip/features/game/systems/collision_manager.dart';
import 'package:time_skip/models/game_settings.dart';
import 'package:time_skip/services/audio/audio_cue.dart';
import 'package:time_skip/services/audio/feedback_director.dart';
import 'cyber_hazard_test.dart' show hazard, collision;
import '../game/power_up_system_test.dart' show quiet, tick, grant;
import '../polish/feedback_test.dart' show RecordingAudio, RecordingHaptics;

void main() {
  for (final kind in [
    CyberObstacleKind.pulsingGate,
    CyberObstacleKind.shutterPlatform,
  ]) {
    test('$kind repeats full warning before every active window', () {
      final m = CyberHazardMotion(kind: kind, sourceLane: 1, targetLane: 1);
      for (var cycle = 0; cycle < 10; cycle++) {
        for (final step in [
          (0.0, true, false),
          (1.19, true, false),
          (1.201, false, true),
          (2.09, false, true),
          (2.11, false, false),
          (3.09, false, false),
        ]) {
          m.elapsed = cycle * m.cycle + step.$1;
          expect(m.warning, step.$2);
          expect(m.dangerous, step.$3);
        }
      }
      final copy = m.copy()..step(.2);
      expect(copy.elapsed, isNot(m.elapsed));
    });
  }
  test(
    'swept gate contact is clipped to exact active subframe, including long frames',
    () {
      final o = hazard(CyberObstacleKind.pulsingGate, lane: 1);
      final m = o.cyberMotion!;
      const pose = PlayerCollisionPose(2, 0, 1.5, .52);
      // Gate switches on after the runner has already cleared its depth interval.
      m.elapsed = 1.3;
      o.distanceAhead = -4;
      expect(
        collision.collides(o, pose, pose, 0, previousCyberElapsed: 1),
        false,
      );
      // Gate is on while the runner passes the depth interval.
      expect(
        collision.collides(o, pose, pose, 8, previousCyberElapsed: 1),
        true,
      );
      // Off at the end of the frame, but contact happened before deactivation.
      m.elapsed = 2.2;
      o.distanceAhead = -4;
      expect(
        collision.collides(o, pose, pose, 0, previousCyberElapsed: 2),
        true,
      );
      // Entire crossing takes place after the gate went off.
      o.distanceAhead = -1;
      expect(
        collision.collides(o, pose, pose, 4, previousCyberElapsed: 2),
        false,
      );
      final windows = m.dangerWindows(0, 10).toList();
      expect(windows, hasLength(3));
      for (var i = 0; i < 3; i++) {
        expect(windows[i].$1, closeTo((i * m.cycle + 1.2) / 10, 1e-9));
        expect(windows[i].$2, closeTo((i * m.cycle + 2.1) / 10, 1e-9));
      }
    },
  );
  test(
    'security laser crosses the actual lane corridor and sliding clears its beam',
    () {
      final o = hazard(CyberObstacleKind.sweepingLaser, lane: 2, safeLane: 0);
      final m = o.cyberMotion!;
      m.elapsed = m.warningDuration;
      final x = o.visualLane, age = m.elapsed;
      m.step(m.moveDuration);
      const standing = PlayerCollisionPose(3, 0, 1.5, .52),
          slide = PlayerCollisionPose(3, 0, .6, .52);
      expect(
        collision.collides(
          o,
          standing,
          standing,
          0,
          previousLane: x,
          previousCyberElapsed: age,
        ),
        true,
      );
      expect(
        collision.collides(
          o,
          slide,
          slide,
          0,
          previousLane: x,
          previousCyberElapsed: age,
        ),
        false,
      );
    },
  );
  test(
    'Boost blocks active Cyber damage and Run Again clears motion, rewards and presenters data',
    () {
      final s = quiet(era: EraType.cyber);
      grant(s, PowerUpType.boost);
      final o = hazard(CyberObstacleKind.pulsingGate, lane: 1, z: .3);
      o.cyberMotion!.elapsed = 1.3;
      s.timeline.add(TimelineObstacleSet(primary: [o], alternate: [o.copy()]));
      tick(s, .1);
      expect(s.state, RunState.playing);
      expect(s.powerUps.boostActive, true);
      s.reset();
      expect(s.timeline.allObstacles, isEmpty);
      expect(s.collectibles.shards, isEmpty);
      expect(s.powerUps.boostActive, false);
      expect(s.distance, 0);
    },
  );
  testWidgets(
    'Cyber charging/activation cues honor pause, SFX mute and event deduplication',
    (tester) async {
      final s = quiet(era: EraType.cyber), audio = RecordingAudio();
      var now = DateTime(2026);
      final output = FeedbackDirector(
        audio,
        RecordingHaptics(),
        now: () => now,
      );
      final feedback = GameFeedback(s, output);
      final o = hazard(CyberObstacleKind.pulsingGate, lane: 2, z: 50);
      s.timeline.add(TimelineObstacleSet(primary: [o], alternate: [o.copy()]));
      feedback.sync();
      feedback.sync();
      expect(audio.cues.where((c) => c == AudioCue.laserCharge), hasLength(1));
      s.pause();
      feedback.sync();
      tick(s, 2);
      expect(o.cyberMotion!.elapsed, 0);
      s.resume();
      tick(s, 1.3);
      feedback.sync();
      feedback.sync();
      expect(audio.cues.where((c) => c == AudioCue.gateActivate), hasLength(1));
      output.settings(const GameSettings(music: false, sfx: false));
      final count = audio.cues.length;
      now = now.add(const Duration(seconds: 4));
      tick(s, 2);
      feedback.sync();
      expect(audio.cues, hasLength(count));
      feedback.reset();
      await output.dispose();
    },
  );
}
