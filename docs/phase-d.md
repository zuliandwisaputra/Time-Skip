# Time Skip — Fase D: Advanced Obstacles & Gameplay Balancing

Implementasi selesai untuk playtest pada 5 November 2026. Fase A/B/C menjadi
baseline; Flutter, Dart, Flame, offline, Android portrait, karakter Julian/Salsa,
map, save dan konfigurasi Android dipertahankan. **Tidak commit/push. Fase E
belum dimulai.** Angka balancing di bawah sementara sampai ada human playtest.

## 1. File dan struktur

Modul baru `lib/features/game/challenges/`: `challenge_config.dart` (tuning),
`challenge_pattern.dart` (10 pola/6 event), `challenge_director.dart` (scheduler,
RNG, budget, snapshot), `challenge_obstacles.dart` (factory lintas era),
`route_validator.dart` (reachability) dan `playtest_metrics.dart` (counter lokal).

Model baru `models/prehistoric_hazard_motion.dart`; renderer baru
`rendering/prehistoric_hazard_art.dart`, `prehistoric_obstacle_renderer.dart`,
`challenge_banner_renderer.dart`; atlas baru `assets/art/phase_d/`.

Integrasi diperbarui pada `lib/config/game_balance.dart`, `runner_session.dart`,
`collectible_manager.dart`, `difficulty_manager.dart`, `timeline_manager.dart`,
`time_skip_game.dart`, `obstacle_component.dart`, `city_hazard_motion.dart`,
`era_obstacle.dart`, `game_snapshot.dart`, `obstacle_data.dart`, `spawn_plan.dart`,
serta pendaftaran asset `pubspec.yaml`. Logika pola tidak berada dalam renderer.
Daftar lengkap dibanding baseline C tersedia pada
[changed-files.txt](../build/playtest/phase-d/validation/changed-files.txt).

Produksi mengaktifkan `GameBalance.challenges`. Constructor `RunnerSession`
tingkat rendah tetap default disabled untuk kompatibilitas pengujian lama;
`TimeSkipGame` selalu meneruskan konfigurasi produksi enabled.

## 2. Sepuluh advanced patterns

| Pola | Perilaku |
| --- | --- |
| Single | Satu obstacle adaptasi; dua sequence pertama sederhana |
| Double Block | Dua lane terhalang, rute ketiga dapat dicapai |
| Jump + Switch | Jump lane di antara blocker, kemudian ganti lane |
| Slide + Switch | Slide di antara blocker, kemudian ganti lane |
| Switch + Jump + Slide | Tiga keputusan berturut-turut dengan recovery |
| Moving Hazard | Hazard berpindah/masuk corridor setelah telegraph |
| Timed Gate | Palang atau energy gate memiliki fase terbuka/tertutup |
| Risk vs Reward | Cabang dengan obstacle menawarkan shard lebih banyak |
| Time Shift Challenge | Susunan A/B berbeda; alternatif B lebih sederhana |
| Chain | Jump, slide dan moving row dengan spacing terukur |

Katalog menyimpan urutan row. Tiap row baru masuk jarak terlihat 55 m dan
mendapat validasi terhadap obstacle serta reservasi pickup yang masih hidup.
Row tiga blocker tetap memiliki aksi jump/slide valid, bukan tiga blocker fatal.
Pemain tidak harus melihat seluruh sequence sekaligus atau menghafal pola.

## 3. Enam special events

| Era | Event | Isi |
| --- | --- | --- |
| Prehistoric | Dinosaur Crossing | Dinosaurus bergerak dengan warning, lalu variasi jump |
| Prehistoric | Falling Rocks | Batu turun, slide log, batu berikutnya |
| Modern | Traffic Rush | Kendaraan masuk/berpindah corridor bergantian |
| Modern | Construction Chaos | Crane drop, slide clearance, material jatuh |
| Cyber | Laser Grid | Sweeping laser, timed gate dan laser berikutnya |
| Cyber | Drone Patrol | Drone bertahap dan hazard lanjutan |

Banner warning 1,6 detik mendahului spawn event. Setiap hazard dinamis juga
mempunyai telegraph minimal 1,2 detik. Event maksimal 20 detik, recovery 2,4
detik, cooldown 32 detik; hanya mulai sesudah 500 m. Scheduler menolak event
bila runway ke portal tidak cukup (spawn distance + tiga row gap + margin 45 m).
Boost/portal membatalkan sequence pending. Jika deadline tak cukup untuk row
berikut mencapai player dan pulih, row pending dibatalkan; obstacle yang sudah
hidup tetap selesai melalui simulasi normal. Event bukan spawn tanpa batas.

## 4. Kurva difficulty sementara

