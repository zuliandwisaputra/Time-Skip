import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:flutter/painting.dart';
import 'character_art.dart';
import 'scenery_field.dart';

/// Four bounded atlases shared by menu/game. Retained for the application lifetime.
/// No images are decoded in update/render or on portal/rewind.
abstract final class PhaseAArt {
  static Future<void>? _loading;
  static ui.Image? runners, props, dirt, distance;
  static final List<Rect> _propBounds = [];
  static final List<Rect> _runnerBounds = [];

  /// Prop atlas for world scenery (same retained image, measured bounds).
  static SpriteSheet? _propSheet;
  static SpriteSheet? get propSheet =>
      ready ? _propSheet ??= SpriteSheet(props!, _propBounds) : null;
  static bool get ready =>
      runners != null && _propBounds.length == 8 && _runnerBounds.length == 16;
  static Future<void> load() => _loading ??= _load();
  static Future<ui.Image> _image(String name) async {
    final data = await rootBundle.load('assets/art/phase_a/$name.png');
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final frame = await codec.getNextFrame();
    codec.dispose();
    return frame.image;
  }

  static Future<void> _load() async {
    final images = await Future.wait([
      _image('runners'),
      _image('prehistoric_props'),
      _image('dirt'),
      _image('prehistoric_distance'),
    ]);
    runners = images[0];
    props = images[1];
    dirt = images[2];
    distance = images[3];
    // Atlas metadata is measured once, leaving the source artwork unmodified.
    _propBounds.addAll(await _bounds(props!, 4, 2));
    _runnerBounds.addAll(await _bounds(runners!, 4, 4));
  }

  static Future<List<Rect>> _bounds(
    ui.Image image,
    int columns,
    int rows,
  ) async {
    final result = <Rect>[];
    final bytes = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    for (var index = 0; index < columns * rows; index++) {
      final cell = cellRect(image, index, columns, rows);
      var left = cell.right.floor(), top = cell.bottom.floor();
      var right = cell.left.ceil(), bottom = cell.top.ceil();
      for (var y = cell.top.ceil(); y < cell.bottom.floor(); y++) {
        for (var x = cell.left.ceil(); x < cell.right.floor(); x++) {
          if (bytes.getUint8((y * image.width + x) * 4 + 3) > 180) {
            if (x < left) left = x;
            if (x > right) right = x;
            if (y < top) top = y;
            if (y > bottom) bottom = y;
          }
        }
      }
      result.add(
        right > left && bottom > top
            ? Rect.fromLTRB(
                left.toDouble(),
                top.toDouble(),
                right + 1,
                bottom + 1,
              )
            : cell,
      );
    }
    return result;
  }

  static Rect cellRect(ui.Image image, int index, int columns, int rows) =>
      Rect.fromLTWH(
        (index % columns) * image.width / columns,
        (index ~/ columns) * image.height / rows,
        image.width / columns,
        image.height / rows,
      );
  static final Paint _paint = Paint()..filterQuality = FilterQuality.medium;

  /// Draws a menu or gameplay pose. Runners derived from a seed (NOVA, ZERO,
  /// REX, ASTRA) reuse the seed's measured bounds inside their own front atlas.
  static void character(
    ui.Canvas canvas,
    Rect target,
    String id,
    int frame, {
    double opacity = 1,
  }) {
    if (!ready) return;
    final seed = CharacterArt.seedOf(id);
    final index = frame + (seed == 'salsa' ? 8 : 0);
    var image = runners!;
    var source = _runnerBounds[index];
    if (CharacterArt.isDerived(id)) {
      final fronts = CharacterArt.fronts;
      final cell = CharacterArt.frontSource(id);
      if (fronts == null || cell == null || frame != 7) return;
      final pitch = image.width / 4;
      final origin = Offset(
        ((index % 4) * pitch).roundToDouble(),
        ((index ~/ 4) * pitch).roundToDouble(),
      );
      image = fronts;
      source = source.shift(cell.topLeft - origin);
    }
    final fitted = applyBoxFit(
      BoxFit.contain,
      source.size,
      target.size,
    ).destination;
    final aligned = Rect.fromLTWH(
      target.center.dx - fitted.width / 2,
      target.bottom - fitted.height,
      fitted.width,
      fitted.height,
    );
    canvas.drawImageRect(
      image,
      source,
      aligned,
      opacity == 1
          ? _paint
          : (Paint()
              ..filterQuality = FilterQuality.medium
              ..color = Color.fromRGBO(255, 255, 255, opacity)),
    );
  }

  static void prop(
    ui.Canvas canvas,
    int index,
    Offset feet,
    double width, {
    double? height,
    double opacity = 1,
  }) {
    if (!ready) return;
    final source = _propBounds[index];
    final h = height ?? width * source.height / source.width;
    canvas.drawImageRect(
      props!,
      source,
      Rect.fromLTWH(feet.dx - width / 2, feet.dy - h, width, h),
      Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Color.fromRGBO(255, 255, 255, opacity),
    );
  }
}
