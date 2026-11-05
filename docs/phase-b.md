# Fase B — Modern City visual overhaul

Fase A sudah disetujui pengguna. Pekerjaan ini hanya Fase B; **Cyber City Fase C
belum dimulai**. Flutter + Flame, offline, portrait dan Android-first dipertahankan.

## Preview dari scene game

- [Julian — Timeline A](previews/phase-b/julian-a.png)
- [Julian — Timeline B](previews/phase-b/julian-b.png)
- [Salsa — Timeline A](previews/phase-b/salsa-a.png)
- [Salsa — Timeline B](previews/phase-b/salsa-b.png)
- [Peringatan kendaraan](previews/phase-b/warning.png)
- [Kendaraan sedang berpindah](previews/phase-b/moving-car.png)
- [Kedatangan dari portal](previews/phase-b/portal-arrival.png)

Capture headless Flutter/Flame, 390×844 dan 320×568. Screenshot memakai fixture
visual agar tiga lane shard dan jenis obstacle mudah ditinjau, bukan klaim bahwa
layout fixture adalah pola spawn produksi. Font review DejaVu + Material Icons;
Android menggunakan font aplikasi. Preview bukan screenshot perangkat Android.

## Environment dan track

Empat asset PNG original baru: dua atlas, skyline dan asphalt. Detail dan
spesifikasi ada pada [manifest aset](../assets/art/phase_b/README.md).

Kota memiliki gedung dengan fasad/jendela, toko/awning, trotoar berubin, curb,
marka tiga lane, streetlight/traffic light, billboard, pepohonan dalam planter,
bench/railing, konstruksi crane/excavator, pedestrian bridge dan skyline jauh.
Material aspal mengikuti world travel, bukan gambar jalan statis. Mesh 64 strip,
perspektif, shadow kendaraan/karakter dan depth scaling mengikuti pendekatan A.
Prop jalan disusun di luar lane agar tidak menutupi siluet hazard.

Timeline A cerah. Timeline B memakai tint ungu/cyan, marka cyan, scan bands/glitch
pada bangunan, serta billboard dengan lapisan temporal berbeda. Time Shift juga
mengganti set obstacle/collider existing dan mempertahankan near-shift safety;
bukan sekadar filter warna. Scene test mencocokkan presenter aktif dengan collider.

## Obstacle dan tantangan

Delapan tipe statis: traffic barrier, cones, parked cargo car, material pallet,
tyres, stacked crates, road sign dan overhead gate. Lima tipe bergerak: crossing
car, merging bus, crane material drop, descending gate, construction vehicle.

`CityHazardMotion` menyimpan source/target lane, lift, warning duration, movement
duration dan elapsed time. Default peringatan **1,2 detik**, gerak **0,65 detik**.
Peringatan berupa footprint target yang tetap terlihat, garis lintasan dan tanda
segitiga; objek bergerak setelah warning. Material crane/palang berada di atas
jalur saat warning, sehingga tidak punya collider tanah yang tak terlihat.

Collider menggunakan posisi horizontal/elevasi aktual serta swept relative
motion pemain–hazard. Warning/gerak bukan animasi renderer yang lepas dari
simulasi. Clock berhenti saat pause/transition dan tersalin ke snapshot Rewind.
Kendaraan selalu bergerak di sisi lane yang diblokir: tidak melintasi common
escape lane. Jika lane tengah aman, kendaraan masuk dari sisi luar jalan.

Height blocker kota 1,6–1,8 world units dan top gate 1,9; ini bounds khusus obstacle
kota yang sesuai siluet, tetap di atas jump apex 1,35. Width/depth, movement pemain,
kurva speed, reaction budget, ekonomi dan aturan fatal existing dipertahankan.
Prehistoric/Cyber tetap memakai bounds/config sebelumnya.

