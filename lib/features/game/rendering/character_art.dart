import 'dart:ui' as ui;

import 'package:flutter/services.dart';

/// Art for the runners derived from the Julian and Salsa seeds
/// (`tools/build_character_skins.py`, brief in docs/art-direction-characters.md).
///
/// Each motion atlas has the seed's 6x3 layout. Only the selected runner's atlas
/// is decoded for a run; the four menu poses share one small atlas.
abstract final class CharacterArt {
  /// Derived runner -> the seed whose poses, proportions and baselines it shares.
  static const seeds = {
    'nova': 'salsa',
    'zero': 'kai',
    'rex': 'kai',
    'astra': 'salsa',
  };
  static const frontOrder = ['nova', 'zero', 'rex', 'astra'];
  static const cell = 313.0;

  static final Map<String, ui.Image> _motion = {};
  static final Map<String, Future<ui.Image>> _loading = {};
  static ui.Image? fronts;
  static Future<void>? _frontsLoading;

  static bool isDerived(String id) => seeds.containsKey(id);
  static String seedOf(String id) => seeds[id] ?? id;
  static ui.Image? motion(String id) => _motion[id];

  static Future<ui.Image> _decode(String path) async {
    final data = await rootBundle.load(path);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final frame = await codec.getNextFrame();
    codec.dispose();
    return frame.image;
  }

  /// Decodes [id]'s motion atlas once; other runners' atlases are released so a
  /// session never holds more than one derived atlas. Tests preload every atlas
  /// with [evictOthers] false, outside their fake-async clock.
  static Future<void> loadMotion(String id, {bool evictOthers = true}) async {
    if (!isDerived(id) || _motion.containsKey(id)) return;
    final image = await (_loading[id] ??= _decode(
      'assets/art/characters/${id}_motion.png',
    ));
    _loading.remove(id);
    if (evictOthers) {
      for (final other in _motion.keys.toList()) {
        _motion.remove(other)!.dispose();
      }
    }
    _motion[id] = image;
  }

  static Future<void> loadFronts() => _frontsLoading ??= () async {
    fronts = await _decode('assets/art/characters/fronts.png');
  }();

  /// Menu pose cell for [id], or null when [id] is not a derived runner.
  static ui.Rect? frontSource(String id) {
    final index = frontOrder.indexOf(id);
    if (index < 0) return null;
    return ui.Rect.fromLTWH(index * cell, 0, cell, cell);
  }
}
