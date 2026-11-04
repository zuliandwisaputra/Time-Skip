# Tahap 9 — Missions, Achievements, Broken Timeline

Implementasi Flutter/Dart/Flame, Android portrait, sepenuhnya offline. Tahap 1–8
dipertahankan. Tidak ada dependensi baru atau perubahan konfigurasi Android,
SDK, Gradle, login, backend, monetisasi, era baru, atau implementasi Tahap 10.

## Mission System

`MissionType`/`MissionConfig` mendefinisikan katalog, metric, scope, target dan
reward. `MissionProgress` menyimpan instance ID dan progress. `MissionManager`
mengatur update dan rotasi. `RunObjectiveTracker` menerima `GameEvent` dari
`GameplayEvents`, kemudian memberikan nilai/delta kepada kedua manager.
UI hanya membaca hasil dan memanggil transaksi Claim.

| Mission | Target default | Scope | Reward shard |
| --- | --- | --- | ---: |
| RUN DISTANCE | 1.000 m | satu run | 200 |
| COLLECT SHARDS | 200 pickup shard | lintas run | 250 |
| TIME SHIFT | 10 penggunaan | lintas run | 200 |
| ERA TRAVELER | 3 era berbeda | satu run | 400 |
| SURVIVOR | 300 detik simulasi | satu run | 500 |
| PORTAL RUNNER | 5 portal | lintas run | 300 |
| POWER USER | Magnet, Boost, dan Rewind digunakan | satu run | 400 |
| REWIND MASTER | 1 Rewind terpakai | lintas run | 250 |
| HIGH SCORE | 50.000 final score | satu run | 600 |
| BROKEN SURVIVOR | 1.000 m dalam Broken Timeline | satu run | 800 |

Target/reward berada di `mission_config.dart`; teks objective dapat disesuaikan
bersama parameter. Manager tidak memiliki branch berdasarkan nama mission.
Ada maksimal tiga slot, awalnya RUN DISTANCE/COLLECT SHARDS/TIME SHIFT.
UI menunjukkan ACTIVE, COMPLETED, CLAIMED; completed mempunyai tombol CLAIM.

Rotasi **berbasis run**, tanpa kalender: slot yang sudah diklaim diganti dari
urutan katalog pada `beginRun`, melewati jenis yang masih berada di slot lain.
`cursor`, `nextInstance` dan `epoch` tersimpan. Instance memakai `epoch:serial`.
Mission completed tetapi belum diklaim tetap tersedia. Counter mission satu-run
yang belum selesai direset saat run berikutnya; progress lintas-run bertahan.
Pergantian jam perangkat tidak memengaruhi rotasi atau hak reward.

## Achievement System

`AchievementType`, `AchievementConfig`, `AchievementProgress` (alias DTO progress
bersama) dan `AchievementManager` terpisah dari mission. Milestone bersifat
permanen dan memakai manual **Claim**, konsisten dengan mission. Target/reward
berada di `achievement_config.dart`. Tier tidak menambah sistem baru; milestone
jarak 1.000/5.000/10.000 m sudah menyediakan tiga tingkat reward.

| Achievement | Kondisi | Reward shard |
| --- | --- | ---: |
| FIRST SKIP | Time Shift pertama | 250 |
| TIME TRAVELER | semua era, boleh lintas run | 500 |
| RUNNER | 1.000 m dalam satu run | 250 |
| MARATHON | 5.000 m dalam satu run | 500 |
| TIME NEVER STOPS | 10.000 m dalam satu run | 1.000 |
| SHARD HUNTER | 1.000 total pickup shard | 250 |
| SHARD MASTER | 10.000 total pickup shard | 1.000 |
| PORTAL WALKER | 50 portal | 500 |
| UNTOUCHABLE | 2.000 m sebelum fatal hit/Rewind pertama | 500 |
| BACK IN TIME | Rewind pertama terpakai | 250 |
| POWER TRIP | Magnet dan Boost aktif bersamaan | 250 |
| ERA MASTER | semua era dalam satu run | 500 |
| TIMELINE BREAKER | masuk Broken Timeline | 500 |
| BROKEN SURVIVOR | 1.000 m di Broken Timeline dalam satu run | 1.000 |

