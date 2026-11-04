# Tahap 4 — Chrono Energy + Time Shift

Implementasi Android offline dengan Flutter/Flame existing. Konfigurasi Android,
toolchain, dan dependensi tidak diubah. Timeline A/B merupakan alternatif jalur
pada environment placeholder yang sama; era dan portal tetap di luar tahap ini.

## File

| Status | File |
|---|---|
| Baru | `lib/features/game/components/chrono_energy_pickup_component.dart` |
| Diubah | `lib/features/game/components/obstacle_component.dart` |
| Baru | `lib/features/game/components/time_shift_effect_component.dart` |
| Diubah | `lib/features/game/components/track_component.dart` |
| Baru | `lib/features/game/models/chrono_energy_config.dart` |
| Baru | `lib/features/game/models/chrono_hud.dart` |
| Diubah | `lib/features/game/models/collectible_data.dart` |
| Baru | `lib/features/game/models/time_shift_config.dart` |
| Baru | `lib/features/game/models/timeline_state.dart` |
| Baru | `lib/features/game/models/timeline_variant.dart` |
| Baru | `lib/features/game/presentation/chrono_energy_bar.dart` |
| Diubah | `lib/features/game/presentation/game_screen.dart` |
| Diubah | `lib/features/game/presentation/runner_hud.dart` |
| Baru | `lib/features/game/presentation/time_shift_button.dart` |
| Baru | `lib/features/game/systems/chrono_energy_manager.dart` |
| Diubah | `lib/features/game/systems/collectible_manager.dart` |
| Diubah | `lib/features/game/systems/collectible_safety.dart` |
| Baru | `lib/features/game/systems/energy_pickup_manager.dart` |
| Baru | `lib/features/game/systems/pickup_collision.dart` |
| Diubah | `lib/features/game/systems/runner_session.dart` |
| Baru | `lib/features/game/systems/time_shift_manager.dart` |
| Baru | `lib/features/game/systems/timeline_manager.dart` |
| Diubah | `lib/features/game/time_skip_game.dart` |
| Baru | `test/game/time_shift_scene_test.dart` |
| Baru | `test/game/time_shift_stress_test.dart` |
| Baru | `test/game/time_shift_test.dart` |
| Diubah | `README.md` |
| Baru | `docs/stage-4.md` |

## Simulasi dan varian obstacle

- `TimelineManager.pair` menyiapkan dua himpunan obstacle nyata. Pada satu-barrier
  wave, B menempatkannya pada lane lain; pada dua-barrier wave, B menyisakan satu.
  Safe lane bersama tetap terbuka, sehingga selalu ada escape tanpa memakai energy.
- Semua varian bergerak dalam jarak dunia yang sama dan mempunyai ID berbeda.
  Hanya `enabled(activeTimeline)` yang dipakai oleh collider/presenter. Status
  `active` pada data tetap berarti objek belum despawn; pemilihan timeline terpisah.
- `RunnerSession.requestTimeShift` hanya menerima request saat playing. Request
  tunggal dikomit pada awal simulation step: validasi, konsumsi energy, timeline,
  suppression hazard dekat, cooldown, lalu efek. Input berulang tidak menumpuk.
- Pergantian tidak mengubah movement atau distance. Update gerakan normal tetap
  berjalan setelah commit. HUD/track/obstacle membaca snapshot hasil yang sama.
- Tidak ada bonus score shift; formula tetap base distance score + shard bonus.

## Safety

Radius efektif = maksimum dari `timelineShiftSafetyDistance` dan:

```text
maxSpeed × (reactionTime + safetyMargin + actionRemaining
  + 2 × laneChangeDuration + pendingLaneDuration)
  + (playerDepth + obstacleDepth) / 2
```

Varian yang baru dipilih di dalam radius itu dinonaktifkan sampai grup despawn.
Suppression bersifat permanen untuk instance hazard tersebut: tidak ada timer
aktivasi ulang yang bisa memunculkan collider di tubuh player. Di luar radius,
hazard tetap aktif dengan waktu reaksi yang cukup. Setiap varian tetap memiliki
safe lane. Aturan ini konservatif; shift dekat obstacle dapat mengosongkan baris.

Shard dan orb divalidasi terhadap **gabungan kedua varian**, dan koridor reward
melarang spawn obstacle berikutnya yang memotongnya. Orb ditambahkan setelah
trail shard tervalidasi, bukan menggantikan shard. Perpanjangan trail memakai
koridor yang telah disertifikasi dan reservasi tail-nya. Jika rute tidak aman,
spawn pickup dilewati.

