import 'rendering/prehistoric_hazard_art.dart';
import 'rendering/challenge_banner_renderer.dart';
import 'challenges/challenge_config.dart';
import 'rendering/cyber_city_art.dart';
import 'rendering/modern_city_art.dart';
import 'rendering/phase_a_art.dart';
import 'rendering/atmosphere_renderer.dart';
import 'rendering/soft_sprites.dart';
import 'rendering/character_art.dart';
import 'rendering/world_art.dart';
import 'rendering/world_ground_renderer.dart';
import 'world/camera_rig.dart';
import 'world/render_view.dart';
import '../../config/game_balance.dart';
import 'polish/visual_quality.dart';
import '../../services/audio/feedback_director.dart';
import '../../services/audio/audio_cue.dart';
import 'polish/game_feedback.dart';
import 'models/broken_timeline_config.dart';
import 'models/broken_timeline_state.dart';
import 'models/timeline_state.dart';
import 'components/environment/broken_timeline_component.dart';
import '../../models/character_config.dart';
import '../../models/game_settings.dart';
import 'components/power_up_pickup_component.dart';
import 'components/power_up_effect_component.dart';
import 'models/power_up_config.dart';
import 'models/power_up_state.dart';
import 'package:flame/game.dart';
import 'package:flutter/widgets.dart';

import 'components/chrono_energy_pickup_component.dart';
import 'components/chrono_shard_component.dart';
import 'components/environment/era_environment_layer.dart';
import 'components/obstacle_component.dart';
import 'components/player_component.dart';
import 'components/time_shift_effect_component.dart';
import 'components/track_component.dart';
import 'components/portal_component.dart';
import 'components/era_transition_effect_component.dart';
import 'models/portal_config.dart';
import 'models/era_title_state.dart';
import 'input/swipe_input.dart';
import 'models/chrono_energy_config.dart';
import 'models/chrono_hud.dart';
import 'models/collectible_config.dart';
import 'models/era_type.dart';
import 'models/movement_config.dart';
import 'models/run_result.dart';
import 'models/run_state.dart';
import 'models/runner_config.dart';
import 'models/time_shift_config.dart';
import 'systems/runner_movement.dart';
import 'systems/runner_session.dart';
import 'world/era/era_catalog.dart';

class TimeSkipGame extends FlameGame {
  TimeSkipGame({
    ChallengeConfig challengeConfig = GameBalance.challenges,
    FeedbackDirector? feedback,
    this.character = CharacterCatalog.kai,
    this.settings = const GameSettings(),
    MovementConfig config = GameBalance.movement,
    RunnerConfig runnerConfig = GameBalance.runner,
    CollectibleConfig collectibleConfig = GameBalance.collectibles,
    ChronoEnergyConfig energyConfig = GameBalance.energy,
    TimeShiftConfig shiftConfig = GameBalance.shift,
    EraType? initialEra,
    PortalConfig portalConfig = GameBalance.portal,
    BrokenTimelineConfig brokenConfig = GameBalance.broken,
    PowerUpConfig powerUpConfig = GameBalance.powers,
  }) : visuals = VisualQuality.from(settings),
       cameraRig = CameraRig(reducedMotion: settings.reducedCameraShake),
       atmosphere = AtmosphereRenderer(VisualQuality.from(settings)),
       feedback = feedback ?? FeedbackDirector.silent(),
       session = RunnerSession(
         challengeConfig: challengeConfig,
         movementConfig: config,
         config: runnerConfig,
         collectibleConfig: collectibleConfig,
         energyConfig: energyConfig,
         shiftConfig: shiftConfig,
         initialEra: initialEra ?? EraCatalog.configuredInitialEra,
         portalConfig: portalConfig,
         powerUpConfig: powerUpConfig,
         brokenConfig: brokenConfig,
       ) {
    gameFeedback = GameFeedback(session, this.feedback);
    this.feedback.settings(settings);
    pauseWhenBackgrounded = false;
    chronoHud = ValueNotifier(_chronoSnapshot());
    eraState = ValueNotifier(session.era.current);
  }

  late final PowerUpPickupLayer powerUpPickupLayer;
  late final PowerUpEffectComponent powerUpEffect;
  final powerUpHud = ValueNotifier(const PowerUpState());
  final brokenState = ValueNotifier(const BrokenTimelineState());
  final rewinding = ValueNotifier(false);
  int _presentedRewindRevision = 0;
  double visualZoom = 1;
  final VisualQuality visuals;

