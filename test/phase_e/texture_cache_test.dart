import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/features/game/rendering/repeating_texture_paint.dart';
import 'package:time_skip/features/game/rendering/phase_a_art.dart';
import 'package:time_skip/features/game/rendering/modern_city_art.dart';
import 'package:time_skip/features/game/rendering/cyber_city_art.dart';

void main() {
  test('track cache reuses shader and safely replaces/disposes one slot', () {
    final cache = RepeatingTexturePaint();
    final paint = cache.forImage(PhaseAArt.dirt!),
        shader = cache.forImage(PhaseAArt.dirt!).shader;
    for (var i = 0; i < 1000; i++) {
      expect(identical(cache.forImage(PhaseAArt.dirt!), paint), true);
      expect(identical(paint.shader, shader), true);
    }
    cache.forImage(ModernCityArt.asphalt!);
    expect(identical(paint.shader, shader), false);
    cache.dispose();
    expect(paint.shader, isNull);
    expect(cache.forImage(CyberCityArt.surface!).shader, isNotNull);
    cache.dispose();
    cache.dispose();
  });
  test(
    'cached track shaders preserve exact raster output for all three original textures',
    () async {
      for (final image in [
        PhaseAArt.dirt!,
        ModernCityArt.asphalt!,
        CyberCityArt.surface!,
      ]) {
        final cache = RepeatingTexturePaint();
        final shader = ImageShader(
          image,
          TileMode.repeated,
          TileMode.repeated,
          RepeatingTexturePaint.identity,
        );
        final old = Paint()
          ..shader = shader
          ..filterQuality = FilterQuality.medium;
        Future<List<int>> pixels(Paint paint) async {
          final recorder = PictureRecorder();
          Canvas(recorder).drawRect(const Rect.fromLTWH(0, 0, 160, 160), paint);
          final picture = recorder.endRecording();
          final raster = await picture.toImage(160, 160);
          final data = await raster.toByteData();
          final bytes = data!.buffer.asUint8List().toList();
          raster.dispose();
          picture.dispose();
          return bytes;
        }

        expect(await pixels(cache.forImage(image)), await pixels(old));
        cache.dispose();
        shader.dispose();
      }
    },
  );
}
