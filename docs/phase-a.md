# Fase A — Prehistoric vertical slice

Implementasi untuk review visual/playtest, **belum persetujuan untuk Fase B**.
Basis: Tahap 1–10, commit `f09c690`. Flutter + Flame, offline, Android-first,
application ID dan toolchain/signing existing dipertahankan.

## Hasil visual

[Julian gameplay](previews/phase-a/julian.png) ·
[Salsa gameplay](previews/phase-a/salsa.png) ·
[Salsa slide](previews/phase-a/salsa-slide.png) ·
[Salsa jump](previews/phase-a/salsa-jump.png).

Capture headless dari scene Flutter/Flame dengan asset bundle asli. Preview
menggunakan fixture obstacle dan shard yang disengaja agar ketiga jenis hazard
bisa dibandingkan; bukan screenshot HP atau representasi spawn acak tertentu.
Font DejaVu dipakai untuk capture, Material Icons dimuat dari bundle. Android
menggunakan font default aplikasi. Ukuran 390×844 dan 320×568 logical pixels.

Empat PNG baru: atlas 16 pose Julian/Salsa, atlas delapan props termasuk crystal,
material dirt, latar jauh tebing/air terjun/volcano. [Manifest](../assets/art/phase_a/README.md).
Julian memakai ID `kai`; Salsa `salsa`. Gratis, stats/kemampuan sama; save lama,
wallet dan karakter berbayar tetap terbaca. Animasi empat frame run, jump/slide,
lane lean, echoes Boost/Shift dan reverse cycle Rewind. Menu memakai pose depan.

Jalan memakai 64-strip mesh UV berulang dengan perspektif, marka tanah ringan,
shadow dan depth scaling. Hutan jauh/tengah/dekat tetap tiga komponen existing;
jenis prop mengikuti identitas siklus agar tidak berubah ketika depth diurutkan.
Canopy dipindah keluar dari siluet lane untuk menjaga keterbacaan rintangan.
HUD tanpa judul besar, metric ringkas, energy tipis, pause kecil dan Shift 72×72.

Obstacle hutan awal: susunan batu tinggi untuk lane dodge; batang rendah untuk
jump; batang melintang dengan ruang bawah untuk slide. Tinggi batu disusun sampai
batas collider; dasar batang slide mengikuti clearance existing. Model collision
world-space tidak diubah. Belum semua appearance era mempunyai art tersendiri.

## Shard dan validasi

Tujuh pola tersedia di Prehistoric: Straight, Double Lane, Three-Lane Wave,
Zigzag, Jump Arc, Snake, Reward Trail. Double/Wave adalah cabang pilihan; pemain
tidak harus mengoleksi semua. Route diperiksa terhadap kedua timeline termasuk
jalan masuk, perpindahan lane dan recovery; fallback/omit bila tidak aman.
Zigzag/Snake melewati safe lane obstacle terlebih dahulu sebelum berkelok.
Modern/Cyber tetap memakai planner tiga pola existing.

Pola baru dituning di `ShardPatternPlanner`; flag/cap ada di `CollectibleConfig`
dan aktivasi produksi di `GameBalance.collectibles`. Collider/safety memakai
`MovementConfig`/`RunnerConfig`. Nilai shard 50 poin dan harga unlock tidak berubah;
lebih banyak peluang reward tetap memerlukan pengukuran ekonomi dari playtest.

Tambahan test mencakup semua karakter lama + Salsa, wallet/objective nonzero,
selection gratis, tujuh pola, cabang terblokir, Jump Arc pada speed 12/24/42,
Magnet 30/60/120 dan ledger Rewind, bounds setelah resize, asset scene kedua
karakter, serta run panjang dengan konfigurasi shard produksi.

Stress run 100 row pada 30 dan 120 langkah/detik melewati sekitar 7.234–7.235 m;
600 shard spawned, puncak 12 shard aktif/15 route, seluruh tujuh pola teramati.
Bot menunggu obstacle sebelumnya lewat sebelum menavigasi row berikutnya dan
memakai reaction time 0,45 detik. Portal/power-up dinonaktifkan hanya pada fixture
ini untuk mengisolasi spawn route. Ini bukan benchmark FPS perangkat dan bukan
bukti replay identik antar frame input bot.

## Batas visual dan pekerjaan berikutnya

