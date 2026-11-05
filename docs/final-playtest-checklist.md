# Time Skip — checklist Android fisik, final candidate v1.0.0

Status awal **BELUM DIUJI pada Android fisik**. Cloud tidak memiliki perangkat
atau emulator terhubung. Isi oleh pengguna saat playtest; jangan menandai PASS
berdasarkan build, widget test atau simulasi. Kandidat ini untuk pengujian pribadi,
bukan rilis Play Store. Simpan hasil dan kirim temuan sebelum final disetujui.

## Identitas pengujian

- Tanggal/jam lokal:
- Model HP / chipset / RAM:
- Android / refresh rate layar:
- APK / SHA-256 (cocokkan `build/playtest/final/SHA256SUMS`):
- Instalasi update atau baru:
- Graphics Low / Medium / High; reduced motion:
- Durasi sesi / baterai awal–akhir / kondisi suhu awal:

## Installation dan offline

- [ ] Unduh `Time-Skip-Final-Candidate-v1.0.0.apk`, cocokkan checksum.
- [ ] Catat wallet, unlock, best score/distance, mission/achievement dan settings lama.
- [ ] Install **update di atas versi lama**; jangan uninstall/clear data jika save diperlukan.
- [ ] Nama Time Skip, icon temporal dan splash muncul; tidak ada layar putih berkepanjangan.
- [ ] Cold start dan buka ulang berhasil tanpa crash.
- [ ] Aktifkan airplane mode, tutup/buka game; semua map, audio, save dan progression berfungsi.
- [ ] Tidak ada login, unduhan asset wajib atau permintaan jaringan saat bermain.
- [ ] Portrait sesuai; cutout, navigation bar dan Android Back tidak menutup tombol.

## Gameplay dan fairness

- [ ] Swipe kiri/kanan satu lane, tidak melewati batas; tap kecil tidak dianggap swipe.
- [ ] Swipe cepat berganti arah tetap halus; input tidak tertahan animasi.
- [ ] Jump/slide nyaman; tidak ada infinite jump; kembali running tepat waktu.
- [ ] Time Shift bulat 72 logical px mudah ditekan; status ready/cooldown/low energy terbaca.
- [ ] Energy nol/cooldown tidak membuat solusi wajib Shift.
- [ ] Mainkan Easy 0–500, Normal 500–1.500, Hard 1.500–3.000,
      Extreme 3.000–5.000 dan Broken 5.000+ m (boleh beberapa sesi).
- [ ] Obstacle terlihat cukup awal, lane aman dapat dicapai dari posisi aktual.
- [ ] Jump→switch, slide→switch dan chain tidak memaksa input tanpa recovery.
- [ ] Perhatikan minimum reaksi 0,55 s: catat jika terlalu pendek, jangan hanya menyebut “susah”.
- [ ] Dinosaur Crossing / Falling Rocks: warning, skala, gerak dan collision sesuai.
- [ ] Traffic Rush / Construction Chaos: kendaraan tidak teleport, material turun terbaca.
- [ ] Laser Grid / Drone Patrol: fase aktif/nonaktif jelas, warning tidak tertutup HUD.
- [ ] Keenam event mempunyai jeda/recovery; tidak bertabrakan secara tidak adil dengan portal.
- [ ] Portal lintas tiga era mulus; input/Shift kembali tersedia setelah transisi.
- [ ] Magnet mengambil beberapa lane, Boost melindungi, Rewind memulihkan state.
- [ ] Rewind tidak memberi shard/wallet/mission reward kedua kali dari objek yang sama.
- [ ] Pause/background menghentikan simulasi; foreground menunggu Resume.
- [ ] Game Over → Run Again berulang tidak meninggalkan collider/efek lama.

## Visual, UI dan animasi

- [ ] Julian/Salsa sesuai desain; Home/Character Selection cocok dengan gameplay.
- [ ] Run, jump, slide dan switch jelas; tidak stretching/clipping atau melayang saat running.
- [ ] Bayangan berada di jalan dan berubah wajar saat jump.
- [ ] Prehistoric mempunyai tanah/vegetasi/depth; foliage tidak menutup obstacle penting.
- [ ] Modern mempunyai aspal/marka/trotoar; kendaraan dan konstruksi proporsional.
- [ ] Cyber neon/laser/drone terbaca; Timeline A/B jelas berbeda.
- [ ] Broken mencampur era dengan glitch yang tidak mengganggu pembacaan jalur.
- [ ] Shard cukup ramai di beberapa lane; tidak menyamarkan hazard.
- [ ] HUD/Time Shift tidak menutupi keputusan penting.
- [ ] Splash, Home, Characters, Missions, Achievements, Stats, Settings, Pause,
      Gameplay dan Game Over tidak overflow; menu panjang dapat discroll.
