# Time Skip — Fase C: Cyber City

Fase C diterapkan di workspace cloud yang sama. Fase A/B dipertahankan. Tidak ada
commit, push, reset, clean, migrasi engine, perubahan application ID atau
konfigurasi Android/environment. Fase D belum dimulai.

## 1. File yang dibuat/diubah

Baru: `rendering/cyber_city_art.dart`, `cyber_city_scenery.dart`,
`cyber_track_renderer.dart`, `cyber_obstacle_renderer.dart` di
`lib/features/game/`; model `models/cyber_hazard_motion.dart`;
empat PNG di `assets/art/phase_c/`; dua SFX; `tools/generate_cyber_audio.py`;
lima file test di `test/phase_c/`; dokumentasi/preview ini.

Integrasi: `world/era/cyber_config.dart`, `models/era_config.dart`,
`era_obstacle.dart`, `obstacle_data.dart`; `systems/spawn_manager.dart`,
`timeline_manager.dart`, `collision_manager.dart`, `runner_session.dart`;
components background/midground/roadside, track, obstacle; `time_skip_game.dart`;
`polish/game_feedback.dart`, `services/audio/audio_cue.dart`; `pubspec.yaml`;
`test/flutter_test_config.dart`, `test/game/era_system_test.dart`,
`test/game/era_scene_test.dart`, README dan visual-overhaul-plan.
Daftar perubahan C terhadap snapshot akhir B tersedia di
[validation/phase-c-files.txt](../build/playtest/phase-c/validation/phase-c-files.txt).

Dua fixture regresi yang sengaja memaksa Game Over kini mengaktifkan gate/platform
terlebih dahulu; collider nonaktif memang tidak boleh membunuh pemain. Assert
Game Over, reward dan cleanup tetap dipertahankan. Tidak ada tes yang dihapus.

## 2. Aset Cyber City

Empat PNG original hasil generasi: atlas props dan hazard 4×2, skyline, material
jalan. Sumber PNG 8.738.268 byte (8,33 MiB). Skyline di-decode lebar 1024, material
768; atlas tetap native 1536×1024. Cache shared sebelum gameplay, tanpa load
ulang di portal. [Manifest dan batas aset](../assets/art/phase_c/README.md).

## 3. Visual environment

Skyline bertingkat, gedung berfasad melengkung, jendela neon, bridge, hologram
jam pasir, lampu/railing, pohon pink, ambient hover traffic dan drone. Tiga layer
Flame tetap; near props diurutkan menurut depth dan ditempatkan di luar lane.
Partikel digital bounded, tanpa alokasi Component terus-menerus. Low/Medium/High
mengubah jumlah dekorasi, partikel dan intensitas distortion; model gameplay
sama. Reduced motion menahan gerakan dekorasi tambahan.

## 4. Tekstur dan perspektif jalan

Dark panel material, tiga lane dengan garis energi cyan, edge rails, moving UV
pada mesh 64 strip. Proyeksi bersama Fase A/B; ukuran mengikuti canvas, depth
scaling berlaku untuk karakter, collider presenter, shard dan obstacle. Shadow
menambatkan karakter/hazard ke permukaan. UV berulang memakai fase jarak existing;
kecepatan rendering tidak menjadi sumber difficulty atau distance.

## 5. Timeline A/B

A dominan biru/cyan, hologram stabil. B memakai pencahayaan ungu/pink, scan bands,
glitch offset billboard/fasad dan retakan temporal di sisi jalan. Palette bukan
satu-satunya perubahan: pasangan obstacle berganti jenis dan lane; presenter dan
collision memakai daftar variant aktif yang sama. Side cracks dekoratif, bukan
jebakan fatal tersembunyi.

## 6. Obstacle statis

Delapan definisi: energy barrier, guard robot, laser gate, cargo container,
holographic roadblock, broken energy panel, security terminal, damaged hover.
Blocker tinggi 1,6 world unit, jump obstacle 0,55, slide clearance 0,8 dengan
beam top 1,9. Visual emitter diselaraskan ke clearance. Hover diberi field energi
yang terlihat sampai batas blocker. Tidak ada model karakter baru.

## 7. Obstacle bergerak

