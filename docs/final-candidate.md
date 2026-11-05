# Time Skip Final Candidate v1.0.0 — Fase A–E

Source, aset, tes, dan dokumentasi seluruh Fase A–E merupakan kandidat final
untuk pengujian pribadi. Pengguna menyetujui commit/push pada 6 November 2026.
APK, AAB, cache, credentials dan keystore tidak disertakan dalam repository.
Tidak mengubah gameplay atau progression saat finalisasi Git.

## Artifact cloud

Lokasi workspace: `/workspace/Time-Skip/build/playtest/final/`.
Gunakan file browser cloud dan Download/export bila tersedia:

| File | Ukuran | Penggunaan |
| --- | ---: | --- |
| `Time-Skip-Final-Candidate-v1.0.0.apk` | 76,737 MiB | Universal ARMv7/ARM64/x86_64, pilihan utama |
| `Time-Skip-Final-Candidate-v1.0.0-arm64.apk` | 45,001 MiB | Khusus HP ARM64 |
| `Time-Skip-Final-Candidate-debug.apk` | 180,229 MiB | Diagnostik |
| `Time-Skip-Final-Candidate-v1.0.0.aab` | 75,120 MiB | Validasi teknis, bukan instalasi langsung |

File tersebut tidak dapat diunduh dari checkout GitHub ini. README lokal di folder
artifact memuat panduan lengkap. Tidak membuat GitHub Release/upload APK dalam
finalisasi ini. APK lama di `distribution` hanya tersedia melalui arsip commit
Tahap 10; bukan hasil final A–E.

Universal SHA-256:
`8abcdd0d21d507525ff5e12d4f2944dd8e6df2aa94fdecd497a7159d36010221`.
ARM64 SHA-256:
`f37e5dc3f088638ed502526f927eb8689c3b90757a1193af7e11965d8ef33c8e`.

Semua APK lolos signature v2 dan ZIP CRC. Certificate pengujian existing:
`faf5899513ff52ed1475bafe663cb756d2edd2050896850a58f8176dde94bf06`.
Package `com.example.time_skip`, version `1.0.0+1`, Android 7/API 24+, target 36.
Semua APK final memakai version code 1; belum memakai ID/signing produksi.
Pasang update di atas versi lama, jangan uninstall/clear data untuk menjaga save.

## Bukti validasi

- [Analyze](qa/final/phase-e-analyze.log): No issues found.
- [Full suite](qa/final/phase-e-tests.log): 384 tes lulus, termasuk seluruh regresi A–D.
- [UI recheck](qa/final/phase-e-ui-final.log): 3 tes lulus setelah penyesuaian capture.
- [Artifact audit](qa/final/artifact-audit.json): SHA-256, signature, ABI, ukuran, CRC.
- [Media manifest](qa/final/asset-manifest.json): 13 PNG dan 21 Ogg, tanpa perubahan kualitas.
- [Preservasi logic D→E](qa/final/preserved-logic.json), [fondasi](qa/final/foundation-audit.txt).
- [Stress 600 detik](qa/final/phase-d-long-run.json), [multi-seed](qa/final/phase-d-stress.json).
- [Balancing reaction](qa/final/phase-e-reaction-audit.json), [quality](qa/final/phase-e-quality-audit.json).
- [Reward audit](qa/final/phase-d-reward-audit.json), [audio](qa/final/phase-e-audio-audit.json).

Bukti merupakan snapshot pengujian kandidat sebelum final commit; field/path
workspace dan status HEAD lama dalam audit adalah provenance, bukan branch
release baru. File build sementara tetap diabaikan. Laporan fase A–D mencatat
kondisi dan path artifact pada saat masing-masing fase selesai.

[Laporan Fase E](phase-e.md), [gallery aktual](previews/final/index.html),
[checklist Android fisik](final-playtest-checklist.md).
HTML gallery dapat dibuka dari checkout lokal; GitHub menampilkan source HTML.
Screenshot PNG tetap dapat dilihat langsung di repository.

Belum ada pengujian perangkat fisik untuk install/update, FPS/RAM/thermal,
audio/haptic atau kenyamanan input. Empat frame run dan pose jump/slide masih
2.5D. Kandidat debug-signed ini belum dinyatakan siap publikasi resmi.