- [ ] Ulangi dengan ukuran teks Android besar dan layar HP kecil bila tersedia.
- [ ] Bandingkan Low/Medium/High: dekorasi/partikel berubah, gameplay/collider tetap sama.

## Audio, haptic dan gangguan aplikasi lain

- [ ] Musik Home/Prehistoric/Modern/Cyber/Broken terdengar dan loop tidak mengganggu.
- [ ] Portal melakukan crossfade tanpa lonjakan volume atau loop ganda.
- [ ] Pickup/hazard SFX tidak menumpuk keras pada multi-pickup.
- [ ] Music OFF benar-benar diam; SFX OFF diam; Vibration OFF tidak bergetar.
- [ ] Ketiga setting independen dan tersimpan setelah app restart.
- [ ] Background/pause berhenti; Resume tidak membuat player audio tambahan.
- [ ] Uji panggilan/notifikasi/audio aplikasi lain/headset. Backend sekarang tidak
      meminta exclusive audio focus; mixing/interrupt perangkat perlu diperiksa.
- [ ] Setelah 15–30 menit dan banyak portal/Run Again, tidak ada suara tersangkut.

## Performance (ukur, jangan disimpulkan dari mata saja)

Gunakan profiler/overlay perangkat yang tersedia. Catat metode dan apakah build
release/debug; debug bukan tolok ukur release. Jangan mengubah environment cloud.

| Skenario | Durasi | FPS / frame pacing / jank | RAM | Suhu | Baterai |
| --- | --- | --- | --- | --- | --- |
| Low, fresh start | | | | | |
| Medium, tiga era | | | | | |
| High, tiga era | | | | | |
| Broken + event + power | | | | | |
| 15–30 menit + portal/restart | | | | | |

- [ ] 60 FPS pada perangkat yang mampu; 30 FPS tetap responsif bila hardware terbatas.
- [ ] Tidak ada freeze saat pertama melihat atlas/audio/event/portal.
- [ ] Frame pacing stabil; RAM tidak terus naik sesudah beberapa run identik.
- [ ] Tidak ada thermal throttling berkepanjangan atau konsumsi baterai berlebihan.

## Persistence dan recovery

- [ ] Wallet, Julian/Salsa, unlock karakter lain dan selected character tetap ada.
- [ ] Best score/distance, stats, tutorial status, missions dan achievements tersimpan.
- [ ] Klaim mission/achievement satu kali; keluar/buka ulang tidak menggandakan reward.
- [ ] Background/force-close setelah checkpoint lalu buka ulang: progression valid.
- [ ] Run Again tidak menambah reward run lama lagi.
- [ ] Portal/Rewind tidak mengubah permanent save secara keliru.
- [ ] Reset Progress diuji **hanya pada profil/perangkat cadangan yang boleh dihapus**;
      Cancel tidak mengubah data, konfirmasi reset kembali ke default.
- [ ] Corrupted-save recovery diuji pada salinan/profil disposable, bukan save utama;
      fallback tidak crash. Automated tests sudah mencakup ini, tetapi perilaku disk
      Android tetap perlu verifikasi bila tersedia fasilitas pengujian aman.

## Catatan balancing dan temuan

Mainkan strategi aman dan mengejar shard masing-masing minimal tiga run. Catat
lama run, distance, shard/min, Magnet yang didapat, penyebab Game Over dan apakah
jalur lebih berisiko terasa sepadan. Audit cloud +6,6% greedy belum cukup untuk
menetapkan ekonomi final; Magnet permanen di audit adalah batas atas sintetis.

| Run | Era/band | Durasi | Distance | Shard | Magnet | Game Over/cause | Fair? |
| --- | --- | --- | --- | --- | --- | --- | --- |
| | | | | | | | |

Laporan bug: model HP, versi APK, quality, karakter, era/timeline, distance,
energy/cooldown/power, urutan swipe, hasil diharapkan/aktual, frekuensi reproduksi,
dan screenshot/rekaman jika memungkinkan. Untuk unfair collision, rekam beberapa
detik sebelum kejadian agar posisi lateral dan warning terlihat.

**Keputusan pengguna:** belum diuji / perlu perbaikan / kandidat diterima untuk
pengujian berikutnya. Production application ID, signing dan publikasi tetap
memerlukan keputusan terpisah; jangan menganggap checklist ini persetujuan rilis.
