/// World units and seconds; rendering converts these to canvas coordinates.
class MovementConfig {
  const MovementConfig({
    this.runSpeed = 12,
    this.laneChangeDuration = 0.2,
    this.jumpDuration = 0.8,
    this.jumpHeight = 1.35,
    this.slideDuration = 0.65,
    this.standingHeight = 1.5,
    this.slidingHeight = 0.6,
    this.playerWidth = 0.62,
    this.laneWidth = 2,
    this.hitboxWidthFactor = 0.84,
    this.trackLength = 72,
    this.markerSpacing = 6,
    this.maxFrameDelta = 1 / 15,
  }) : assert(runSpeed >= 0),
       assert(laneChangeDuration > 0),
       assert(jumpDuration > 0),
       assert(jumpHeight > 0),
       assert(slideDuration > 0),
       assert(standingHeight > slidingHeight && slidingHeight > 0),
       assert(playerWidth > 0),
       assert(laneWidth > playerWidth),
       assert(hitboxWidthFactor > 0 && hitboxWidthFactor <= 1),
       assert(trackLength > markerSpacing && markerSpacing > 0),
       assert(maxFrameDelta > 0);

  final double runSpeed;
  final double laneChangeDuration;
  final double jumpDuration;
  final double jumpHeight;
  final double slideDuration;
  final double standingHeight;
  final double slidingHeight;
  final double playerWidth;
  final double laneWidth;
  final double hitboxWidthFactor;
  final double trackLength;
  final double markerSpacing;
  final double maxFrameDelta;
}
