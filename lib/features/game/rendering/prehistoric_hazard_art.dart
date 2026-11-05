import 'dart:ui';
import 'package:flutter/services.dart';
import 'modern_city_art.dart' show CityAtlas;

abstract final class PrehistoricHazardArt {
  static Future<void>? _loading;
  static CityAtlas? atlas;
  static Future<void> load() => _loading ??= _load();
  static Future<void> _load() async {
    final data = await rootBundle.load(
      'assets/art/phase_d/prehistoric_hazards.png',
    );
    final codec = await instantiateImageCodec(data.buffer.asUint8List());
    final frame = await codec.getNextFrame();
    codec.dispose();
    atlas = await CityAtlas.load(frame.image);
  }
}
