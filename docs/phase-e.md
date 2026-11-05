# Time Skip — Fase E: Final Polish, QA & Final Candidate

Catatan 6 November 2026: pengguna telah menyetujui final commit/push seluruh
Fase A–E. Keterangan “belum commit/push” dalam laporan di bawah merekam status
saat kandidat selesai, sebelum persetujuan tersebut. APK tetap artifact cloud;
source, aset, tes dan dokumentasi final masuk repository.

**6 November 2026 (Asia/Jakarta).** Kandidat pengujian pribadi, belum persetujuan
kualitas final atau publikasi resmi. Fase A–D dipertahankan. Flutter + Dart +
Flame, Android portrait, offline. Tidak commit/push/reset workspace, tidak
menghapus progression, tidak mengganti application ID atau membuat signing key.

## 1. File yang berubah

- `components/player_component.dart`: shadow jump mengikuti elevasi tanpa mengubah collider.
- `presentation/time_shift_button.dart`: status dua baris yang muat dalam tombol 72 px.
- `home/home_screen.dart`, `home/menu_scaffold.dart`: wallet/rekor dan judul menu adaptif.
- `rendering/challenge_banner_renderer.dart`: layout ulang saat resize, maksimal dua baris.
- `rendering/repeating_texture_paint.dart`: cache shader satu slot per renderer.
- `track_surface_renderer.dart`, `modern_track_renderer.dart`, `cyber_track_renderer.dart`:
  memakai cache tersebut; mesh/proyeksi/material sama.
- `services/audio/feedback_director.dart`: callback setelah dispose diabaikan.
- `pubspec.yaml`: daftar eksplisit 13 PNG; README sumber tidak ikut asset runtime.
- `test/phase_e/`: sembilan tes baru untuk UI/lifecycle, animation/quality/reaction,
  dan cache/pixel equivalence. Tidak menghapus atau melemahkan tes lama Fase D.
- Dokumen ini, checklist fisik, preview/viewer, indeks README dan artifact final.

[Daftar file](qa/final/changed-files.json).
Snapshot sebelum E berada di `/workspace/phase-e-baseline`. Sebanyak **77 file
model/system/challenge/progression/config** dibandingkan byte-per-byte tetap
identik. Karakter internal `kai` (Julian), `salsa`, save schema v2 dan harga
unlock tetap. Tidak ada migrasi atau reset save baru.

## 2–4. Audit visual, karakter dan map

| Area | Hasil cloud dan perubahan |
| --- | --- |
| Julian/Salsa | Atlas dan desain tetap. Run empat frame, pose jump dan slide tetap; tidak mengklaim rig 3D. Shadow grounded mengecil hingga 28% dan alpha .40→.24 saat apex jump. Lane switch tetap smoothstep 0,20 s. Sprite menggunakan aspect-fit alpha bounds, tidak diregangkan. |
| Prehistoric | Tanah mesh UV, jungle parallax, cliff/vegetation tetap. Dino/batu memakai motion/collider D; warning terbaca pada capture. Shadow jump memperjelas ketinggian di atas jalan. |
| Modern | Aspal/marka/sidewalk dan kendaraan B tetap. Gerak lateral/lift milik simulasi; renderer tidak melakukan teleport collider. Cache shader mempertahankan piksel tekstur. |
| Cyber | Jalan/panel/neon, laser/drone/gate dan perbedaan A/B tetap. Low/Medium/High tetap mengurangi/menambah dekorasi dan partikel. |
| Broken | Mixed-era, indikator, distortion/reduced motion tetap. Banner challenge berada di bawah area HUD/Broken, bukan di atas indikator. |

Capture dipantau untuk skala, grounding, clearance, HUD dan kontras. Batas kamera
2.5D, baked lighting, alpha edges dan persepsi collision tetap memerlukan mata
manusia pada layar HP. Karakter Home memakai atlas yang sama dengan gameplay,
dengan frame depan khusus. Tidak ada redraw karakter/map atau asset baru.

## 5. UI/HUD dan bug yang diperbaiki

Status `NOT ENOUGH ENERGY` sebelumnya dipaksa satu baris 6 px dengan clip.
Sekarang tetap teks utuh/semantics, 8 px dua baris dalam area 58×20 yang dapat
scale down; tombol tetap bulat **72×72 logical px**, lokasi existing. Ready dan
cooldown tetap jelas. Tidak mengubah ketersediaan atau input Shift.

Wallet/rekor besar memakai fitted layout sehingga tidak mendorong label keluar.
Judul AppBar menyesuaikan lebar agar Characters/Achievements terbaca pada layar
kecil dengan teks besar. Banner event mengukur ulang setelah resize, membatasi
lebar dan dua baris; TextPainter hanya dibuat saat teks/lebar berubah.

