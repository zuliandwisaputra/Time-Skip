import 'package:time_skip/features/game/rendering/prehistoric_hazard_art.dart';
import 'package:time_skip/features/game/rendering/cyber_city_art.dart';
import 'package:time_skip/features/game/rendering/modern_city_art.dart';
import 'package:time_skip/features/game/rendering/world_art.dart';
import 'package:time_skip/features/game/rendering/character_art.dart';
import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/features/game/rendering/phase_a_art.dart';

/// Decode production atlases outside the widget test fake-async clock.
/// Tests still use the real assets and renderer; native audio remains injected.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await PhaseAArt.load();
  await ModernCityArt.load();
  await CyberCityArt.load();
  await PrehistoricHazardArt.load();
  await WorldArt.load();
  await CharacterArt.loadFronts();
  for (final id in CharacterArt.seeds.keys) {
    await CharacterArt.loadMotion(id, evictOthers: false);
  }
  await testMain();
}
