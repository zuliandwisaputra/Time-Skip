import '../models/era_config.dart';
import '../models/era_obstacle.dart';
import '../models/era_type.dart';
import '../models/timeline_state.dart';
import '../world/era/era_catalog.dart';

/// Owns the selected map; TimelineManager independently owns A/B state.
class EraManager {
  EraManager({EraType initialEra = EraType.prehistoric})
    : _selected = initialEra,
      _current = initialEra;
  EraType _selected, _current;
  int revision = 0;
  EraType get current => _current;
  EraType get selected => _selected;
  EraConfig get config => EraCatalog.configFor(_current);
  List<EraObstacle> get obstaclePool => config.obstaclePool;
  EraPalette visualFor(TimelineState timeline) => config.palette(timeline);
  void select(EraType era) {
    _selected = era;
    reset();
  }

  /// Portal entry changes the current map without changing the restart default.
  void enter(EraType era) {
    _current = era;
    revision++;
  }

  void reset() {
    _current = _selected;
    revision++;
  }
}
