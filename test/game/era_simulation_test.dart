import 'package:flutter_test/flutter_test.dart';
import 'package:time_skip/features/game/models/era_type.dart';
import 'time_shift_stress_test.dart' show stress;

void main() {
  for (final era in EraType.values) {
    test(
      '$era deterministic at 30/60/120 FPS with 900 shifts and bounded objects',
      () {
        final results = [
          for (final fps in [30, 60, 120]) stress(fps, initialEra: era),
        ];
        for (final result in results.skip(1)) {
          expect(result.distance, closeTo(results.first.distance, 1e-7));
          expect(result.shifts, results.first.shifts);
          expect(result.shards, results.first.shards);
          expect(result.energy, results.first.energy);
          expect(result.peakGroups, results.first.peakGroups);
          expect(result.peakShards, results.first.peakShards);
          expect(result.peakEnergy, results.first.peakEnergy);
        }
        for (var i = 0; i < results.length; i++) {
          // ignore: avoid_print
          print('Era ${era.name} ${[30, 60, 120][i]} FPS: ${results[i]}');
        }
      },
    );
  }
}