Audit interaktif widget menavigasi Splash, Home, Characters, Missions,
Achievements, Stats, Settings, Gameplay, Pause dan Game Over pada **390×844**
serta **320×568 dengan text scale 1,5**. Tombol menu harus hit-testable sebelum
ditekan; AppBar tujuan diverifikasi. Menu panjang dapat discroll, bukan semua
konten dipaksa tampil sekaligus. Gameplay mempertahankan clamp text scaling
maksimum 1,2 untuk HUD. Saldo besar dalam screenshot adalah fixture QA, bukan
perubahan save pengguna.

## 6. Difficulty dan advanced obstacles

Tidak mengubah curve lima band, speed 12→24, sepuluh pola, enam event, timing
Shift/energy/Boost/Rewind atau collider. Validasi D tetap memeriksa lateral
aktual, durasi aksi, recovery, kedatangan dan future swept corridor, dengan
solusi setiap timeline yang tidak mewajibkan Shift. Event tetap dibatasi warning,
recovery/cooldown, Boost dan portal safety.

Reaction produksi **0,55 s** tetap sementara. Eksperimen `ChallengeConfig(enabled:
true, reactionTime: .70)` dibanding .55 pada tiga seed × lima band × 90 detik,
bot latency .70 s dan energy nol: **30 run lulus**. Rata-rata 25 row per run
pada kedua profil; spacing minimum 49,15→52,75 m; shard rata-rata 68,40→69,47.
Profil konservatif tersedia lewat konfigurasi existing, **tidak diaktifkan
dalam APK**. Kelulusan bot bukan bukti .55 ataupun .70 ideal untuk manusia.

Event Dinosaur Crossing, Falling Rocks, Traffic Rush, Construction Chaos,
Laser Grid dan Drone Patrol diuji ulang timing, snapshot, rendering dan cleanup.
Tidak menjanjikan semua kombinasi input pemain bebas collision; validator
menunda spawn bila tidak dapat membuktikan route dalam batas pencariannya.

## 7. Audit Chrono Shard dan ekonomi

Tujuh pola, cabang tiga lane, density per band, risk multiplier 1,5, token bucket
120/min + burst 18 dan maksimum 96 shard tetap. Audit D diulang, hasil identik:

| Strategi | Rata-rata/min | Range/min (3 seed) |
| --- | ---: | ---: |
| Aman | 45,56 | 35,00–51,33 |
| Mengejar shard | 48,56 | 39,00–53,67 |
| Magnet terus aktif, batas atas sintetis | 122,56 | 122,33–123,00 |

Keuntungan greedy **3 shard/min atau sekitar 6,6%**: ada keuntungan terukur,
namun kecil dibanding variasi seed. Ini belum cukup untuk menaikkan risiko atau
reward secara besar-besaran. Magnet permanen sekitar 2,69× strategi aman, tetapi
bukan frekuensi pickup produksi; burst awal menjelaskan laju pendek di atas 120.
Sebagai ilustrasi, unlock 2.500 shard memerlukan sekitar 54,9 vs 51,5 menit pada
laju aman/greedy tersebut, belum termasuk mission/achievement/bonus dan kegagalan
run. Jangan membaca proyeksi ini sebagai target ekonomi final.

Tidak mengubah harga 2.500/4.000/6.000/10.000, wallet, mission reward ataupun
frekuensi Magnet. Ledger/snapshot anti-duplikasi tetap diuji. Human playtest
harus membandingkan beberapa run per strategi sebelum tuning berikutnya.

## 8. Audio dan haptic

Seluruh **21 Ogg (5 musik + 16 SFX), 212.938 byte** terbaca oleh ffprobe. Tema
Home/Prehistoric/Modern/Cyber/Broken tersedia offline; musik loop sekitar
14,55–19,20 s, SFX .06–.75 s. Ini audio original ringan, bukan soundtrack final
orkestral; repetisi loop harus didengar pada sesi panjang.

Regression memeriksa crossfade .8 s dengan gain bounded, mute music/SFX/vibration
independen, throttle cue, background, explicit Resume, portal/power/rewind dan
dispose. Perbaikan E: `settings`, `music` dan `suspend` yang datang setelah
`dispose` langsung berhenti; tes memastikan tidak ada panggilan backend/timer.
Backend tetap lima music players + satu player per 16 cue, pending effects
maksimum 8; preload/cleanup existing dipertahankan.

Audio context memakai usage game dengan focus **none**, sehingga crossfade
internal tidak meminta exclusive focus berulang atau memaksa aplikasi musik lain
berhenti. App lifecycle ditangani sendiri. Integrasi panggilan, headset, mixing,
volume aktual, latency speaker dan getaran belum diuji pada Android; tidak
mengklaim penanganan semua focus interruption OS sudah terverifikasi.

