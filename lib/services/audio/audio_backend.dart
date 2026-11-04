import 'audio_cue.dart';

abstract interface class AudioBackend {
  Future<void> initialize();
  void mix(Map<MusicTrack, double> gains);
  void play(AudioCue cue);
  void stopEffects();
  Future<void> dispose();
}

class SilentAudioBackend implements AudioBackend {
  @override
  Future<void> initialize() async {}
  @override
  void mix(Map<MusicTrack, double> gains) {}
  @override
  void play(AudioCue cue) {}
  @override
  void stopEffects() {}
  @override
  Future<void> dispose() async {}
}
