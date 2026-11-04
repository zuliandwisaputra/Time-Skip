import 'package:flutter/material.dart';

import '../models/chrono_hud.dart';
import '../models/run_result.dart';
import 'chrono_energy_bar.dart';
import 'format_run_number.dart';
import 'shard_counter.dart';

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
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xE0122035), Color(0xC0122035), Color(0x00122035)],
      ),
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 12, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'TIME SKIP',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 3,
                    ),
                  ),
                ),
              ),
              IconButton.filledTonal(
                tooltip: 'Pause',
                onPressed: onPause,
                icon: const Icon(Icons.pause_rounded),
              ),
            ],
          ),
          ValueListenableBuilder<RunHud>(
            valueListenable: values,
            builder: (context, value, _) => Row(
              children: [
                Expanded(
                  child: _Metric(
                    label: 'DISTANCE',
                    value: '${formatRunNumber(value.distance)} m',
                    metricKey: 'hud-distance',
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _Metric(
                    label: 'SCORE',
                    value: formatRunNumber(value.score),
                    metricKey: 'hud-score',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: ShardCounter(count: value.collectedShards)),
              ],
            ),
          ),
          if (chronoValues != null)
            ValueListenableBuilder<ChronoHud>(
              valueListenable: chronoValues!,
              builder: (context, value, _) => ChronoEnergyBar(value: value),
            ),
        ],
      ),
    ),
  );
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.label,
    required this.value,
    required this.metricKey,
  });
  final String label, value, metricKey;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(
          fontSize: 10,
          letterSpacing: 2,
          color: Color(0xFF8DA7BC),
        ),
      ),
      const SizedBox(height: 3),
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          value,
          key: ValueKey(metricKey),
          style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w700),
        ),
      ),
    ],
  );
}
