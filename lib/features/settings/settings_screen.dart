import 'package:flutter/material.dart';
import '../../models/game_settings.dart';
import '../home/menu_scaffold.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    required this.settings,
    required this.onChanged,
    required this.onReset,
    required this.onBack,
    required this.busy,
    this.error,
    super.key,
  });
  final GameSettings settings;
  final ValueChanged<GameSettings> onChanged;
  final VoidCallback onReset, onBack;
  final bool busy;
  final String? error;
  @override
  Widget build(BuildContext context) => MenuScaffold(
    title: 'SETTINGS',
    onBack: onBack,
    error: error,
    child: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _section('AUDIO'),
        _toggle(
          'Music',
          'music',
          settings.music,
          (v) => settings.copyWith(music: v),
        ),
        _toggle('SFX', 'sfx', settings.sfx, (v) => settings.copyWith(sfx: v)),
        _section('HAPTIC'),
        _toggle(
          'Vibration',
          'vibration',
          settings.vibration,
          (v) => settings.copyWith(vibration: v),
        ),
        _section('GRAPHICS'),
        DropdownButtonFormField<GraphicsQuality>(
          key: ValueKey('graphics-${settings.graphics.name}'),
          initialValue: settings.graphics,
          decoration: const InputDecoration(labelText: 'Quality'),
          items: [
            for (final q in GraphicsQuality.values)
              DropdownMenuItem(value: q, child: Text(q.name.toUpperCase())),
          ],
          onChanged: busy
              ? null
              : (q) {
                  if (q != null) onChanged(settings.copyWith(graphics: q));
                },
        ),
        _section('GAMEPLAY'),
        _toggle(
          'Reduced camera motion',
          'reduced-motion',
          settings.reducedCameraShake,
          (v) => settings.copyWith(reducedCameraShake: v),
        ),
        _section('DATA'),
        OutlinedButton(
          key: const ValueKey('reset-progress'),
          onPressed: busy
              ? null
              : () async {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('RESET ALL PROGRESS?'),
                      content: const Text(
                        'This will remove Chrono Shards, characters, records, statistics, missions and achievements.\n\nSettings will be kept.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('CANCEL'),
                        ),
                        FilledButton(
                          key: const ValueKey('confirm-reset'),
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('RESET'),
                        ),
                      ],
                    ),
                  );
                  if (confirmed == true) onReset();
                },
          child: const Text('RESET PROGRESS'),
        ),
        _section('ABOUT'),
        const ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('Time Skip'),
          subtitle: Text('Version 1.0.0 · Offline runner'),
        ),
      ],
    ),
  );
  Widget _section(String title) => Padding(
    padding: const EdgeInsets.only(top: 22, bottom: 8),
    child: Text(
      title,
      style: const TextStyle(
        color: Color(0xFF92A3BD),
        letterSpacing: 2,
        fontSize: 11,
      ),
    ),
  );
  Widget _toggle(
    String label,
    String key,
    bool value,
    GameSettings Function(bool) updated,
  ) => SwitchListTile(
    key: ValueKey(key),
    contentPadding: EdgeInsets.zero,
    title: Text(label),
    value: value,
    onChanged: busy ? null : (v) => onChanged(updated(v)),
  );
}
