import '../../../services/audio/audio_cue.dart';
import '../../../services/audio/feedback_director.dart';
import '../models/run_state.dart';
import '../models/power_up_type.dart';
import '../systems/runner_session.dart';

class GameFeedback {
  GameFeedback(this.session, this.output);
  final RunnerSession session;
  final FeedbackDirector output;
  int _shards = 0,
      _energy = 0,
      _shifts = 0,
      _portal = 0,
      _rewind = 0,
      _power = 0;
  bool _dead = false;
  void sync() {
    final s = session;
    output.suspend(s.state == RunState.paused || s.state == RunState.menu);
    if (s.state == RunState.gameOver && !_dead) {
      output.suspend(false);
      output.cue(AudioCue.collision, haptic: HapticCue.heavy);
      output.music(MusicTrack.home);
      _dead = true;
    }
    if (s.state == RunState.playing || s.state == RunState.transitioning) {
      output.music(
        s.broken.active
            ? MusicTrack.broken
            : MusicTrack.values.firstWhere((t) => t.name == s.era.current.name),
      );
      if (s.collectedShards > _shards) output.cue(AudioCue.shard);
      if (s.energyPickups.totalCollected > _energy) output.cue(AudioCue.energy);
      if (s.totalTimeShifts > _shifts) {
        output.cue(AudioCue.timeShift, haptic: HapticCue.medium);
      }
      if (s.portals.entries > _portal) {
        output.cue(AudioCue.portal, haptic: HapticCue.medium);
      }
      if (s.rewind.revision > _rewind) {
        output.cue(AudioCue.rewind, haptic: HapticCue.rewind);
      }
      if (s.powerUps.activationRevision > _power) {
        output.cue(AudioCue.powerUp);
        final type = s.powerUps.lastActivated;
        if (type == PowerUpType.boost) output.cue(AudioCue.boost);
        if (type == PowerUpType.magnet) output.cue(AudioCue.magnet);
      }
    }
    _shards = s.collectedShards;
    _energy = s.energyPickups.totalCollected;
    _shifts = s.totalTimeShifts;
    _portal = s.portals.entries;
    _rewind = s.rewind.revision;
    _power = s.powerUps.activationRevision;
  }

  void reset() {
    _shards = 0;
    _energy = 0;
    _shifts = 0;
    _portal = 0;
    _rewind = 0;
    _power = 0;
    _dead = false;
  }
}
