import '../../models/era_config.dart';
import '../../models/era_type.dart';
import 'cyber_config.dart';
import 'modern_config.dart';
import 'prehistoric_config.dart';

class EraCatalog {
  static EraConfig configFor(EraType type) => switch (type) {
    EraType.prehistoric => prehistoricEra,
    EraType.modern => modernEra,
    EraType.cyber => cyberEra,
  };
  static EraType get configuredInitialEra => EraType.fromName(
    const String.fromEnvironment('TIME_SKIP_ERA', defaultValue: 'prehistoric'),
  );
}
