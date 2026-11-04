# Tahap 7 — Power-Up System

Chrono Magnet, Chrono Boost, dan Rewind tersedia sebagai pickup per-run.
Project tetap Flutter + Dart + Flame, Android-first, portrait, offline. Konfigurasi
Android/environment dan dependency dipertahankan. Tahap 8 belum dikerjakan.

## Arsitektur

- `PowerUpType`, `PowerUpConfig`, `PowerUpState`: tipe, tuning, snapshot HUD/state.
- `PowerUpManager`: aktivasi, stacking, timer, Boost recovery, dan budget Rewind.
- `PowerUpPickupManager`: ID, jadwal seeded, shared safety/reservasi, pickup sekali,
  cleanup dan snapshot. Tidak menggunakan collision fatal.
- `PowerUpPickupComponent` / `PowerUpPickupLayer`: badge hexagonal, glow, registry.
  Magnet cyan memakai simbol magnet; Boost kuning-putih memakai chevron; Rewind
  ungu memakai jam/panah balik. Berbeda dari diamond shard, orb energy, dan ring portal.
- `PowerUpEffectComponent`: aura/partikel Magnet, trail/streak Boost, tint/ghost
  Rewind. Jumlah gambar tetap; tidak membuat particle component baru setiap frame.
- `PowerUpHud`: MAGNET/BOOST dengan sisa detik, REWIND READY / REWIND / REWIND USED.
- `GameSnapshot`, snapshot record per manager, `RewindBuffer`, `RewindManager`:
  pemulihan state dunia. `RewardLedger` mempertahankan ID pickup yang sudah diklaim.
- `RunnerSession` mengurutkan simulasi/collision/restore; `TimeSkipGame` hanya
  menyinkronkan presenter, efek, zoom, dan ValueNotifier UI.
- `SpawnPlan` dipindahkan ke folder models; ekspor lama tetap kompatibel.

## Spawn power-up

Pertama ditawarkan setelah 180 m, lalu setiap 180–280 m dari percobaan spawn
aman terakhir, dengan peluang 55%. RNG hanya diambil saat rute aman tersedia,
bukan setiap frame. Maksimum satu pickup power-up hidup. Urutan awal berulang
Magnet → Boost → Rewind; setelah Rewind habis, slot Rewind menawarkan Magnet.

Pickup muncul 55 m di depan pada lane player yang sudah stabil. Spawn ditunda
selama jump/slide/lane change, persiapan/portal/zona aman, dan Boost. Validasi
memakai `CollectibleSafety` existing terhadap kedua timeline, lead time kecepatan
maksimum, semua shard/orb, dan margin. Koridor pickup juga menolak wave obstacle
baru yang menghalanginya. Reward baru memeriksa pickup power-up yang sudah ada.
Portal menunggu power-up di pendekatannya lewat, sehingga tidak menumpuk visual.

Pickup tetap dapat diambil saat Boost jika sudah berada di track. Pickup yang
terlewat despawn di belakang player. ID unik per jenis, flag active/collected,
dan ledger mencegah aktivasi kedua dari item yang sama.

## Chrono Magnet

Default 8 detik, radius 12 unit dunia, kecepatan tarik 28 unit/detik. Hanya shard
masuk radius yang ditangkap. Shard terbang menuju posisi lateral dan tengah tubuh
player; elevation ikut bergerak sehingga lane change, jump, dan slide tetap cocok.
Setelah tertangkap, penerbangan menggunakan ruang relatif player agar Boost tidak
menyeret shard melewati player lebih cepat daripada tarikan. Presenter dan pickup
collision membaca posisi shard yang sama.

Pengumpulan tetap melalui jalur pickup shard normal: efek, counter, bonus akhir,
dan ledger. Orb energy serta pickup power-up lain tidak ditarik. Aura/partikel
ringan dan timer HUD mengikuti waktu gameplay. Timer dan tarikan berhenti saat
pause/transisi portal; tetap berfungsi setelah Time Shift/arrival era baru.

## Chrono Boost