Progress satu-run memakai maksimum dalam run, bukan penjumlahan antar-run.
Achievement menyimpan nilai terbaik; lifetime memakai delta cumulative counters.
Era lifetime memakai union ID era. Rewind pickup baru berarti charge siap;
BACK IN TIME/POWER USER baru menghitung Rewind ketika benar-benar digunakan.
UNTOUCHABLE berhenti menambah clean distance setelah fatal hit pertama, walaupun
Rewind menyelamatkan player. Milestone yang sudah sah dicapai tidak dibatalkan.

## Reward dan persistence

`ProgressionController` menyerialkan transaksi. Mission ID/achievement type +
epoch diperiksa, completion wajib tercapai, dan claimed harus false. Wallet dan
claimed ditulis bersama dalam satu record JSON DataStore; state baru dipublikasikan
sesudah write berhasil. Tap bersamaan, rebuild, reopen, dan retry tidak memberi
reward kedua. Claim tidak tersedia selama run aktif sehingga checkpoint run tidak
bisa menimpa flag claimed. Reward Claim tidak dihitung sebagai pickup shard.

Save failure mempertahankan state in-memory lama dan memungkinkan retry. Jika
write berhasil tetapi acknowledgement gagal, retry menulis payload yang sama;
reload membaca flag claimed dari save yang sudah berhasil. Reset menaikkan epoch
untuk menolak callback/ID lama. Run settlement tetap memakai guard run ID Tahap 8.

`saveVersion = 2`: migrasi v1 → v2 mempertahankan wallet, characters, records,
settings, statistics, tutorial dan transaction IDs. Field objective dan Broken
mendapat default. Save berikutnya menulis schema v2. Achievement yang bisa
dibuktikan oleh statistik lama di-seed dari best distance, total shards, shifts,
portals, rewinds dan Broken stats; wallet tidak otomatis ditambah. Visit era,
clean run dan combo tidak ditebak dari statistik yang tidak tersedia.

Checkpoint objective dipicu tiap 10 event progress (sekitar 10 detik gameplay),
pada completion, saat lifecycle background/Home, dan saat settlement Game Over.
Tidak ada save per frame. Lifetime progress checkpoint dapat bertahan setelah
run ditinggalkan; session aktif tidak dilanjutkan setelah process death. Seperti
save lokal umumnya, penghentian proses sebelum checkpoint berhasil dapat kehilangan
progress sejak checkpoint terakhir. Tidak ada cloud save.

Statistik baru di `PlayerProgress`:

- `totalBrokenTimelineEntries`
- `bestBrokenTimelineDistance`
- `totalBrokenTimelineDistance`

Ketiganya dibayar/dicatat satu kali pada settlement hasil run. Reset Progress
menghapus objective, claims, wallet, records dan statistik baru, tetap menjaga
settings serta keamanan transaction IDs. Run Again hanya mereset state sesi.

## Event dan notifikasi

`GameEvent` membawa sequence dan snapshot `RunMetrics`: distance, gameplay seconds,
final score, physical shards, actual shifts/portals/rewinds, era/power set, combo,
clean distance, Broken entries/distance/shards/shifts. Event types mencakup
runStarted, progress, shardCollected, timeShiftUsed, portalEntered, powerUpUsed,
rewindUsed, eraEntered, brokenTimelineEntered dan runCompleted.

Progress periodik satu kali/detik; pickup dan perubahan diskret segera dipublish.
Tracker menolak sequence lama/duplikat dan menggunakan high-water counter untuk
mencegah delta ganda akibat rollback. Metrics Broken mendukung objective shard
atau shift khusus Broken tanpa menambah cabang UI. Tidak ada global event-bus
framework atau pembacaan GameWidget oleh manager.

`ObjectiveNoticeQueue` menampilkan satu completion selama dua detik, berurutan,
deduplicate ID, dan dibersihkan pada run baru/dispose. `IgnorePointer` membuat
swipe dan kontrol tetap dapat digunakan saat popup tampil.

## Broken Timeline

`BrokenTimelineManager` mempunyai fase normal → warning → active, terpisah dari
`EraType`. Default aktivasi tepat pada **5.000 m**. Warning dimulai 72 m sebelumnya;
angka 3/2/1 mengikuti estimasi sisa waktu dengan speed saat itu. Boost dapat
memperpendek warning. Gameplay tidak dihentikan.

Parameter `BrokenTimelineConfig`:

