import '../models/chrono_energy_config.dart';

class ChronoEnergyManager {
  ChronoEnergyManager(this.config) : _value = config.initial;
  final ChronoEnergyConfig config;
  double _value;
  double get value => _value;
  bool get canShift => _value >= config.shiftCost;
  bool spendForShift() {
    if (!canShift) return false;
    _value = (_value - config.shiftCost).clamp(0, config.maximum);
    return true;
  }

  void restorePickup() =>
      _value = (_value + config.pickupRestore).clamp(0, config.maximum);
  void restore(double value) => _value = value.clamp(0, config.maximum);
  void reset() => _value = config.initial;
}
