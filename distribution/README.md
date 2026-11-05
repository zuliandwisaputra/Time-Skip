# Arsip Time Skip Tahap 10 — bukan Final Candidate A–E

APK lama tidak lagi dilacak pada tree terbaru. Tautan berikut menunjuk arsip
commit Tahap 10 yang tetap dipertahankan. Untuk kandidat terbaru, lihat
[Final Candidate Fase A–E](../docs/final-candidate.md).

Unduh [Time-Skip-v1.0.0-test.apk](https://github.com/zuliandwisaputra17-stack/Time-Skip/raw/f09c690c8cb2eaab6eaf83b9e761525c7a9e7cc6/distribution/Time-Skip-v1.0.0-test.apk)
langsung dari browser HP Android. Jika GitHub menampilkan halaman file, pilih
**Download raw file**.

APK ini salinan byte-for-byte dari `build/app/outputs/flutter-apk/app-release.apk`
Tahap 10, tanpa rebuild atau perubahan gameplay/environment.

- Nama aplikasi: **Time Skip**.
- Versi: **1.0.0**, versionCode **1**.
- Minimum: **Android 7.0 / API 24**.
- APK universal: ARM64, ARMv7, x86_64.
- Ukuran: **50.879.958 byte / 48,523 MiB**.
- Application ID: `com.example.time_skip` (dipertahankan).
- Signature: APK Signature Scheme **v2**, terverifikasi 4 November 2026.
- Sertifikat: **Android Debug existing**, bukan production signing; tidak dibuat
  key baru. Semua CRC ZIP juga terverifikasi.
- SHA-256: `baa5a032ddeb015d5a6f41bdeba42fbb300313c41c8990e0eec7941bf728946b`.
- [File checksum](Time-Skip-v1.0.0-test.apk.sha256).

## Pasang di HP

1. Unduh APK melalui tautan di atas.
2. Buka file dari Downloads browser atau aplikasi Files.
3. Jika diminta Android, izinkan **Install unknown apps / Instal aplikasi tidak
   dikenal** untuk browser atau Files yang digunakan, lalu lanjutkan instalasi.
4. Buka **Time Skip** dan lakukan playtest. Game berjalan offline tanpa login.

APK debug-signed dapat dipasang untuk pengujian. Jika ada instalasi dengan
application ID sama tetapi sertifikat berbeda, Android akan menolak update.
Jangan langsung uninstall jika ingin menjaga progress: uninstall menghapus save
lokal. Catat pesan error instalasi terlebih dahulu. Instalasi ulang dengan
sertifikat yang sama umumnya mempertahankan data aplikasi.

Kompatibilitas nyata, suara/getaran, FPS dan kenyamanan input belum diuji pada HP.
Gunakan [checklist perangkat Tahap 10](../docs/stage-10.md#known-limitations-dan-checklist-android-fisik).

## Salinan di cloud

File distribusi berada di
`/workspace/Time-Skip/distribution/Time-Skip-v1.0.0-test.apk`.
Jika antarmuka Codex menyediakan unduhan file workspace, pilih file tersebut.
Tautan GitHub di atas menjadi alternatif unduh yang persisten setelah push.