| Parameter | Default | Makna |
| --- | ---: | --- |
| enabled | true | enable fase |
| activationDistance | 5.000 | ambang meter |
| warningDistance | 72 | rentang warning sebelum aktivasi |
| spawnIntervalMultiplier | 0,85 | interval yang diminta dari spawner |
| shardBonusRate | 0,25 | bonus wallet dari physical shards dalam fase |
| scoreBonusPerMeter | 2,5 | score tambahan per meter Broken |
| visualIntensity | 0,7 | opacity layer vector campuran |

Satu `BrokenTimelineComponent` tetap menggambar volcano, pohon, modern towers,
neon skyline, hologram/portal fragments; tidak menambah children dekorasi selama
run. Reduced camera shake menonaktifkan pergerakan layer tambahan. HUD menampilkan
TIMELINE UNSTABLE/countdown lalu indikator kecil BROKEN TIMELINE. Tidak ada
final artwork atau efek kilat agresif.

`MixedObstaclePool` memilih definisi Prehistoric/Modern/Cyber secara deterministik
berdasarkan ID. Jenis lane/jump/slide dan hitbox masih milik model lama. Pattern
mengikuti era dominan dan mempertahankan satu jalur aman bersama untuk A/B.
Semua minimum row gap, reaction budget, action recovery, corridor collectible,
portal dan power-up tetap diperiksa. Interval ×0,85 tidak mengalahkan batas aman;
bila jadwal terlalu rapat, spawn ditunda. Tidak ada kenaikan speed tambahan.

Timeline B memilih alternate valid dari **era visual obstacle sumber**, bukan
semata era dominan. Pergantian collider tetap atomik dan safety suppression lama
berlaku. Portal mengganti era dominan/palette, membersihkan world lama dan
menerapkan safe zone; fase Broken tetap aktif.

Magnet tetap menarik pickup dan Boost mempertahankan speed multiplier/proteksi
lama. Snapshot Rewind menambah `BrokenTimelineState` di samping era dominan yang
sudah ada. Distance Broken di-restore, physical shards/shift counters tetap banked
sesuai reward ledger/actual usage. Setelah pernah masuk Broken, fase dilatch sampai
run berakhir: rewind melewati milestone tetap Broken, distance memakai snapshot
(0 bila snapshot belum Broken). Milestone entry hanya satu per run. Portal boundary
masih mencegah Rewind melintasi transisi era.

Formula default:

```text
baseScore = floor(distance × pointsPerMeter × baseMultiplier)  // 10 × 1
shardScoreBonus = physicalShards × shardBonusPerShard          // 50
brokenScoreBonus = floor(brokenDistance × 2,5)
finalScore = baseScore + shardScoreBonus + brokenScoreBonus
brokenShardBonus = floor(physicalShardsCollectedWhileBroken × 0,25)
runWalletReward = physicalShards + brokenShardBonus
```

HUD menampilkan base score + Broken score bonus; shard score bonus tetap masuk
pada hasil akhir, sesuai perilaku lama. HIGH SCORE memakai final score termasuk
kedua bonus. Game Over menampilkan bonus Broken secara terpisah. Claim reward
dan bonus wallet tidak memicu shard objective sehingga tidak terjadi reward loop.

## Validasi

- `flutter analyze`: **No issues found**.
- `flutter test --reporter expanded`: **270 lulus**, 234 regresi + 36 tes baru.
- `flutter build apk --debug`: berhasil (Gradle 18,4 detik).
- `apksigner verify --verbose`: **Verifies**, APK Signature Scheme **v2 = true**, satu signer.
- APK: `build/app/outputs/flutter-apk/app-debug.apk`, **191.915.009 byte** (~183 MiB).
- SHA-256: `33b51a5b9ebd362eee2e4d5665c7d234f3b08092dda4ac51a5f17964ba554b5c`.
- Kernel APK memuat module mission screen, achievement screen dan Broken manager.
- `pubspec.yaml`/`pubspec.lock` identik baseline; tidak ada dependency baru.
- `adb devices -l`: tidak ada perangkat/emulator.
- 23 unit/persistence objective: katalog, batas target, scope, dedup/rollback,
  rotasi, klaim concurrent, failure/retry, reload, migration, reset, statistik,
  sanitasi save dan cadence event.
- 8 unit/integrasi Broken: threshold, warning, modifiers, mixed A/B fairness,
  portal/shift/pause/reset, Magnet/Boost, score, snapshot dan clean-run restriction.
- 4 widget: Home/Claim/navigation, queue nonblocking, checkpoint app, warning/HUD
  dan vector scene pada 390×844/320×568.
