import 'dart:typed_data';
import 'dart:ui';

/// One retained shader per track renderer, matching the application-lived atlas.
/// UVs still scroll in the mesh; the image and shader transform are invariant.
class RepeatingTexturePaint {
  final Paint _paint = Paint()..filterQuality = FilterQuality.medium;
  Image? _image;
  ImageShader? _shader;
  static final identity = Float64List.fromList([
    1,
    0,
    0,
    0,
    0,
    1,
    0,
    0,
    0,
    0,
    1,
    0,
    0,
    0,
    0,
    1,
  ]);

  Paint forImage(Image image) {
    if (!identical(image, _image)) {
      _paint.shader = null;
      _shader?.dispose();
      _image = image;
      _shader = ImageShader(
        image,
        TileMode.repeated,
        TileMode.repeated,
        identity,
      );
      _paint.shader = _shader;
    }
    return _paint;
  }

  void dispose() {
    _paint.shader = null;
    _shader?.dispose();
    _shader = null;
    _image = null;
  }
}
