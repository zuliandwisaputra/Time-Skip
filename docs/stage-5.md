# Tahap 5 — Era / Map System

Tiga era playable dengan Flutter + Flame existing, Android-first dan offline.
Tidak ada perubahan konfigurasi Android/environment atau dependensi. Tidak ada
portal, auto-transition, final artwork/audio, save, maupun fitur Tahap 6.

## File

| Status | File |
|---|---|
| Diubah | `lib/features/game/components/chrono_energy_pickup_component.dart` |
| Diubah | `lib/features/game/components/chrono_shard_component.dart` |
| Baru | `lib/features/game/components/environment/background_component.dart` |
| Baru | `lib/features/game/components/environment/environment_component.dart` |
| Baru | `lib/features/game/components/environment/era_environment_layer.dart` |
| Baru | `lib/features/game/components/environment/midground_component.dart` |
| Baru | `lib/features/game/components/environment/roadside_component.dart` |
| Diubah | `lib/features/game/components/obstacle_component.dart` |
| Baru | `lib/features/game/components/obstacles/era_obstacle_painter.dart` |
| Diubah | `lib/features/game/components/time_shift_effect_component.dart` |
| Diubah | `lib/features/game/components/track_component.dart` |
| Baru | `lib/features/game/models/era_config.dart` |
| Baru | `lib/features/game/models/era_obstacle.dart` |
| Baru | `lib/features/game/models/era_type.dart` |
| Diubah | `lib/features/game/models/obstacle_data.dart` |
| Diubah | `lib/features/game/presentation/game_screen.dart` |
| Diubah | `lib/features/game/presentation/runner_hud.dart` |
| Baru | `lib/features/game/systems/era_manager.dart` |
| Diubah | `lib/features/game/systems/runner_session.dart` |
| Diubah | `lib/features/game/systems/spawn_manager.dart` |
| Diubah | `lib/features/game/systems/timeline_manager.dart` |
| Diubah | `lib/features/game/time_skip_game.dart` |
| Baru | `lib/features/game/world/era/cyber_config.dart` |
| Baru | `lib/features/game/world/era/era_catalog.dart` |
| Baru | `lib/features/game/world/era/modern_config.dart` |
| Baru | `lib/features/game/world/era/prehistoric_config.dart` |
| Baru | `test/game/era_scene_test.dart` |
| Baru | `test/game/era_simulation_test.dart` |
| Baru | `test/game/era_system_test.dart` |
| Diubah | `test/game/time_shift_stress_test.dart` |
| Diubah | `README.md` |
| Baru | `docs/stage-5.md` |

## EraConfig dan EraManager

`EraType` memiliki `prehistoric`, `modern`, dan `cyber`. `EraConfig` immutable
berisi id/type, displayName, background, track, obstaclePool, patterns, palet
Timeline A/B, collectible appearance, dan metadata ambience placeholder.
Konfigurasi tiap map berada di `world/era/`; `EraCatalog` memetakan type ke config.

`EraManager` menyimpan map aktif dan map terpilih sebagai default Run Again,
menyediakan pool serta appearance untuk timeline. `TimelineManager` tetap satu
sistem shared dan menjadi pemilik state A/B. Era tidak disimpan sebagai timeline.
`RunnerSession`, `SpawnManager`, dan `TimelineManager` berbagi instance EraManager.

## Visual dan depth

| Era | Visual A | Perubahan dekor B | Track |
|---|---|---|---|
| Prehistoric | Hijau tua, pegunungan/volcano, pohon, semak, batu, kabut | Pohon kehilangan daun/bercabang temporal, retakan summit dan tint berbeda | Jalur tanah |
| Modern City | Skyline, jendela, billboard, streetlight, construction zone | Pola jendela/signage/lampu alternatif | Asphalt dengan trotoar |
| Cyber City | Skyline neon, garis cahaya, hologram kotak, partikel digital | Hologram oval/glitch dan struktur garis alternatif | Road grid/energy accents |

Rendering memakai urutan background → midground → track → foreground roadside.
Tiga environment component tetap menggambar objek dalam jumlah terbatas; tidak
ada spawn component untuk setiap pohon/lampu/partikel. Semua koordinat mengikuti
canvas/proyeksi runner. Fase parallax hanya maju berdasarkan travel simulasi.
Identitas dekor roadside mengikuti siklus agar tidak berubah mendadak saat wrap.

## Obstacle pool dan gameplay

| Era | Lane change | Jump | Slide |
|---|---|---|---|
| Prehistoric | Large rock, prehistoric plant, dinosaur foot | Lava crack | Fallen tree |
| Modern City | Parked vehicle, construction equipment | Traffic barrier, construction cone | Road sign/overhead beam |
| Cyber City | Robot hazard, hover vehicle | Energy barrier | Security drone, laser gate |

Ada 15 appearance vector. `EraObstacle` menyimpan era, appearance, behavior, dan
warna; `ObstacleData.definition` menghubungkan model dengan pool. Hitbox tetap
berasal dari behavior dan `RunnerConfig`, tidak dari gambar. Setiap bentuk memakai
outline collider konservatif serta simbol silang/panah atas/panah bawah untuk
menjaga readability. Collider jump/slide tidak diduplikasi per visual.

Urutan pola empat-wave:

- Prehistoric: lane → jump → slide → dua lane.
- Modern City: lane → slide → jump → dua lane.
- Cyber City: jump → lane → slide → dua lane.

