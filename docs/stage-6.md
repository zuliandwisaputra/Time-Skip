# Tahap 6 — Portal Antar-Era dan Seamless Era Transition

Implementasi tetap Flutter + Dart + Flame, Android-first, portrait, dan offline.
Tidak ada perubahan konfigurasi Android/environment, dependency, maupun fitur
Tahap 7. Time Shift tetap mengganti Timeline A/B di era aktif; portal mengganti era.

## File baru

Semua path berikut relatif terhadap repository.

| File | Tanggung jawab |
|---|---|
| `lib/features/game/models/portal_config.dart` | Parameter milestone, safety, trigger, kebijakan timeline, urutan era |
| `lib/features/game/models/portal_data.dart` | Identitas portal, lane, distance, target, active/triggered |
| `lib/features/game/models/era_title_state.dart` | Snapshot title untuk Flutter |
| `lib/features/game/systems/portal_manager.dart` | Milestone seeded, persiapan, spawn, entry, expiry, zona aman |
| `lib/features/game/systems/portal_trigger.dart` | Swept trigger nonfatal berdasarkan posisi tubuh aktual |
| `lib/features/game/systems/era_transition_manager.dart` | Clock transisi, commit midpoint, fade title |
| `lib/features/game/components/portal_component.dart` | Ring/glow/segmen berputar, proyeksi 2.5D, registry satu portal |
| `lib/features/game/components/era_transition_effect_component.dart` | Ring membesar, radial segments, color flash/fade |
| `lib/features/game/presentation/era_title_overlay.dart` | Title/subtitle dari config, responsif dan tidak menangkap sentuhan |
| `test/game/portal_system_test.dart` | 19 pengujian model/integrasi |
| `test/game/portal_scene_test.dart` | 8 pengujian scene, cleanup, pause, resize, restart |
| `test/game/portal_simulation_test.dart` | Stress deterministik pada 30/60/120 FPS |
| `docs/stage-6.md` | Dokumentasi implementasi dan validasi |

## File yang diubah

| File | Perubahan |
|---|---|
| `lib/features/game/models/era_config.dart` | Data title/subtitle |
| `lib/features/game/models/run_state.dart` | State `transitioning` |
| `lib/features/game/world/era/prehistoric_config.dart` | PREHISTORIC / 65 MILLION YEARS AGO |
| `lib/features/game/world/era/modern_config.dart` | MODERN CITY / PRESENT DAY |
| `lib/features/game/world/era/cyber_config.dart` | CYBER CITY / YEAR 2187 |
| `lib/features/game/systems/era_manager.dart` | Entry portal terpisah dari selected/default era; revision presentasi |
| `lib/features/game/systems/runner_session.dart` | Orkestrasi transisi, spawn gate, prioritas fatal, pause/resume, reset |
| `lib/features/game/systems/spawn_manager.dart` | Mulai pool/pola era baru tanpa reset RNG/ID |
| `lib/features/game/systems/timeline_manager.dart` | Cleanup kedua varian terpisah dari reset timeline |
| `lib/features/game/systems/collectible_manager.dart` | Cleanup dunia tanpa menghapus counter shard/ID |
| `lib/features/game/systems/energy_pickup_manager.dart` | Cleanup orb/reservasi tanpa reset resource/ID |
| `lib/features/game/systems/time_shift_manager.dart` | Umur aktivasi untuk portal safety, cleanup efek/request/cooldown |
| `lib/features/game/time_skip_game.dart` | Registry portal, commit environment, sinkronisasi efek/title |
| `lib/features/game/presentation/game_screen.dart` | Title overlay, pause tetap tersedia, input gate transisi |
| `test/game/runner_session_test.dart` | Fixture stress obstacle lama menonaktifkan portal |
| `test/game/collectible_manager_test.dart` | Fixture stress collectible lama menonaktifkan portal |
| `test/game/time_shift_stress_test.dart` | Fixture stress shift lama menonaktifkan portal |
| `README.md` | Struktur, kontrol portal, progres dan validasi terbaru |

Fixture lama yang khusus menguji ratusan wave/shift memakai `PortalConfig(enabled:
false)` agar tujuan pengujian sebelumnya tetap terisolasi. Assertion lama tetap
dipertahankan; pengujian portal baru mencakup integrasi semua sistem.

## PortalConfig

