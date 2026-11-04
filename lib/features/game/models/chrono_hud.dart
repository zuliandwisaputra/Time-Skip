import '../systems/time_shift_manager.dart';
import 'timeline_state.dart';

class ChronoHud {
  const ChronoHud({
    required this.energy,
    required this.maximum,
    required this.timeline,
    required this.status,
    required this.cooldownProgress,
    required this.cooldownRemaining,
    required this.effectStrength,
    required this.playing,
  });
  final double energy,
      maximum,
      cooldownProgress,
      cooldownRemaining,
      effectStrength;
  final TimelineState timeline;
  final TimeShiftStatus status;
  final bool playing;
  bool get canShift => playing && status == TimeShiftStatus.ready;
  @override
  bool operator ==(Object other) =>
      other is ChronoHud &&
      energy == other.energy &&
      maximum == other.maximum &&
      timeline == other.timeline &&
      status == other.status &&
      cooldownProgress == other.cooldownProgress &&
      cooldownRemaining == other.cooldownRemaining &&
      effectStrength == other.effectStrength &&
      playing == other.playing;
  @override
  int get hashCode => Object.hash(
    energy,
    maximum,
    timeline,
    status,
    cooldownProgress,
    cooldownRemaining,
    effectStrength,
    playing,
  );
}