| Awal band (m) | Band | Advanced | Dynamic | Event | Shift | Density | Interval dasar (s) |
| ---: | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 0 | Easy | .08 | .05 | 0 | .02 | .80 | 4.8 |
| 500 | Normal | .40 | .22 | .18 | .12 | 1.00 | 4.1 |
| 1.500 | Hard | .65 | .40 | .28 | .22 | 1.10 | 3.6 |
| 3.000 | Extreme | .85 | .58 | .36 | .30 | 1.20 | 3.3 |
| 5.000 | Broken Timeline | .95 | .70 | .42 | .35 | 1.25 | 3.1 |

Angka probabilitas adalah parameter pemilihan, bukan persentase spawn aktual
atau kategori yang dijumlahkan menjadi 100%. Interpolasi linear antartitik;
filter band, prioritas pemilihan, cooldown, portal dan validator bisa menunda
spawn. Event tetap dilarang di bawah 500 m dan Shift challenge mulai 1.500 m.
Jarak total run tetap menjadi sumber difficulty setelah portal.
Speed existing tetap 12→24 world unit/detik (maksimum dicapai sekitar 1.500 m).
Kesulitan lanjut berasal dari kombinasi aksi, moving/timed hazard dan pilihan
reward, bukan kenaikan speed tanpa batas.

## 5. Moving hazards dan collider

Prehistoric: dinosaurus empat frame berjalan melintasi lane, batu turun dari
lift 5, pohon dari lift 3, lava jump, tanaman blocker, log overhead untuk slide.
Dinosaurus tinggi collider 0,75 memungkinkan jump yang tepat. Batu/tree memakai
lift simulasi yang sama dengan rendering, termasuk swept collision.
Modern mempertahankan kendaraan/crane Fase B; gate D menambah siklus warn,
turun, tertutup, naik dan terbuka. Cyber memakai tujuh keluarga dinamis Fase C
(laser, drone, hover, gate, robot, wall dan platform). Varian A/B mengganti
susunan sehingga temporal trap berubah bersama Shift.
Clock, posisi dan lift masuk snapshot; pause membekukan semuanya. Collider lama
tidak tinggal setelah despawn, portal cleanup, restore atau Run Again.

## 6. Fairness dan reaction time

`RouteValidator` mencari jalur waktu/lane/aksi pada kedua timeline secara
independen. Titik awal memakai lateral aktual, target lane, aksi tubuh yang
sedang berlangsung dan sisa waktunya. Arrival dihitung konservatif dari speed
maksimum atau speed aktual yang lebih tinggi, collision depth, durasi lane
switch 0,20 s, jump 0,80 s dan slide 0,65 s. Reaction minimum **0,55 s**, recovery
aksi **0,25 s**. Spacing row default minimum sekitar **49,15 m**, dapat lebih
panjang karena interval atau reservasi reward.

Pemeriksaan bukan sekadar mencari lane kosong. Jump/slide harus punya jendela
clearance yang cukup untuk seluruh collision depth. Perpindahan dua lane,
perubahan arah dari lateral parsial dan aksi yang sedang berlangsung dihitung.
Future motion diperiksa pada waktu kedatangan awal/akhir beserta seluruh swept
corridor. Gate yang sedang terbuka atau batu yang masih tinggi tidak otomatis
dianggap rute aman. Aksi yang sudah dimulai pada row lama dapat dilanjutkan.

Pencarian bounded: maksimum 18 obstacle/4 row, 9 endpoint states, tiga kandidat
lane tiap admission. Jika tak terbukti aman, spawn ditunda. Ini konservatif:
sebagian window gate valid secara fisik tidak dipakai sebagai satu-satunya
jalan keluar. Long snake/zigzag reward reservation dapat menghasilkan jeda
lebih lengang. Tes banyak seed bukan bukti semua input manusia selalu selamat.

## 7. Time Shift

A/B mempunyai lane dan variasi obstacle berbeda. Shift challenge menawarkan
alternatif lebih sederhana; peluang diperkecil saat resource/cooldown tidak
siap. **Masing-masing timeline selalu harus punya route tanpa Shift**, sehingga
energy nol, cooldown, tombol unavailable atau portal tidak membuat Shift wajib.
Manager existing tetap memeriksa request atomik, collision safety dan biaya.
Portal/Boost menunda admission; readiness energy/cooldown berasal dari session.

## 8–9. Distribusi dan audit Chrono Shard

Tujuh pola Fase A tetap tersedia: Straight, Zigzag, Double Lane, Three-Lane Wave,
Jump Arc, Snake, Reward Trail. Ditambah cabang pendek di tiga lane, umumnya tiga
shard aman versus empat–enam kandidat berisiko (density × multiplier 1,5).
Tidak semua cabang harus dapat diambil sekaligus. Kandidat melewati safety
kedua timeline dan reservasi pickup, serta lead time dari posisi/aksi aktual.

