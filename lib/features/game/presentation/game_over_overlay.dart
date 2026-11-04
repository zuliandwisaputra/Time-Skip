import '../../../models/player_progress.dart';
import 'package:flutter/material.dart';

import '../models/run_result.dart';
import 'format_run_number.dart';

class GameOverOverlay extends StatelessWidget {
  const GameOverOverlay({
    required this.result,
    required this.onRunAgain,
    required this.onHome,
    this.progress,
    this.newBest = false,
    this.saving = false,
    this.error,
    this.onRetry,
    super.key,
  });
  final RunResult result;
  final VoidCallback? onRunAgain, onHome, onRetry;
  final PlayerProgress? progress;
  final bool newBest, saving;
  final String? error;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xEB0B1120),
    child: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                "TIME'S UP",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 3,
                ),
              ),
              const SizedBox(height: 30),
              const Text(
                'DISTANCE',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF8DA7BC), letterSpacing: 2),
              ),
              Text(
                '${formatRunNumber(result.distance.floor())} m',
                key: const ValueKey('result-distance'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'SCORE',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF8DA7BC), letterSpacing: 2),
              ),
              Text(
                formatRunNumber(result.score),
                key: const ValueKey('result-score'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 25),
              ),
              const SizedBox(height: 6),
              Text(
                '+${formatRunNumber(result.shardBonus)} SHARD BONUS',
                key: const ValueKey('result-shard-bonus'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, color: Color(0xFF69ECFF)),
              ),
              const SizedBox(height: 18),
              const Text(
                'WALLET REWARD',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF8DA7BC), letterSpacing: 2),
              ),
              Text(
                '+${formatRunNumber(result.walletReward)}',
                key: const ValueKey('result-shards'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 25, color: Color(0xFF69ECFF)),
              ),
              if (result.brokenTimelineEntries > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'BROKEN TIMELINE\n+${formatRunNumber(result.brokenScoreBonus)} SCORE · +${formatRunNumber(result.brokenShardBonus)} SHARDS',
                    key: const ValueKey('result-broken-bonus'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFFDDB0FF),
                    ),
                  ),
                ),
              Text(
                'RUN SHARDS  ${formatRunNumber(result.collectedShards)}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, color: Color(0xFFB6CADB)),
              ),
              if (progress != null) ...[
                const SizedBox(height: 16),
                if (newBest)
                  const Text(
                    'NEW BEST!',
                    key: ValueKey('new-best'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFFFFE9AA),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                Text(
                  'BEST DISTANCE  ${formatRunNumber(progress!.bestDistance.floor())} m',
                  textAlign: TextAlign.center,
                ),
                Text(
                  'BEST SCORE  ${formatRunNumber(progress!.bestScore)}',
                  key: const ValueKey('result-best-score'),
                  textAlign: TextAlign.center,
                ),
                Text(
                  'WALLET  ◇ ${formatRunNumber(progress!.chronoShardWallet)}',
                  key: const ValueKey('result-wallet'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFF69ECFF)),
                ),
              ],
              if (saving)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text('SAVING REWARD…', textAlign: TextAlign.center),
                ),
              if (error != null) ...[
                Text(error!, textAlign: TextAlign.center),
                TextButton(onPressed: onRetry, child: const Text('RETRY')),
              ],
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: onRunAgain,
                icon: const Icon(Icons.replay_rounded),
                label: const Text('RUN AGAIN'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  backgroundColor: const Color(0xFF6CE3D1),
                  foregroundColor: const Color(0xFF10162D),
                ),
              ),
              const SizedBox(height: 10),
              TextButton(onPressed: onHome, child: const Text('HOME')),
            ],
          ),
        ),
      ),
    ),
  );
}