Default 5 detik, multiplier **1,75× speed difficulty saat itu**: 12 → 21 dan
24 → 42 unit/detik. Distance memakai speed aktual; base score tetap formula
normal tanpa bonus tambahan. Setelah selesai, speed kembali ke difficulty pada
total distance terbaru, bukan ke speed awal run.

Player tetap dapat swipe/jump/slide dan mengumpulkan shard, orb, serta power-up.
Collision obstacle normal tidak fatal saat Boost. Obstacle tetap bergerak dan
lewat secara normal; tidak ada mutasi collider destruktif. Wave baru ditahan
selama Boost untuk menghindari reaction window terlalu pendek. Saat Boost habis,
hazard dekat pada kedua timeline disuppress dan ada recovery protection 0,8 s;
spawning normal kembali memakai safety existing.

Time Shift tetap memakai energy/cooldown normal. Radius safety shift memakai
maksimum speed normal atau aktual. Lead time portal juga memperhitungkan speed
aktual. Trail, streak, partikel ringan dan zoom halus maksimal **1,025×** memberi
feedback. Zoom hanya pada scene, HUD Flutter tetap di tempat.

## Rewind, snapshot dan buffer

Rewind **harus diambil dari track** untuk berstatus READY. Maksimal satu pemakaian
per run. Run Again mengembalikan budget satu kali, tetapi charge harus diambil
lagi; tidak ada charge gratis, wallet atau save.

Pada fatal collision: pilih snapshot aman pada/sekitar 3 detik gameplay lalu.
Jika riwayat lebih pendek, gunakan snapshot aman paling awal yang tersedia.
Snapshot yang sedang overlap collider fatal atau berada dalam transisi tidak
layak dipilih. Jika charge/riwayat aman tidak tersedia, Game Over tetap normal.

Jika valid, charge dikonsumsi di luar snapshot; state dipulihkan atomik sebelum
presenter/HUD dipublikasikan. Tidak pernah memunculkan Game Over dahulu.
Collision dilindungi 0,8 s, hazard dekat kedua timeline disuppress untuk recovery,
lalu gameplay berlanjut. Tint/ghost/backward strokes dan teks REWIND berlangsung
0,65 s. Pemulihan bukan memainkan seluruh dunia mundur per frame.

Snapshot menyimpan:

- simulation time, total distance dan base score; difficulty/interval spawn
  diturunkan dari distance melalui config immutable yang sama;
- lane target/posisi/start interpolasi, elapsed lane/action, state jump/slide,
  current speed;
- era, timeline, semua obstacle A/B termasuk suppression/active/definition;
- shard count, shard/orb hidup dan posisi, jalur reservasi, next ID/pola,
  RNG resource/spawner;
- Chrono Energy, cooldown/effect/umur aktivasi Time Shift;
- portal aktif, ID/jadwal/seed/protection/entries, state title/transisi;
- power-up aktif/timer, pickup/reservasi/jadwal/RNG, dan salinan collected IDs.

Data dunia disalin mendalam saat capture dan restore; snapshot tidak menunjuk ke
komponen Flame atau model dunia yang bergerak. Manager existing memiliki API
capture/restore terpisah dari reset. Sequence RNG obstacle/energy/portal lama
dipertahankan: snapshot menyimpan counter RNG, restore menginisialisasi seed lalu
memutar ulang panggilan RNG tanpa menyimpan log tak terbatas. Biaya restore RNG
bergantung jumlah panggilan sejak run dimulai; perlu profiling untuk run sangat
panjang di perangkat. RNG khusus power-up memakai state 32-bit yang bisa disalin
langsung. Snapshot tidak merekam input pending untuk dieksekusi ulang.

Buffer default **5 detik, interval 0,1 detik (10 Hz), maksimal 51 snapshot**.
Perekaman berhenti saat pause/transisi dan setelah budget Rewind habis. Buffer
dibersihkan pada portal entry, Game Over, Run Again/Home, dan dispose game.
Snapshot dimulai lagi setelah portal selesai. Jumlah model dunia dan snapshot
terbatas; tidak menyimpan riwayat seluruh run.

## Anti-duplicate reward

