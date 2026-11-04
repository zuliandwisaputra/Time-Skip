import 'package:flutter/material.dart';
import '../home/menu_scaffold.dart';
import '../objectives/objective_card.dart';
import '../objectives/objective_models.dart';
import '../progression/progression_controller.dart';
import 'achievement_config.dart';

class AchievementScreen extends StatelessWidget {
  const AchievementScreen({
    required this.controller,
    required this.onBack,
    required this.onClaim,
    super.key,
  });
  final ProgressionController controller;
  final VoidCallback onBack;
  final void Function(AchievementType, int) onClaim;
  @override
  Widget build(BuildContext context) {
    final state = controller.progress.objectives;
    return MenuScaffold(
      title: 'ACHIEVEMENTS',
      onBack: onBack,
      error: controller.error,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final c in controller.achievements.configs)
            ObjectiveCard(
              title: c.title,
              description: c.description,
              progress: state.achievements[c.type] ?? const ObjectiveProgress(),
              target: c.target,
              reward: c.reward,
              busy: controller.busy,
              onClaim: () => onClaim(c.type, state.epoch),
            ),
        ],
      ),
    );
  }
}
