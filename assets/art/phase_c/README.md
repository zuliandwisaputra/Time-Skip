# Cyber City — aset original Fase C

Dibuat dengan OpenAI image generation pada November 2026 untuk arahan Cyber City
yang disetujui pengguna. Concept board hanya referensi; tidak dibundel sebagai
scene pengganti gameplay. Atlas hazard diperbaiki melalui image generation untuk
menghapus backing/grid. PNG asli hasil generasi dipertahankan tanpa image surgery.
Catatan provenance ini tidak mengklaim lisensi stock atau hak eksklusif.
Karakter Julian/Salsa dan kristal Fase A tidak digenerasi ulang.

| Aset | Sumber | Penggunaan runtime |
| --- | --- | --- |
| `cyber_props.png` | 1536×1024 RGBA, 4×2 | tower, gedung rendah, billboard jam pasir, lampu/railing, pohon pink, skybridge, hover car, drone |
| `cyber_hazards.png` | 1536×1024 RGBA, 4×2 | robot, energy barrier, laser gate, cargo, panel rusak, terminal, hover rear, security drone |
| `cyber_skyline.png` | 1536×1024 RGB | layer jauh kota bertingkat, decode lebar 1024 |
| `cyber_surface.png` | 1254×1254 RGB | material panel jalan berulang, decode 768×768 |

Total sumber PNG **8.738.268 byte / 8,33 MiB**. Budget image terdecode sekitar
**16,9 MiB RGBA** untuk Cyber; sekitar **57,8 MiB** gabungan A/B/C. Angka ini
bukan pengukuran RAM Android: belum termasuk salinan CPU/GPU, buffer decode dan
overhead renderer. Semua gambar dimuat sekali sebelum scene gameplay, dipakai
ulang saat portal, Rewind dan Run Again. Tidak ada asset download saat bermain.

`CyberCityArt` memakai alpha bounds `CityAtlas` yang telah dipakai Fase B.
Sampling atlas dan downsampling saat decode adalah operasi rendering; sumber PNG
tidak ditulis ulang. Skyline hanya layer jauh. Gedung/props/hazard merupakan
sprite mandiri dengan depth scaling dan shadow. Jalan memakai mesh 64 strip,
UV berulang, energy dividers dan edge rails. Retakan temporal ada di sisi jalan
agar tidak memberi kesan lubang fatal yang sebenarnya tidak memiliki collider.

Laser emitter disampling dari sprite gate dan ditempatkan pada interval
clearance 0,8 sampai 1,9 world unit. Hover vehicle dan drone memakai field energi
untuk menunjukkan volume collider, bukan hitbox tinggi tersembunyi pada mobil
rendah. Gate nonaktif tetap terlihat redup, platform turun, collider dinonaktifkan.

Keterbatasan: fixed-view 2.5D dengan shading baked, bukan model 3D rigged.
Beberapa jenis memakai variasi satu sprite/field (holographic roadblock/barrier,
robot patroli/penjaga, platform/panel). Alpha/emissive edges dan pola material
masih membutuhkan review di layar HP. Belum ada dynamic lighting, rig rotor,
animasi tubuh robot atau LOD atlas terpisah; Low mengurangi dekorasi/partikel,
bukan ukuran atlas atau collider. Tidak ada janji FPS sebelum profiling Android.
