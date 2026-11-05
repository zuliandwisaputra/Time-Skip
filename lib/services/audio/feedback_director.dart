import 'dart:async';
import 'package:flutter/services.dart';
import '../../models/game_settings.dart';
import 'audio_backend.dart';
import 'audio_cue.dart';
import 'platform_audio_backend.dart';

abstract interface class HapticBackend {
  void play(HapticCue cue);
}

class PlatformHaptics implements HapticBackend {
  @override
  void play(HapticCue cue) {
    final action = switch (cue) {
      HapticCue.subtle => HapticFeedback.selectionClick(),
      HapticCue.medium => HapticFeedback.mediumImpact(),
      HapticCue.heavy => HapticFeedback.heavyImpact(),
      HapticCue.rewind => HapticFeedback.lightImpact(),
    };
    unawaited(action.catchError((Object _) {}));
  }
}

class SilentHaptics implements HapticBackend {
  @override
  void play(HapticCue cue) {}
}

/// Presentation-only clocks; never mutate the deterministic game simulation.
class FeedbackDirector {
  FeedbackDirector(this.audio, this.haptics, {DateTime Function()? now})
    : _now = now ?? DateTime.now;
  factory FeedbackDirector.platform() =>
      FeedbackDirector(PlatformAudioBackend(), PlatformHaptics());
  factory FeedbackDirector.silent() =>
      FeedbackDirector(SilentAudioBackend(), SilentHaptics());
  final AudioBackend audio;
  final HapticBackend haptics;
  final DateTime Function() _now;
  GameSettings _settings = const GameSettings();
  bool _suspended = false, _disposed = false, _musicRequested = false;
  MusicTrack _track = MusicTrack.home;
  final Map<AudioCue, DateTime> _last = {};
  DateTime? _lastHaptic;
  Timer? _fade;
  Map<MusicTrack, double> _gains = {};
  Future<void> initialize() => audio.initialize();
  void settings(GameSettings value) {
    if (_disposed) return;
    final musicChanged = value.music != _settings.music;
    if (!value.sfx && _settings.sfx) audio.stopEffects();
    _settings = value;
    if (musicChanged) _transition();
  }

  void music(MusicTrack track) {
    if (_disposed) return;
    if (track == _track && _musicRequested) return;
    _musicRequested = true;
    _track = track;
    _transition();
  }

  void suspend(bool suspended) {
    if (_disposed) return;
    if (suspended == _suspended) return;
    _suspended = suspended;
    if (suspended) audio.stopEffects();
    _transition();
  }

  void _transition() {
    if (_disposed) return;
    _fade?.cancel();
    if (audio is SilentAudioBackend) return;
    if (_suspended || !_settings.music) {
      _gains = {};
      audio.mix({});
      return;
    }
    final from = Map<MusicTrack, double>.of(_gains);
    var step = 0;
    _fade = Timer.periodic(const Duration(milliseconds: 50), (timer) {
      final t = ++step / 16;
      _gains = {
        for (final key in {...from.keys, _track})
          key: (from[key] ?? 0) * (1 - t) + (key == _track ? t : 0),
      };
      audio.mix(_gains);
      if (step >= 16) timer.cancel();
    });
  }

  void cue(AudioCue cue, {HapticCue? haptic}) {
    if (_disposed || _suspended) return;
    final now = _now();
    final interval = switch (cue) {
      AudioCue.shard => 130,
      AudioCue.button => 70,
      AudioCue.collision => 400,
      _ => 800,
    };
    if (_last[cue] != null &&
        now.difference(_last[cue]!).inMilliseconds < interval) {
      return;
    }
    _last[cue] = now;
    if (_settings.sfx) audio.play(cue);
    if (haptic != null &&
        _settings.vibration &&
        (_lastHaptic == null ||
            now.difference(_lastHaptic!).inMilliseconds >= 100)) {
      _lastHaptic = now;
      haptics.play(haptic);
    }
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _fade?.cancel();
    _last.clear();
    await audio.dispose();
  }
}
