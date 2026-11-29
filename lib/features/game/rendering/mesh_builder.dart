import 'dart:typed_data';
import 'dart:ui';

/// Reusable triangle buffers for per-frame perspective meshes.
///
/// Typed arrays grow once and are reused, so a frame allocates only the
/// short-lived [Vertices] handle that is disposed right after drawing.
class MeshBuilder {
  Float32List _positions = Float32List(512);
  Float32List _uvs = Float32List(512);
  Int32List _colors = Int32List(256);
  Uint16List _indices = Uint16List(768);
  int _vertexCount = 0, _indexCount = 0;
  bool _hasUv = false, _hasColor = false;

  int get vertexCount => _vertexCount;
  bool get isEmpty => _indexCount == 0;

  void clear() {
    _vertexCount = 0;
    _indexCount = 0;
    _hasUv = false;
    _hasColor = false;
  }

  int vertex(Offset position, {Offset? uv, Color? color}) {
    final i = _vertexCount;
    if ((i + 1) * 2 > _positions.length) {
      _positions = _grow(_positions);
      _uvs = _grow(_uvs);
    }
    if (i + 1 > _colors.length) {
      final next = Int32List(_colors.length * 2)..setAll(0, _colors);
      _colors = next;
    }
    _positions[i * 2] = position.dx;
    _positions[i * 2 + 1] = position.dy;
    if (uv != null) {
      _hasUv = true;
      _uvs[i * 2] = uv.dx;
      _uvs[i * 2 + 1] = uv.dy;
    }
    if (color != null) {
      _hasColor = true;
      _colors[i] = color.toARGB32();
    }
    _vertexCount++;
    return i;
  }

  void triangle(int a, int b, int c) {
    if (_indexCount + 3 > _indices.length) {
      final next = Uint16List(_indices.length * 2)..setAll(0, _indices);
      _indices = next;
    }
    _indices[_indexCount++] = a;
    _indices[_indexCount++] = b;
    _indices[_indexCount++] = c;
  }

  /// Quad from four vertex ids in order: near-left, near-right, far-right, far-left.
  void quad(int a, int b, int c, int d) {
    triangle(a, b, c);
    triangle(a, c, d);
  }

  /// Adds a filled quad by corner positions with one flat colour per edge.
  void colorQuad(
    Offset nearLeft,
    Offset nearRight,
    Offset farRight,
    Offset farLeft,
    Color near,
    Color far,
  ) {
    final a = vertex(nearLeft, color: near), b = vertex(nearRight, color: near);
    final c = vertex(farRight, color: far), d = vertex(farLeft, color: far);
    quad(a, b, c, d);
  }

  /// Colour-only meshes draw their vertex colours (`BlendMode.dst`); textured
  /// meshes draw the paint's shader (`BlendMode.srcOver`).
  ///
  /// Never pass `dst` for a textured mesh without vertex colours: Impeller,
  /// the GPU renderer used on Android, aborts the process on that combination
  /// (`bad_function_call`), while the software renderer in tests accepts it.
  void draw(Canvas canvas, Paint paint) {
    if (_indexCount == 0) return;
    final blend = blendFor(
      hasColors: _hasColor,
      hasShader: paint.shader != null,
    );
    final vertices = Vertices.raw(
      VertexMode.triangles,
      Float32List.sublistView(_positions, 0, _vertexCount * 2),
      textureCoordinates: _hasUv
          ? Float32List.sublistView(_uvs, 0, _vertexCount * 2)
          : null,
      colors: _hasColor
          ? Int32List.sublistView(_colors, 0, _vertexCount)
          : null,
      indices: Uint16List.sublistView(_indices, 0, _indexCount),
    );
    canvas.drawVertices(vertices, blend, paint);
    vertices.dispose();
  }

  /// The only vertex blend modes this game uses on device.
  static BlendMode blendFor({
    required bool hasColors,
    required bool hasShader,
  }) => hasColors && !hasShader ? BlendMode.dst : BlendMode.srcOver;

  static Float32List _grow(Float32List list) =>
      Float32List(list.length * 2)..setAll(0, list);
}