| Parameter | Default | Arti |
|---|---:|---|
| `enabled` | true | Gate portal; dapat dimatikan pada fixture test |
| `firstPortalDistance` | 750 m | Minimum total distance untuk spawn pertama |
| `minDistanceBetweenPortals` / `maxDistanceBetweenPortals` | 750 / 1200 m | Interval seeded dihitung dari distance spawn terakhir |
| `seed` | 73 | RNG portal terpisah dari obstacle/collectible |
| `spawnDistance` | 55 m | Jarak portal di depan player saat muncul |
| `safetyDistanceBeforePortal` | 30 m | Margin pemisah obstacle di sekitar portal |
| `safetyDistanceAfterPortal` | 30 m | Travel terlindungi setelah transisi |
| `shiftSafetyDelay` | 0,75 s | Jeda minimum setelah aktivasi Time Shift |
| `transitionDuration` | 1,2 s | Clock transisi, bukan waktu travel gameplay |
| `titleDuration` | 1,6 s | Title setelah transisi, termasuk fade akhir 0,5 s |
| `portalTriggerSize` | width 1,6; depth 1; height 3,2 | Volume trigger dalam unit dunia |
| `timelineResetOnTransition` | true | Arrival Timeline A; false mempertahankan A/B |
| `resetShiftCooldownOnTransition` | true | Reset cooldown; false mempertahankan sisa cooldown |
| `eraSequence` | prehistoric, modern, cyber | Urutan loop data-driven |

Gunakan constructor `TimeSkipGame(portalConfig: ...)` untuk tuning/test internal.
Selector era Tahap 5 dan `TIME_SKIP_ERA` tetap tersedia. Tidak ada tombol debug
portal/era pada player UI. Sequence kosong ditolak saat membuat manager.

## Spawn dan safety

1. Total distance mencapai milestone minimum → tahan wave obstacle baru.
2. Tunggu seluruh pendekatan bersih dari obstacle kedua timeline, termasuk
   varian tidak terpilih. Reward trail harus sudah lewat.
3. Tunggu jump/slide dan interpolasi lane selesai serta jeda aktivasi Time Shift.
4. Hitung minimum lead time memakai kecepatan maksimum, ketebalan trigger/player,
   waktu reaksi, margin, dan durasi pindah lane. Config terlalu dekat ditolak.
5. Spawn pada lane player saat itu; pendekatan semua lane bersih. Jadwalkan
   milestone berikutnya secara seeded. Wave tetap ditahan selama portal aktif.
6. Swept intersection memeriksa posisi tubuh aktual pada sumbu X/Z/vertikal.
   Hanya satu entry diterima. Portal bukan obstacle fatal.
7. Portal yang dilewatkan dibuang setelah lewat batas despawn; spawner kembali
   berjalan dan milestone berikutnya tetap berlaku.

Milestone bukan janji bahwa kontak terjadi tepat di 750 m. Spawn dapat tertunda
untuk safety, lalu player menempuh jarak pendekatan menuju ring. Portal selalu
menawarkan rute yang dapat dijangkau, tetapi player tetap boleh melewatkannya.

Default margin sebelum portal 30 m, ditambah aturan pendekatan bersih. Sesudah
transisi, collision fatal dan spawning ditahan selama 30 m. Setelah zona ini,
spawner juga memiliki initial grace dan spawn distance normal, sehingga kontak
obstacle pertama terjadi lebih jauh dari 30 m, bukan langsung di tepi zona aman.
Ini sengaja konservatif; pacing dapat dituning melalui config setelah playtest.

## Transisi dan state

Urutan default: **Prehistoric → Modern City → Cyber City → Prehistoric → …**.

Pada entry: trigger ditutup, state menjadi `transitioning`, kedua varian obstacle,
shard/orb hidup, reservasi jalur, dan efek pickup dibersihkan. Ring membesar,
garis radial dan color fade digambar dengan Canvas tanpa shader berat/aset async.
Pada midpoint, EraManager mengganti config, timeline mengikuti kebijakan arrival,
spawner mengambil pool/pola baru, tiga layer environment diganti, track disetel
ke phase awal. Semua presenter membaca hasil commit simulasi yang sama.
Tidak ada layar loading ataupun pemanggilan restart.

Player dan travel simulasi dibekukan selama 1,2 s. Movement/Time Shift ditolak;
Pause tetap tersedia. Setelah selesai kembali `playing`, zona aman dimulai dan
title era tampil/fade otomatis. Clock transisi berjalan hanya saat aktif,
background/pause membekukannya dan membutuhkan Resume eksplisit. Delta dibatasi;
tidak ada akumulasi distance atau catch-up dari waktu background/transisi.

**Dipertahankan:** total distance, base score, shard run count/bonus, Chrono Energy,
difficulty, speed, timeAlive gameplay, lane/posisi tubuh, dan sisa jump/slide.
Aksi yang sedang berlangsung dilanjutkan secara aman setelah transisi. ID
obstacle/collectible tidak diulang selama run dan RNG tidak direset oleh portal.

