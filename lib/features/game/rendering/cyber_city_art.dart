import 'dart:ui';
import 'package:flutter/services.dart';
import 'modern_city_art.dart' show CityAtlas;

/// Bounded shared city asset cache: preloaded before gameplay, never on a portal.
abstract final class CyberCityArt {
  static Future<void>? _loading;
  static Image? skyline, surface;
  static CityAtlas? props, hazards;
  static bool get ready => props != null && hazards != null;
  static Future<void> load() => _loading ??= _load();
  static Future<Image> _image(String name) async {
    final data = await rootBundle.load('assets/art/phase_c/$name.png');
    // Far scenery and fine surface do not need native source resolution on a
    // portrait canvas. Keep the sprite atlases full-size for near-field detail.
    final codec = await instantiateImageCodec(
      data.buffer.asUint8List(),
      targetWidth: name == 'cyber_surface'
          ? 768
          : name == 'cyber_skyline'
          ? 1024
          : null,
    );
    final frame = await codec.getNextFrame();
    codec.dispose();
    return frame.image;
  }

  static Future<void> _load() async {
    final images = await Future.wait([
      _image('cyber_skyline'),
      _image('cyber_surface'),
      _image('cyber_props'),
      _image('cyber_hazards'),
    ]);
    skyline = images[0];
    surface = images[1];
    final atlases = await Future.wait([
      CityAtlas.load(images[2]),
      CityAtlas.load(images[3]),
    ]);
    props = atlases[0];
    hazards = atlases[1];
  }
}
