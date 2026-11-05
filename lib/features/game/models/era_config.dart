import 'dart:ui';

import 'era_obstacle.dart';
import 'era_type.dart';
import 'obstacle_type.dart';
import 'timeline_state.dart';

enum SceneryStyle { jungle, city, neon }

enum TrackStyle { dirt, asphalt, energy }

class EraPalette {
  const EraPalette({
    required this.sky,
    required this.ground,
    required this.silhouette,
    required this.road,
    required this.accent,
    required this.marking,
    required this.flash,
    this.alternateDecor = false,
  });
  final Color sky, ground, silhouette, road, accent, marking, flash;
  final bool alternateDecor;
}

class EraBackgroundConfig {
  const EraBackgroundConfig(
    this.style, {
    this.farParallax = 0.018,
    this.midParallax = 0.07,
    this.roadsideSpacing = 12,
    this.roadsideCount = 8,
  });
  final SceneryStyle style;
  final double farParallax, midParallax, roadsideSpacing;
  final int roadsideCount;
}

class EraTrackConfig {
  const EraTrackConfig(
    this.style, {
    this.edgeWidth = 2,
    this.markingLength = 0.025,
  });
  final TrackStyle style;
  final double edgeWidth, markingLength;
}

class EraCollectibleAppearance {
  const EraCollectibleAppearance({
    required this.shardGlow,
    required this.energyGlow,
    this.glowScale = 2.3,
  });
  final Color shardGlow, energyGlow;
  final double glowScale;
}

/// Era ambience metadata; FeedbackDirector selects the bundled era music loop.
class EraAmbienceConfig {
  const EraAmbienceConfig(this.placeholderId);
  final String placeholderId;
}

class EraConfig {
  const EraConfig({
    required this.type,
    required this.displayName,
    required this.title,
    required this.subtitle,
    required this.background,
    required this.track,
    required this.obstaclePool,
    required this.patterns,
    required this.primary,
    required this.alternate,
    required this.collectibles,
    required this.ambience,
  });
  final EraType type;
  final String displayName, title, subtitle;
  String get id => type.name;
  final EraBackgroundConfig background;
  final EraTrackConfig track;
  final List<EraObstacle> obstaclePool;
  final List<EraSpawnPattern> patterns;
  final EraPalette primary, alternate;
  final EraCollectibleAppearance collectibles;
  final EraAmbienceConfig ambience;

  EraPalette palette(TimelineState timeline) =>
      timeline == TimelineState.primary ? primary : alternate;
  EraObstacle obstacleFor(ObstacleType behavior, int sequence) {
    final candidates = obstaclePool
        .where((o) => o.behavior == behavior)
        .toList();
    return candidates[sequence % candidates.length];
  }

  EraObstacle alternateFor(EraObstacle? source, ObstacleType behavior) {
    final candidates = obstaclePool
        .where((o) => o.behavior == behavior)
        .toList();
    if (source?.cyberKind case final kind?) {
      final matches = candidates.where((c) => c.cyberKind == kind.counterpart);
      if (matches.isNotEmpty) return matches.first;
    }
    final index = source == null ? -1 : candidates.indexOf(source);
    return candidates[(index + 1) % candidates.length];
  }
}