## 9. Audit performa dan optimasi

Ketiga renderer sebelumnya membuat ImageShader jalan baru tiap render. Sekarang
masing-masing menyimpan **satu shader/paint**, memakai texture identity yang sama;
UV mesh tetap bergerak. Cache membuang shader lama bila image berganti, tidak
memiliki map pertumbuhan tanpa batas. Test 1.000 akses membuktikan reuse;
perbandingan raster ketiga tekstur identik byte-per-byte. Atlas shared tetap
preload sekali sebelum game, bukan saat portal. Tidak mengubah collision.

Mesh 64 strip, sorting dekorasi bounded, list/Path sementara masih ada; tanpa
profiler Android tidak mengklaim alokasi/GC sudah optimal. Partikel dibatasi
quality, Rewind tetap bounded, HUD memakai ValueNotifier nilai terkuantisasi.
Low/Medium/High: decorations 4/8/12, particles 2/6/10, parallax .45/1/1.15,
distortion .2/.6/1. Uji scene 120 s tiap quality: distance 2.384,297 m, 67 shard,
26 row, 2 portal, peak 27 root identik. Quality tidak masuk config simulasi.

Budget atlas terdecode sekitar 63,8 MiB sebelum CPU/GPU/decoder overhead; tidak
mengurangi resolusi atau kualitas artwork. **Target 60 FPS belum diukur pada HP**;
30/60/120 pada tes adalah timestep simulasi, bukan benchmark perangkat.

## 10–11. Asset dan ukuran paket

13 PNG, **28.965.880 byte**, tidak ada hash PNG duplikat. Semua dipakai renderer;
21 Ogg masing-masing tercantum pada katalog cue/music. Dependency langsung
Flutter/Flame/shared_preferences/audioplayers tetap dipakai, lockfile tidak berubah.
Daftar asset eksplisit mengeluarkan README art dari bundle runtime. Tidak menghapus
frame/sprite, menurunkan resolusi atau mengompres ulang gambar yang disetujui.

Baseline D release universal **80.470.812 byte  / 76,743 MiB**. Perbandingan final,
ARM64, debug dan AAB tersedia pada [README artifact](final-candidate.md)
dan [audit](qa/final/artifact-audit.json). Universal final **80.464.432 byte / 76,737 MiB**, turun **6.380 byte**
(sekitar 0,008%). ARM64 final **47.187.394 byte / 45,001 MiB** (41,3% lebih kecil dari universal).
Debug **180,229 MiB**, AAB **75,120 MiB**. Penghematan universal kecil karena
PNG/media dipertahankan; opsi ARM64 mengurangi
native ABI yang tidak dibutuhkan HP kompatibel tanpa menurunkan visual.

## 12–14. Validasi otomatis dan stress

- `flutter analyze --no-pub`: **No issues found**.
- Full `flutter test --no-pub --dart-define=CAPTURE_STAGE10=true --reporter expanded`:
  **384 lulus = 375 baseline + 9 baru**. Capture Splash diperbaiki waktunya lalu
  ketiga tes UI diulang dan lulus. Tidak ada tes lama dihapus.
- Tes baru: 2 UI screen matrix  + 1 disposed-audio, 2 character animation + 1 reaction
  comparison  + 1 quality invariance, 2 shader cache/pixel equivalence.
- Seluruh regression save/load, migration/corrupted save/reset, idempotent claims,
  lifecycle, portal, powers, Rewind dan deterministic spawning tetap lulus.
- Stress D: 60 run ×90 s, lima band, empat seed, variasi lateral/timeline/energy,
  pada 30/60/120 Hz. Semua sepuluh pola; keenam event diuji eksplisit.
- Live Flame 600 s pada setiap 30/60/120 Hz: akhir 19.539,15 m dari 4.900 m, 435 shard,
  11 portal, 4 Shift, 1 Rewind; peak 28 root, 19 world models, 10 ledger IDs, 51 snapshots.
  Hasil identik dengan D. Fixture power/forced collision/portal interval terkontrol
  dijelaskan pada [laporan D](phase-d.md), bukan gameplay manusia tanpa bantuan.
- Bot melihat live obstacle/telegraph, tidak memakai plan/certificate/safeLane
  director. Bot bukan pengganti human playtest atau bukti matematis semua seed.

[Analyze](qa/final/phase-e-analyze.log),
[tes lengkap](qa/final/phase-e-tests.log),
[reaction audit](qa/final/phase-e-reaction-audit.json),
[quality audit](qa/final/phase-e-quality-audit.json),
[run panjang](qa/final/phase-d-long-run.json).

