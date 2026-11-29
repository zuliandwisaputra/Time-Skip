import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/features/game/models/era_type.dart';
import 'package:time_skip/features/game/models/movement_config.dart';
import 'package:time_skip/features/game/rendering/character_art.dart';
import 'package:time_skip/features/game/rendering/mesh_builder.dart';
import 'package:time_skip/features/game/rendering/runner_motion_art.dart';
import 'package:time_skip/features/game/rendering/scenery_field.dart';
import 'package:time_skip/features/game/systems/runner_movement.dart';
import 'package:time_skip/features/game/world/camera_rig.dart';
import 'package:time_skip/features/game/world/render_view.dart';
import 'package:time_skip/features/game/world/runner_projection.dart';

void main() {
  test('road projects continuously to the vanishing point', () {
    final p = RunnerProjection(const Size(390, 844));
    var previous = p.projectAhead(1, 0).dy;
    for (final z in const <double>[10, 55, 120, 400, 1200, 2400]) {
      final y = p.projectAhead(1, z).dy;
      expect(y, lessThan(previous));
      expect(y, greaterThan(p.horizon));
      previous = y;
    }
    expect(p.projectAhead(1, 2400).dy - p.horizon, lessThan(4));
    expect(p.distanceForScreenY(p.projectAhead(1, 80).dy), closeTo(80, 1e-6));
    // Layout outside rendering is camera-free and identical to the old API.
    expect(
      p.projectAhead(1, 30).dx,
      p.project(1, RunnerProjection.depthFor(30)).dx,
    );
    expect(RenderView.cameraLane, 0);
  });

  test('fog is monotonic, clear near the runner and opaque at the horizon', () {
    for (final era in EraType.values) {
      for (final alternate in [false, true]) {
        final a = Atmosphere.of(era, alternate: alternate);
        expect(a.fogAt(0), 0);
        var last = 0.0;
        for (var z = 0.0; z < 3000; z += 25) {
          final f = a.fogAt(z);
          expect(f, greaterThanOrEqualTo(last));
          last = f;
        }
        expect(a.fogAt(2400), greaterThan(.99));
      }
    }
  });

  test('scenery is world-anchored and deterministic', () {
    final a = SceneryField(EraType.prehistoric)..advance(300);
    final b = SceneryField(EraType.prehistoric)..advance(300);
    a.collect();
    b.collect();
    final first = [
      for (final s in a.visible) (s.distance, s.lateral, s.sprite),
    ];
    expect([
      for (final s in b.visible) (s.distance, s.lateral, s.sprite),
    ], first);
    // Static decorations approach at exactly the travelled distance.
    final tracked = a.visible.firstWhere(
      (s) => s.distance > 40 && s.distance < 80 && s.lateral.abs() < 12,
    );
    // Instances are pooled, so copy the values before collecting again.
    final key = (tracked.lateral, tracked.sprite, tracked.width);
    final before = tracked.distance;
    a
      ..advance(7.5)
      ..collect();
    expect(
      a.visible.any(
        (s) =>
            (s.lateral, s.sprite, s.width) == key &&
            (s.distance - (before - 7.5)).abs() < 1e-9,
      ),
      isTrue,
    );
  });

  test('roadside props never intrude into the running lanes', () {
    for (final era in EraType.values) {
      final field = SceneryField(era);
      for (var travel = 0.0; travel < 1500; travel += 97) {
        field
          ..travel = travel
          ..collect();
        for (final s in field.visible) {
          if (s.lateral == 0 || s.height > 0) continue; // bridges, fliers
          // The same sprite may serve several rows; allow the largest
          // declared canopy overhang among them.
          double? overhang;
          for (final row in SceneryLayout.of(era).rows) {
            for (final item in row.items) {
              if (item.sprite == s.sprite && item.sheet == s.sheet) {
                overhang = math.max(overhang ?? 0, item.overhang);
              }
            }
          }
          if (overhang == null) continue; // wandering fauna keep their own band
          final inner = s.lateral.abs() - s.width / 2;
          expect(
            inner,
            greaterThanOrEqualTo(3 - overhang * s.width - 1e-9),
            reason: '${era.name} sprite ${s.sprite}',
          );
        }
      }
    }
  });

  test('camera follows lane changes and settles back on the centre', () {
    final movement = RunnerMovement(const MovementConfig());
    final rig = CameraRig();
    movement.moveLeft();
    for (var i = 0; i < 60; i++) {
      movement.update(1 / 60);
      rig.update(1 / 60, movement);
    }
    expect(rig.lane, closeTo(-.58, .01));
    movement.moveRight();
    for (var i = 0; i < 240; i++) {
      movement.update(1 / 60);
      rig.update(1 / 60, movement);
    }
    expect(rig.lane, 0);
    expect(CameraRig(reducedMotion: true).bob, 0);
  });

  test('runner motion atlas frames share one scale and stay in bounds', () {
    for (final id in ['kai', 'salsa']) {
      for (var frame = 0; frame <= RunnerMotionArt.slide; frame++) {
        final source = RunnerMotionArt.source(id, frame);
        expect(source.size, const Size(313, 313));
        expect(source.right, lessThanOrEqualTo(313 * 6));
        expect(source.bottom, lessThanOrEqualTo(313 * 6));
      }
      expect(
        RunnerMotionArt.groundLine(id, RunnerMotionArt.slide),
        lessThan(RunnerMotionArt.baseline),
      );
    }
  });

  test('textured meshes never use the dst vertex blend (Impeller abort)', () {
    // drawVertices(image shader, no vertex colours, BlendMode.dst) aborts the
    // Android process under Impeller with bad_function_call.
    for (final colors in [false, true]) {
      expect(
        MeshBuilder.blendFor(hasColors: colors, hasShader: true),
        BlendMode.srcOver,
      );
    }
    expect(
      MeshBuilder.blendFor(hasColors: true, hasShader: false),
      BlendMode.dst,
    );
  });

  test(
    'trauma shake stacks, decays to rest in real time, respects reduce motion',
    () {
      // game-feel skill check: fire twice 30 ms apart, then confirm it settles.
      final rig = CameraRig()
        ..addTrauma(FeelTier.medium.trauma)
        ..settle(.03)
        ..addTrauma(FeelTier.medium.trauma);
      expect(rig.trauma, greaterThan(FeelTier.medium.trauma));
      expect(rig.trauma, lessThanOrEqualTo(1));
      rig.settle(.1);
      expect(rig.shakeX.abs() + rig.shakeY.abs(), greaterThan(0));
      for (var i = 0; i < 60; i++) {
        rig.settle(1 / 60);
      }
      expect(rig.trauma, 0);
      expect(rig.shakeX, 0);
      expect(rig.shakeRoll, 0);
      final calm = CameraRig(reducedMotion: true)
        ..addTrauma(1)
        ..settle(.05);
      expect(calm.shakeX, 0);
      expect(calm.shakeY, 0);
    },
  );

  test('derived runners reuse their seed baselines', () {
    for (final id in CharacterArt.seeds.keys) {
      expect(
        RunnerMotionArt.groundLine(id, RunnerMotionArt.slide),
        RunnerMotionArt.groundLine(
          CharacterArt.seedOf(id),
          RunnerMotionArt.slide,
        ),
      );
      expect(RunnerMotionArt.source(id, 13).top, 313 * 2);
      expect(CharacterArt.frontSource(id), isNotNull);
    }
    expect(CharacterArt.frontSource('kai'), isNull);
  });
}
