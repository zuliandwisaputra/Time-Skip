# Time Skip — catatan teknis

Dokumen ini adalah README teknis lengkap yang sebelumnya berada di halaman
utama repositori. Ringkasan untuk pengunjung ada di [README utama](../README.md).

Fase aktif: **Fase E — Final Candidate untuk playtest Android**.
Fase A–D dipertahankan. Lihat [laporan Fase E](phase-e.md),
[informasi APK final dan hasil validasi](final-candidate.md),
[preview aktual](previews/final/index.html), serta
[checklist Android fisik](final-playtest-checklist.md).
Kandidat ini belum rilis publik; menunggu hasil playtest/persetujuan pengguna.
Source, aset, dokumentasi dan tes Fase A–E disiapkan sebagai satu commit final
atas persetujuan pengguna pada 6 November 2026. APK/cache/build tidak disimpan di Git.

## Overhaul realisme visual (November 2026)

Rombakan presentasi atas masukan playtest: **jalan kini menyambung sampai titik
hilang di cakrawala** dengan kabut atmosfer (tidak ada lagi "ujung jalan"),
pemandangan pinggir jalan tertambat di posisi dunia dan bergerak tepat dengan
kecepatan lari sampai ratusan meter, fauna/lalu lintas bergerak, kamera yang
mengikuti lajur/bank/dip saat mendarat, partikel udara, serta animasi Julian &
Salsa baru (siklus lari 12 frame, lompat dengan tolakan–tuck–mendarat, slide
dengan transisi, debu kaki, skala pose konsisten). Simulasi, collision dan
ekonomi tidak berubah. Detail, cara membangun ulang aset, dan batasannya:
[docs/visual-realism-overhaul.md](visual-realism-overhaul.md);
perbandingan sebelum/sesudah di [docs/previews/realism/](previews/realism/).

Time Skip Android offline, portrait, menggunakan Flutter dan Flame.
Tahap 10 menambahkan **visual/audio polish, graphics quality, branding, optimasi
dan validasi release** di atas runner, karakter, progression, Missions,
Achievements dan Broken Timeline Tahap 1–9.
Home menyediakan RUN, MISSIONS, CHARACTERS, ACHIEVEMENTS, PLAYER STATS, SETTINGS.