**Di-reset/diganti:** timeline ke A secara default, cooldown shift secara default,
request/efek shift, world entities dan reservasi era lama, phase environment/track,
pola pool era dan grace spawner. Flag kebijakan dapat mempertahankan timeline
atau sisa cooldown. Energy tidak dipotong maupun diisi oleh portal.

Time Shift sesudah transisi tetap membutuhkan energy dan mengganti A/B di era
baru saja. Orb/shard baru memakai manager dan palette era aktif. Collectible
lama dinonaktifkan/dilepas sehingga tidak dapat dikumpulkan ulang.

Fatal collision diperiksa sebelum portal pada substep yang sama: Game Over
menang dan hasil run hanya dibekukan sekali. Saat transitioning tidak ada
collision gameplay. Run Again/Home membersihkan semua state transisi dan
mengembalikan era awal yang dipilih, schedule/seed, timeline, resource, distance,
score, shard, difficulty dan movement. Portal tidak mengubah era default restart.

## Cleanup dan validasi

Registry portal maksimal satu komponen; efek transisi satu komponen tetap.
Environment lama dinonaktifkan/dilepas sebelum tiga layer baru digunakan.
Seluruh presenter obstacle/shard/orb dan efek pickup dibuang saat entry; model
kedua timeline dan reservasi jalur juga dibersihkan. Tidak ada komponen dekor
baru yang terus ditambahkan setiap frame.

- `flutter analyze`: **No issues found**.
- `flutter test`: **168 test lulus** (140 Tahap 1–5 + 28 Tahap 6).
- Scene: semua pasangan era, ring, title, gate input, Time Shift setelah arrival,
  pause/background, resize 320×568 / 430×932 / 768×1024, stale world/efek pickup,
  restart di tengah transisi dan tombol RUN AGAIN setelah Game Over di era baru.
- 30 transisi pada scene Flame: maksimum **10 komponen root**, selalu 3 layer
  environment; referensi komponen lama sudah lepas dari parent.
- Stress 1.200 detik simulasi pada setiap 30/60/120 FPS: **169 transisi per FPS**,
  total **507**; urutan dan hasil identik dengan input/seed sama.

| Hasil per simulasi | 30 FPS | 60 FPS | 120 FPS |
|---|---:|---:|---:|
| Transisi selesai | 169 | 169 | 169 |
| Total distance (m) | 23315.004726705683 | 23315.004726705683 | 23315.004726705683 |
| Base score | 233150 | 233150 | 233150 |
| Shard terkumpul | 409 | 409 | 409 |
| Energy akhir | 5 | 5 | 5 |
| Time Shift | 435 | 435 | 435 |
| Puncak grup obstacle / shard hidup / orb hidup | 1 / 5 / 1 | 1 / 5 / 1 | 1 / 5 / 1 |

Stress memakai milestone awal 40 m, interval 90–130 m untuk memperbanyak transisi,
dan refill energy terkontrol oleh fixture untuk membiayai ratusan shift. Produksi
memakai default 750 / 750–1200 m dan tidak memiliki regenerasi otomatis. Pause
juga disisipkan dalam simulasi. Pengujian memeriksa identitas collectible tetap,
tidak ada item terkumpul muncul ulang, pool sesuai era, dan state beku saat
transisi. Ini validasi determinisme dan lifecycle, bukan benchmark FPS perangkat.

- `flutter build apk --debug`: berhasil.
- `apksigner verify --verbose`: **Verifies**, APK Signature Scheme v2 valid,
  satu signer debug.
- APK: `build/app/outputs/flutter-apk/app-debug.apk`, 168.217.037 byte (~160,4 MiB).
- SHA-256: `3be2461a292498e7052a3ecfb03fb2ca5340a98da0e833d2a4dc412ce04283b3`.
- Checksum seluruh file Android terhadap baseline sebelum Tahap 6: cocok.
- `adb devices -l`: tidak ada perangkat/emulator Android tersambung.

Cuplikan renderer dari widget test telah diperiksa untuk pendekatan, fade, dan
arrival tiga era. Font pada widget test memakai font pengujian Ahem, sehingga
teks tampak berupa kotak; label sebenarnya diverifikasi melalui widget assertion.
Belum diuji langsung: instalasi/launch APK, feel swipe dan pacing portal, refresh
rate/GPU/performa/memori/suhu perangkat, serta lifecycle Android nyata. Tetap
perlu playtest perangkat sebelum menilai kelancaran visual dan tuning final.
