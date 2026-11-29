import 'dart:ui' as ui;

import 'package:flutter/services.dart';

/// Ground materials and the dense runner motion atlas.
/// Decoded once before gameplay and retained for the application lifetime.
abstract final class WorldArt {
  static Future<void>? _loading;
  static ui.Image? jungleGround, cityGround, cyberGround, runners;
  static bool get ready => runners != null && cyberGround != null;
  static Future<void> load() => _loading ??= _load();

  static Future<ui.Image> _image(String name) async {
    final data = await rootBundle.load('assets/art/world/$name.png');
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final frame = await codec.getNextFrame();
    codec.dispose();
    return frame.image;
  }

  static Future<void> _load() async {
    final images = await Future.wait([
      _image('ground_jungle'),
      _image('ground_city'),
      _image('ground_cyber'),
      _image('runner_motion'),
    ]);
    jungleGround = images[0];
    cityGround = images[1];
    cyberGround = images[2];
    runners = images[3];
  }
}
