import 'mission_config.dart';
import '../objectives/objective_models.dart';

class MissionProgress {
  const MissionProgress(this.instanceId, this.type, this.progress);
  final String instanceId;
  final MissionType type;
  final ObjectiveProgress progress;
  Map<String, Object> toJson() => {
    'id': instanceId,
    'type': type.name,
    'progress': progress.toJson(),
  };
}
