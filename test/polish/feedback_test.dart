import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/models/game_settings.dart';
import 'package:time_skip/services/audio/audio_backend.dart';
import 'package:time_skip/services/audio/audio_cue.dart';
import 'package:time_skip/services/audio/feedback_director.dart';
import 'package:time_skip/features/game/polish/game_feedback.dart';
import 'package:time_skip/features/game/models/power_up_type.dart';
import 'package:time_skip/features/game/models/run_state.dart';
import '../game/power_up_system_test.dart' show quiet, tick, grant, fatal;
import '../game/portal_system_test.dart' show earlyPortals, enter, finish;

class RecordingAudio implements AudioBackend {
  final mixes = <Map<MusicTrack, double>>[], cues = <AudioCue>[];
  int loads = 0, stops = 0, disposals = 0;
  @override
  Future<void> initialize() async {
    loads++;
  }

  @override
  void mix(Map<MusicTrack, double> gains) {
    mixes.add(Map.of(gains));
  }

  @override
  void play(AudioCue cue) {
    cues.add(cue);
  }

  @override
  void stopEffects() {
    stops++;
  }

  @override
  Future<void> dispose() async {
    disposals++;
  }
}

class RecordingHaptics implements HapticBackend {
  final cues = <HapticCue>[];
  @override
  void play(HapticCue cue) {
    cues.add(cue);
  }
}

