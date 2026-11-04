import 'timeline_state.dart';

class TimeShiftConfig {
  const TimeShiftConfig({
    this.cooldown = 1.5,
    this.timelineShiftSafetyDistance = 28,
    this.effectDuration = 0.3,
    this.initialTimeline = TimelineState.primary,
  }) : assert(cooldown > 0),
       assert(timelineShiftSafetyDistance >= 0),
       assert(effectDuration > 0);
  final double cooldown, timelineShiftSafetyDistance, effectDuration;
  final TimelineState initialTimeline;
}