Ledger ID per jenis berada di luar state yang di-rollback. Restore membuang shard,
orb dan power-up snapshot yang sudah diklaim. Spawn ulang dengan ID yang sudah
diklaim juga diabaikan. Fungsi pickup memeriksa ledger sebelum memberi reward.
Counter ID/spawn dipulihkan agar item dari urutan lama tidak berubah menjadi ID
baru yang bisa dipakai farming.

Kebijakan reward:

- **Shard yang sudah dikumpulkan tetap menjadi milik run.** Counter dipertahankan
  ketika distance/base score mundur; final score tetap base score + bonus shard.
- **Energy kembali ke nilai snapshot.** Orb yang sempat diambil setelah snapshot
  tetap hilang dan tidak memberikan energy kedua kali.
- **Magnet/Boost kembali ke timer snapshot.** Pickup yang sudah dikonsumsi tidak
  dibuat ulang untuk mengaktifkan efek kedua kali.
- **Charge Rewind tetap habis**, meskipun snapshot memuat status READY.

Ledger dipangkas berdasarkan serial minimum yang masih mungkin muncul pada
snapshot tertua/dunia aktif; setelah Rewind dipakai, berdasarkan dunia aktif dan
counter spawn. Jadi tidak menyimpan semua collected ID sepanjang run. Setelah
portal, world/riwayat lama sudah tidak bisa dipulihkan sehingga ledger lama dibuang.

## Integrasi dan stacking

- Magnet + Boost boleh bersamaan. Default pickup ulang **refresh** ke durasi
  penuh, tidak menumpuk multiplier. Alternatif `extendCapped` dibatasi default
  2× durasi. Kebijakan diatur melalui config.
- Rewind pasif; pickup kedua tidak menambah budget. Pemakaian kedua ditolak.
- Time Shift tetap mengganti A/B pada era aktif; snapshot memulihkan resource,
  cooldown, collider dan visual timeline yang sama.
- Portal tetap mengganti era. Magnet/Boost/charge bertahan, timer tidak berkurang
  selama transisi. Pickup lama dibersihkan. **Rewind tidak melewati portal**:
  hanya snapshot aman setelah arrival yang bisa dipakai.
- Fatal collision diperiksa sebelum portal pada substep sama. Rewind menang bila
  siap; jika tidak, Game Over menang. Tidak ada entry portal setelah fatal tersebut.
- Pause/background membekukan power timer, Magnet, distance Boost, buffer, efek
  Rewind dan zoom; Resume eksplisit melanjutkan tanpa catch-up.
- Run Again/Home mereset seluruh power/timer/pickup/ledger/history/efek, ditambah
  reset run existing. Era awal dan konfigurasi lingkungan tetap seperti Tahap 6.

## Parameter tuning — PowerUpConfig

| Parameter | Default |
|---|---:|
| `enabled` | true |
| `magnetDuration` / `magnetRadius` / `magnetPullSpeed` | 8 s / 12 m / 28 m/s |
| `boostDuration` / `boostSpeedMultiplier` | 5 s / 1,75× |
| `boostExitSafetyDuration` | 0,8 s |
| `rewindDuration` / `rewindBufferDuration` | 3 s / 5 s |
| `rewindSnapshotInterval` | 0,1 s |
| `rewindSafetyDuration` / `rewindEffectDuration` | 0,8 s / 0,65 s |
| `maxRewindPerRun` | 1 (dapat dinonaktifkan dengan 0) |
| `spawnChance` | 0,55 |
| `spawnSpacing` / `maxSpawnSpacing` | 180 / 280 m |
| `spawnDistance` | 55 m |
| `safetyMargin` / `pickupRadius` | 1,5 / 0,4 m |
| `stackingBehavior` / `maxStackMultiplier` | refresh / 2 |
| `seed` | 91 |

## Pengujian

Pengujian unit mencakup activation/once-only, safe spawn,
attraction lintas lane/jump/slide/Boost, speed/distance/recovery, stacking,
portal/shift/pause, full snapshot restore, anti-duplicate ketiga reward,
prioritas Rewind/fatal/portal, satu charge, dan reset.