## Resource, pickup, dan lifecycle

`ChronoEnergyManager` memiliki nilai tersendiri dari counter shard. Konsumsi gagal
jika kurang dari biaya; restore dijepit ke maximum. Tidak ada regenerasi pasif.
Orb amber berikon petir memakai `CollectibleType.chronoEnergy`; shard cyan memakai
`chronoShard`. Kedua manager menolak tipe pickup yang bukan miliknya.

`PickupCollision` berbagi geometri swept X/Z/vertikal, tetapi pemilik reward dan
resource tetap terpisah. Pickup langsung inactive/collected dan dibuang dari
storage aktif. Shift tidak membuat ulang koleksi atau ID, sehingga tidak ada
reward duplikat. Pickup terlewat dibuang setelah melewati despawn distance.

Pause/background membekukan resource, timer, kedua varian, serta efek berbasis
simulasi. Resume tidak otomatis melakukan shift yang tertunda. Game Over menolak
input. Run Again dan Home menghapus seluruh grup, suppression, orb, reservasi,
request, cooldown, serta efek; energy/timeline kembali ke default config.

## Parameter

| Config | Parameter | Default |
|---|---|---:|
| ChronoEnergyConfig | maximum / initial | 100 / 100 |
| ChronoEnergyConfig | shiftCost | 25 |
| ChronoEnergyConfig | pickupRestore | 20 |
| ChronoEnergyConfig | pickupSpawnChance | 0,35 per trail aman |
| ChronoEnergyConfig | pickupHalfExtent | 0,28 m |
| ChronoEnergyConfig | pickupSafetyMargin | 0,75 m |
| ChronoEnergyConfig | pickupTrailOffset | 2,5 m setelah shard terakhir |
| ChronoEnergyConfig | pickupElevation | 0,8 m |
| ChronoEnergyConfig | pickupSeed | 41 |
| TimeShiftConfig | cooldown | 1,5 detik |
| TimeShiftConfig | timelineShiftSafetyDistance | 28 m minimum |
| TimeShiftConfig | effectDuration | 0,3 detik |
| TimeShiftConfig | initialTimeline | primary / A |

Peluang spawn adalah usulan sebelum validasi safety. Maksimum satu orb per trail;
karena satu trail berisi 3–5 shard, energy pickup lebih jarang daripada shard.

## Validasi

- `flutter analyze`: tanpa masalah.
- `flutter test`: 105 lulus, termasuk 72 test Tahap 1–3 tanpa mengubah test lama.
- 24 unit test baru: energy/clamp, pickup terpisah, A↔B, cooldown, pause,
  movement tetap berlanjut, collider nyata, safety, identitas item, serta reset.
- 8 scene test baru: HUD/tombol, input gate, matching visual/collider pada frame
  shift, flash, energy pickup, background, tiga restart, Home, dan resize 320×568.
- 1 stress test menjalankan 300 shift pada masing-masing 30/60/120 FPS.
  Input bot dijadwalkan pada waktu yang sama di semua frame rate; simulasi
  gameplay tetap memakai substep maksimal 1/120 detik.
- Untuk mendanai ratusan shift, test mengisi energy melalui manager secara
  terkontrol. Ini fixture test, bukan regenerasi atau bonus di production.

| Simulasi | Shift | Distance (m) | Shard | Energy akhir | Puncak grup/shard/orb |
|---|---:|---:|---:|---:|---|
| 30 FPS | 300 | 10902,204726660526 | 644 | 0 | 2 / 7 / 2 |
| 60 FPS | 300 | 10902,204726660526 | 644 | 0 | 2 / 7 / 2 |
| 120 FPS | 300 | 10902,204726660526 | 644 | 0 | 2 / 7 / 2 |

Tidak ada fatal collision, ID collectible berganti/duplikat, overlap pickup
terhadap kedua varian, atau pertumbuhan objek yang tidak terbatas dalam stress.
Hasil ini memverifikasi simulasi; bukan pengukuran FPS atau profiling memori device.

`flutter build apk --debug` menghasilkan
`build/app/outputs/flutter-apk/app-debug.apk`; signature diverifikasi memakai
Android build-tools. Cloud belum memiliki perangkat/emulator Android: instalasi,
respons ibu jari, pacing/balancing resource, FPS/GPU/memori, dan lifecycle Android
nyata masih membutuhkan pengujian perangkat. Tidak melanjutkan Tahap 5.
