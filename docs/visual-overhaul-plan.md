# Time Skip — Visual Overhaul, arah final

Acuan aktif: PRD Time Skip, permintaan FINAL VISUAL DIRECTION & GAMEPLAY CHALLENGE
REDESIGN, lima concept board Julian/Salsa/Prehistoric/Modern/Cyber dan screenshot
Android lama. Referensi gambar sudah diterima dan ditinjau. Dokumen ini mengganti
usulan awal yang masih menyebut KAI dan belum memiliki concept art.

## Batas pengerjaan

**Fase A–D selesai; Fase E menjadi final candidate untuk playtest fisik.** Sasaran A: Prehistoric vertical slice, Julian/Salsa, jalan, depth hutan,
obstacle hutan dasar, shard bercabang, HUD ringkas dan gerakan dasar. Hasil harus
berupa preview scene asli dan APK playable. Review pengguna menjadi gerbang
sebelum fase berikutnya; tidak menganggap test lulus sebagai persetujuan visual.

| Fase | Sasaran | Status |
| --- | --- | --- |
| A | Julian/Salsa + Prehistoric vertical slice | Disetujui pengguna; [laporan](phase-a.md) |
| B | Modern City: arsitektur, aspal, properti kota, hazard era | Disetujui pengguna; [laporan](phase-b.md) |
| C | Cyber City: neon, skyline, hologram, hazard futuristik | Disetujui pengguna; [laporan](phase-c.md) |
| D | Advanced obstacle, moving hazard, warning, progressive difficulty, ekonomi | Selesai; [laporan](phase-d.md) |
| E | Polish animasi/audio/performa, device QA, APK final | Kandidat pengujian; QA fisik menunggu pengguna; [laporan](phase-e.md) |

## Temuan baseline dan arah solusi

Baseline `f09c690`: player kecil bergaya robot vector, track gradient/grid, props
berulang, collider tinggi tampak sebagai rectangle, tiga pola shard dominan satu
lane, HUD/judul/Shift besar. Solusi mempertahankan Flutter + Flame + Dart, offline,
portrait dan Android-first; gunakan sprite berkualitas, proyeksi bersama dan
material jalan bergerak. Tidak ada perubahan engine, application ID, signing,
konfigurasi Android atau toolchain.

Kamera 2.5D menempatkan horizon di sekitar 20% canvas dan kaki pemain 80%.
Koordinat lane, elevasi, obstacle dan pickup memakai proyeksi yang sama. Simulasi
movement/collision tetap world-space. Track dibuat mesh UV bertekstur, sementara
scenery dipisah jauh/tengah/dekat. Ini bukan pemasangan gambar concept art sebagai
seluruh scene statis. Shared camera, HUD dan character renderer digunakan semua
era; hanya lingkungan Prehistoric mendapat aset baru pada Fase A.

## Karakter dan kompatibilitas

- JULIAN: rambut cokelat messy, jaket putih biru/kuning, cargo gelap, sneakers,
  Chrono Device. ID lama `kai` tetap digunakan agar save lama tidak berubah arti.
- SALSA: ponytail cokelat, jaket putih pink/ungu, cargo gelap, sneakers, Chrono
  Device. ID `salsa`, dimiliki gratis pada save baru maupun pemuatan save lama.
- Keduanya memiliki parameter movement dan kemampuan yang sama. NOVA/ZERO/REX/
  ASTRA, harga unlock, wallet, statistics, objectives dan selected ID dipertahankan.
- Sprite atlas untuk gameplay belakang dan preview depan. Pose awal cukup untuk
  review, belum animasi rig produksi. [Manifest dan spesifikasi aset](../assets/art/phase_a/README.md).

## Struktur modular

- `rendering/phase_a_art.dart`: cache atlas/bounds dan rendering sprite bersama.
- `rendering/track_surface_renderer.dart`: mesh/material jalan.
- `rendering/prehistoric_scenery.dart`: komposisi tiga layer lingkungan.
- `components/player_component.dart`: presenter pose; `RunnerMovement` tetap
  pemilik gerakan, `CollisionManager` pemilik collision.
