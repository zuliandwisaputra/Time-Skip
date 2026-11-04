import 'package:flutter/material.dart';
import '../progression/progression_controller.dart';
import '../home/menu_scaffold.dart';
import '../game/presentation/format_run_number.dart';
import 'character_preview.dart';

class CharactersScreen extends StatelessWidget {
  const CharactersScreen({
    required this.controller,
    required this.onBack,
    required this.onUnlock,
    required this.onSelect,
    super.key,
  });
  final ProgressionController controller;
  final VoidCallback onBack;
  final void Function(String) onUnlock, onSelect;
  @override
  Widget build(BuildContext context) => MenuScaffold(
    title: 'CHARACTERS',
    onBack: onBack,
    error: controller.error,
    child: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          '◇ ${formatRunNumber(controller.progress.chronoShardWallet)}',
          key: const ValueKey('character-wallet'),
          style: const TextStyle(color: Color(0xFF64EBF7), fontSize: 22),
        ),
        const SizedBox(height: 16),
        for (final c in controller.catalog.characters)
          Card(
            color: const Color(0xFF17243A),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  CharacterPreview(
                    character: c,
                    height: 168,
                    motion: !controller.progress.settings.reducedCameraShake,
                  ),
                  Text(
                    c.name,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 3,
                      color: c.accent,
                      fontSize: 20,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    c.description,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFFB6CADB),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (controller.progress.selectedCharacterId == c.id)
                    Text(
                      'SELECTED',
                      key: ValueKey('selected-${c.id}'),
                      style: TextStyle(
                        color: c.accent,
                        fontWeight: FontWeight.w800,
                      ),
                    )
                  else if (controller.progress.unlockedCharacterIds.contains(
                    c.id,
                  )) ...[
                    const Text('OWNED', style: TextStyle(fontSize: 10)),
                    OutlinedButton(
                      key: ValueKey('select-${c.id}'),
                      onPressed: controller.busy ? null : () => onSelect(c.id),
                      child: const Text('SELECT'),
                    ),
                  ] else ...[
                    Text('LOCKED · ◇ ${formatRunNumber(c.unlockCost)}'),
                    FilledButton(
                      key: ValueKey('unlock-${c.id}'),
                      onPressed:
                          controller.busy ||
                              controller.progress.chronoShardWallet <
                                  c.unlockCost
                          ? null
                          : () => onUnlock(c.id),
                      child: const Text('UNLOCK'),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    ),
  );
}