  /// Presentation camera (lane follow, bank, landing dip); render-only.
  final CameraRig cameraRig;

  /// Motes, sun shafts, vignette and speed lines; render-only.
  final AtmosphereRenderer atmosphere;
  FeedbackDirector feedback;
  late GameFeedback gameFeedback;
  void attachFeedback(FeedbackDirector value) {
    feedback = value;
    gameFeedback = GameFeedback(session, value);
  }

  final CharacterConfig character;
  final GameSettings settings;
  final RunnerSession session;
  late final ChallengeBannerRenderer challengeBanner = ChallengeBannerRenderer(
    session,
  );
  RunnerMovement get movement => session.movement;
  final runState = ValueNotifier(RunState.playing);
  final hud = ValueNotifier(const RunHud(0, 0));
  late final ValueNotifier<ChronoHud> chronoHud;
  late final ValueNotifier<EraType> eraState;
  late final EnergyPickupLayer energyPickupLayer;
  late final TimeShiftEffectComponent shiftEffect;
  final eraTitle = ValueNotifier(const EraTitleState('', '', 0));
  late final PortalLayer portalLayer;
  late final EraTransitionEffectComponent transitionEffect;
  int _presentedEraRevision = 0;
  int _feltShifts = 0, _feltPortals = 0, _feltRewinds = 0, _feltPowers = 0;

  /// Fires the game-feel tier for each new event (camera only, never physics).
  void _feel() {
    final s = session;
    if (s.totalTimeShifts > _feltShifts) {
      cameraRig.addTrauma(FeelTier.medium.trauma);
    }
    if (s.portals.entries > _feltPortals) {
      cameraRig.addTrauma(FeelTier.large.trauma);
    }
    if (s.rewind.revision > _feltRewinds) {
      cameraRig.addTrauma(FeelTier.medium.trauma);
    }
    if (s.powerUps.activationRevision > _feltPowers) {
      cameraRig.addTrauma(FeelTier.small.trauma);
    }
    _feltShifts = s.totalTimeShifts;
    _feltPortals = s.portals.entries;
    _feltRewinds = s.rewind.revision;
    _feltPowers = s.powerUps.activationRevision;
  }

  int _presentedPortalEntries = 0;
  late final PlayerComponent player;
  late final TrackComponent track;
  late final EraEnvironmentLayer environment;
  late final ObstacleLayer obstacleLayer;
  late final CollectibleLayer collectibleLayer;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    if (!PhaseAArt.ready) await PhaseAArt.load();
    if (!ModernCityArt.ready) await ModernCityArt.load();
    if (!CyberCityArt.ready) await CyberCityArt.load();
    if (PrehistoricHazardArt.atlas == null) await PrehistoricHazardArt.load();
    if (!WorldArt.ready) await WorldArt.load();
    await CharacterArt.loadMotion(character.id);
    SoftSprites.ensure();
    if (PhaseAArt.dirt case final dirt?) WorldGroundRenderer.earthRoad(dirt);