Stress memakai 100 skenario pada setiap 30/60/120 FPS (300 restore total), meliputi
ketiga era, variasi lane/jump/slide, Time Shift, reward, Magnet/Boost, pause,
restore, fatal kedua, dan reset. Hasil per skenario dibandingkan lintas FPS.
Fixture memakai charge/pickup dan obstacle yang dikendalikan agar semua skenario
mencapai restore yang diperiksa; ini bukan pengukuran FPS perangkat.

| Metrik per FPS | 30 | 60 | 120 |
|---|---:|---:|---:|
| Skenario / restore | 100 / 100 | 100 / 100 | 100 / 100 |
| Maksimum snapshot | 51 | 51 | 51 |
| Maksimum ledger ID | 8 | 8 | 8 |
| Maksimum live world model | 8 | 8 | 8 |
| Jumlah distance akhir semua skenario (m) | 6277.010020367394 | 6277.010020367394 | 6277.010020367394 |
| Jumlah shard semua skenario | 500 | 500 | 500 |

Run otomatis 300 detik dengan spawn produksi: 330 shard, 15 power-up muncul,
ledger maksimum 13 ID, buffer maksimum 51 snapshot. Tidak ada Game Over/stale
collider dalam rute bot yang aman. Scene 30 restore/restart: maksimum 10 komponen
root, selalu 3 layer environment dan satu komponen efek power-up.

Scene juga memeriksa tiga badge, HUD, pause/background, resize 320×568 / 430×932 /
768×1024, Time Shift setelah portal, presenter setelah restore, tidak ada overlay
Game Over saat Rewind, fatal kedua, Home/Run Again dan jadwal spawn otomatis.


## Validasi akhir dan batasan

- `flutter analyze`: **No issues found**.
- `flutter test`: **201 test lulus** = 168 regresi Tahap 1–6 + 33 Tahap 7
  (23 unit/integrasi, 8 scene, 2 stress).
- `flutter build apk --debug`: berhasil.
- `apksigner verify --verbose`: **Verifies**, APK Signature Scheme v2 valid,
  satu signer debug.
- APK: `build/app/outputs/flutter-apk/app-debug.apk`, **168.266.669 byte**.
- SHA-256: `76239227d606eb5bc26ef1d4cc7afea2153236b99d6a56178010df6951199707`.
- Checksum file Android terhadap baseline sebelum Tahap 7: semuanya cocok.
- `adb devices -l`: belum ada perangkat/emulator tersambung.

Cuplikan badge, aura/trail/zoom, HUD dan efek Rewind dari widget test sudah ditinjau.
Font widget test Ahem membuat teks pada cuplikan berbentuk kotak; isi label dan
status sebenarnya diverifikasi dengan widget assertion.

Belum dapat diverifikasi tanpa perangkat: instalasi/launch APK, feel kontrol dan
pacing, kelancaran efek/restore pada GPU/CPU nyata, penggunaan memori/suhu selama
run panjang, serta lifecycle Android nyata. Biaya restore RNG existing pada run
sangat panjang juga perlu profiling perangkat. Tidak ada klaim benchmark FPS
atau heap Android dari simulasi ini.

## Daftar file dibuat/diubah

Daftar ini dibandingkan dengan baseline Tahap 6, karena sebagian besar source
project belum tercatat dalam commit Git awal.

### Dibuat

