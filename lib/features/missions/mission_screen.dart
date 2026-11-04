import 'package:flutter/material.dart';
import '../home/menu_scaffold.dart';
import '../objectives/objective_card.dart';
import '../objectives/objective_models.dart';
import '../progression/progression_controller.dart';

class MissionScreen extends StatelessWidget {
  const MissionScreen({
    required this.controller,
    required this.onBack,
    required this.onClaim,
    super.key,
  });
  final ProgressionController controller;
  final VoidCallback onBack;
  final void Function(String, int) onClaim;
  @override
  Widget build(BuildContext context) {
    final state = controller.progress.objectives;
    return MenuScaffold(
      title: 'MISSIONS',
      onBack: onBack,
      error: controller.error,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Padding(
            padding: EdgeInsets.all(8),
            child: Text(
              '3 active objectives. Claimed missions rotate on your next run.',
            ),
          ),
          for (final m in state.missions)
            Builder(
              builder: (context) {
                final c = controller.missions.config(m.type);
                return ObjectiveCard(
                  title: c.title,
                  description: c.description,
                  progress: m.progress,
                  target: c.target,
                  reward: c.reward,
                  busy: controller.busy,
                  category: c.scope == ObjectiveScope.run
                      ? 'ROTATING · ONE RUN'
                      : 'LIFETIME · ACROSS RUNS',
                  onClaim: () => onClaim(m.instanceId, state.epoch),
                );
              },
            ),
        ],
      ),
    );
  }
}
