# Time Skip — Overhaul Realisme Visual & Animasi

Tanggal: 22 November 2026. Cabang: `claude/lucid-keller-pbl2kq`.

Masukan pengguna: game terasa tidak realistis, banyak elemen statis, animasi
lompat/lari/menunduk (slide) kaku, dan **ujung jalan masih terlihat**. Dokumen
ini mencatat apa yang dirombak, kenapa, dan batasannya. Simulasi, collision,
spawn, ekonomi, save, dan seluruh 384 tes lama **tidak diubah perilakunya**;
semua perubahan berada di lapisan presentasi.

## 1. Jalan sampai cakrawala (tidak ada lagi "ujung jalan")

Penyebab lama: mesh jalan hanya digambar sampai ±85 m dan `scaleAtDepth`
di-clamp, sehingga jalan berhenti di ±30% tinggi layar dengan tepi datar.

- `RunnerProjection` kini memproyeksikan jarak berapa pun hingga titik hilang
  (clamp atas dibuang; API lama dan semua posisi gameplay tetap sama).
- `WorldGroundRenderer` menggambar tanah kiri/kanan + permukaan jalan sebagai
  mesh perspektif bertekstur dari −7 m sampai 2.400 m, lalu **kabut atmosfer**
  (aerial perspective) per era melarutkannya ke warna langit di cakrawala.
- Detail per era: verge rumput + jejak tanah (Prehistoric), kerb, garis tepi
  kuning, marka putus-putus dan zebra cross tiap 150 m (Modern), rel neon dengan
  pulsa energi yang melaju (Cyber). Semua marka melekat pada tanah dan bergerak
  sesuai jarak tempuh.
- Tekstur tanah baru prosedural & tileable: `assets/art/world/ground_*.png`
  (dibangun ulang dengan `python3 tools/build_world_textures.py`).

## 2. Dunia hidup, bukan gambar statis

Penyebab lama: lapisan tengah benar-benar statis, latar belakang bergoyang
sinusoidal, dan properti pinggir jalan bergerak dengan kecepatan berbeda dari
tanah sehingga terlihat "meluncur".

- `SceneryField`: setiap pohon/gedung/lampu punya **posisi dunia tetap** (hash
  deterministik per slot), bergerak tepat dengan kecepatan tanah, tersusun
  beberapa baris sampai ratusan meter dan memudar ke kabut — tanpa pop-in.
  Sprite di sisi kiri dicerminkan agar fasad menghadap jalan; vegetasi bergoyang
  tertiup angin; bayangan kontak lembut di bawah objek dekat.
- Landmark melintang jalan: skybridge kaca (Modern) dan tube bridge (Cyber).
- Fauna/lalu lintas bergerak: kawanan triceratops berjalan jauh di tepi hutan,
  mobil terbang dan drone melintas di jalur udara Cyber, burung/pterosaurus di
  langit, awan bergerak.
- Penempatan memakai **tepi dalam** objek sehingga tidak ada properti yang
  menjorok ke lintasan atau menutupi pemain (kanopi pohon tinggi boleh
  menaungi jalan).
- Langit: gradien + backdrop asli yang disejajarkan ke titik hilang, pita kabut
  horizon, glow matahari, berkas cahaya (sun shafts) lembut, partikel udara
  (serbuk sari/daun di hutan, debu kota, data-mote neon) yang berada di ruang
  dunia sehingga melesat melewati kamera sesuai kecepatan lari.
- Timeline B kini mengubah atmosfer (kabut violet) untuk seluruh dunia.

## 3. Kamera

`CameraRig` (presentasi saja): mengikuti perpindahan lajur dengan paralaks
kedalaman yang benar, sedikit *banking* saat pindah lajur, *dip* saat mendarat
dan mulai slide, serta ayunan halus per langkah kaki. "Reduce camera motion"
di Settings mematikan roll/dip/bob. Posisi komponen untuk collision/tes tetap
bebas kamera; pergeseran diterapkan hanya saat render (`DepthPresented`).

## 4. Animasi karakter (Julian & Salsa)

Penyebab lama: hanya 4 pose lari (3 di antaranya fase kaki yang sama), 6 fps
animasi, dan setiap pose di-*fit* ke kotak sendiri sehingga pose lompat tampak
membesar ±24% dan pose slide mengecil ±35%.

- Atlas baru `assets/art/world/runner_motion.png` (dibangun dengan
  `python3 tools/build_runner_atlas.py`): siklus lari **12 frame** (pose asli +
  versi cermin untuk fase kaki berlawanan + frame sisipan optical-flow satu
  sisi tanpa bayangan ganda), pose idle, naik, tuck, turun, slide; tepi sprite
  dibersihkan dari halo merah.
- Semua pose memakai **satu skala konsisten** dan garis tanah per pose.
- Lari: kadens naik dengan kecepatan, cross-fade antar frame berurutan, bob
  vertikal dua kali per langkah, sway, kompresi saat kaki menapak.
- Lompat: crouch singkat → stretch saat tolakan → tuck → kaki menjulur →
  mendarat dengan squash, debu, dan dip kamera.
- Slide: transisi turun (squash), getaran gesekan, semburan debu terus-menerus,
  lalu bangkit kembali.
- Pindah lajur: tubuh miring (bank) ke arah gerak. Efek boost/rewind/time shift
  memakai afterimage berwarna. Karakter diberi pencahayaan ambient era.

## 5. Obstacle & pickup

- Muncul perlahan dari kabut saat spawn (tidak pop), diwarnai aerial
  perspective sesuai jarak.
- Bayangan kontak lembut (sprite gradien, bukan elips keras).
- Gerak idle visual: drone/mobil hover mengambang, robot melangkah, tanaman
  karnivora bergoyang. Hitbox tidak berubah.

## Performa & kualitas grafis

- Semua sprite lembut (bayangan, awan, mote, berkas cahaya) dirender sekali ke
  image saat load; tidak ada blur/gradient per frame di jalur panas.
- Mesh memakai buffer typed array yang dipakai ulang.
- Low/Medium/High mengatur kepadatan & jarak baris pemandangan, jumlah
  partikel, dan berkas cahaya. Scenery ±250–400 instance per frame sebelum
  culling (layar, kabut, ukuran < 1 px).
- Perlu verifikasi FPS/thermal di perangkat Android fisik (belum tersedia di
  cloud).

## Validasi

- `flutter analyze` bersih; seluruh tes lama + baru lulus.
- Preview adegan nyata dapat dibuat ulang:

```sh
flutter test test/preview/scene_preview_test.dart \
  --dart-define=CAPTURE_PREVIEW=true --dart-define=PREVIEW_DIR=/tmp/preview
```

Skenario: `scene-<era>`, `obstacles-<era>`, `run`, `jump`, `slide`, `lane`,
`shift`, `portal`, `broken` (pilih dengan `--dart-define=PREVIEW_ONLY=a,b`).
Hasil sebelum/sesudah ada di `docs/previews/realism/`.

## Batasan yang diketahui

- Frame sisipan dibuat dari pose 2D yang ada; untuk kualitas film diperlukan
  render 3D/rig asli. Frame cermin memindahkan jam tangan/aksen saku ke sisi
  lain selama setengah langkah (tidak terlihat pada ukuran gameplay).
- Karakter NOVA/ZERO/REX/ASTRA masih memakai avatar vektor lama.
- Menu (Home/Characters) belum diubah.