- [lib/features/game/components/power_up_effect_component.dart](../lib/features/game/components/power_up_effect_component.dart)
- [lib/features/game/components/power_up_pickup_component.dart](../lib/features/game/components/power_up_pickup_component.dart)
- [lib/features/game/models/game_snapshot.dart](../lib/features/game/models/game_snapshot.dart)
- [lib/features/game/models/power_up_config.dart](../lib/features/game/models/power_up_config.dart)
- [lib/features/game/models/power_up_pickup_data.dart](../lib/features/game/models/power_up_pickup_data.dart)
- [lib/features/game/models/power_up_state.dart](../lib/features/game/models/power_up_state.dart)
- [lib/features/game/models/power_up_type.dart](../lib/features/game/models/power_up_type.dart)
- [lib/features/game/models/simulation_snapshots.dart](../lib/features/game/models/simulation_snapshots.dart)
- [lib/features/game/models/spawn_plan.dart](../lib/features/game/models/spawn_plan.dart)
- [lib/features/game/presentation/power_up_hud.dart](../lib/features/game/presentation/power_up_hud.dart)
- [lib/features/game/systems/power_up_manager.dart](../lib/features/game/systems/power_up_manager.dart)
- [lib/features/game/systems/power_up_pickup_manager.dart](../lib/features/game/systems/power_up_pickup_manager.dart)
- [lib/features/game/systems/reward_ledger.dart](../lib/features/game/systems/reward_ledger.dart)
- [lib/features/game/systems/rewind_buffer.dart](../lib/features/game/systems/rewind_buffer.dart)
- [lib/features/game/systems/rewind_manager.dart](../lib/features/game/systems/rewind_manager.dart)
- [lib/features/game/systems/simulation_random.dart](../lib/features/game/systems/simulation_random.dart)
- [test/game/power_up_scene_test.dart](../test/game/power_up_scene_test.dart)
- [test/game/power_up_system_test.dart](../test/game/power_up_system_test.dart)
- [test/game/rewind_stress_test.dart](../test/game/rewind_stress_test.dart)
- [docs/stage-7.md](../docs/stage-7.md)

### Diubah

- [lib/features/game/components/chrono_shard_component.dart](../lib/features/game/components/chrono_shard_component.dart)
- [lib/features/game/models/collectible_data.dart](../lib/features/game/models/collectible_data.dart)
- [lib/features/game/models/obstacle_data.dart](../lib/features/game/models/obstacle_data.dart)
- [lib/features/game/models/portal_data.dart](../lib/features/game/models/portal_data.dart)
- [lib/features/game/models/timeline_variant.dart](../lib/features/game/models/timeline_variant.dart)
- [lib/features/game/presentation/game_screen.dart](../lib/features/game/presentation/game_screen.dart)
- [lib/features/game/systems/chrono_energy_manager.dart](../lib/features/game/systems/chrono_energy_manager.dart)
- [lib/features/game/systems/collectible_manager.dart](../lib/features/game/systems/collectible_manager.dart)
- [lib/features/game/systems/energy_pickup_manager.dart](../lib/features/game/systems/energy_pickup_manager.dart)
- [lib/features/game/systems/era_transition_manager.dart](../lib/features/game/systems/era_transition_manager.dart)
- [lib/features/game/systems/pickup_collision.dart](../lib/features/game/systems/pickup_collision.dart)
- [lib/features/game/systems/portal_manager.dart](../lib/features/game/systems/portal_manager.dart)
- [lib/features/game/systems/runner_movement.dart](../lib/features/game/systems/runner_movement.dart)
- [lib/features/game/systems/runner_session.dart](../lib/features/game/systems/runner_session.dart)
- [lib/features/game/systems/spawn_manager.dart](../lib/features/game/systems/spawn_manager.dart)
- [lib/features/game/systems/time_shift_manager.dart](../lib/features/game/systems/time_shift_manager.dart)
- [lib/features/game/systems/timeline_manager.dart](../lib/features/game/systems/timeline_manager.dart)
- [lib/features/game/time_skip_game.dart](../lib/features/game/time_skip_game.dart)
- [test/game/collectible_manager_test.dart](../test/game/collectible_manager_test.dart)
- [test/game/portal_scene_test.dart](../test/game/portal_scene_test.dart)
- [test/game/runner_session_test.dart](../test/game/runner_session_test.dart)
- [test/game/time_shift_stress_test.dart](../test/game/time_shift_stress_test.dart)
- [README.md](../README.md)

Fixture stress obstacle/shard/Time Shift lama menonaktifkan power-up untuk tetap
menguji mekanik sebelumnya secara terisolasi. Assertion lama dipertahankan.
Batas scene portal bertambah satu untuk komponen efek power-up tetap; registry
pickup/rewind memiliki pengujian bounded tersendiri. RNG obstacle/energy/portal
lama tetap mempertahankan sequence seed sebelumnya.