    track = TrackComponent(movement, era: session.era, visuals: visuals);
    environment = EraEnvironmentLayer(
      this,
      session.era,
      session.timeline,
      visuals: visuals,
    )..mount();
    player = PlayerComponent(movement, character: character, session: session);
    obstacleLayer = ObstacleLayer(this, session.config, movement.config);
    collectibleLayer = CollectibleLayer(
      this,
      session.config,
      movement.config,
      era: session.era,
      visuals: visuals,
    );
    energyPickupLayer = EnergyPickupLayer(
      this,
      session.config,
      movement.config,
      era: session.era,
    );
    powerUpPickupLayer = PowerUpPickupLayer(
      this,
      session.powerUps.config,
      movement.config,
    );
    powerUpEffect = PowerUpEffectComponent(session, visuals: visuals);
    shiftEffect = TimeShiftEffectComponent(
      session.timeShift,
      era: session.era,
      visuals: visuals,
    );
    track.timeline = session.timeline.state;
    portalLayer = PortalLayer(
      this,
      session.portals.config,
      movement.config,
      visuals: visuals,
    );
    transitionEffect = EraTransitionEffectComponent(
      session.transition,
      visuals: visuals,
    );
    _presentedEraRevision = session.era.revision;
    await addAll([
      track,
      player,
      shiftEffect,
      transitionEffect,
      powerUpEffect,
      BrokenTimelineComponent(
        session,
        reducedMotion: settings.reducedCameraShake,
        visuals: visuals,
      ),
    ]);
    player.syncLayout(size);
  }

  void handleSwipe(SwipeDirection direction) {
    if (!isLoaded || session.state != RunState.playing) return;
    final before = movement.state;
    switch (direction) {
      case SwipeDirection.left:
        movement.moveLeft();
      case SwipeDirection.right:
        movement.moveRight();
      case SwipeDirection.up:
        movement.jump();
      case SwipeDirection.down:
        movement.slide();
    }
    if (movement.state != before) {
      if (direction == SwipeDirection.up) feedback.cue(AudioCue.jump);
      if (direction == SwipeDirection.down) feedback.cue(AudioCue.slide);
    }
  }

  bool requestTimeShift() {
    if (!isLoaded) return false;
    final accepted = session.requestTimeShift();
    _publishState();
    return accepted;
  }

  void setPaused(bool paused) {
    paused ? session.pause() : session.resume();
    gameFeedback.sync();
    _publishState();
  }

  void runAgain() => _reset(menu: false);
  void goHome() => _reset(menu: true);

  /// Internal debug/config entry point. Selection always starts a clean run.
  void selectEra(EraType era) {
    if (!isLoaded) return;
    session.era.select(era);
    _reset(menu: false);
  }

  void _reset({required bool menu}) {
    if (!isLoaded) return;
    session.reset(menu: menu);
    gameFeedback.reset();
    gameFeedback.sync();
    visualZoom = 1;
    cameraRig.reset();
    _feltShifts = _feltPortals = _feltRewinds = _feltPowers = 0;
    atmosphere.reset();
    _presentedRewindRevision = 0;
    powerUpPickupLayer.clear();
    obstacleLayer.clear();
    collectibleLayer.clear();
    energyPickupLayer.clear();
    portalLayer.clear();
    _presentedPortalEntries = 0;
    track.timeline = session.timeline.state;
    environment.reset();
    _presentedEraRevision = session.era.revision;
    track.resetPhase();
    player.resetVisual();
    // Process queued removals even while the engine is paused at Game Over.
    super.update(0);
    _publishState();
  }

  ChronoHud _chronoSnapshot() => ChronoHud(
    energy: session.energy.value,
    maximum: session.energy.config.maximum,
    timeline: session.timeline.state,
    status: session.timeShift.status,
    cooldownProgress: (session.timeShift.cooldownProgress * 100).round() / 100,
    cooldownRemaining: (session.timeShift.cooldownRemaining * 10).ceil() / 10,
    effectStrength: (session.timeShift.effectStrength * 20).round() / 20,
    playing: session.state == RunState.playing,
  );

  void _publishState() {
    final broken = session.broken.state;
    if (broken.phase != brokenState.value.phase ||
        broken.warningSeconds != brokenState.value.warningSeconds) {
      brokenState.value = broken;
    }
    final powers = session.powerUps.state;
    powerUpHud.value = PowerUpState(
      magnetRemaining: (powers.magnetRemaining * 10).ceil() / 10,
      boostRemaining: (powers.boostRemaining * 10).ceil() / 10,
      exitSafetyRemaining: (powers.exitSafetyRemaining * 10).ceil() / 10,
      rewindReady: powers.rewindReady,
      rewindsUsed: powers.rewindsUsed,
    );
    rewinding.value = session.rewind.effectRemaining > 0;
    final target = session.transition.target;
    final titleConfig = target == null ? null : EraCatalog.configFor(target);
    eraTitle.value = EraTitleState(
      titleConfig?.title ?? '',
      titleConfig?.subtitle ?? '',
      session.transition.titleOpacity,
    );
    chronoHud.value = _chronoSnapshot();
    eraState.value = session.era.current;
    hud.value = RunHud(
      session.distance.floor(),
      session.totalScore,
      session.collectedShards,
    );
    runState.value = session.state;
    if (session.state == RunState.playing ||
        session.state == RunState.transitioning) {
      if (paused) resumeEngine();
    } else if (!paused) {
      pauseEngine();
    }
  }

  @override
  void lifecycleStateChange(AppLifecycleState state) {
    super.lifecycleStateChange(state);
    if (state != AppLifecycleState.resumed) setPaused(true);
  }

  @override
  void update(double dt) {
    if ((session.state != RunState.playing &&
            session.state != RunState.transitioning) ||
        !dt.isFinite ||
        dt < 0) {
      return;
    }
    session.update(dt);
    gameFeedback.sync();
    _feel();
    cameraRig.settle(dt);
    if (isLoaded) {
      if (_presentedRewindRevision != session.rewind.revision) {
        obstacleLayer.clear();
        collectibleLayer.clear();
        energyPickupLayer.clear();
        powerUpPickupLayer.clear();
        portalLayer.clear();
        environment.reset();
        track.resetPhase();
        player.resetVisual();
        _presentedRewindRevision = session.rewind.revision;
      }
      if (_presentedPortalEntries != session.portals.entries) {
        powerUpPickupLayer.clear();
        obstacleLayer.clear();
        collectibleLayer.clear();
        energyPickupLayer.clear();
        portalLayer.clear();
        _presentedPortalEntries = session.portals.entries;
      }
      if (_presentedEraRevision != session.era.revision) {
        environment.reset();
        track.resetPhase();
        _presentedEraRevision = session.era.revision;
      }
      powerUpPickupLayer.sync(session.powerUpPickups.pickups);
      portalLayer.sync(session.portals.portal);
      environment.advance(session.lastTravel);
      environment.tick(session.lastGameplayTime);
      track.advance(session.lastTravel);
      cameraRig.update(session.lastGameplayTime, movement);
      atmosphere.update(session.lastGameplayTime, session.lastTravel);
      track.timeline = session.timeline.state;
      obstacleLayer.sync(session.obstacles);
      collectibleLayer.sync(session.collectibles, size);
      energyPickupLayer.sync(session.energyPickups.pickups);
    }
    final targetZoom =
        session.powerUps.boostActive && !settings.reducedCameraShake
        ? 1.025
        : 1.0;
    visualZoom +=
        (targetZoom - visualZoom) * (session.lastGameplayTime * 8).clamp(0, 1);
    super.update(session.lastGameplayTime);
    _publishState();
  }

  @override
  void renderTree(Canvas canvas) {
    final alternate = session.timeline.state == TimelineState.alternate;
    final look = Atmosphere.of(session.era.current, alternate: alternate);
    final viewport = Size(size.x, size.y);
    // Anything uncovered by the rolled camera reads as horizon haze.
    canvas.drawRect(Offset.zero & viewport, Paint()..color = look.fog);
    canvas.save();
    final pivot = Offset(size.x / 2, size.y * .62);
    canvas.translate(
      pivot.dx,
      pivot.dy + (cameraRig.dip + cameraRig.bob) * size.y,
    );
    canvas.translate(cameraRig.shakeX * size.x, cameraRig.shakeY * size.y);
    canvas.rotate(cameraRig.roll + cameraRig.shakeRoll);
    canvas.scale(visualZoom * cameraRig.overscan);
    canvas.translate(-pivot.dx, -pivot.dy);
    RenderView.atmosphere = look;
    RenderView.timelineHaze = alternate ? .14 : 0;
    RenderView.cameraLane = isLoaded ? cameraRig.lane : 0;
    try {
      super.renderTree(canvas);
      if (isLoaded) {
        atmosphere.paintWorld(canvas, viewport, session.era.current);
      }
    } finally {
      RenderView.reset();
    }
    canvas.restore();
    if (isLoaded) {
      atmosphere.paintScreen(
        canvas,
        viewport,
        session.era.current,
        speed: movement.runSpeed,
        boosting: session.powerUps.boostActive,
      );
    }
    challengeBanner.render(canvas, viewport);
  }

  @override
  void onDispose() {
    challengeBanner.dispose();
    session.rewind.reset();
    session.rewards.clear();
    session.events.listener = null;
    brokenState.dispose();
    powerUpHud.dispose();
    rewinding.dispose();
    runState.dispose();
    hud.dispose();
    chronoHud.dispose();
    eraState.dispose();
    eraTitle.dispose();
    super.onDispose();
  }
}