void main() {
  testWidgets(
    'offline music crossfades with bounded gains; mute and pause cancel transitions immediately',
    (tester) async {
      final audio = RecordingAudio(),
          haptic = RecordingHaptics(),
          director = FeedbackDirector(RecordingAudio(), RecordingHaptics());
      await director.dispose();
      final d = FeedbackDirector(audio, haptic);
      await d.initialize();
      expect(audio.loads, 1);
      d.music(MusicTrack.home);
      await tester.pump(const Duration(milliseconds: 800));
      expect(audio.mixes.last[MusicTrack.home], 1);
      d.music(MusicTrack.prehistoric);
      await tester.pump(const Duration(milliseconds: 400));
      expect(audio.mixes.last[MusicTrack.home], closeTo(.5, .001));
      expect(audio.mixes.last[MusicTrack.prehistoric], closeTo(.5, .001));
      d.music(MusicTrack.cyber);
      await tester.pump(const Duration(milliseconds: 800));
      expect(audio.mixes.last[MusicTrack.cyber], 1);
      for (final mix in audio.mixes) {
        expect(
          mix.values.fold(0.0, (a, b) => a + b),
          lessThanOrEqualTo(1.0001),
        );
        expect(mix.length, lessThanOrEqualTo(5));
      }
      d.settings(const GameSettings(music: false));
      expect(audio.mixes.last, isEmpty);
      final count = audio.mixes.length;
      await tester.pump(const Duration(seconds: 1));
      expect(audio.mixes.length, count);
      d.settings(const GameSettings());
      await tester.pump(const Duration(milliseconds: 800));
      expect(audio.mixes.last[MusicTrack.cyber], 1);
      d.suspend(true);
      expect(audio.mixes.last, isEmpty);
      d.cue(AudioCue.timeShift, haptic: HapticCue.medium);
      expect(audio.cues, isEmpty);
      expect(haptic.cues, isEmpty);
      d.suspend(false);
      await tester.pump(const Duration(milliseconds: 800));
      expect(audio.mixes.last[MusicTrack.cyber], 1);
      await d.dispose();
      expect(audio.disposals, 1);
    },
  );
  testWidgets(
    'Music SFX and vibration settings independently gate output; pickup spam is bounded',
    (tester) async {
      final a = RecordingAudio(), h = RecordingHaptics();
      var now = DateTime(2026);
      final d = FeedbackDirector(a, h, now: () => now);
      d.settings(
        const GameSettings(music: false, sfx: false, vibration: false),
      );
      d.cue(AudioCue.timeShift, haptic: HapticCue.medium);
      expect(a.cues, isEmpty);
      expect(h.cues, isEmpty);
      now = now.add(const Duration(seconds: 1));
      d.settings(const GameSettings(music: false, sfx: true, vibration: false));
      d.cue(AudioCue.timeShift, haptic: HapticCue.medium);
      expect(a.cues, [AudioCue.timeShift]);
      expect(h.cues, isEmpty);
      now = now.add(const Duration(seconds: 1));
      d.settings(const GameSettings(music: false, sfx: false, vibration: true));
      d.cue(AudioCue.portal, haptic: HapticCue.medium);
      expect(a.cues, [AudioCue.timeShift]);
      expect(h.cues, [HapticCue.medium]);
      d.settings(const GameSettings(music: false));
      for (var i = 0; i < 1000; i++) {
        d.cue(AudioCue.shard);
      }
      expect(a.cues.where((c) => c == AudioCue.shard), hasLength(1));
      now = now.add(const Duration(milliseconds: 130));
      d.cue(AudioCue.shard);
      expect(a.cues.where((c) => c == AudioCue.shard), hasLength(2));
      await d.dispose();
      d.cue(AudioCue.jump);
      expect(a.cues, isNot(contains(AudioCue.jump)));
    },
  );
  testWidgets(
    'all original packaged cues and music files are present as small Ogg assets',
    (tester) async {
      var bytes = 0;
      for (final path in [
        for (final t in MusicTrack.values) 'music/${t.name}',
        for (final c in AudioCue.values) 'sfx/${c.name}',
      ]) {
        final data = await rootBundle.load('assets/audio/$path.ogg');
        expect(String.fromCharCodes(data.buffer.asUint8List(0, 4)), 'OggS');
        bytes += data.lengthInBytes;
      }
      expect(bytes, lessThan(350000));
    },
  );
  testWidgets(
    'actual shift portal power and rewind events produce distinct cues without altering simulation',
    (tester) async {
      final a = RecordingAudio(), h = RecordingHaptics();
      var now = DateTime(2026);
      final d = FeedbackDirector(a, h, now: () => now);
      final s = quiet(portal: earlyPortals), bridge = GameFeedback(quiet(), d);
      bridge.reset();
      final f = GameFeedback(s, d);
      s.update(1 / 120);
      f.sync();
      s.requestTimeShift();
      s.update(1 / 120);
      f.sync();
      f.sync();
      expect(a.cues.where((c) => c == AudioCue.timeShift), hasLength(1));
      now = now.add(const Duration(seconds: 1));
      enter(s);
      f.sync();
      finish(s);
      f.sync();
      expect(a.cues, contains(AudioCue.portal));
      grant(s, PowerUpType.magnet);
      f.sync();
      expect(a.cues, containsAll([AudioCue.powerUp, AudioCue.magnet]));
      now = now.add(const Duration(seconds: 1));
      grant(s, PowerUpType.boost, id: 9001);
      f.sync();
      expect(a.cues, contains(AudioCue.boost));
      grant(s, PowerUpType.rewind, id: 9002);
      tick(s, 8);
      fatal(s);
      f.sync();
      expect(s.state, RunState.playing);
      expect(a.cues, contains(AudioCue.rewind));
      final count = a.cues.length;
      s.pause();
      f.sync();
      d.cue(AudioCue.jump);
      expect(a.cues.length, count);
      s.resume();
      tick(s, 1);
      now = now.add(const Duration(seconds: 1));
      fatal(s);
      f.sync();
      expect(a.cues, contains(AudioCue.collision));
      await d.dispose();
    },
  );
  testWidgets('disposing during a crossfade cancels every scheduled mix', (
    tester,
  ) async {
    final a = RecordingAudio(),
        d = FeedbackDirector(RecordingAudio(), RecordingHaptics());
    await d.dispose();
    final f = FeedbackDirector(a, RecordingHaptics());
    f.music(MusicTrack.broken);
    await tester.pump(const Duration(milliseconds: 150));
    await f.dispose();
    final count = a.mixes.length;
    await tester.pump(const Duration(seconds: 2));
    expect(a.mixes.length, count);
    expect(a.disposals, 1);
  });
}