- Ini 2.5D sprite stylized, bukan geometry/rig 3D nyata. Atlas generatif belum
  setara detail, ekspresi, konsistensi animasi dan pencahayaan concept boards.
- Empat frame run dan pose jump/slide sederhana; dibutuhkan atlas animasi produksi
  dengan rig/pivot/timing konsisten. Edge tint/alpha perlu polish profesional.
- Batu blocker masih susunan sprite dengan proporsi vertikal tegas; log overhead
  sederhana. Perlu asset obstacle yang didesain khusus, bukan final artwork.
- Dirt melakukan repeat UV; kualitas sambungan, aliasing di kejauhan dan variasi
  tekstur perlu dinilai saat bergerak di HP. Lighting/shadow bersifat baked/fake.
- Background jauh belum punya dinosaurus darat animasi. Lava crack, footprint,
  giant plants, dinosaur crossing dan falling rocks berwarning belum ditambahkan.
- Modern/Cyber belum mendapat environment overhaul; karakter, HUD dan proyeksi
  bersama tampil di semua era. Karakter berbayar masih vector existing.
- Texture RGBA budget sekitar 24 MiB sebelum GPU/copies. Draw/model count bounded;
  FPS, heap/GPU memory, frame pacing, thermal, audio/haptic dan swipe fisik belum
  diukur karena tidak ada perangkat/emulator Android di cloud.


## Hasil validasi cloud

- `flutter analyze`: **No issues found**.
- `flutter test --dart-define=CAPTURE_STAGE10=true --reporter expanded`: **301 test
  lulus** (seluruh suite, termasuk 12 tambahan Fase A). Flag hanya menulis capture
  dan memuat font review; simulasi/asset produksi tidak diganti stub.
- `git diff --check`: bersih. Konfigurasi Android dan dependency lockfile tetap.
- Pengujian arah/phase tekstur memastikan landmark tanah bergerak mendekat
  bersama world travel dan tetap kontinu ketika fase UV kembali ke nol.

Log lengkap disimpan di `build/playtest/validation/`. APK debug wajib dan salinan
APK release universal untuk ukuran unduh lebih kecil diverifikasi terpisah di
catatan paket playtest; keduanya memakai debug certificate existing, bukan
production signing key.

## APK playable

Build **debug berhasil**; tambahan build **release universal berhasil** untuk
playtest dengan ukuran unduh lebih kecil. Pilih file cloud:

`/workspace/Time-Skip/build/playtest/Time-Skip-Phase-A-test.apk`

Ukuran 59.356.462 bytes (59,4 MB / 56,61 MiB). Debug tersedia sebagai
`Time-Skip-Phase-A-debug.apk` (177.962.833 bytes) pada folder yang sama.
Buka file melalui workspace Codex dan pilih Download jika klien mendukungnya.
Pekerjaan ini tidak menerbitkan URL unduhan publik atau APK baru ke GitHub.
Jika tidak ada fasilitas download pada klien, gunakan export/download workspace
untuk mengambil file pada path cloud tersebut. Petunjuk lengkap, checksums dan
log ada di `build/playtest/README.md` dan `build/playtest/validation/`.

- Minimum **Android 7.0 / API 24**, target API 36.
- Universal ARM64, ARMv7, x86_64; application ID `com.example.time_skip` tetap.
- VersionName 1.0.0/versionCode 1; nama file membedakannya dari baseline Tahap 10.
- Signature v2 terverifikasi dengan debug certificate **yang sama** dengan APK
  sebelumnya; tidak membuat production key. Pasang sebagai update agar save
  existing tetap ada, lalu pilih Julian/Salsa di Characters.
- CRC seluruh ZIP lulus; semua empat asset PNG dalam APK cocok dengan source.
- SHA-256 release:
  `e14e5748929c1d4625fd0b77502ea3a0027267d04be376563e1442bb8a27d253`.
- SHA-256 debug:
  `bb3d456c49f3bbd0a68184eb147a411e6bb79d9d5226eecfbc77245c07fd7a7d`.

APK Tahap 10 pada `distribution/` tetap byte-for-byte sama. Tidak ada perubahan
konfigurasi Android/environment. Fase B belum dimulai; kualitas visual dan ritme
Fase A masih memerlukan review pengguna lewat playtest Android.