Modern City memiliki urutan tujuh row dengan variasi dodge → slide → jump dan
row dua lane. Rangkaian dua/tiga aksi terbentuk sepanjang row berurutan; bukan
semua lane ditutup bersamaan. Cadence minimum existing dan safe lane dipertahankan.
Tantangan bertambah melalui variasi, motion dan keputusan rute; speed tetap
mengikuti total distance. Tidak ada reset speed saat portal dan tidak ada kurva
lima-tier baru Fase D dalam pekerjaan ini.

## Shard dan reward

Ketujuh pola Fase A kini aktif juga di Modern City. Double/Wave menawarkan beberapa
cabang; Jump Arc memerlukan timing untuk mengambil shard tinggi. Pemain boleh
mengambil rute lebih sederhana atau mencoba lebih banyak reward pada lane lain.
Pola tidak mengharuskan Time Shift, sehingga tidak menciptakan kewajiban energy.

Safety validator memeriksa seluruh envelope source→target dari hazard bergerak,
termasuk saat warning/terangkat, pada kedua timeline. Shard tidak dipasang di
koridor yang nantinya tertutup. Reservasi juga mencegah spawn obstacle baru
memotong rute reward. Magnet/pickup dan ledger existing tetap satu kali; Rewind
mengembalikan state motion tanpa mengembalikan reward yang sudah diklaim.

## Arsitektur dan kompatibilitas

- `rendering/modern_city_art.dart`: cache/atlas bounds; full atlas, skyline 1024,
  asphalt 768 untuk mengurangi decoded texture memory.
- `rendering/modern_city_scenery.dart`: tiga layer kota + temporal presentation.
- `rendering/modern_track_renderer.dart`: track mesh, sidewalk, curb dan markings.
- `rendering/modern_obstacle_renderer.dart`: silhouette, shadow, warning dan beam.
- `models/city_hazard_motion.dart`: jenis hazard dan state motion murni Dart.
- `world/era/modern_config.dart`: pool 13 jenis dan urutan row.
- `ObstacleData` menyalin motion pada snapshot; `SpawnManager`/`TimelineManager`
  membuat lintasan yang menjaga common escape; `CollisionManager` memakai swept
  position; `CollectibleSafety` menjaga envelope penuh.
- `test/phase_b/`: collision/motion, stress, A/B scene, resize/pause/powers, portal.

Source karakter, PlayerProgress, MovementConfig, RunnerConfig, player renderer,
Phase A atlas renderer dan Prehistoric scenery byte-identical dengan snapshot
sebelum Fase B. Tidak mengubah save schema, unlock, Android config, application ID,
signing, dependency lockfile, atau toolchain. Asset lama dan APK Fase A tetap ada.

## Validasi dan batas hasil

Stress konfigurasi shard produksi di Modern City pada 30/120 langkah per detik:
100 row dilalui, sekitar 7.234–7.235 m, 600 shard spawned, peak 12 live shards /
15 reservations, seluruh tujuh pola dan 13 jenis obstacle teramati, 31 energy
pickups muncul. Bot menunggu row sebelumnya lewat dan memakai reaction time 0,45
s; portal/powers nonaktif pada fixture ini. Ini bukan benchmark FPS perangkat.

Test lainnya memeriksa crossing swept collider, vertical drop, safe lane untuk
semua source/target, jump/slide untuk 13 tipe, reservasi reward, pause, snapshot
independen, actual Rewind + reward ledger, dan presenter/collider saat resize.
Delapan portal Prehistoric↔Modern mulai jarak 2.000 m memeriksa speed tetap maksimum,
distance/score/shard tidak direset, safety zone, tepat tiga environment components,
old layers terlepas, dan atlas yang sama dipakai ulang tanpa decode di portal.

Keterbatasan visual: ini sprite 2.5D, bukan kota/vehicle rig 3D. Lighting baked,
prop berulang, atlas animasi karakter tetap kualitas Fase A, kendaraan bergeser
sebagai sprite tanpa animasi roda/steering terpisah. Crate/crane memakai komposisi
aset yang dapat diganti dengan art produksi lebih spesifik. Kualitas visual
belum dianggap final hanya karena tes lulus.

