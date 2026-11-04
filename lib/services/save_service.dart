import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/player_progress.dart';
import '../models/character_config.dart';

abstract interface class SaveStorage {
  Future<String?> read();
  Future<void> write(String value);
}

/// Android uses the plugin's DataStore backend. One JSON value is the commit unit.
class PreferencesSaveStorage implements SaveStorage {
  PreferencesSaveStorage({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();
  final SharedPreferencesAsync _preferences;
  static const key = 'time_skip.player_progress';
  @override
  Future<String?> read() => _preferences.getString(key);
  @override
  Future<void> write(String value) => _preferences.setString(key, value);
}

class SaveService {
  SaveService(
    this.storage, {
    this.catalog = const CharacterCatalog(),
    void Function(String)? warning,
  }) : warning = warning ?? debugPrint;
  final SaveStorage storage;
  final CharacterCatalog catalog;
  final void Function(String) warning;
  Future<PlayerProgress> load() async {
    final raw = await storage
        .read(); // I/O failures must not overwrite a valid save with defaults.
    if (raw == null) return PlayerProgress();
    try {
      final data = jsonDecode(raw);
      if (data is! Map) {
        throw const FormatException('Expected a progress object');
      }
      final progress = PlayerProgress.fromJson(
        _migrate(data),
        catalog: catalog,
      );
      if (jsonEncode(progress.toJson()) != raw) {
        warning(
          'Time Skip: save normalized/migrated to schema ${PlayerProgress.saveVersion}.',
        );
      }
      return progress;
    } on FormatException {
      warning('Time Skip: unreadable save; using safe default progress.');
      return PlayerProgress();
    }
  }

  Map _migrate(Map data) {
    switch (data['saveVersion'] ?? 0) {
      case 0:
      case 1:
        return {...data, 'saveVersion': PlayerProgress.saveVersion};
      case PlayerProgress.saveVersion:
        return data;
      default:
        warning(
          'Time Skip: unsupported save version; recovering known valid fields.',
        );
        return data;
    }
  }

  Future<void> save(PlayerProgress progress) =>
      storage.write(jsonEncode(progress.toJson()));
}