- `collectibles/patterns/shard_pattern_planner.dart`: kandidat reward bercabang
  dan validasi koridor; `CollectibleManager` lifecycle/ID/snapshot/pickup.
- `presentation/`: HUD, bar energy, tombol Shift lingkaran dan indikator power.
- `test/phase_a/`: migrasi karakter, pola, Magnet/Rewind, scene dan stress.

## Shard dan aturan keselamatan

Straight Line 6, Double Lane 12, Three-Lane Wave 15 kandidat; Jump Arc mengikuti
parabola jump existing. Zigzag/Snake melewati row obstacle melalui safe lane
terlebih dahulu, lalu berganti jalur setelah row. Reward Trail ditempatkan sesudah
obstacle. Kandidat boleh ditolak/fallback ketika tidak aman; jumlah aktual tidak
harus sama dengan jumlah kandidat. Cabang adalah pilihan, bukan kewajiban untuk
mengambil semua shard.

Validasi memperhitungkan posisi/action pemain, reaction time, lane duration,
kecepatan maksimum/boost saat ini, collider kedua timeline dan ruang recovery.
Reservasi mencegah obstacle berikutnya memotong reward route. Pola tidak
mengharuskan Time Shift, sehingga tidak mensyaratkan energy/cooldown tambahan.
Ledger existing menjaga reward satu kali termasuk Magnet dan Rewind. Batas model
shard baru 96; puncak aktual wajib diukur, bukan diasumsikan.

Parameter gameplay existing tetap terpusat pada `GameBalance` dan config bertipe.
Ekonomi per shard/unlock tetap; cadence berubah sehingga balancing pasca-playtest
masih diperlukan. Kurva lima tingkat diimplementasikan pada Fase D:
EASY 0–500, NORMAL 500–1500, HARD 1500–3000, EXTREME 3000–5000,
BROKEN 5000+. Moving hazards, telegraph, alternatif aman tanpa energy, kombinasi jump/slide/lane
dan strategi Shift kini tersedia; lihat laporan Fase D untuk batas validasinya.

## Validasi dan kriteria review

- `flutter analyze`, seluruh `flutter test`, APK debug; perbaiki error.
- Preview dari Flutter/Flame nyata dengan asset bundle, kedua karakter, jump/slide,
  obstacle, shard dan HUD; ukur keterbacaan pada portrait 390×844 dan 320×568.
- Cocokkan kaki/bounds visual dengan proyeksi collider, terutama clearance slide
  dan tinggi blocker; foliage tidak menutupi siluet hazard/lane.
- Uji migration/unlock/wallet/objectives, pause/resume, powers/portal/rewind,
  bounded scene, semua pola reward muncul dalam simulasi normal.
- Laporkan keterbatasan sprite/edge/tiling/lighting dan perbedaan dari target art.
- Device QA diperlukan untuk swipe nyata, sustained FPS, memory/thermal, battery,
  audio/haptic, readability saat berlari, ritme tantangan dan ekonomi.

Fase A sudah disetujui. Hasil B harus ditinjau pengguna sebelum Cyber City
Fase C dirombak (persetujuan tersebut sudah diberikan pada pembaruan di bawah). Tidak ada migrasi engine tanpa instruksi terpisah.

Pembaruan Fase B: aset kota, 13 jenis obstacle termasuk lima bergerak, dan tujuh
pola shard di Modern City sudah ditangani pada [laporan B](phase-b.md). Motion
berperingatan ini adalah perluasan spesifik kota yang diminta pada Fase B;
advanced balancing lintas-era/Fase D dan perubahan Cyber City belum dilakukan.


## Pembaruan Fase C

Fase A dan B telah disetujui pengguna. Cyber City kini memakai atlas futuristik,
material panel, 8 obstacle statis dan 7 dinamis, telegraph berbasis clock simulasi,
serta gate on/off dengan collision window. Tujuh pola shard berlaku di semua era.
Lihat [laporan Fase C](phase-c.md). Perluasan mekanik spesifik Cyber ini mengikuti
instruksi Fase C; Fase D/balancing lintas-era belum dimulai. Semua perubahan tetap
di workspace yang sama, tanpa commit/push/reset/clean.
