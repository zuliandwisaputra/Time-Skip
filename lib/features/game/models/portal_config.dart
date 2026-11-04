import 'era_type.dart';

class PortalTriggerSize {
  const PortalTriggerSize({this.width = 1.6, this.depth = 1, this.height = 3.2})
    : assert(width > 0 && depth > 0 && height > 0);
  final double width, depth, height;
}

class PortalConfig {
  const PortalConfig({
    this.enabled = true,
    this.firstPortalDistance = 750,
    this.minDistanceBetweenPortals = 750,
    this.maxDistanceBetweenPortals = 1200,
    this.spawnDistance = 55,
    this.safetyDistanceBeforePortal = 30,
    this.safetyDistanceAfterPortal = 30,
    this.transitionDuration = 1.2,
    this.titleDuration = 1.6,
    this.shiftSafetyDelay = 0.75,
    this.portalTriggerSize = const PortalTriggerSize(),
    this.timelineResetOnTransition = true,
    this.resetShiftCooldownOnTransition = true,
    this.seed = 73,
    this.eraSequence = const [
      EraType.prehistoric,
      EraType.modern,
      EraType.cyber,
    ],
  }) : assert(firstPortalDistance >= 0),
       assert(
         minDistanceBetweenPortals > 0 &&
             maxDistanceBetweenPortals >= minDistanceBetweenPortals,
       ),
       assert(
         spawnDistance > 0 &&
             safetyDistanceBeforePortal >= 0 &&
             safetyDistanceAfterPortal >= 0,
       ),
       assert(
         transitionDuration > 0 && titleDuration > 0 && shiftSafetyDelay >= 0,
       );
  final bool enabled, timelineResetOnTransition, resetShiftCooldownOnTransition;
  final double firstPortalDistance,
      minDistanceBetweenPortals,
      maxDistanceBetweenPortals;
  final double spawnDistance,
      safetyDistanceBeforePortal,
      safetyDistanceAfterPortal;
  final double transitionDuration, titleDuration, shiftSafetyDelay;
  final PortalTriggerSize portalTriggerSize;
  final int seed;
  final List<EraType> eraSequence;

  EraType nextEra(EraType current) =>
      eraSequence[(eraSequence.indexOf(current) + 1) % eraSequence.length];
}