- 1 stress scene selama **600 detik pada masing-masing 30/60/120 FPS**; hasil sama:

| Hasil setiap FPS | Nilai |
| --- | ---: |
| Distance | 13.858,296816748858 m |
| Broken distance | 8.858,296816730674 m |
| Time Shift | 280 |
| Portal | 26 |
| Rewind | 1 |
| Physical shards | 582 |
| Bonus Broken shards | 95 |
| Peak root components | 23 |
| Peak world models | 15 |
| Peak ledger IDs | 18 |
| Total events | 1.464 |
| Periodic progress events | 568 |

Fixture stress memakai energy refill dan grant power terkontrol, portal 400–600 m,
serta satu fatal hit terkontrol untuk memaksa Rewind. Activation tetap default
5.000 m. Input diperiksa pada 30 Hz yang sama di semua FPS. Memeriksa common escape,
lead time, behavior/hitbox, presenter's live model, banked rewards monotonic,
phase, reset dan batas 51 snapshot. Ini determinisme/safety/lifecycle test,
bukan benchmark FPS atau RAM pada hardware Android.

Regresi schema diperbarui dari 1 ke 2 dan batas root portal ditambah satu untuk
layer Broken. Fixture stress portal lama menonaktifkan Broken untuk menjaga
assertion khusus single-era; stress Broken baru mencakup mixed-era/portal aktif.
Konfigurasi Android diverifikasi byte-for-byte terhadap baseline Tahap 9.

Perangkat/emulator Android tidak tersedia. Belum diuji: rasa swipe/haptic nyata,
framerate/GPU/thermal/RAM perangkat, process kill dan durability DataStore nyata,
serta keterbacaan dan balancing late-run saat dimainkan manusia. Widget tests
memakai font Ahem; capture memverifikasi geometri, sementara teks diverifikasi
melalui widget assertions.

## Inventaris file

Daftar di bawah membandingkan isi workspace terhadap baseline sebelum Tahap 9,
bukan status Git (beberapa file Tahap 1–8 belum tracked di checkout ini).

### Dibuat

- `lib/features/achievements/achievement_config.dart`
- `lib/features/achievements/achievement_manager.dart`
- `lib/features/achievements/achievement_progress.dart`
- `lib/features/achievements/achievement_screen.dart`
- `lib/features/game/components/environment/broken_timeline_component.dart`
- `lib/features/game/models/broken_timeline_config.dart`
- `lib/features/game/models/broken_timeline_state.dart`
- `lib/features/game/models/game_event.dart`
- `lib/features/game/presentation/broken_timeline_hud.dart`
- `lib/features/game/systems/broken_timeline_manager.dart`
- `lib/features/game/systems/gameplay_events.dart`
- `lib/features/game/world/era/mixed_obstacle_pool.dart`
- `lib/features/missions/mission_config.dart`
- `lib/features/missions/mission_manager.dart`
- `lib/features/missions/mission_progress.dart`
- `lib/features/missions/mission_screen.dart`
- `lib/features/objectives/objective_card.dart`
- `lib/features/objectives/objective_models.dart`
- `lib/features/objectives/objective_notifications.dart`
- `lib/features/objectives/objective_state.dart`
- `lib/features/objectives/run_objective_tracker.dart`
- `test/game/broken_timeline_stress_test.dart`
- `test/game/broken_timeline_test.dart`
- `test/objectives/objective_system_test.dart`
- `test/objectives/objective_ui_test.dart`

### Diubah

- `lib/app/app_shell.dart`
- `lib/features/game/models/game_snapshot.dart`
- `lib/features/game/models/run_result.dart`
- `lib/features/game/presentation/game_over_overlay.dart`
- `lib/features/game/presentation/game_screen.dart`
- `lib/features/game/systems/power_up_manager.dart`
- `lib/features/game/systems/runner_session.dart`
- `lib/features/game/systems/spawn_manager.dart`
- `lib/features/game/systems/timeline_manager.dart`
- `lib/features/game/time_skip_game.dart`
- `lib/features/home/home_screen.dart`
- `lib/features/progression/progression_controller.dart`
- `lib/features/stats/player_stats_screen.dart`
- `lib/models/player_progress.dart`
- `lib/services/save_service.dart`
- `test/game/portal_scene_test.dart`
- `test/game/portal_simulation_test.dart`
- `test/progression/progression_test.dart`

Dokumentasi: `README.md`, `docs/stage-9.md`.
