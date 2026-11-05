import '../models/runner_config.dart';

enum DifficultyBand { easy, normal, hard, extreme, broken }

class DifficultyLevel {
  const DifficultyLevel(this.speed, this.spawnInterval, this.band);
  final double speed, spawnInterval;
  final DifficultyBand band;
}

class DifficultyManager {
  const DifficultyManager(this.config, this.initialSpeed);
  final RunnerConfig config;
  final double initialSpeed;

  DifficultyLevel at(double distance) {
    final t = (distance / config.hardDistance).clamp(0.0, 1.0);
    final curve = t * t * (3 - 2 * t);
    return DifficultyLevel(
      initialSpeed + (config.maxSpeed - initialSpeed) * curve,
      config.initialSpawnInterval +
          (config.minimumSpawnInterval - config.initialSpawnInterval) * curve,
      distance < config.normalDistance
          ? DifficultyBand.easy
          : distance < config.hardDistance
          ? DifficultyBand.normal
          : distance < 3000
          ? DifficultyBand.hard
          : distance < 5000
          ? DifficultyBand.extreme
          : DifficultyBand.broken,
    );
  }
}
