/// A map/environment containing both timelines; never changed by Time Shift.
enum EraType {
  prehistoric,
  modern,
  cyber;

  static EraType fromName(String name) => switch (name) {
    'modern' => modern,
    'cyber' => cyber,
    'prehistoric' => prehistoric,
    _ => throw ArgumentError.value(
      name,
      'era',
      'Use prehistoric, modern, or cyber',
    ),
  };
}