Tujuh definisi: security drone, hover traffic, pulsing gate, patrol robot,
moving wall, shutter platform dan sweeping laser. Semua memakai clock simulasi
yang tersalin dalam snapshot. Lane motion berpindah pada koridor dua lane
terblokir atau masuk dari sisi luar; common safe lane tidak dilintasi.
Drone turun ke lift 0,8; hover lift 0,15. Laser melintas lateral dengan ruang slide.
Platform aktif menjadi rintangan rendah untuk jump, nonaktif merendah dan aman;
tidak menambahkan mekanik jatuh ke lubang.

## 8. Telegraph dan collision

Default warning **1,2 s**, gerak **0,65 s**. Gate/platform mempunyai active
**0,9 s**, inactive **1 s**, lalu warning ulang sebelum siklus berikutnya. Spawn
memperhitungkan reaction time, recovery, dua lane switch, margin, current action
serta maximum speed. Timer warning minimum dinaikkan bila parameter movement
memerlukannya. Panah/footprint, segitiga peringatan dan charge arc muncul sebelum
bahaya; off state redup/merendah. SFX hanya pendamping visual.

Collision menyapu lane, lift dan distance, lalu memotong interval kontak dengan
window waktu yang benar-benar aktif. Obstacle lifecycle terpisah dari status
berbahaya. Gate tidak membunuh selama warning/off; bagian frame sebelum switch-off
masih bisa berbahaya. Tes mencakup activation/deactivation di tengah frame,
laser lateral, clearance slide, warning berulang dan batas float pada cycle.

## 9. Julian dan Salsa

Sprite/atlas, warna, rambut, pakaian, proporsi, movement dan pose Fase A tetap.
Running, jump, slide, lane switch, Shift, portal, Boost dan Rewind tetap melalui
pipeline existing. Tidak ada recolor permanen atau tambahan neon tint pada
karakter; ambience berada pada world agar identitas aslinya terjaga.

## 10. Chrono Shard

Tujuh pola Fase A kini juga aktif pada Cyber: Straight, Zigzag, Double Lane,
Three-Lane Wave, Jump Arc, Snake dan Reward Trail. Kristal Fase A tetap dipakai.
Validasi shard mencadangkan seluruh lintasan masa depan obstacle kedua timeline,
termasuk gate yang sedang off, bukan hanya posisi collider saat ini. Kandidat
yang tidak aman ditolak/fallback; lane aman tanpa Shift tetap tersedia.

Stress 100 row pada 30/60/120 Hz: sekitar 7.234–7.235 m, 600 shard di-spawn,
puncak 12 model shard dan 15 reservasi, semua 7 pola/15 jenis Cyber ditemukan.
Energi dikosongkan tiap frame untuk membuktikan tidak perlu Shift. Ini bukti
simulasi seed yang diuji, bukan jaminan seluruh seed atau benchmark FPS perangkat.
Magnet tiga lane menghasilkan reward sama di ketiga Hz; Rewind tidak menggandakan
12 reward yang sudah diklaim. Ekonomi/unlock tidak diganti.

## 11. Time Shift

Counterpart antara lain barrier↔drone, guard↔patrol, gate↔sweeping laser,
cargo↔shutter, terminal↔pulsing gate, damaged hover↔hover traffic. Common safe lane
A/B tetap ada. Near-shift suppression existing mencegah hazard baru aktif
mendadak di collision zone, termasuk gate yang nantinya menyala. Energy cost,
cooldown, keselamatan Shift dan deduplikasi reward mengikuti sistem existing.

## 12. Portal

Modern → Cyber → Prehistoric memakai cache atlas dan transisi existing, tanpa
loading screen baru. Tes delapan portal berurutan memeriksa distance/score/shard,
difficulty maksimum, pembersihan tiga layer lama, proteksi arrival dan reuse
texture. Regresi portal existing juga menguji energy dan kebijakan power-up.
Tidak ada reset difficulty saat Cyber muncul.

## 13. Broken Timeline

MixedObstaclePool tetap mencampurkan tiga era. Cyber motion aktif berdasarkan
jenis obstacle, termasuk ketika visual world sedang Modern/Prehistoric. Renderer
memilih atlas berdasarkan definisi obstacle. Tes scene di setiap era menjalankan
Rewind dan Shift atas Cyber laser, sementara regresi Broken Timeline 600 detik
mencakup portal, powers, shifting dan batas model/root/ledger.

## 14. Audio

