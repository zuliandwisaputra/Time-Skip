import 'package:flutter/material.dart';
import '../models/chrono_hud.dart';
import '../models/run_result.dart';
import 'chrono_energy_bar.dart';
import 'format_run_number.dart';
export 'format_run_number.dart';

class RunnerHud extends StatelessWidget {
  const RunnerHud({
    required this.values,
    required this.onPause,
    this.chronoValues,
    super.key,
  });
  final ValueNotifier<RunHud> values;
  final ValueNotifier<ChronoHud>? chronoValues;
  final VoidCallback? onPause;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(12, 6, 8, 8),
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xF014263A), Color(0xD014263A), Color(0x0014263A)],
      ),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ValueListenableBuilder<RunHud>(
          valueListenable: values,
          builder: (context, v, _) => Row(
            children: [
              Expanded(
                flex: 3,
                child: _metric(
                  Icons.route_rounded,
                  '${formatRunNumber(v.distance)} m',
                  'hud-distance',
                  'Distance',
                ),
              ),
              Expanded(
                flex: 3,
                child: _metric(
                  Icons.stars_rounded,
                  formatRunNumber(v.score),
                  'hud-score',
                  'Score',
                ),
              ),
              Expanded(
                flex: 2,
                child: _metric(
                  Icons.diamond_outlined,
                  formatRunNumber(v.collectedShards),
                  'hud-shards',
                  'Chrono Shards',
                  color: const Color(0xFF8AEFFF),
                ),
              ),
              IconButton(
                tooltip: 'Pause',
                onPressed: onPause,
                icon: const Icon(Icons.pause_rounded, size: 23),
                style: IconButton.styleFrom(
                  backgroundColor: const Color(0x883C5266),
                ),
              ),
            ],
          ),
        ),
        if (chronoValues != null)
          ValueListenableBuilder<ChronoHud>(
            valueListenable: chronoValues!,
            builder: (context, v, _) => ChronoEnergyBar(value: v),
          ),
      ],
    ),
  );
  Widget _metric(
    IconData icon,
    String text,
    String key,
    String label, {
    Color color = Colors.white,
  }) => Semantics(
    label: label,
    child: Padding(
      padding: const EdgeInsets.only(right: 6),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                text,
                key: ValueKey(key),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
