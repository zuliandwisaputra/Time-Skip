import '../../../models/game_settings.dart';

/// Presentation budgets only. Never passed into collision, spawn or reward logic.
class VisualQuality {
  const VisualQuality({
    this.decorations = 8,
    this.particles = 6,
    this.parallax = 1,
    this.distortion = .6,
    this.reducedMotion = false,
  });
  factory VisualQuality.from(GameSettings settings) =>
      switch (settings.graphics) {
        GraphicsQuality.low => VisualQuality(
          decorations: 4,
          particles: 2,
          parallax: .45,
          distortion: .2,
          reducedMotion: settings.reducedCameraShake,
        ),
        GraphicsQuality.medium => VisualQuality(
          reducedMotion: settings.reducedCameraShake,
        ),
        GraphicsQuality.high => VisualQuality(
          decorations: 12,
          particles: 10,
          parallax: 1.15,
          distortion: 1,
          reducedMotion: settings.reducedCameraShake,
        ),
      };
  final int decorations, particles;
  final double parallax, distortion;
  final bool reducedMotion;
  double get motion => reducedMotion ? 0 : 1;
}