Lima musik original Tahap 10 dipertahankan, termasuk synth loop Cyber. Ditambah
`laserCharge.ogg` dan `gateActivate.ogg`, original oscillator synthesis offline,
tanpa sample pihak ketiga. Generator khusus C tidak menulis ulang musik/SFX lama.
Tetap memakai AudioCue/FeedbackDirector/PlatformAudioBackend existing: event
deduplication, throttle 800 ms, fixed players, pause/suspend, Music dan SFX mute.
Belum menambah drone hum terpisah. Audio native tetap perlu didengar di HP.

## 15–18. Validasi dan APK

15. **Analyze:** `flutter analyze --no-pub` → **No issues found**.
16. **Test:** `flutter test --no-pub --dart-define=CAPTURE_STAGE10=true --reporter expanded`
    → **340/340 lulus**, termasuk 26 tes baru Fase C dan 314 regresi existing.
    Pub get memakai cache offline; dependency lock tidak berubah.
17. **Build:** `flutter build apk --debug --no-pub` dan
    `flutter build apk --release --no-pub` berhasil. APK release universal identik
    dengan `build/app/outputs/flutter-apk/app-release.apk`; ZIP CRC, 12 PNG + 2 SFX
    terhadap sumber, dan APK Signature Scheme v2 valid. Certificate sama dengan
    A/B/Tahap 10; tidak dibuat key baru. `com.example.time_skip`, version 1.0.0+1,
    minimum API 24 / Android 7.0, target API 36, ARMv7/ARM64/x86_64.
18. **Ukuran:** release **78,181,134 byte / 74.56 MiB**;
    debug **186,758,881 byte / 178.11 MiB**.

SHA-256 APK release:
`743260b91131fd3dfcd944e42deff60096ddd3058ec130e599f81404624cc27f`.

Pemeriksaan preservasi: 23 perbandingan preview/source A/B identik; 28 entry
asset/audio lama di APK tetap identik. APK A/B dan Tahap 10 juga tidak berubah.
`git diff --check` bersih; HEAD tetap `f09c690`, perubahan belum di-commit.

APK: [Time-Skip-Phase-C-test.apk](../build/playtest/phase-c/Time-Skip-Phase-C-test.apk).
[Folder paket playtest](../build/playtest/phase-c/README.md) berisi langkah download,
checksum dan batas instalasi. Log analyze/test/build, signature, metadata dan
integritas tersedia di `build/playtest/phase-c/validation/`.

## 19. Preview gameplay

Screenshot ini berasal dari scene Flutter/Flame dengan asset bundle produksi,
bukan concept board. Obstacle/reward ditata melalui fixture untuk review visual;
spawn/fairness produksi diuji terpisah. Render test desktop bukan screenshot HP.

- [Julian A](previews/phase-c/julian-a.png), [Salsa A](previews/phase-c/salsa-a.png).
- [Julian B](previews/phase-c/julian-b.png), [Salsa B](previews/phase-c/salsa-b.png).
- [Laser dan drone dekat](previews/phase-c/laser-drone-close.png).
- [Shard tiga lane + hazards](previews/phase-c/laser-drone-shards.png).
- [Telegraph](previews/phase-c/warning.png), [hover bergerak](previews/phase-c/hover-moving.png).
- [Portal menuju Cyber](previews/phase-c/portal-approach.png), [arrival](previews/phase-c/portal-arrival.png).
- [Low](previews/phase-c/quality-low.png), [Medium](previews/phase-c/quality-medium.png),
  [High](previews/phase-c/quality-high.png), [Broken Timeline](previews/phase-c/broken.png).

## 20. Keterbatasan

Ini renderer 2.5D, bukan world 3D rigged. Shading baked, beberapa sprite/props
berulang; platform, robot, kendaraan dan gate memakai kombinasi atlas + transform
+ field energi, belum animasi rig produksi. Atlas edge, seam tekstur, keterbacaan
hazard dari horizon, ritme telegraph/laser dan kemiripan target art perlu playtest.
Screenshot statis tidak membuktikan kelancaran animasi di HP.

Budget texture A+B+C sekitar 57,8 MiB terdecode, belum merupakan hasil profiler
Android. Belum ada perangkat/emulator tersambung: belum diuji sentuhan fisik,
sustained FPS, RAM/thermal/baterai, latensi audio/haptic, instalasi update dan
visual pada berbagai GPU. Low mengurangi draw work, tidak mengurangi footprint
atlas. APK tetap memakai debug certificate existing untuk pengujian, bukan key
produksi. Distribusi cloud belum menghasilkan URL publik; file workspace perlu
diunduh lewat antarmuka yang tersedia. Tidak ada commit/push; Fase D menunggu.
