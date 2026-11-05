import 'dart:ui';
import 'package:flutter/services.dart';

/// Bounded shared city asset cache: preloaded before gameplay, never on a portal.
abstract final class ModernCityArt {
  static Future<void>? _loading;
  static Image? skyline, asphalt;
  static CityAtlas? props, hazards;
  static bool get ready => props != null && hazards != null;
  static Future<void> load() => _loading ??= _load();
  static Future<Image> _image(String name) async {
    final data = await rootBundle.load('assets/art/phase_b/$name.png');
    // Far scenery and fine asphalt do not need native source resolution on a
    // portrait canvas. Keep the sprite atlases full-size for near-field detail.
    final codec = await instantiateImageCodec(
      data.buffer.asUint8List(),
      targetWidth: name == 'asphalt'
          ? 768
          : name == 'city_skyline'
          ? 1024
          : null,
    );
    final frame = await codec.getNextFrame();
    codec.dispose();
    return frame.image;
  }

  static Future<void> _load() async {
    final images = await Future.wait([
      _image('city_skyline'),
      _image('asphalt'),
      _image('city_props'),
      _image('city_hazards'),
    ]);
    skyline = images[0];
    asphalt = images[1];
    final atlases = await Future.wait([
      CityAtlas.load(images[2]),
      CityAtlas.load(images[3]),
    ]);
    props = atlases[0];
    hazards = atlases[1];
  }
}

class CityAtlas {
  CityAtlas._(this.image, this.bounds);
  final Image image;
  final List<Rect> bounds;
  static Future<CityAtlas> load(Image image) async {
    final bytes = (await image.toByteData(format: ImageByteFormat.rawRgba))!;
    final bounds = <Rect>[];
    for (var i = 0; i < 8; i++) {
      final x0 = (i % 4) * image.width ~/ 4, y0 = (i ~/ 4) * image.height ~/ 2;
      final x1 = x0 + image.width ~/ 4, y1 = y0 + image.height ~/ 2;
      var left = x1, top = y1, right = x0, bottom = y0;
      for (var y = y0; y < y1; y++) {
        for (var x = x0; x < x1; x++) {
          if (bytes.getUint8((y * image.width + x) * 4 + 3) > 180) {
            if (x < left) left = x;
            if (x > right) right = x;
            if (y < top) top = y;
            if (y > bottom) bottom = y;
          }
        }
      }
      bounds.add(
        Rect.fromLTRB(left.toDouble(), top.toDouble(), right + 1, bottom + 1),
      );
    }
    return CityAtlas._(image, bounds);
  }

  void paint(
    Canvas canvas,
    int index,
    Offset foot,
    double width, {
    double? height,
    bool alternate = false,
    double opacity = 1,
  }) {
    final source = bounds[index];
    final h = height ?? source.height / source.width * width;
    canvas.drawImageRect(
      image,
      source,
      Rect.fromLTWH(foot.dx - width / 2, foot.dy - h, width, h),
      Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Color.fromRGBO(255, 255, 255, opacity)
        ..colorFilter = alternate
            ? const ColorFilter.mode(Color(0x336C45DA), BlendMode.srcATop)
            : null,
    );
  }
}
