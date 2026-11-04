import 'package:flutter/material.dart';
import '../game/presentation/format_run_number.dart';
import 'objective_models.dart';

class ObjectiveCard extends StatelessWidget {
  const ObjectiveCard({
    required this.title,
    required this.description,
    required this.progress,
    required this.target,
    required this.reward,
    required this.onClaim,
    required this.busy,
    this.category,
    super.key,
  });
  final String title, description;
  final String? category;
  final ObjectiveProgress progress;
  final double target;
  final int reward;
  final VoidCallback onClaim;
  final bool busy;
  @override
  Widget build(BuildContext context) {
    final completed = progress.complete(target);
    final status = progress.claimed
        ? 'CLAIMED'
        : completed
        ? 'COMPLETED'
        : 'ACTIVE';
    return Card(
      color: completed ? const Color(0xFF20394A) : const Color(0xFF17243A),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: completed ? const Color(0xFF6CE3D1) : const Color(0xFF31445E),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  progress.claimed
                      ? Icons.verified_rounded
                      : completed
                      ? Icons.emoji_events_rounded
                      : Icons.lock_outline_rounded,
                  color: Color(0xFF6CE3D1),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            if (category != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  category!,
                  style: const TextStyle(
                    fontSize: 10,
                    color: Color(0xFF92A3BD),
                  ),
                ),
              ),
            const SizedBox(height: 8),
            Text(description),
            const SizedBox(height: 12),
            TweenAnimationBuilder<double>(
              tween: Tween(end: (progress.value / target).clamp(0, 1)),
              duration: const Duration(milliseconds: 250),
              builder: (context, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 7,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${formatRunNumber(progress.value.floor())} / ${formatRunNumber(target.ceil())}',
            ),
            const SizedBox(height: 8),
            Text(
              '◇ ${formatRunNumber(reward)} SHARDS · $status',
              style: const TextStyle(fontSize: 11),
            ),
            if (progress.claimed)
              TweenAnimationBuilder<double>(
                tween: Tween(begin: .8, end: 1),
                duration: const Duration(milliseconds: 240),
                builder: (context, scale, _) => Transform.scale(
                  scale: scale,
                  child: const Align(
                    alignment: Alignment.centerRight,
                    child: Icon(
                      Icons.check_circle_rounded,
                      color: Color(0xFF6CE3D1),
                      semanticLabel: 'Reward claimed',
                    ),
                  ),
                ),
              ),
            if (completed && !progress.claimed)
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  onPressed: busy ? null : onClaim,
                  child: const Text('CLAIM'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