**Arsip playtest Tahap 10 (bukan APK final candidate):** [unduh Time-Skip-v1.0.0-test.apk](https://github.com/zuliandwisaputra17-stack/Time-Skip/raw/f09c690c8cb2eaab6eaf83b9e761525c7a9e7cc6/distribution/Time-Skip-v1.0.0-test.apk)
(universal, Android 7.0+, 48,523 MiB). [Panduan instalasi dan checksum](../distribution/README.md).
APK menggunakan debug signing existing untuk pengujian.

Ada 10 mission (maksimal 3 slot), 14 achievement permanen, Claim anti-duplikat,
save schema v2 dengan migration v1, serta mixed-era late-run mulai 5.000 m.
Game tetap offline, tanpa backend/login/cloud save. Karakter tetap kosmetik;
belum ada monetisasi, shop kompleks atau branching era. Artwork vector dan
19 audio original ringan tersedia sebagai polished placeholders.
Detail katalog, reward, event, formula, integrasi dan validasi tersedia di
[laporan Tahap 9](stage-9.md) dan [laporan Tahap 10](stage-10.md).
Versi **1.0.0+1**. Build release masih memakai **debug signing untuk validasi**;
application ID masih placeholder, belum paket produksi Play Store.

## Toolchain cloud

- Flutter stable **3.47.8**, Dart **3.13.7**.
- Flame **1.38.2**, dikunci bersama dependensi lain dalam `pubspec.lock`.
- Local save: **shared_preferences 2.5.6**, async API/backend Android DataStore.
- Audio offline: **audioplayers 6.8.1**, lima tema dan 16 SFX Ogg/Vorbis original.
- Android SDK platform **36**, build-tools **36.0.0**, platform-tools **37.0.1**.
- Android command-line tools **19.0**, NDK **28.2.13676358**.
- JDK Temurin **21.0.13+9**.
- Application ID sementara: `com.example.time_skip`.

Aktifkan toolchain di terminal cloud:

```sh
source /workspace/toolchains/flutter-env.sh
cd /workspace/Time-Skip
flutter pub get --enforce-lockfile
flutter analyze
flutter test
flutter build apk --debug
```

APK debug dihasilkan di `build/app/outputs/flutter-apk/app-debug.apk`.
Jika perangkat/emulator Android tersedia di cloud, gunakan `flutter devices`,
lalu `flutter run -d <id-perangkat-android>`.

## Tahap 10: polish dan kandidat release

Lima karakter mempunyai pose/siluet/trail berbeda tanpa keuntungan stat. Ketiga
era dan Broken Timeline memakai detail vector ringan. Time Shift, Portal,
Rewind, Boost, Magnet, shard dan energy mendapat feedback visual/audio. Home,
preview karakter, mission/achievement dan result diperjelas; HUD kini memakai
live total score: `floor(distance × 10) + physicalShards × 50 + floor(brokenDistance × 2.5)`.

Audio original offline berjumlah 19 file Ogg (204.441 byte), dengan preload,
crossfade, mute terpisah dan lifecycle cleanup. Low/Medium/High serta Reduced
Camera Motion aktif. Entry point balancing: `lib/config/game_balance.dart`;
angka gameplay/ekonomi tetap konservatif seperti Tahap 9.

Build kandidat di cloud:

```sh
flutter build apk --release
flutter build apk --release --split-per-abi
flutter build appbundle --release
python3 tools/audit_artifacts.py build/app/outputs/flutter-apk/*.apk \
  build/app/outputs/bundle/release/app-release.aab
```

Ukuran, path, dependency/asset audit, detail file, hasil stress dan checklist
perangkat ada di [docs/stage-10.md](stage-10.md). Semua release artifact masih
**debug-signed untuk validasi**; production signing dan application ID final
belum ditetapkan. Android fisik/emulator belum tersedia untuk FPS, RAM, thermal,
audio/haptic, human playability dan install/cold-start testing.

Validasi akhir: analyzer bersih, **289 tes lulus**, semua APK lolos signature v2,
dan AAB lolos `bundletool validate`. Ukuran final:

| Artifact | MiB |
| --- | ---: |
| Debug | 150,831 |
| Release universal | 48,523 |
| Release ARM64 / ARMv7 / x86_64 | 17,178 / 14,686 / 18,600 |
| AAB (upload bundle, bukan download per-device) | 47,813 |

## Struktur

```text
lib/
  main.dart                         # Inisialisasi Flutter dan portrait
  app/time_skip_app.dart            # Tema dan root aplikasi
  app/app_shell.dart                # Splash, navigation, satu game, result commit
  models/                          # PlayerProgress, GameSettings, CharacterConfig
  services/save_service.dart       # Storage interface + preferences JSON adapter
  features/home/                   # Splash, Home dan shared menu scaffold
  features/characters/             # Preview, unlock dan selection
  features/stats/                  # Permanent player statistics
  features/settings/               # Preferences dan reset confirmation
  features/progression/            # Serialized save/reward/unlock/claim transactions
  features/missions/               # Mission config, progress, manager, screen
  features/achievements/           # Permanent achievement config/manager/screen
  features/objectives/             # Event tracker, shared progress, notice queue
  features/game/
    components/
      player_component.dart        # Player visual dan batas tubuh lokal
      track_component.dart         # Track bergerak mengikuti travel simulasi
      obstacle_component.dart      # Presenter obstacle dan registry/lifecycle
      chrono_shard_component.dart  # Kristal cyan, pickup effect, registry/lifecycle
      chrono_energy_pickup_component.dart # Orb amber dan lifecycle
      time_shift_effect_component.dart    # Flash/partikel mengikuti era
      portal_component.dart        # Ring, trigger visual, registry/lifecycle
      era_transition_effect_component.dart # Radial ring dan fade ringan
      power_up_pickup_component.dart # Badge Magnet/Boost/Rewind + lifecycle
      power_up_effect_component.dart # Aura, trail, streak dan efek Rewind
      environment/                 # Background, midground, roadside, lifecycle
      obstacles/era_obstacle_painter.dart # 15 placeholder obstacle vector
    input/swipe_input.dart         # Filter gesture, satu aksi per sentuhan
    models/
      movement_config.dart         # Parameter gerakan dalam unit dunia/detik
      portal_config.dart / portal_data.dart # Milestone, safety, urutan, trigger
      era_title_state.dart         # Snapshot title untuk UI
      power_up_{type,config,state,pickup_data}.dart # Data dan tuning power-up
      game_snapshot.dart / simulation_snapshots.dart # Deep snapshot simulasi
      spawn_plan.dart              # Data rencana wave, ekspor API lama tetap ada
      run_state.dart               # playing/paused/transitioning/gameOver/menu; state tubuh
      runner_config.dart           # Parameter obstacle, spawn, score, difficulty
      obstacle_type.dart           # Lane / jump / slide; collision fatal
      obstacle_data.dart           # Lane, jarak, hitbox dunia, active state
      run_result.dart              # Hasil run, base/bonus/final score, nilai HUD
      collectible_data.dart        # Data shard, tipe/pola, koridor jalur aman
      collectible_config.dart      # Parameter spawn, hitbox, feedback shard
      era_type.dart / era_config.dart # Map dan konfigurasi appearance/gameplay
      era_obstacle.dart             # Pool appearance + klasifikasi behavior
      timeline_state.dart / timeline_variant.dart # A/B terpisah dari era
      chrono_energy_config.dart / time_shift_config.dart # Energy dan shift
    systems/
      runner_movement.dart         # Simulasi gerakan dan reset player
      runner_session.dart          # Pemilik simulasi satu run
      portal_manager.dart / portal_trigger.dart # Spawn aman dan swept entry
      era_transition_manager.dart  # Clock, midpoint commit, fade title
      power_up_manager.dart / power_up_pickup_manager.dart # Aktivasi dan spawn
      rewind_manager.dart / rewind_buffer.dart # Restore dan riwayat bounded
      reward_ledger.dart            # Anti-duplicate reward dalam rewind horizon
      simulation_random.dart        # RNG khusus power-up dengan state eksplisit
      spawn_manager.dart           # Pola sederhana dan pemeriksaan jalur aman
      collision_manager.dart       # Swept hitbox dunia
      difficulty_manager.dart      # Kurva speed dan interval spawn
      score_manager.dart           # Base score + bonus shard
      collectible_manager.dart     # Spawn pola, pickup nonfatal, counter, cleanup
      collectible_safety.dart      # Validasi rute terhadap obstacle dan trail lain
      era_manager.dart             # Era terpilih, config aktif, default restart
      timeline_manager.dart        # Pasangan obstacle A/B dan shift safety
      time_shift_manager.dart      # Request atomik, cooldown, state efek
      chrono_energy_manager.dart / energy_pickup_manager.dart # Resource dan orb
    world/runner_projection.dart  # Proyeksi lane/dunia ke canvas 2.5D
    world/era/                     # Catalog + config prehistoric/modern/cyber
    presentation/
      game_screen.dart             # GameWidget, pause/menu, input gate
      era_title_overlay.dart       # Title/subtitle dari EraConfig
      power_up_hud.dart             # Timer Magnet/Boost dan status Rewind
      runner_hud.dart              # Distance, base score, shard, pause
      shard_counter.dart           # Counter dengan pulse singkat
      format_run_number.dart       # Format angka bersama HUD dan hasil run
      game_over_overlay.dart       # Hasil run, RUN AGAIN, HOME
    time_skip_game.dart            # Penghubung simulasi dan komponen
test/game_smoke_test.dart           # Tes scene, swipe, pause, lifecycle, resize
test/game/runner_movement_test.dart # Tes aturan gerakan dan proyeksi
test/game/swipe_input_test.dart     # Tes pengenalan gesture
test/game/runner_session_test.dart # Tes spawn, collision, progression, fairness
test/game/runner_scene_test.dart   # Tes integrasi obstacle, HUD, restart, menu
test/game/collectible_manager_test.dart # Spawn/pickup/safety/score/lifecycle
test/game/collectible_scene_test.dart   # Shard/HUD/efek/pause/reset/resize
test/game/time_shift*_test.dart        # Energy, shift, UI, stress
test/game/era*_test.dart               # Pool, timeline, scene, cleanup, simulasi
test/game/portal*_test.dart            # Milestone, transition, lifecycle, stress
test/game/power_up*_test.dart / rewind_stress_test.dart # Power-up dan snapshot
test/progression/                 # Codec, adapter, reload, wallet/unlock/stats safety
test/app/                         # Splash/menu/result/back/settings/lifecycle
android/                           # Host Android Kotlin
```

Orientasi dikunci melalui Flutter dan manifest Android. Android versi baru dapat
mengabaikan penguncian orientasi pada layar besar; target awalnya ponsel portrait.
Komponen gameplay berikutnya dapat ditambahkan dalam folder fitur game tanpa
memperbesar `main.dart`.

## Kontrol dan gerakan

- Swipe kiri/kanan: berpindah satu target lane, terbatas pada lane 0–2. Player
  mulai di lane tengah. Posisi diinterpolasi dengan kurva smoothstep; pembalikan
  arah dimulai dari posisi saat ini tanpa teleport.
- Swipe atas: jump parabola dengan fase naik, puncak, dan turun. Jump/slide baru
  diabaikan selama aksi tubuh belum selesai. Perpindahan lane tetap diperbolehkan.
- Swipe bawah: slide singkat, mengurangi tinggi visual dan `localHitbox`.
  Collision memakai lebar tubuh, tinggi tubuh, serta elevasi jump yang sama.
- Tap **TIME SHIFT** di kanan bawah: mengganti timeline, memakai 25 Chrono
  Energy, dengan cooldown 1,5 detik. Orb amber memulihkan 20 energy.
- Pause: membekukan player, obstacle, shard, energy pickup, efek, track, distance,
  score, cooldown, dan timer spawn.
  Input gameplay diabaikan.
  Aplikasi yang masuk background otomatis pause dan menunggu tombol Resume.
- Track menggunakan fase marka berulang yang digerakkan oleh travel simulasi.
  `RunnerSession` menyimpan distance dalam meter, terpisah dari rendering pixel.
- Ukuran player serta posisi lane/horizon dihitung dari ukuran canvas. Frame
  delta dibatasi agar hitch panjang tidak menyebabkan lompatan simulasi besar.

Parameter pada `MovementConfig`:

| Parameter | Default | Fungsi |
|---|---:|---|
| `runSpeed` | 12 unit/detik | Kecepatan scroll; dapat diubah lewat movement system |
| `laneChangeDuration` | 0,20 detik | Durasi perpindahan lane |
| `jumpDuration` | 0,80 detik | Durasi naik sampai mendarat |
| `jumpHeight` | 1,35 unit | Ketinggian jump maksimal |
| `slideDuration` | 0,65 detik | Durasi slide |
| `standingHeight` / `slidingHeight` | 1,50 / 0,60 unit | Tinggi tubuh dan hitbox |
| `playerWidth` | 0,62 unit | Lebar tubuh |
| `laneWidth` / `hitboxWidthFactor` | 2 unit / 0,84 | Jarak antar-lane dan bagian lebar tubuh untuk collision |
| `trackLength` / `markerSpacing` | 72 / 6 unit | Panjang track visual dan interval marka |
| `maxFrameDelta` | 1/15 detik | Batas langkah simulasi saat frame terlambat |

`SwipeConfig` mengatur threshold 6,5% sisi canvas terpendek, dibatasi 24–48 logical
pixels, dominasi arah 1,25×, dan durasi gesture maksimal 600 ms. Tap kecil,
diagonal ambigu, serta pointer tambahan diabaikan. Satu sentuhan hanya menghasilkan
satu aksi; sentuhan baru diperlukan untuk perpindahan lane berikutnya.

Dependensi dan toolchain memerlukan Internet saat setup; aplikasi tidak memerlukan
Internet saat dimainkan. Manifest utama tidak meminta izin Internet. Manifest
debug/profile mengizinkannya untuk koneksi alat pengembangan Flutter.

## Simulasi run Tahap 2

`RunnerSession` memisahkan data/simulasi dari komponen Flame. Update dibagi menjadi
langkah maksimal 1/120 detik; dt yang masuk tetap dibatasi 1/15 detik seperti
Tahap 1. Distance bertambah sebesar `speed × dt` hanya saat playing. Score adalah
`floor(distance × pointsPerMeter × baseMultiplier)`, dengan default 10 poin/meter.
HUD menampilkan base score tersebut; bonus shard ditambahkan ke hasil akhir.
Tidak ada combo. Permanent wallet dan save ditangani lapisan progression Tahap 8,
terpisah dari RunnerSession.

Obstacle datang dalam siklus pola yang dapat direproduksi dari seed: barrier
satu lane (simbol silang), obstacle rendah untuk jump (panah atas), gate untuk
slide (panah bawah), lalu dua barrier dengan satu lane aman. Semua pola juga
menyediakan jalan keluar melalui lane. Tipe dibedakan dengan bentuk/simbol dan
warna; semuanya memakai hitbox dalam unit dunia, bukan pixel atau target lane.

Spawner memeriksa posisi lane interpolasi, aksi yang sedang berlangsung, waktu
reaksi, durasi perpindahan, dan kecepatan maksimum. Waktu menuju kontak harus
cukup untuk mencapai safe lane. Jarak antarbaris minimal dihitung dari waktu
reaksi + dua perpindahan lane + durasi jump/slide terpanjang + margin, dikalikan
kecepatan maksimum, ditambah ketebalan collider. Defaultnya **46,75 m**.
Jika tidak aman, spawn ditunda. Pola tidak langsung muncul di posisi player.

Collision menggunakan irisan interval lintasan X, jarak depan/belakang, dan
batas vertikal secara bersamaan. Target lane baru tidak langsung membuat pemain
aman; tubuh harus sudah keluar dari obstacle. Jump harus cukup tinggi, dan gate
slide hanya dapat dilewati dengan tubuh rendah. Langkah fatal mengakhiri run;
sisa waktu frame tidak diteruskan. Game Over membekukan hasil dan memblokir input.

RUN AGAIN membersihkan model, komponen obstacle/shard, efek pickup, dan counter
shard; reset lane/aksi/speed,
score/distance/timer/seed, lalu memulai sesi baru pada instance game yang sama.
HOME melakukan reset ke menu berhenti; RUN memulai kembali. Obstacle yang lewat
juga dihapus selama run agar daftar komponen tidak terus membesar.

Difficulty memakai `t = clamp(distance / 1500, 0, 1)` dan kurva smoothstep
`3t² − 2t³`. Speed naik halus dari 12 ke 24 m/detik, sedangkan interval spawn turun
dari 4 ke 2,8 detik. Label: Easy <500 m, Normal 500–1499 m, Hard ≥1500 m.
Speed dan frekuensi mencapai batas pada 1500 m; pergantian label tidak menimbulkan
lonjakan parameter. Interval spawn tetap tunduk pada pemeriksaan jarak aman.

Parameter utama pada `RunnerConfig`:

| Parameter | Default |
|---|---:|
| `maxSpeed` | 24 m/detik |
| `normalDistance` / `hardDistance` | 500 / 1500 m |
| `initialSpawnInterval` / `minimumSpawnInterval` | 4 / 2,8 detik |
| `initialGrace` | 1 detik |
| `spawnDistance` / `despawnDistance` | 55 m di depan / 8 m di belakang |
| `reactionTime` / `safetyMargin` | 0,45 / 0,25 detik |
| `obstacleWidth` / `obstacleDepth` | 1,45 / 0,65 m |
| `barrierHeight` / `jumpObstacleHeight` | 4 / 0,55 m |
| `slideClearance` / `slideTop` | 0,8 / 4 m |
| `playerDepth` | 0,5 m |
| `pointsPerMeter` / `baseMultiplier` | 10 / 1 |
| `shardBonusPerShard` | 50 poin |
| `simulationStep` | 1/120 detik |
| `spawnSeed` | 17 |

Lebar obstacle harus muat dalam lane. Batas jump/slide divalidasi terhadap
konfigurasi player agar tuning tidak meniadakan aksi penghindaran yang dimaksud.

## Chrono Shard Tahap 3

`CollectibleData` menyimpan lane, jarak dunia, elevasi, ukuran collider, jenis,
pola, dan status active/collected. `ChronoShardComponent` hanya memproyeksikan
model tersebut menjadi diamond cyan dengan glow sederhana; collision tidak
bergantung pada ukuran layar. Pickup memakai swept hitbox X/Z/vertikal dengan
irisan waktu yang sama, terpisah dari collision fatal obstacle. Setelah pickup,
shard langsung inactive, counter bertambah sekali, model dibersihkan, dan
komponen dilepas dari Flame. Enam garis kecil mengembang lalu memudar selama
0,28 detik; counter HUD melakukan pulse 180 ms. Tahap 10 menambahkan pickup SFX.

`CollectibleManager` mengusulkan pola ketika `SpawnManager` menerima wave obstacle:

- **Garis lurus:** 5 shard di lane aman, berjarak 5 m.
- **Perpindahan lane:** kiri → tengah → kanan, berjarak 24 m antar-shard.
- **Reward setelah obstacle:** 3 shard mulai 8 m setelah baris obstacle di lane aman.

Pola jump/slide khusus belum ditambahkan. Ketiga pola di atas selalu menyediakan
rute yang tidak mewajibkan aksi vertikal; jump/slide player tetap berfungsi.
Shard yang masih melampaui horizon 55 m disembunyikan sampai masuk jangkauan
render. Semua jarak dihitung dalam dunia, sehingga perspektif berubah saat resize
namun lokasi dan hitbox gameplay tetap sama.

Validasi rute mencakup lead time (reaksi, aksi yang masih berlangsung, dan
perpindahan lane), jarak antar-shard, transisi dari trail yang masih aktif,
koridor gerakan, dan waktu pemulihan setelah shard terakhir. Perhitungan memakai
kecepatan maksimum agar kenaikan difficulty tidak memotong waktu reaksi.
Semua jenis obstacle diperiksa secara konservatif, termasuk gate slide dan
obstacle jump. Pola tidak boleh memotong obstacle aktif. Jika tidak aman, sistem
mencoba garis lurus atau melewati spawn collectible untuk wave tersebut.

Koridor trail disimpan sementara: obstacle baru yang memotongnya ditunda,
sehingga jalur reward tidak berubah menjadi jebakan setelah shard terlihat.
Konsekuensinya, spacing obstacle bisa lebih renggang ketika trail panjang sedang
aktif. Koridor dibuang setelah lewat; shard yang terlewat dibuang di belakang
player. Tidak memakai pooling karena jumlah objek masih kecil dan terbatasi.

Formula hasil run:

```text
baseScore  = floor(distance × pointsPerMeter × baseMultiplier)
shardBonus = collectedShards × shardBonusPerShard
finalScore = baseScore + shardBonus
```

Default: 1.250 m dan 44 shard → 12.500 + 2.200 = **14.700 poin**.
Game Over membekukan final score, bonus, dan shard per-run. Run Again dan Home
menghapus state run tersebut setelah reward di-commit; wallet/save dan progression
permanen Tahap 8 tetap dipertahankan.

Parameter `CollectibleConfig`:

| Parameter | Default | Fungsi |
|---|---:|---|
| `lineCount` / `spacing` | 5 / 5 m | Jumlah dan jarak shard dalam garis |
| `laneStepSpacing` | 24 m | Jarak untuk pola pindah lane |
| `rewardCount` / `rewardOffset` | 3 / 8 m | Reward setelah obstacle |
| `elevation` / `halfExtent` | 0,8 / 0,22 m | Titik tengah vertikal dan setengah ukuran hitbox |
| `safetyPadding` | 0,5 m | Ruang tambahan terhadap obstacle |
| `pickupDuration` | 0,28 detik | Durasi efek pickup dunia |

Bonus poin dituning melalui `RunnerConfig.shardBonusPerShard`. Tuning yang
membuat lead time/jarak rute tidak cukup akan menyebabkan pola ditolak.

## Chrono Energy + Time Shift Tahap 4

Dokumentasi file, aturan simulasi, tuning, dan hasil stress test tersedia di
[docs/stage-4.md](stage-4.md).

`ChronoEnergyManager` menyimpan resource 0–100; awal run 100, biaya shift 25.
Tidak ada passive regeneration. `EnergyPickupManager` menawarkan maksimum satu
orb amber setelah trail shard yang diterima, dengan peluang default 35%.
Pickup memulihkan 20 energy, tidak menambah shard maupun score, dan memakai
validasi jalur terhadap kedua timeline sekaligus.

`TimelineObstacleSet` menyimpan varian A/B untuk satu baris obstacle. Varian B
memindahkan satu obstacle ke lane lain; baris dua barrier menjadi satu barrier.
Keduanya mempertahankan satu lane aman bersama. Distance semua varian bergerak
bersama, tetapi hanya varian aktif yang dipakai untuk collision dan rendering.

Tombol mengantrekan satu request. Pada awal langkah simulasi berikutnya,
`TimeShiftManager` memvalidasi ulang, memotong energy, mengganti timeline, menerapkan
safety, lalu mengaktifkan cooldown dan efek. Presenter membaca state hasil commit
yang sama dengan collision. Shift tidak mereset lane, jump/slide, distance, speed,
shard, atau score. Request yang belum diproses dibatalkan jika aplikasi pause.

Hazard baru dalam `timelineShiftSafetyDistance` (default 28 m) dinonaktifkan untuk
sisa umur grup tersebut. Radius efektif juga memperhitungkan kecepatan maksimum,
waktu reaksi, sisa aksi, perpindahan lane, margin, dan ketebalan collider. Hazard
tersebut tidak tiba-tiba aktif kembali di tubuh player, termasuk saat shift balik.
Hazard di luar radius tetap aktif dan harus dihindari.

Timeline A memakai tint hijau-biru, B ungu; flash dan enam garis partikel ringan
berlangsung 0,3 detik. Tombol menampilkan READY, COOLDOWN dengan progress, atau
NOT ENOUGH ENERGY. Seluruh efek shift dan countdown mengikuti waktu simulasi.
HUD menampilkan energy bar serta label timeline, terpisah dari shard.

Run Again/Home menghapus kedua varian obstacle, energy pickup, reservasi jalur,
request shift, cooldown, efek, dan counter aktivasi; energy dan timeline kembali
ke default config. Tidak ada objek collectible yang dibuat ulang saat shift,
sehingga item yang sudah diambil tidak dapat diambil lagi.

## Era / Map System Tahap 5

[docs/stage-5.md](stage-5.md) memuat daftar file, konfigurasi, pool obstacle,
aturan lifecycle, dan hasil simulasi lengkap.

| Era | Environment | Track | Pool obstacle |
|---|---|---|---|
| Prehistoric | Hutan, pohon, semak, batu, volcano, kabut | Tanah | large rock, fallen tree, lava crack, plant, dinosaur foot |
| Modern City | Gedung, trotoar, lampu, billboard, construction | Asphalt | traffic barrier, vehicle, cone, road sign, equipment |
| Cyber City | Skyscraper, neon, hologram, partikel digital | Energy road | drone, laser gate, energy barrier, robot, hover vehicle |

`EraConfig` mendefinisikan data map; `EraManager` memilih config. Timeline tetap
dimiliki `TimelineManager`. `SpawnManager` memilih behavior/pola dan appearance
dari pool era aktif, sementara pairing B memilih appearance kompatibel dan
mengubah lane seperti Tahap 4. Kurva speed/difficulty serta aturan safety tetap
sama. Urutan behavior empat-wave berbeda per era agar map juga memiliki variasi
pola gameplay.

Environment memakai tiga komponen tetap: background, midground, dan roadside;
track berada di antaranya. Parallax menggunakan travel simulasi dan fase siklik.
Dekorasi digambar ulang dengan jumlah tetap, bukan menambah child setiap spawn.
Reset/ganti era melepas ketiga komponen lama dan membuat layer baru dengan phase 0.
Pause/background membekukan phase, timeline, obstacle, dan collectibles.

Timeline B juga mengubah dekor: pohon bercabang/corrupted, pola jendela dan signage
alternatif, serta hologram glitch. Shard tetap diamond cyan dan energy tetap orb
amber; hanya glow yang mengikuti config era. Collider memakai behavior lane/jump/
slide yang sama; outline dan simbol aksi tetap ditampilkan pada setiap obstacle.

Pilih map pada constructor `TimeSkipGame(initialEra: EraType.modern)` atau melalui
compile-time config. Contoh build **di cloud**:

```sh
source /workspace/toolchains/flutter-env.sh
cd /workspace/Time-Skip
flutter build apk --debug --dart-define=TIME_SKIP_ERA=modern
```

Nilai: `prehistoric` (default), `modern`, atau `cyber`. `game.selectEra(...)`
tersedia sebagai API debug/test internal dan selalu memulai run baru yang bersih.
Run Again kembali ke map terpilih; Time Shift tidak pernah mengganti map.
APK validasi default membuka Prehistoric.

## Portal antar-era Tahap 6

[docs/stage-6.md](stage-6.md) memuat daftar perubahan, parameter, aturan
transisi, dan hasil pengujian.

Milestone pertama 750 m, berikutnya 750–1200 m dari spawn terakhir (seed 73).
Milestone merupakan batas minimum: wave baru ditahan sampai kedua timeline,
reward trail, recovery aksi, dan jeda Time Shift aman. Portal muncul 55 m di depan
pada lane player, dengan pendekatan bersih. Masuki ring untuk pindah era; portal
yang dilewatkan akan dibuang, lalu jadwal berikutnya tetap berjalan.

Transisi 1,2 detik memakai ring membesar dan color fade, tanpa loading screen.
World, distance, dan input berhenti selama transisi; environment dan timeline
berganti atomik di titik tengah. Total distance, score, shard, energy, speed, dan
difficulty dipertahankan. Default arrival Timeline A, cooldown shift direset,
lalu 30 m zona aman sebelum spawning normal dilanjutkan. Title era muncul dan
fade otomatis. Pause/background juga membekukan transisi; resume eksplisit.
Run Again kembali ke era awal yang dipilih, bukan era terakhir dari portal.

## Power-Up System Tahap 7

[docs/stage-7.md](stage-7.md) memuat arsitektur, semua parameter, kebijakan
reward, daftar file dan hasil validasi.

- **Chrono Magnet:** 8 detik, radius 12 m. Menarik shard menuju tubuh player,
  termasuk saat berpindah lane/jump/slide/Boost; orb energy dan power-up lain tetap
  memakai pickup normal. Aura cyan dan timer menunjukkan efek aktif.
- **Chrono Boost:** 5 detik, 1,75× speed difficulty saat itu; distance/score mengikuti
  speed aktual. Obstacle biasa tidak fatal. Wave baru ditahan, dan akhir Boost
  memiliki recovery protection 0,8 detik. Trail/streak serta zoom halus memberi
  feedback; speed kembali ke difficulty terbaru setelah selesai.
- **Rewind:** ambil badge ungu untuk menyiapkan satu charge per run. Fatal collision
  memulihkan snapshot aman sekitar 3 detik sebelumnya, dengan protection 0,8 detik
  dan efek singkat. Tanpa charge/riwayat aman, Game Over normal. Run Again mereset
  budget pemakaian; pickup tetap diperlukan untuk berstatus READY.

Pickup ditawarkan setelah 180 m, berikutnya 180–280 m dengan peluang 55%, hanya
ketika rute/reservasi aman. Badge hexagonal membedakannya dari shard, orb energy,
dan portal. Magnet + Boost boleh aktif bersamaan; pickup ulang default refresh.

Buffer 5 detik direkam setiap 0,1 detik, maksimal 51 snapshot. Restore mencakup
movement, obstacle kedua timeline, collectible, resource, timer, jadwal portal,
power-up dan RNG. Shard yang sudah dikumpulkan tetap menjadi milik run; energy
serta timer power-up kembali ke snapshot. Semua pickup yang sudah diklaim tetap
hilang, sehingga tidak bisa farming. Ledger ID dipangkas mengikuti rewind horizon.

Portal mempertahankan power-up dan membekukan timer selama transisi, tetapi
menghapus riwayat rewind lama: Rewind tidak melewati boundary portal. Pause juga
menghentikan semua timer, tarikan, snapshot dan efek. RUN AGAIN/HOME membersihkan
seluruh state power-up bersama state run existing.

## Application Shell dan Progression Tahap 8

[docs/stage-8.md](stage-8.md) memuat struktur navigation, schema save, aturan
transaksi, daftar file dan seluruh hasil validasi.

Splash 1,8 detik membuka Home dengan preview karakter, wallet, best records dan
RUN. Characters/Player Stats/Settings memakai Flutter. RUN pertama menampilkan
petunjuk singkat; status tutorial disimpan sebelum mulai game. Back saat bermain
membuka Pause, dan foreground menunggu Resume eksplisit.

Shard satu run terpisah dari **permanent wallet**. Saat Game Over, satu transaksi
ber-ID run menambahkan reward dan stats, memperbarui records, lalu save. Result
menampilkan wallet dan NEW BEST bila berlaku. RUN AGAIN/HOME menunggu save selesai;
Retry tersedia jika gagal. Rebuild, Back, retry dan reload tidak membayar run sama
lagi. Run Again mereset game yang sama, Home membersihkan dan melepasnya.

Karakter kosmetik: Kai gratis, Nova 2.500, Zero 4.000, Rex 6.000, Astra 10.000 shard.
Unlock memeriksa saldo/ownership dan menyimpan debit + unlock bersama. Selection
tersimpan dan warna/trail placeholder diteruskan ke PlayerComponent tanpa mengubah
movement atau collider.

Save awal Tahap 8 memakai schema 1; Tahap 9 menggunakan schema 2 dengan migrasi
v1 yang menjaga data lama. Save tetap satu JSON melalui SharedPreferencesAsync, dengan
storage/controller yang diinjeksi. Data invalid memakai default aman sambil
mempertahankan field valid. I/O failure tidak menimpa progress. Run yang belum
selesai tidak dilanjutkan setelah process restart; permanent progress tetap dimuat.

Settings: Music/SFX/Vibration ON, Graphics Medium, Reduced Camera Motion OFF.
Music/SFX mengontrol output audio offline; haptic mengikuti Vibration.
Reduced motion menonaktifkan zoom Boost dan mengurangi efek tambahan.
Graphics Low/Medium/High mengatur budget dekorasi, partikel, parallax dan distortion
tanpa mengubah gameplay. Reset Progress membutuhkan confirmation dan
**mempertahankan settings**, mengembalikan Kai/wallet/records/stats/tutorial ke default.

## Konfigurasi environment

SDK berada di `/workspace/toolchains/android-sdk`; Flutter ada di
`/workspace/toolchains/flutter`. Script `flutter-env.sh` juga mengaktifkan
JDK, cache Pub, lokasi konfigurasi Flutter, dan cache Gradle di `/workspace`.
`android/local.properties` lokal menunjuk ke SDK dan Flutter tersebut.

JDK memakai certificate trust store milik cloud. Wrapper `sdkmanager` dan
konfigurasi Gradle memakai proxy cloud dengan verifikasi TLS tetap aktif.
Instalasi dapat diperbarui melalui `/workspace/toolchains/setup-android.sh`
dan `/workspace/toolchains/setup-flutter.sh`. Gunakan checkout yang sudah ada;
cloud task sudah terisolasi dan tidak memerlukan Git worktree tambahan.

Flutter/Dart memerlukan izin tulis untuk `$HOME/.dart-tool` dan
`$HOME/.dartServer`; adb memerlukan `$HOME/.android`. Jika sandbox membatasi
folder tersebut pada sesi baru, berikan izin terbatas untuk folder terkait.
Jangan mengubah `HOME` untuk mengatasi izin.

## Validasi

- `flutter pub get`: berhasil.
- `flutter analyze`: tidak ada masalah.
- `flutter test`: **289 tes lulus**, termasuk seluruh 270 tes Tahap 1–9.
- Tahap 10: 19 tes audio/mute/lifecycle, visual/pose/quality, score consistency,
  compact portrait/text scale dan budget HUD. Stress 30 menit pada 30/60/120 FPS
  identik: 80 portal, 834 shift, satu Rewind, 1.872 shard; peak 23 root components,
  15 world models, 18 ledger IDs, buffer maksimal 51 snapshot.
- Tes tambahan mencakup obstacle/collision, clearance jump/slide, swept lane switch,
  pause semua timer, distance/score, difficulty, Game Over, serta restart/menu.
- Simulasi menghindari 100 pola pada masing-masing 30, 60, dan 120 FPS mencapai
  tingkat Hard tanpa collision; ini validasi aturan, bukan pengukuran FPS device.
- Run Again diuji tiga kali pada game yang sama; komponen obstacle/shard lama
  terlepas, efek dan counter direset.
- 24 tes Tahap 3 mencakup spawn aman, penolakan rute mustahil, proteksi koridor
  dari obstacle baru, pickup satu kali, swept hitbox, score, lifecycle, pause,
  HUD/hasil run, Home, dan resize 320×568.
- Simulasi tambahan 100 wave pada seed default memunculkan ketiga pola shard
  sampai kecepatan Hard, tanpa overlap obstacle, dengan jumlah model/koridor
  tetap terbatas. Ini bukan pengukuran performa perangkat Android.
- 33 tes Tahap 4 mencakup resource/cooldown, switch atomik, collider A/B,
  safety radius, identitas collectible, HUD, pause/background, restart, dan resize.
- Stress test: 300 shift pada masing-masing 30, 60, dan 120 FPS (900 total).
  Dengan waktu input identik, setiap simulasi menghasilkan distance
  10.902,204726660526 m, 644 shard, 300 shift, dan energy akhir 0.
  Resource diisi ulang secara terkontrol oleh test untuk memungkinkan ratusan
  shift; game tidak memiliki regenerasi otomatis.
- Puncak objek stress: 2 grup obstacle, 7 shard aktif, dan 2 energy pickup.
  Ini pengujian simulasi/lifecycle, bukan benchmark performa Android.
- 35 tes Tahap 5: 22 unit/model/renderer, 10 scene/lifecycle, 3 simulasi per era.
- Simulasi Tahap 5: 300 shift × 3 FPS × 3 era = 2.700 shift. Hasil pada setiap
  FPS identik: 10.902,204726660526 m, 644 shard, 300 shift, energy akhir 0.
  Fixture memakai pengisian energy terkontrol untuk mendanai stress test.
- Scene tiap era diuji pada 320×568, 430×932, dan 768×1024, termasuk pause,
  Game Over/Run Again dan 12 kali ganti map. Layer environment tetap tiga;
  komponen lama dilepas. Simulasi bukan benchmark FPS/memori perangkat Android.
- 28 tes Tahap 6: 19 unit/integrasi model, 8 scene, 1 stress lintas FPS.
- Stress portal: 169 transisi pada masing-masing 30/60/120 FPS, total 507.
  Urutan era dan hasil identik: 23.315,004726705683 m, base score 233.150,
  409 shard, energy 5, dan 435 Time Shift. Fixture memakai milestone lebih
  pendek dan refill energy terkontrol; bukan pengukuran FPS perangkat.
- Scene portal: 30 transisi, maksimum 10 komponen root, selalu 3 environment.
  Resize/pause/background diuji pada 320×568, 430×932, dan 768×1024.
- 33 tes Tahap 7: 23 unit/integrasi, 8 scene, 2 stress. Rewind diuji 100
  skenario pada masing-masing 30/60/120 FPS (300 restore total), hasil identik.
  Buffer maksimum 51 snapshot; puncak ledger 8 ID dan live world model 8.
- Run produksi otomatis 300 detik: 330 shard, 15 power-up muncul, ledger maksimum
  13 ID. Scene 30 restore/restart tetap maksimum 10 komponen root. Ini validasi
  lifecycle/determinisme, bukan benchmark memori/FPS Android.
- 33 tes Tahap 8: 22 progression/persistence dan 11 application/widget. Mencakup
  adapter preference, file-backed reload, reward/unlock concurrent dan idempotent,
  kegagalan save, corrupt data, statistics, settings/reset, tutorial, navigation,
  Android Back, lifecycle, serta resize/text scale 1,3×.
- 36 tes Tahap 9: mission/achievement event progress, claim concurrent/failure,
  migration v1→v2, reset, Broken threshold/mixing/safety, powers/portal/Rewind,
  nonblocking notification queue, UI dan checkpoint cadence.
- Stress Broken 600 detik × 30/60/120 FPS menghasilkan nilai identik:
  13.858,30 m, 8.858,30 m Broken, 280 shift, 26 portal, satu Rewind, 582 shard,
  95 bonus shard. Peak 23 root components/15 world models/18 ledger IDs.
  Energy/power-up diberikan terkontrol untuk stress; bukan benchmark perangkat.
- `flutter build apk --debug`: berhasil; tanda tangan v2 APK juga terverifikasi.
  Plugin registrant otomatis menambahkan shared_preferences/JNI. Config Android
  existing tidak berubah; Gradle mengunduh Platform 35/CMake 3.22.1 untuk dependency.
- Setup ulang dengan `flutter pub get --enforce-lockfile`: berhasil.
- Android toolchain pada `flutter doctor`: terdeteksi; semua lisensi diterima.
- SDK: pengambilan daftar paket online, kompilasi Java ke DEX, dan kompilasi
  native ARM64 sudah berhasil.

Perangkat/emulator Android belum tersedia di cloud. Pemeriksaan Chrome dan Linux
desktop dari `flutter doctor` bukan persyaratan target Android proyek ini.