Token bucket membatasi spawn **120 shard/menit**, burst awal **18**, maksimum
96 model shard. Budget bersama cabang, bukan tambahan tanpa batas tiap lane.
Snapshot mengembalikan budget/RNG; ledger ID existing mencegah reward dobel.
Nilai satu shard, harga unlock, wallet, reward mission/achievement tidak diubah.

Audit 180 detik, seed 17/73/211, mulai 1.500 m, bot reaktif:

| Strategi | Seed 17 | Seed 73 | Seed 211 | Rata-rata shard/menit |
| --- | ---: | ---: | ---: | ---: |
| Aman | 35.00 | 51.33 | 50.33 | 45.56 |
| Mengejar shard | 39.00 | 53.67 | 53.00 | 48.56 |
| Magnet terus aktif | 122.33 | 123.00 | 122.33 | 122.56 |

Magnet sengaja di-refresh terus sebagai upper-bound stress, bukan frekuensi
power-up normal. Burst awal memungkinkan laju observasi pendek sedikit di atas
120/min; batas jumlah spawn adalah 18 + 120 × durasi menit. Jangka panjang
mendekati 120/min. Greedy memberi tambahan terukur, bukan jaminan semua pemain
lebih kaya. Ekonomi masih perlu validasi durasi unlock oleh manusia; angka ini
hasil simulasi, bukan klaim keseimbangan ekonomi final.
[Data audit](../build/playtest/phase-d/validation/phase-d-reward-audit.json).

## 10–11. Kompatibilitas power-up dan Broken Timeline

Magnet mengambil lintas lane melalui mekanisme existing. Boost mempertahankan
collision protection dan menghentikan penambahan challenge pada corridor yang
sedang dilalui. Rewind mengembalikan RNG, sequence, row, timer, motion dan token
bucket; ID reward tetap anti-duplikat. Pause/resume dan Run Again membersihkan
state/challenge reference tanpa stale collider.

Broken mulai 5.000 m, mencampur obstacle tiga era secara deterministik dalam
sequence. Bonus, temporal disturbance, objective tracker dan save schema tetap
existing. Missions, achievements, wallet, selection dan progression diuji lagi
melalui regression suite; tidak menambah map, karakter atau sistem online.

## 12. Tuning dan development metrics

Entry point `lib/config/game_balance.dart`; parameter D di `ChallengeConfig`:
reaction/recovery, interval profil, advanced/dynamic/event/Shift probability,
density, risk multiplier, event warning/duration/cooldown/recovery, portal
margin, shard rate/burst. `MovementConfig`/`RunnerConfig` menyimpan speed,
durasi aksi, spawn distance dan hitbox existing. Pola bisa disunting tanpa
menulis ulang renderer.

`session.playtest.report(seconds: ..., shards: ..., shifts: ...)` menghasilkan
counter lokal: mean distance sebelum Game Over, collision cause, failed pattern,
near miss, penggunaan power/Shift dan shard/min. Counter hanya dalam memori
session, tidak masuk save atau jaringan; maps memakai katalog bounded.
Collision yang diselamatkan Rewind dihitung terpisah dari Game Over. Nilai mean
Game Over 0 dengan gameOvers=0 berarti belum ada sampel fatal, bukan rata-rata
survival manusia. Untuk jumlah obstacle fatal, lihat cause bersama Game Over
actual; cause collision juga mencakup hit yang diselamatkan Rewind.

## 13–15. Hasil validasi

- `flutter analyze --no-pub`: **No issues found**.
- `flutter test --no-pub --dart-define=CAPTURE_STAGE10=true --reporter expanded`:
  **375 tes lulus**, termasuk seluruh regression dan **35 tes baru Fase D**.
- Tes D: katalog/route/motion, enam event timing/cooldown, portal, zero energy,
  cooldown/Shift, Boost, Rewind, pause/restart, snapshots, reward dan scene.
- 60 run reaktif × 90 detik: empat seed, lima start band, 30/60/120 FPS, variasi
  lateral, timeline, resource dan cooldown. Sepuluh pola tercapai, lima event
  muncul alami; keenam event juga punya tes eksplisit. Bot mengamati model hidup
  dalam 55 m dan telegraph, delay 0,6 s, input 10 Hz. Tidak membaca safeLane,
  director plan, certificate, RNG atau row masa depan. Strategi aman, greedy,
  Shift dan Magnet dibedakan; hasil antar-FPS konsisten.
