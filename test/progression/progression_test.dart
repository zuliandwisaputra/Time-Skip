import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:time_skip/models/character_config.dart';
import 'package:time_skip/models/game_settings.dart';
import 'package:time_skip/models/player_progress.dart';
import 'package:time_skip/services/save_service.dart';
import 'package:time_skip/features/progression/progression_controller.dart';
import 'package:time_skip/features/game/models/run_result.dart';
import 'package:time_skip/features/game/models/portal_config.dart';
import 'package:time_skip/features/game/models/power_up_type.dart';
import 'package:time_skip/features/game/models/run_state.dart';
import '../game/power_up_system_test.dart' show quiet, grant, tick, fatal;
import '../game/portal_system_test.dart' show enter, finish;
import 'test_storage.dart';

const earned = RunResult(
  distance: 2480.5,
  score: 29300,
  timeAlive: 120,
  collectedShards: 186,
  totalTimeShifts: 4,
  totalPortalsEntered: 2,
  totalRewindsUsed: 1,
);
Future<ProgressionController> loaded(SaveStorage store) async {
  final c = ProgressionController(SaveService(store, warning: (_) {}));
  await c.initialize();
  return c;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'safe defaults include Kai, empty progression, settings and schema 2',
    () async {
      final c = await loaded(MemoryStorage());
      final p = c.progress;
      expect(p.chronoShardWallet, 0);
      expect(p.bestScore, 0);
      expect(p.bestDistance, 0);
      expect(p.unlockedCharacterIds, {'kai', 'salsa'});
      expect(p.selectedCharacterId, 'kai');
      expect(p.tutorialCompleted, isFalse);
      expect(p.totalRuns, 0);
      expect(p.totalDistance, 0);
      expect(p.totalShardsCollected, 0);
      expect(p.settings.toJson(), {
        'music': true,
        'sfx': true,
        'vibration': true,
        'graphics': 'medium',
        'reducedCameraShake': false,
      });
      expect(p.toJson()['saveVersion'], 2);
    },
  );
  test(
    'production preferences adapter stores one JSON record across new service instances',
    () async {
      final previous = SharedPreferencesAsyncPlatform.instance;
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      addTearDown(() => SharedPreferencesAsyncPlatform.instance = previous);
      final a = await loaded(PreferencesSaveStorage());
      final id = await a.beginRun();
      await a.completeRun(id, earned);
      await a.completeTutorial();
      await a.updateSettings(
        const GameSettings(
          music: false,
          sfx: false,
          vibration: false,
          graphics: GraphicsQuality.high,
          reducedCameraShake: true,
        ),
      );
      final b = await loaded(PreferencesSaveStorage());
      expect(b.progress.toJson(), a.progress.toJson());
      expect(b.progress.chronoShardWallet, 186);
      expect(b.progress.bestScore, 29300);
      expect(b.progress.bestDistance, 2480.5);
      expect(b.progress.settings.graphics, GraphicsQuality.high);
      expect(b.progress.tutorialCompleted, isTrue);
      expect((await b.completeRun(id, earned)).committed, isFalse);
    },
  );
  test(
    'file-backed reload preserves wallet, characters, settings and idempotent receipt',
    () async {
      final dir = await Directory.systemTemp.createTemp('time-skip-save-test-');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/progress.json');
      final a = await loaded(FileTestStorage(file));
      final id = await a.beginRun();
      await a.completeRun(
        id,
        const RunResult(
          distance: 5000,
          score: 50000,
          timeAlive: 200,
          collectedShards: 15000,
        ),
      );
      await a.unlock('astra');
      await a.select('astra');
      await a.updateSettings(const GameSettings(graphics: GraphicsQuality.low));
      final b = await loaded(FileTestStorage(File(file.path)));
      expect(b.progress.toJson(), a.progress.toJson());
      expect(b.progress.chronoShardWallet, 5000);
      expect(b.selectedCharacter.id, 'astra');
      expect(b.progress.unlockedCharacterIds, {'kai', 'salsa', 'astra'});
      expect((await b.completeRun(id, earned)).committed, isFalse);
    },
  );
  for (final corrupt in ['not json', '[1,2]', 'null', '{"wallet":']) {
    test('corrupt save $corrupt falls back without crashing', () async {
      final store = MemoryStorage()..value = corrupt;
      final warnings = <String>[];
      final p = await SaveService(store, warning: warnings.add).load();
      expect(p.chronoShardWallet, 0);
      expect(p.selectedCharacterId, 'kai');
      expect(warnings, isNotEmpty);
    });
  }
  test(
    'missing/invalid fields are normalized while valid data survives',
    () async {
      final store = MemoryStorage()
        ..value = jsonEncode({
          'saveVersion': 0,
          'chronoShardWallet': -50,
          'bestScore': 4300,
          'bestDistance': 125.5,
          'totalDistance': 'oops',
          'selectedCharacterId': 'unknown',
          'unlockedCharacterIds': ['nova', 'unknown', 42],
          'settings': {'graphics': 'ultra', 'music': false, 'vibration': 'yes'},
        });
      final p = await SaveService(store, warning: (_) {}).load();
      expect(p.chronoShardWallet, 0);
      expect(p.bestScore, 4300);
      expect(p.bestDistance, 125.5);
      expect(p.totalDistance, 0);
      expect(p.totalRuns, 0);
      expect(p.unlockedCharacterIds, {'kai', 'salsa', 'nova'});
      expect(p.selectedCharacterId, 'kai');
      expect(p.settings.graphics, GraphicsQuality.medium);
      expect(p.settings.music, isFalse);
      expect(p.settings.vibration, isTrue);
      expect(p.toJson()['saveVersion'], 2);
      expect(
        PlayerProgress.fromJson({
          'bestDistance': double.infinity,
          'chronoShardWallet': 3.5,
        }).bestDistance,
        0,
      );
    },
  );
  test(
    'read failure propagates instead of replacing progress with defaults',
    () async {
      final store = MemoryStorage()..failRead = true;
      final c = ProgressionController(SaveService(store));
      await expectLater(c.initialize(), throwsA(isA<FileSystemException>()));
      expect(c.loaded, isFalse);
      expect(store.writes, 0);
      store.failRead = false;
      await c.initialize();
      expect(c.loaded, isTrue);
    },
  );
  test(
    'concurrent completion and replay across reload credit a run exactly once',
    () async {
      final store = MemoryStorage();
      final c = await loaded(store);
      final ids = await Future.wait([c.beginRun(), c.beginRun()]);
      expect(ids[0], ids[1]);
      final receipts = await Future.wait(
        List.generate(10, (_) => c.completeRun(ids.first, earned)),
      );
      expect(receipts.where((r) => r.committed), hasLength(1));
      expect(c.progress.chronoShardWallet, 186);
      expect(c.progress.totalRuns, 1);
      final b = await loaded(store);
      await b.completeRun(ids.first, earned);
      expect(b.progress.chronoShardWallet, 186);
      expect(b.progress.totalRuns, 1);
      final second = await b.beginRun();
      expect(second, greaterThan(ids.first));
      await b.completeRun(second, earned);
      expect(b.progress.chronoShardWallet, 372);
      expect(b.progress.totalRuns, 2);
    },
  );
  test(
    'failed commit does not publish reward; retry remains once-only after ambiguous write',
    () async {
      for (final ambiguous in [false, true]) {
        final store = MemoryStorage();
        final c = await loaded(store);
        final id = await c.beginRun();
        store.failWrite = !ambiguous;
        store.throwAfterWrite = ambiguous;
        await expectLater(
          c.completeRun(id, earned),
          throwsA(isA<FileSystemException>()),
        );
        expect(c.progress.chronoShardWallet, 0);
        expect(c.progress.totalRuns, 0);
        expect(c.error, isNotNull);
        store.failWrite = false;
        store.throwAfterWrite = false;
        await c.completeRun(id, earned);
        await c.completeRun(id, earned);
        expect(c.progress.chronoShardWallet, 186);
        expect((await loaded(store)).progress.chronoShardWallet, 186);
      }
    },
  );
  test('state is published only after storage acknowledgement', () async {
    final store = MemoryStorage();
    final c = await loaded(store);
    final id = await c.beginRun();
    store.gate = Completer<void>();
    final committing = c.completeRun(id, earned);
    await Future<void>.delayed(Duration.zero);
    expect(c.busy, isTrue);
    expect(c.progress.totalRuns, 0);
    store.gate!.complete();
    await committing;
    expect(c.busy, isFalse);
    expect(c.progress.totalRuns, 1);
  });
  test(
    'invalid and abandoned run rewards cannot change wallet or statistics',
    () async {
      final store = MemoryStorage();
      final c = await loaded(store);
      final id = await c.beginRun();
      await expectLater(
        c.completeRun(
          id,
          const RunResult(distance: -1, score: 10, timeAlive: 0),
        ),
        throwsArgumentError,
      );
      expect(c.progress.totalRuns, 0);
      await c.abandonRun(id);
      await c.completeRun(id, earned);
      expect(c.progress.totalRuns, 0);
      await c.completeRun(999, earned);
      expect(c.progress.chronoShardWallet, 0);
    },
  );
  test(
    'unfinished run is abandoned after reload and receives a fresh ID',
    () async {
      final store = MemoryStorage();
      final a = await loaded(store);
      final first = await a.beginRun();
      final b = await loaded(store);
      expect(b.progress.activeRunId, isNull);
      expect((await b.completeRun(first, earned)).committed, isFalse);
      expect(await b.beginRun(), greaterThan(first));
    },
  );
  test(
    'catalog prices, selection gate and insufficient balance are correct',
    () async {
      final c = await loaded(MemoryStorage());
      expect(c.catalog.characters.map((c) => c.unlockCost), [
        0,
        0,
        2500,
        4000,
        6000,
        10000,
      ]);
      expect(await c.select('nova'), isFalse);
      expect(await c.unlock('nova'), isFalse);
      expect(await c.select('unknown'), isFalse);
      expect(await c.unlock('unknown'), isFalse);
      expect(c.progress.chronoShardWallet, 0);
    },
  );
  test(
    'unlock is serialized, charged once and selected character persists',
    () async {
      final store = MemoryStorage();
      final c = await loaded(store);
      final id = await c.beginRun();
      await c.completeRun(
        id,
        const RunResult(
          distance: 100,
          score: 1000,
          timeAlive: 10,
          collectedShards: 6500,
        ),
      );
      final unlocks = await Future.wait([
        c.unlock('nova'),
        c.unlock('nova'),
        c.unlock('zero'),
      ]);
      expect(unlocks, [true, false, true]);
      expect(c.progress.chronoShardWallet, 0);
      expect(c.progress.unlockedCharacterIds, {'kai', 'salsa', 'nova', 'zero'});
      expect(await c.select('zero'), isTrue);
      final b = await loaded(store);
      expect(b.selectedCharacter.id, 'zero');
      expect(await b.unlock('zero'), isFalse);
      expect(b.progress.chronoShardWallet, 0);
    },
  );
  test('failed unlock leaves both ownership and balance intact', () async {
    final store = MemoryStorage()
      ..value = jsonEncode(PlayerProgress(chronoShardWallet: 2500).toJson());
    final c = await loaded(store);
    store.failWrite = true;
    await expectLater(c.unlock('nova'), throwsA(isA<FileSystemException>()));
    expect(c.progress.chronoShardWallet, 2500);
    expect(c.progress.unlockedCharacterIds, {'kai', 'salsa'});
    store.failWrite = false;
    expect(await c.unlock('nova'), isTrue);
    expect(c.progress.chronoShardWallet, 0);
  });
  test(
    'best records only increase and statistics aggregate completed runs once',
    () async {
      final c = await loaded(MemoryStorage());
      final first = await c.beginRun();
      final receipt = await c.completeRun(first, earned);
      expect(receipt.newBest, isTrue);
      final second = await c.beginRun();
      final other = await c.completeRun(
        second,
        const RunResult(
          distance: 500,
          score: 1000,
          timeAlive: 30,
          collectedShards: 10,
          totalTimeShifts: 1,
          totalPortalsEntered: 1,
        ),
      );
      expect(other.newBest, isFalse);
      await c.completeRun(second, earned);
      final p = c.progress;
      expect(p.bestScore, 29300);
      expect(p.bestDistance, 2480.5);
      expect(p.totalRuns, 2);
      expect(p.totalDistance, 2980.5);
      expect(p.totalShardsCollected, 196);
      expect(p.totalTimeShifts, 5);
      expect(p.totalPortalsEntered, 3);
      expect(p.totalRewindsUsed, 1);
    },
  );
  test(
    'settings and tutorial autosave, reset preserves settings and rejects stale rewards',
    () async {
      final store = MemoryStorage();
      final c = await loaded(store);
      final id = await c.beginRun();
      await c.completeRun(id, earned);
      await c.completeTutorial();
      const settings = GameSettings(
        music: false,
        sfx: false,
        vibration: false,
        graphics: GraphicsQuality.high,
        reducedCameraShake: true,
      );
      await c.updateSettings(settings);
      final reloaded = await loaded(store);
      expect(reloaded.progress.settings.toJson(), settings.toJson());
      expect(reloaded.progress.tutorialCompleted, isTrue);
      await reloaded.resetProgress();
      final p = reloaded.progress;
      expect(p.chronoShardWallet, 0);
      expect(p.bestScore, 0);
      expect(p.bestDistance, 0);
      expect(p.totalRuns, 0);
      expect(p.totalDistance, 0);
      expect(p.unlockedCharacterIds, {'kai', 'salsa'});
      expect(p.selectedCharacterId, 'kai');
      expect(p.tutorialCompleted, isFalse);
      expect(p.settings.toJson(), settings.toJson());
      await reloaded.completeRun(id, earned);
      expect(reloaded.progress.chronoShardWallet, 0);
      expect(await reloaded.beginRun(), greaterThan(id));
      expect(
        (await loaded(store)).progress.settings.toJson(),
        settings.toJson(),
      );
    },
  );
  test(
    'character pricing can be tuned without changing transaction logic',
    () async {
      final config = CharacterCatalog(
        characters: [
          CharacterCatalog.kai,
          CharacterConfig(
            id: 'nova',
            name: 'NOVA',
            description: 'Test',
            unlockCost: 1,
            accent: CharacterCatalog.kai.accent,
            trail: CharacterTrail.orbit,
          ),
        ],
      );
      final store = MemoryStorage()
        ..value = jsonEncode(PlayerProgress(chronoShardWallet: 1).toJson());
      final c = ProgressionController(
        SaveService(store, catalog: config),
        catalog: config,
      );
      await c.initialize();
      expect(await c.unlock('nova'), isTrue);
      expect(c.progress.chronoShardWallet, 0);
    },
  );
  test(
    'completed gameplay result includes real shifts even when Rewind rolls timeline back',
    () {
      final s = quiet();
      grant(s, PowerUpType.rewind);
      tick(s, 1);
      s.requestTimeShift();
      tick(s, 2);
      fatal(s);
      expect(s.state, RunState.playing);
      expect(s.timeShift.activationCount, 0);
      expect(s.totalTimeShifts, 1);
      tick(s, 1);
      s.requestTimeShift();
      s.update(1 / 120);
      fatal(s);
      expect(s.state, RunState.gameOver);
      expect(s.result!.totalTimeShifts, 2);
      expect(s.result!.totalRewindsUsed, 1);
      s.reset();
      expect(s.totalTimeShifts, 0);
    },
  );
  test('completed gameplay result includes portal count', () {
    final s = quiet(portal: const PortalConfig(firstPortalDistance: 0));
    enter(s);
    finish(s);
    s.distance = s.portals.safeUntilDistance + 1;
    fatal(s);
    expect(s.result!.totalPortalsEntered, 1);
  });
}