Tidak tersedia HP/emulator Android di cloud. Sustained FPS, GPU/heap memory,
thermal/battery, swipe, audio/haptic dan tingkat kesulitan subjektif tetap perlu
playtest. Budget tekstur dihitung sekitar 40,9 MiB untuk A+B, belum termasuk GPU/
CPU copies dan engine. Batas objek teruji; tidak ada klaim performa 60 FPS Android.

Log validasi dan metadata APK final tersedia pada folder paket playtest.

## Hasil akhir dan APK playtest

- `flutter analyze`: **No issues found**.
- `flutter test --dart-define=CAPTURE_STAGE10=true --reporter expanded`:
  **314 test lulus**, seluruh Tahap 1–10/Fase A + 13 test Fase B. Flag hanya
  menulis screenshot dan memuat font review; tidak mengganti gameplay dengan stub.
- `flutter build apk --debug`: berhasil.
- `flutter build apk --release`: berhasil, universal.
- `git diff --check`: bersih.
- Signature **v2** terverifikasi; CRC seluruh ZIP lulus; delapan asset PNG di
  dalam kedua APK byte-identical dengan source. Certificate sama dengan baseline
  Tahap 10/Fase A; tidak dibuat signing key baru.
- Preview Julian/Salsa Prehistoric byte-identical dengan capture Fase A.
- APK debug/release Fase A tetap utuh, checksum tidak berubah.

File untuk diunduh dari cloud:

`/workspace/Time-Skip/build/playtest/phase-b/Time-Skip-Phase-B-test.apk`

Ukuran **69.249.683 bytes / 69,25 MB** (~66,04 MiB). Ini APK release universal yang
memakai debug certificate existing untuk playtest. APK debug terpisah bernama
`Time-Skip-Phase-B-debug.apk`, **177.990.495 bytes**, pada folder yang sama.

- Minimum **Android 7.0 / API 24**, target API 36.
- ABI ARM64, ARMv7 dan x86_64.
- Application ID `com.example.time_skip`; versionName 1.0.0/versionCode 1 tetap.
- SHA-256 release:
  `bb75ca38f3d1e755d86472614a6fe037aac73bfd2f7ec2bb135a518af432606b`.
- SHA-256 debug:
  `f1cbb4e9cf48dc7e34582509947cc5631f97e80bb5a9ce010be1f1cc2fe56805`.

Buka file tersebut melalui file browser workspace Codex dan pilih **Download**
jika tersedia. Jika klien tidak memiliki download, gunakan fasilitas export
workspace untuk mengambil file pada path cloud tersebut. Tidak ada URL publik
atau APK Fase B baru yang dipublikasikan ke GitHub dalam pekerjaan ini.

Di HP, buka APK melalui Files/Downloads dan izinkan instalasi dari sumber itu
bila diminta. Pasang sebagai pembaruan tanpa menghapus aplikasi lama agar save
lokal tetap ada. Pilih Julian atau Salsa, RUN, lalu masuki portal dari Prehistoric
menuju Modern City. Urutan era dan milestone portal produksi tidak diubah untuk
memaksa pemain langsung masuk kota.

Lakukan playtest khusus: lane/jump/slide di kota, warning kendaraan/palang/drop,
Time Shift A/B, Magnet/Boost/Rewind, pause/resume, dan portal keluar kota.
Perhatikan keterbacaan hazard, kenyamanan timing dan FPS ketika banyak props.

Paket cloud berisi README, `.sha256`, serta `validation/` berisi log analyzer,
314 test, build, signature, badging, CRC/asset manifest dan pemeriksaan preservasi
Fase A. Review pengguna diperlukan sebelum mengerjakan Fase C Cyber City.