- Scene 600 detik pada 30/60/120 FPS: akhir distance **19.539,15 m** dari start
  4.900 m, **435 shard**, **11 portal**, **4 Shift**, **1 Rewind**; sepuluh pola,
  tiga event. Hasil identik antarlaju. Portal interval fixture 1.200–1.500 m
  (produksi 750–1.200 m) agar event ikut teruji. Boost/Magnet diberikan periodik;
  satu collision sengaja diinjeksi untuk Rewind. Tes portal normal tetap ada.
- Puncak scene: **28 root components, 19 world models, 10 ledger IDs,
  51 snapshots**. Bounded assertion tetap aktif; tidak ada runaway spawn.
- Enam scene event diuji dengan Julian/Salsa, Low/Medium/High, resize 320×568,
  pause dan restart. Gerakan/swipe/progression existing tetap regression-tested.

Fixture lama diperbarui secara terbatas: collectible scene menghitung jumlah
live aktual (sebelumnya enam), batas root era 20→32 karena burst 18 shard,
dan stress Broken lama memakai scheduler legacy secara eksplisit karena botnya
hanya mengenal empty lane. D diuji terpisah dengan bot multi-aksi reaktif 600 s;
bukan memaksa bot lama mengetahui route baru. Tidak menghapus assertion cleanup.

[Analyze](../build/playtest/phase-d/validation/phase-d-analyze.log),
[tes lengkap](../build/playtest/phase-d/validation/phase-d-tests.log),
[stress](../build/playtest/phase-d/validation/phase-d-stress.json),
[run panjang](../build/playtest/phase-d/validation/phase-d-long-run.json).

## 16–17. APK

Build debug dan release berhasil. Release **80.470.812 byte / 76,743 MiB**;
debug **188.983.114 byte / 180,228 MiB**. Keduanya lolos signature v2 dan ZIP CRC.
Checksum, sertifikat dan instruksi unduh tersedia di
[artifact Fase D](../build/playtest/phase-d/README.md). APK utama:
[Time-Skip-Phase-D-test.apk](../build/playtest/phase-d/Time-Skip-Phase-D-test.apk).
APK release universal memakai debug signing existing untuk playtest, bukan
production key baru. Package/version/environment tetap existing. Minimal
Android 7.0 (API 24), target API 36; ARMv7, ARM64 dan x86_64.

Audit preservasi: **36 entry art/audio** dari APK C identik di D. **25 preview
A/B/C** yang dicapture ulang identik byte-per-byte dengan preview sebelumnya.
Tujuh APK arsip A/B/C/Tahap 10 tetap memiliki SHA-256 yang sama.
Konfigurasi Android dan `pubspec.lock` tidak berubah.

## 18. Preview gameplay asli

Capture berasal dari Flutter scene dengan fixture event, bukan concept mockup.
Label `active` adalah capture kedua setelah 1,5 detik simulasi; banner warning
1,6 detik masih bisa terlihat. Font Roboto test dipetakan ke DejaVu untuk capture;
Android memakai font runtime. Semua dua belas gambar ada di `docs/previews/phase-d/`.

| Era | Preview |
| --- | --- |
| Prehistoric | [Dinosaur Crossing](previews/phase-d/dinosaurCrossing-active.png), [Falling Rocks](previews/phase-d/fallingRocks-active.png) |
| Modern | [Traffic Rush](previews/phase-d/trafficRush-active.png), [Construction Chaos](previews/phase-d/constructionChaos-active.png) |
| Cyber | [Laser Grid](previews/phase-d/laserGrid-active.png), [Drone Patrol](previews/phase-d/dronePatrol-active.png) |

## 19. Batas pengujian dan tindak lanjut playtest

Tidak ada perangkat/emulator Android terhubung. Build, signature, CRC, simulasi
fixed-step dan widget screenshot bukan pengukuran FPS Android. Install/update,
cold-start, RAM/GPU, thermal, battery, audio/haptic dan swipe nyata belum diuji.
Tidak ada janji 60/120 FPS perangkat. Review manusia diperlukan untuk reaction
0,55 s, readability hazard/telegraph, kenyamanan jump-slide, jarak antar-row,
frekuensi event yang sebenarnya dan kecepatan unlock karakter.

Atlas tambahan 6 MiB decode, total gambar A–D sekitar 63,8 MiB sebelum overhead;
profil perangkat tetap diperlukan. Visual fixed-view 2.5D, animasi pohon/lift
sederhana; warning tidak menjamin pemain selalu memilih aksi benar. Validator
konservatif dapat menunda challenge ketika reservasi reward panjang. Batas
ini disengaja dan menjadi bahan tuning setelah playtest, bukan alasan mengubah
fondasi atau memulai Fase E tanpa instruksi.