Speed, progression difficulty, minimum gap, reaction budget, dan batas lane sama
seperti Tahap 2–4. Variasi gameplay berasal dari urutan pola dan pool data; tidak
ada multiplier difficulty per-era atau balancing kompleks baru.

## Timeline dan collectible

Pairing A/B masih memindahkan hazard atau membuka lane tambahan. Varian B memakai
appearance berikutnya yang mempunyai behavior kompatibel dalam pool era itu.
Switch tetap atomik; state movement, distance, score, shard, energy, cooldown,
dan safety radius mengikuti Tahap 4. Time Shift tidak mengganti era.

Shard dan energy pickup tetap model/ID yang sama di kedua timeline dan semua era.
Diamond cyan/orb amber mempertahankan fungsi dan bentuk utamanya; config era hanya
mengatur halo. Pickup safety divalidasi terhadap kedua varian sekaligus, dan
koridor reward tetap melindungi spawn obstacle berikutnya. Tidak ada currency baru.

## Lifecycle dan debug selection

`TimeSkipGame.selectEra(type)` adalah API debug internal yang mengganti pilihan
lalu mereset seluruh run. `RunnerSession.selectEra(type)` menyediakan versi model
untuk test. Pemilihan ini bukan transisi gameplay atau portal.

Run Again/Home membuang kedua varian obstacle, shard, orb, efek, reservasi jalur,
request shift, dan cooldown; energy kembali default dan timeline kembali A
(atau initialTimeline yang dikonfigurasi). Environment lama dinonaktifkan dan
dilepas dari parent sebelum layer baru dipakai. Map kembali ke pilihan debug/config.
Track/player digunakan ulang dengan phase/gerakan direset.

Pause/background menghentikan travel, parallax, simulasi, pickup, dan efek.
Resize hanya mengganti proyeksi; tidak mengubah era, timeline, posisi dunia,
phase, hitbox, atau resource.

Pilih era melalui `TimeSkipGame(initialEra: EraType.cyber)` atau, di terminal cloud:

```sh
source /workspace/toolchains/flutter-env.sh
cd /workspace/Time-Skip
flutter build apk --debug --dart-define=TIME_SKIP_ERA=cyber
```

Nilai yang diterima: prehistoric / modern / cyber. Default adalah prehistoric.
Nama lain ditolak. Tidak ada selector debug pada UI final; hanya label map aktif.

## Parameter tuning

- `EraConfig`: display name, obstacle pool, urutan `EraSpawnPattern`, palet A/B.
- `EraPalette`: sky, ground, silhouette, road, accent, marking, flash,
  dan `alternateDecor` untuk cabang visual alternatif.
- `EraBackgroundConfig`: style, far/mid parallax, roadside spacing/count.
- `EraTrackConfig`: style, edge width, marking length.
- `EraCollectibleAppearance`: shard glow, energy glow, glow scale.
- `EraObstacle`: appearance, behavior, warna; tiap pool harus mencakup lane/jump/slide.
- `EraAmbienceConfig.placeholderId`: metadata saja; tidak memutar audio.
- RunnerConfig, ChronoEnergyConfig, dan TimeShiftConfig tetap menjadi sumber
  parameter gameplay bersama. Tidak ada angka speed/collision baru di renderer.

## Validasi

- `flutter analyze`: tanpa masalah.
- `flutter test`: 140 lulus, terdiri dari 105 test sebelumnya dan 35 test baru.
- 22 unit/model/renderer test: tiga config, seluruh pool, collider A/B, safety,
  pickup satu kali, reset, selection, difficulty, dan render seluruh 15 obstacle.
- 10 scene test: load A/B, glow sesuai era, pause/background, resize pada
  320×568 / 430×932 / 768×1024, pickup, Game Over/Run Again, dan 12 map reset.
- 3 simulation test: tiap era menjalankan 300 shift di masing-masing 30/60/120 FPS.
  Helper stress Tahap 4 ditambah parameter initialEra; assertion lama dipertahankan.
  Input bot dijadwalkan identik. Energy diisi ulang terkontrol oleh fixture untuk
  mendanai ratusan shift; produksi tetap tanpa passive regeneration.

| Era | FPS | Shift per simulasi | Distance (m) | Shard | Energy akhir | Puncak grup/shard/orb |
|---|---|---:|---:|---:|---:|---|
| Prehistoric | 30 / 60 / 120 | 300 | 10902,204726660526 | 644 | 0 | 2 / 7 / 2 |
| Modern City | 30 / 60 / 120 | 300 | 10902,204726660526 | 644 | 0 | 2 / 7 / 2 |
| Cyber City | 30 / 60 / 120 | 300 | 10902,204726660526 | 644 | 0 | 2 / 7 / 2 |

Total 2.700 shift khusus simulasi era, ditambah 900 dari regresi Tahap 4.
Tidak ada collision fatal atau overlap pickup/obstacle selama stress. Identitas
pickup dan jumlah objek tetap konsisten. Environment tetap tiga component, dan
scene test membatasi total root children ≤20 selama pergantian map berulang.
Hasil simulasi/lifecycle ini bukan benchmark FPS atau profiling memori Android.

Build default: `flutter build apk --debug` menghasilkan
`build/app/outputs/flutter-apk/app-debug.apk` dengan Prehistoric sebagai map awal.
Signature APK diverifikasi, dan checksum file Android cocok dengan baseline.
Cloud belum memiliki perangkat/emulator terhubung. Instalasi/launch, kenyamanan
swipe/tombol, readability pada ponsel nyata, balancing tiap pool, FPS/GPU/memori,
dan lifecycle Android masih memerlukan pengujian perangkat.
