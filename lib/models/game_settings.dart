enum GraphicsQuality { low, medium, high }

class GameSettings {
  const GameSettings({
    this.music = true,
    this.sfx = true,
    this.vibration = true,
    this.graphics = GraphicsQuality.medium,
    this.reducedCameraShake = false,
  });
  final bool music, sfx, vibration, reducedCameraShake;
  final GraphicsQuality graphics;
  GameSettings copyWith({
    bool? music,
    bool? sfx,
    bool? vibration,
    GraphicsQuality? graphics,
    bool? reducedCameraShake,
  }) => GameSettings(
    music: music ?? this.music,
    sfx: sfx ?? this.sfx,
    vibration: vibration ?? this.vibration,
    graphics: graphics ?? this.graphics,
    reducedCameraShake: reducedCameraShake ?? this.reducedCameraShake,
  );
  Map<String, Object> toJson() => {
    'music': music,
    'sfx': sfx,
    'vibration': vibration,
    'graphics': graphics.name,
    'reducedCameraShake': reducedCameraShake,
  };
  factory GameSettings.fromJson(Object? data) {
    final m = data is Map ? data : const {};
    bool flag(String key, bool fallback) =>
        m[key] is bool ? m[key] as bool : fallback;
    return GameSettings(
      music: flag('music', true),
      sfx: flag('sfx', true),
      vibration: flag('vibration', true),
      graphics: GraphicsQuality.values.firstWhere(
        (q) => q.name == m['graphics'],
        orElse: () => GraphicsQuality.medium,
      ),
      reducedCameraShake: flag('reducedCameraShake', false),
    );
  }
}
