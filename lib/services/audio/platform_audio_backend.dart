import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'audio_backend.dart';
import 'audio_cue.dart';

/// Fixed budget: five preloaded loop players + one predecoded SoundPool voice
/// per cue. Repeated cues are throttled by FeedbackDirector, never spawn players.
class PlatformAudioBackend implements AudioBackend {
  final AudioCache _cache = AudioCache(prefix: 'assets/audio/');
  final Map<MusicTrack, AudioPlayer> _music = {};
  final Map<AudioCue, AudioPlayer> _effects = {};
  final Set<MusicTrack> _playing = {};
  Map<MusicTrack, double> _desired = {};
  bool _ready = false, _disposed = false, _dirty = false;
  int _effectGeneration = 0;
  Future<void>? _initializing, _mixing, _stopping;
  final Set<Future<void>> _pendingEffects = {};
  String? failure;
  @override
  Future<void> initialize() => _initializing ??= _load();
  Future<void> _load() async {
    try {
      await _cache.loadAll([
        for (final t in MusicTrack.values) 'music/${t.name}.ogg',
        for (final c in AudioCue.values) 'sfx/${c.name}.ogg',
      ]);
      for (final t in MusicTrack.values) {
        if (_disposed) return;
        // No timeline UI uses audio position; avoid native polling every frame.
        final p = AudioPlayer()
          ..audioCache = _cache
          ..positionUpdater = null;
        _music[t] = p;
        // Each native player otherwise requests exclusive focus and pauses the
        // outgoing loop. Mix locally so the director can complete its crossfade;
        // AppShell owns background/pause suspension for the whole soundtrack.
        await p.setAudioContext(
          AudioContext(
            android: const AudioContextAndroid(
              usageType: AndroidUsageType.game,
              audioFocus: AndroidAudioFocus.none,
            ),
          ),
        );
        await p.setVolume(0);
        await p.setReleaseMode(ReleaseMode.loop);
        await p.setSource(AssetSource('music/${t.name}.ogg'));
      }
      for (final c in AudioCue.values) {
        if (_disposed) return;
        final p = AudioPlayer()
          ..audioCache = _cache
          ..positionUpdater = null;
        _effects[c] = p;
        await p.setAudioContext(
          AudioContext(
            android: const AudioContextAndroid(
              usageType: AndroidUsageType.game,
              audioFocus: AndroidAudioFocus.none,
            ),
          ),
        );
        await p.setPlayerMode(PlayerMode.lowLatency);
        await p.setReleaseMode(ReleaseMode.stop);
        await p.setVolume(.65);
        await p.setSource(AssetSource('sfx/${c.name}.ogg'));
      }
      _ready = true;
      mix(_desired);
    } catch (e) {
      failure = e.runtimeType.toString();
      debugPrint('Time Skip audio unavailable: $failure');
    }
  }

  @override
  void mix(Map<MusicTrack, double> gains) {
    if (_disposed) return;
    _desired = Map.of(gains);
    _dirty = true;
    if (_ready && _mixing == null) {
      _mixing = _flush().whenComplete(() {
        _mixing = null;
        if (_dirty && !_disposed) mix(_desired);
      });
    }
  }

  Future<void> _flush() async {
    while (_dirty && !_disposed) {
      _dirty = false;
      final desired = Map.of(_desired);
      try {
        for (final entry in _music.entries) {
          final gain = (desired[entry.key] ?? 0).clamp(0.0, 1.0);
          await entry.value.setVolume(gain * .38);
          if (gain > 0 && _playing.add(entry.key)) {
            await entry.value.resume();
          }
          if (gain == 0 && _playing.remove(entry.key)) {
            await entry.value.pause();
          }
        }
      } catch (e) {
        failure = e.runtimeType.toString();
      }
    }
  }

  @override
  void play(AudioCue cue) {
    if (!_ready ||
        _disposed ||
        _pendingEffects.length >= 8 ||
        _stopping != null) {
      return;
    }
    final p = _effects[cue]!, generation = _effectGeneration;
    late final Future<void> task;
    task = (() async {
      try {
        await p.stop();
        if (!_disposed && generation == _effectGeneration) await p.resume();
      } catch (e) {
        failure = e.runtimeType.toString();
      }
    })().whenComplete(() => _pendingEffects.remove(task));
    _pendingEffects.add(task);
  }

  @override
  void stopEffects() {
    _effectGeneration++;
    _stopping ??= Future.wait(
      _effects.values.map((p) => p.stop().catchError((Object _) {})),
    ).then<void>((_) {}).whenComplete(() => _stopping = null);
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _effectGeneration++;
    await _initializing;
    await _mixing;
    await _stopping;
    await Future.wait(_pendingEffects.toList());
    for (final p in [..._music.values, ..._effects.values]) {
      await p.dispose();
    }
    _music.clear();
    _effects.clear();
    _playing.clear();
    await _cache.clearAll();
  }
}
