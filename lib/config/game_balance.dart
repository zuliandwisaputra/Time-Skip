import '../features/game/challenges/challenge_config.dart';
import '../features/game/models/movement_config.dart';
import '../features/game/models/runner_config.dart';
import '../features/game/models/chrono_energy_config.dart';
import '../features/game/models/collectible_config.dart';
import '../features/game/models/time_shift_config.dart';
import '../features/game/models/portal_config.dart';
import '../features/game/models/power_up_config.dart';
import '../features/game/models/broken_timeline_config.dart';
import '../features/missions/mission_config.dart';
import '../features/achievements/achievement_config.dart';
import '../models/character_config.dart';

/// Production tuning entry point. Defaults remain conservative until device playtests.
/// Underlying typed configs keep their validation and independent test overrides.
abstract final class GameBalance {
  static const challenges = ChallengeConfig(enabled: true);
  static const movement = MovementConfig();
  static const runner = RunnerConfig();
  static const energy = ChronoEnergyConfig();
  static const collectibles = CollectibleConfig(richPatterns: true);
  static const shift = TimeShiftConfig();
  static const portal = PortalConfig();
  static const powers = PowerUpConfig();
  static const broken = BrokenTimelineConfig();
  static const missions = MissionConfig.defaults;
  static const achievements = AchievementConfig.defaults;
  static const characters = CharacterCatalog.defaults;
}
