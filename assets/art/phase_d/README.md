# Prehistoric hazards — Fase D

Atlas original dibuat dengan OpenAI image generation pada November 2026 untuk
Time Skip. PNG hasil generasi dipakai tanpa penyuntingan piksel. Catatan provenance
ini bukan klaim hak eksklusif atau lisensi stock. Aset Julian/Salsa, map A/B/C,
dan audio existing dipertahankan.

`prehistoric_hazards.png`: 1536×1024 RGBA, 4 kolom × 2 baris, **2.173.641 byte**.
Sel 0–3: empat pose triceratops berjalan; sel 4: lava; 5: log tumbang;
6: tanaman besar; 7: batu berlumut. Overhead log memakai atlas Fase A existing.
SHA-256: `dc15b6235d2a4267658e67673834c277c83932ed7896d466688ccd63d89ab4bf`.

`PrehistoricHazardArt` memuat atlas satu kali, memakai alpha bounds `CityAtlas`.
Frame dinosaurus mengikuti clock simulasi (pause/Rewind konsisten), bukan clock
renderer. Transform/lift dan collider memakai model dunia yang sama.
Dinosaurus memiliki tinggi collider 0,75 world unit agar jump valid; safety
validator tetap memilih corridor dodge konservatif untuk hazard dinamis.

Budget decode RGBA tambahan 6 MiB, gabungan atlas A–D sekitar 63,8 MiB.
Ini estimasi ukuran piksel, bukan hasil profiling RAM Android; buffer decoder,
salinan CPU/GPU dan overhead lain belum dihitung. Low/Medium/High tetap tersedia;
Low mengurangi dekorasi/efek, bukan menurunkan resolusi atlas ini.

Visual fixed-view 2.5D, bukan model 3D rigged. Pohon jatuh menggunakan gerak lift
sprite; dinosaurus memakai empat frame. Keterbacaan dan volume collider perlu
human playtest pada layar Android.
