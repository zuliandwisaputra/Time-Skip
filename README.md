<p align="center">
  <img src="docs/showcase/hero.jpg" alt="Time Skip: Julian dan Salsa berlari melintasi hutan purba, kota modern, dan kota cyber" width="100%">
</p>

# Time Skip

Endless runner untuk Android yang membawa pemain berlari menembus tiga zaman:
hutan purba, kota modern, dan kota cyber. Hindari rintangan dengan geser,
lompat, dan meluncur, kumpulkan Chrono Shard, lalu pakai **Time Shift** untuk
pindah ke timeline lain saat jalan di depan buntu.

Dibuat dengan Flutter dan Flame, berjalan sepenuhnya offline.

![Flutter](https://img.shields.io/badge/Flutter-3.47-02569B?logo=flutter&logoColor=white)
![Flame](https://img.shields.io/badge/Flame-1.38-F2832C)
![Android](https://img.shields.io/badge/Android-7.0%2B-3DDC84?logo=android&logoColor=white)
![Offline](https://img.shields.io/badge/mode-offline-5BE9FF)

**[Download APK untuk Android](https://github.com/zuliandwisaputra/Time-Skip/raw/refs/heads/downloads/Time-Skip-Realism-arm64.apk)**
(48 MB, Android 7.0+, ARM64). Cara pasang dan checksum ada di
[branch downloads](https://github.com/zuliandwisaputra/Time-Skip/tree/downloads).

<p align="center">
  <img src="docs/showcase/gameplay.gif" alt="Rekaman gameplay tiga era berjalan berdampingan" width="640">
</p>

## Highlight

<p align="center">
  <img src="docs/showcase/moves.jpg" alt="Lompat, meluncur, pindah lajur, dan Time Shift di dalam game" width="100%">
</p>

- **Tiga era, satu lari.** Prehistoric, Modern City, dan Cyber City masing-masing
  punya jalan, pemandangan, rintangan, dan musik sendiri. Portal memindahkan
  pemain ke era berikutnya di tengah lari.
- **Time Shift.** Ketuk tombol Shift untuk berpindah ke Timeline B. Rintangan
  berganti dan seluruh dunia diselimuti kabut ungu. Biayanya 25 Chrono Energy
  dengan jeda 1,5 detik.
- **Rintangan yang bergerak.** Triceratops menyeberang, mobil berpindah lajur,
  crane menurunkan muatan, laser menyapu jalan. Setiap bahaya diberi tanda
  peringatan lebih dulu.
- **Power-up.** Magnet menarik shard, Boost mempercepat lari, Rewind memutar
  ulang beberapa detik setelah tabrakan.
- **Broken Timeline.** Mulai 5.000 m, rintangan dari ketiga era bercampur dalam
  satu jalan dengan bonus skor lebih besar.
- **Progres jangka panjang.** Enam karakter kosmetik dengan desain lengkap, 10 misi, 14 achievement,
  dan statistik pemain yang tersimpan di perangkat.

## Dunia yang hidup

<p align="center">
  <img src="docs/showcase/before-after.jpg" alt="Perbandingan sebelum dan sesudah perombakan visual" width="100%">
</p>

Jalan dirender sebagai mesh perspektif yang menyambung sampai titik hilang
di cakrawala, lalu melebur ke kabut atmosfer khas tiap era. Pohon, gedung,
dan lampu punya posisi tetap di dunia, jadi semuanya bergerak tepat dengan
kecepatan lari dan berlapis sampai jauh. Kamera mengikuti perpindahan lajur,
sedikit miring saat belok, dan ikut turun saat karakter mendarat.

<p align="center">
  <img src="docs/showcase/animation.jpg" alt="Siklus lari 12 frame Julian dan Salsa serta pose lompat dan slide" width="100%">
</p>

Julian dan Salsa memakai siklus lari 12 frame yang dibangun dari pose asli,
versi cermin, dan frame sisipan optical flow. Semua pose memakai satu skala,
dan di dalam game ditambah ayunan badan, squash saat mendarat, transisi slide,
serta debu di setiap pijakan.

## Enam pelari

<p align="center">
  <img src="docs/showcase/characters/roster.jpg" alt="Julian, Salsa, Nova, Zero, Rex dan Astra" width="100%">
</p>

Julian dan Salsa adalah desain dasar. NOVA, ZERO, REX dan ASTRA diturunkan dari
keduanya lewat alur kerja `create-game-assets`: brief art direction, manifest aset
dengan provenance, pewarnaan ulang per material yang mempertahankan shading asli,
lalu pemeriksaan alpha dan ukuran otomatis. Keempatnya memakai seluruh 17 pose
animasi yang sama di dalam game.

| NOVA | ZERO | REX | ASTRA |
|:-:|:-:|:-:|:-:|
| <img src="docs/showcase/characters/nova-ingame.jpg" width="180" alt="Nova melompati lava"> | <img src="docs/showcase/characters/zero-ingame.jpg" width="180" alt="Zero meluncur di kota modern"> | <img src="docs/showcase/characters/rex-ingame.jpg" width="180" alt="Rex berlari di kota cyber"> | <img src="docs/showcase/characters/astra-ingame.jpg" width="180" alt="Astra melompati kerucut"> |

## Galeri

| | | | |
|:-:|:-:|:-:|:-:|
| <img src="docs/showcase/screens/prehistoric-jump.jpg" width="200" alt="Julian melompati lava di hutan purba"> | <img src="docs/showcase/screens/modern-jump.jpg" width="200" alt="Salsa melompati barikade di kota modern"> | <img src="docs/showcase/screens/cyber-run.jpg" width="200" alt="Julian berlari di kota cyber"> | <img src="docs/showcase/screens/cyber-time-shift.jpg" width="200" alt="Time Shift ke Timeline B di kota cyber"> |
| Lompat di Prehistoric | Lompat di Modern City | Lari di Cyber City | Time Shift |
| <img src="docs/showcase/screens/prehistoric-dodge.jpg" width="200" alt="Salsa menghindari triceratops"> | <img src="docs/showcase/screens/modern-slide.jpg" width="200" alt="Salsa meluncur di bawah muatan crane"> | <img src="docs/showcase/screens/cyber-jump.jpg" width="200" alt="Salsa melompati kontainer di kota cyber"> | |
| Menghindari triceratops | Meluncur | Lompat di Cyber City | |

Semua gambar diambil langsung dari game yang berjalan pada resolusi ponsel
(1170 × 2532). File aslinya ada di [`docs/showcase/screens/`](docs/showcase/screens/).

## Kontrol

| Gerakan | Aksi |
| --- | --- |
| Geser kiri atau kanan | Pindah lajur |
| Geser ke atas | Lompat |
| Geser ke bawah | Meluncur (slide) |
| Ketuk tombol Shift | Time Shift ke timeline lain |

## Di balik layar

- **Simulasi terpisah dari render.** Gerakan, spawn, collision, dan skor berjalan
  di `RunnerSession` dengan langkah tetap 1/120 detik dalam satuan meter.
  Komponen Flame hanya menampilkan hasilnya, sehingga pengaturan grafis tidak
  pernah mengubah gameplay.
- **Rute selalu bisa dilalui.** Setiap pola rintangan divalidasi terhadap waktu
  reaksi, durasi pindah lajur, dan kecepatan maksimum sebelum muncul.
- **Kamera dan atmosfer.** Proyeksi pinhole, mesh tanah bertekstur sampai
  2.400 m, kabut aerial perspective per era, dan scenery deterministik yang
  tertambat di posisi dunia.
- **Pipeline aset.** Atlas animasi karakter dan tekstur tanah dibangun ulang
  dengan skrip Python di [`tools/`](tools/).
- **Teruji.** Lebih dari 390 tes otomatis mencakup simulasi, collision, portal,
  power-up, progres, UI, dan sistem presentasi baru.
- **Kualitas grafis Low/Medium/High** serta opsi untuk mengurangi gerakan kamera.
- **Dikerjakan dengan gamedev agent skills.** `create-game-assets`, `game-feel`,
  `game-ui-ux` dan `performance-optimization` dari
  [awesome-gamedev-agent-skills](https://github.com/gamedev-skills/awesome-gamedev-agent-skills);
  catatan lengkap di [docs/skills-applied.md](docs/skills-applied.md).

## Menjalankan proyek

Butuh Flutter 3.47 (Dart 3.13) dan Android SDK 36.

```bash
flutter pub get --enforce-lockfile
```

```bash
flutter test
```

```bash
flutter build apk --release
```

APK tersimpan di `build/app/outputs/flutter-apk/app-release.apk`. APK siap pasang
dipublikasikan terpisah di branch `downloads`, bukan di source tree.

## Struktur singkat

```text
lib/
  app/                 Splash, navigasi, dan alur hasil lari
  features/game/       Simulasi, komponen Flame, renderer, kamera, atmosfer
  features/missions/   Misi
  features/achievements/
  features/characters/ Pemilihan dan pratinjau karakter
  features/progression/ Simpan progres, hadiah, unlock
assets/art/            Atlas karakter, properti, rintangan, tekstur
tools/                 Skrip pembuat aset dan audio
test/                  Tes otomatis per fitur
```

## Dokumentasi

- [Catatan teknis lengkap](docs/README-teknis.md): konfigurasi gerakan, simulasi,
  balancing, dan riwayat tahap pengembangan.
- [Overhaul realisme visual](docs/visual-realism-overhaul.md): jalan sampai
  cakrawala, scenery, kamera, dan animasi karakter.
- [Laporan Fase E](docs/phase-e.md) dan [checklist playtest Android](docs/final-playtest-checklist.md).
