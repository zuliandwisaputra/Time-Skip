import 'package:flutter/painting.dart';

enum CharacterTrail { dash, orbit, split, ember, star }

class CharacterConfig {
  const CharacterConfig({
    required this.id,
    required this.name,
    required this.description,
    required this.unlockCost,
    required this.accent,
    required this.trail,
  });
  final String id, name, description;
  final int unlockCost;
  final Color accent;
  final CharacterTrail trail;
}

class CharacterCatalog {
  const CharacterCatalog({this.characters = defaults});
  final List<CharacterConfig> characters;
  static const kai = CharacterConfig(
    id: 'kai',
    name: 'JULIAN',
    description: 'Run through history. Keep the timeline on track.',
    unlockCost: 0,
    accent: Color(0xFF67A8FF),
    trail: CharacterTrail.dash,
  );
  // Keep the legacy ID so existing Kai selections and unlocks stay valid.
  static const julian = kai;
  static const salsa = CharacterConfig(
    id: 'salsa',
    name: 'SALSA',
    description: 'Explore every era. Leave a brighter timeline.',
    unlockCost: 0,
    accent: Color(0xFFF45AC5),
    trail: CharacterTrail.orbit,
  );
  static const defaults = [
    kai,
    salsa,
    CharacterConfig(
      id: 'nova',
      name: 'NOVA',
      description: 'A spark beyond the horizon.',
      unlockCost: 2500,
      accent: Color(0xFF64EBF7),
      trail: CharacterTrail.orbit,
    ),
    CharacterConfig(
      id: 'zero',
      name: 'ZERO',
      description: 'Leave a trace between timelines.',
      unlockCost: 4000,
      accent: Color(0xFFB59BFF),
      trail: CharacterTrail.split,
    ),
    CharacterConfig(
      id: 'rex',
      name: 'REX',
      description: 'Run with the fire of the past.',
      unlockCost: 6000,
      accent: Color(0xFFFFA469),
      trail: CharacterTrail.ember,
    ),
    CharacterConfig(
      id: 'astra',
      name: 'ASTRA',
      description: 'Follow the light of tomorrow.',
      unlockCost: 10000,
      accent: Color(0xFFFFE9AA),
      trail: CharacterTrail.star,
    ),
  ];
  CharacterConfig? find(String id) {
    for (final c in characters) {
      if (c.id == id) return c;
    }
    return null;
  }

  CharacterConfig get initial => find('kai') ?? defaults.first;
}
