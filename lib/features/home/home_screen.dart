import 'package:flutter/material.dart';
import '../../models/character_config.dart';
import '../../models/player_progress.dart';
import '../characters/character_preview.dart';
import '../game/presentation/format_run_number.dart';
import 'menu_scaffold.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    required this.progress,
    required this.character,
    required this.onRun,
    required this.onCharacters,
    required this.onStats,
    required this.onSettings,
    this.onMissions,
    this.onAchievements,
    required this.busy,
    this.error,
    super.key,
  });
  final PlayerProgress progress;
  final CharacterConfig character;
  final VoidCallback onRun, onCharacters, onStats, onSettings;
  final VoidCallback? onMissions, onAchievements;
  final bool busy;
  final String? error;
  @override
  Widget build(BuildContext context) => MenuScaffold(
    title: 'TIME SKIP',
    error: error,
    child: ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      children: [
        const Text(
          'RUN THROUGH TIME',
          style: TextStyle(
            color: Color(0xFF92A3BD),
            fontSize: 11,
            letterSpacing: 3,
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            const Icon(
              Icons.diamond_outlined,
              color: Color(0xFF64EBF7),
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  formatRunNumber(progress.chronoShardWallet),
                  key: const ValueKey('wallet'),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            const Text(
              'CHRONO SHARDS',
              style: TextStyle(fontSize: 10, color: Color(0xFF92A3BD)),
            ),
          ],
        ),
        CharacterPreview(
          character: character,
          motion: !progress.settings.reducedCameraShake,
        ),
        Text(
          character.name,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: character.accent,
            letterSpacing: 5,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: busy ? null : onRun,
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(58),
            backgroundColor: const Color(0xFF6CE3D1),
            foregroundColor: menuBackground,
          ),
          child: Text(
            busy ? 'PLEASE WAIT' : 'RUN',
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 19,
              letterSpacing: 3,
            ),
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: _record(
                'BEST DISTANCE',
                '${formatRunNumber(progress.bestDistance.floor())} m',
              ),
            ),
            Expanded(
              child: _record('BEST SCORE', formatRunNumber(progress.bestScore)),
            ),
          ],
        ),
        const SizedBox(height: 20),
        if (onMissions != null)
          _link('MISSIONS', Icons.flag_outlined, onMissions!),
        if (onAchievements != null)
          _link('ACHIEVEMENTS', Icons.emoji_events_outlined, onAchievements!),
        _link('CHARACTERS', Icons.person_outline_rounded, onCharacters),
        _link('PLAYER STATS', Icons.bar_chart_rounded, onStats),
        _link('SETTINGS', Icons.tune_rounded, onSettings),
      ],
    ),
  );
  Widget _record(String label, String value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(fontSize: 10, color: Color(0xFF92A3BD)),
      ),
      const SizedBox(height: 5),
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 20),
        ),
      ),
    ],
  );
  Widget _link(String label, IconData icon, VoidCallback action) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: OutlinedButton.icon(
      onPressed: busy ? null : action,
      icon: Icon(icon, size: 20),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        side: const BorderSide(color: Color(0xFF38506A)),
      ),
    ),
  );
}
