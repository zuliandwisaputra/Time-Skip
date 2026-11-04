import 'package:flutter/material.dart';
import '../../models/player_progress.dart';
import '../home/menu_scaffold.dart';
import '../game/presentation/format_run_number.dart';

class PlayerStatsScreen extends StatelessWidget {
  const PlayerStatsScreen({
    required this.progress,
    required this.onBack,
    super.key,
  });
  final PlayerProgress progress;
  final VoidCallback onBack;
  @override
  Widget build(BuildContext context) {
    final rows = <String, String>{
      'BEST DISTANCE': '${formatRunNumber(progress.bestDistance.floor())} m',
      'BEST SCORE': formatRunNumber(progress.bestScore),
      'TOTAL RUNS': formatRunNumber(progress.totalRuns),
      'TOTAL DISTANCE': '${formatRunNumber(progress.totalDistance.floor())} m',
      'TOTAL SHARDS': formatRunNumber(progress.totalShardsCollected),
      'TIME SHIFTS': formatRunNumber(progress.totalTimeShifts),
      'PORTALS ENTERED': formatRunNumber(progress.totalPortalsEntered),
      'BROKEN TIMELINE ENTRIES': formatRunNumber(
        progress.totalBrokenTimelineEntries,
      ),
      'BEST BROKEN DISTANCE':
          '${formatRunNumber(progress.bestBrokenTimelineDistance.floor())} m',
      'TOTAL BROKEN DISTANCE':
          '${formatRunNumber(progress.totalBrokenTimelineDistance.floor())} m',
      'REWINDS USED': formatRunNumber(progress.totalRewindsUsed),
    };
    return MenuScaffold(
      title: 'PLAYER STATS',
      onBack: onBack,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          for (final row in rows.entries)
            Card(
              color: const Color(0xFF17243A),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      row.key,
                      style: const TextStyle(
                        fontSize: 11,
                        letterSpacing: 1.5,
                        color: Color(0xFF92A3BD),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      row.value,
                      key: ValueKey('stat-${row.key}'),
                      style: const TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
