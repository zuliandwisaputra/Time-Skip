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
    name: 'KAI',
    description: 'The first step through time.',
    unlockCost: 0,
    accent: Color(0xFF67A8FF),
    trail: CharacterTrail.dash,
  );
  static const defaults = [
    kai,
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