## 15–17. Android dan artifact final

App display name **Time Skip**, portrait; minimum **Android 7/API 24**, target 36.
Application ID tetap **`com.example.time_skip`**, versi **1.0.0+1**. ID produksi
belum ditetapkan. Icon temporal/adaptive icon dan native splash existing tetap;
Flutter Splash juga dicapture. Konfigurasi Android/environment tidak diubah.
Release tidak meminta INTERNET; dynamic receiver permission adalah internal
signature permission AndroidX. Debug bisa memiliki INTERNET untuk tooling.
Offline disk/network aktual tetap masuk checklist fisik.

APK universal yang harus dipakai:
`build/playtest/final/Time-Skip-Final-Candidate-v1.0.0.apk` (artifact cloud, tidak disimpan di Git).
Opsi ARM64 dan AAB teknis, checksum, signature dan log build dijelaskan dalam
[README final](final-candidate.md). ARM64 dibangun dengan split ABI dan argumen build `-P force-version-code-ignoring-abi=true`
agar version code tetap 1; tidak menyunting konfigurasi Gradle/environment.
APK menggunakan **debug key
existing untuk pengujian**, bukan production signing. Install update mempertahankan
package/key; keberhasilan update fisik tetap perlu diuji tanpa uninstall save lama.

AAB lolos `bundletool validate` dan `jarsigner` melaporkan `jar verified`.
Verifier JDK juga memberi warning certificate self-signed/tanpa timestamp dan
perbedaan pembacaan manifest pada JarInputStream (urutan entry ZIP). Warning ini
dicatat dalam log; AAB hanya artifact validasi teknis, bukan paket upload produksi.
APK playtest diverifikasi terpisah melalui apksigner v2 dan tidak memakai JAR verifier.

## 18. Preview aktual dan rangkaian animasi

**96 PNG** dari widget/Flame scene aktual, tanpa penyuntingan piksel. Capture
menggunakan font DejaVu sebagai substitusi Roboto pada test runner; font Android
runtime dapat sedikit berbeda. Scene event dan reward merupakan fixture terkontrol.
Menu memakai saldo besar untuk menguji layout, bukan data pemain nyata.

[Gallery dan pemutar rangkaian frame](previews/final/index.html) berjalan lokal,
berisi Julian/Salsa, ketiga map, A/B, Broken, enam event, seluruh menu/HUD/result.
Rangkaian per karakter: 8 run, 5 jump, 5 slide, 5 lane. Cadence 80/160/130/40 ms;
ini sampling frame, bukan video Android atau tambahan frame rig. Semua PNG
tersedia dalam folder yang sama.

Contoh: [Julian Prehistoric](previews/final/julian-prehistoric.png),
[Salsa Modern](previews/final/salsa-modern.png),
[Julian Cyber](previews/final/julian-cyber.png),
[Broken](previews/final/broken-timeline.png),
[Home](previews/final/home-normal.png),
[Characters](previews/final/characters-normal.png),
[Game Over](previews/final/game-over-normal.png).

## 19–20. Known issues, batas 2.5D dan QA fisik yang tersisa

- Empat frame run dan pose jump/slide tunggal membatasi naturalitas; interpolasi
  lane/lift tidak menciptakan animasi skeletal baru. Untuk polish lanjut perlu
  atlas run 8–12 frame, takeoff/apex/landing, entry/exit slide, collision/recover,
  hair/cloth secondary motion konsisten bagi kedua karakter, tanpa redesign.
- Pohon jatuh memakai translasi lift, bukan pivot/rig tumbang; dinosaur 4 frame;
  beberapa hazard memakai variasi sprite/field. Baked shading fixed-view 2.5D.
- Fairness konservatif dapat menghasilkan jeda karena long reward corridor;
  actual event cadence bergantung portal/recovery/validasi. Reaction .55 s dan
  selisih reward greedy 6,6% belum dinyatakan final.
- Tidak ada profiler perangkat untuk GPU/RAM/thermal/battery, native audiofocus,
  install/update, cold start, swipe latency, haptic atau Android font/cutout.
- Raster test dan bounded state bukan jaminan 60 FPS atau tidak ada semua jenis
  leak native. Soundtrack loop pendek memerlukan penilaian pendengaran.
- APK debug-signed, application ID placeholder, belum konfigurasi publikasi Store.

[Checklist Android fisik](final-playtest-checklist.md) harus dijalankan pengguna;
semua checkbox sengaja kosong. Setelah kandidat diunduh dan diuji, tunggu temuan
serta persetujuan pengguna. **Tidak commit/push atau menganggap game siap rilis
resmi berdasarkan tes/build saja.**
