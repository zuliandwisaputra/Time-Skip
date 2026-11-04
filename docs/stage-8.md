# Tahap 8 — Application Shell dan Offline Progression

Main Menu, karakter kosmetik, wallet permanen, local save, statistik, settings,
tutorial awal, dan reward result sudah terintegrasi. Flutter menangani layar
aplikasi; Flame tetap menangani gameplay Tahap 1–7. Tidak ada backend, login,
cloud save, monetization, atau fitur Tahap 9.

## Navigasi aplikasi

`TimeSkipApp` memasang `AppShell`, yang memiliki satu page aktif. Home, Characters,
Player Stats, Settings, tutorial, dan GameScreen berganti pada root yang sama;
secondary screen tidak menumpuk route Navigator. Dialog reset bersifat sementara.

- Splash memakai text logo, fade/gerakan ringan, tagline **Run Through Time.**
  selama minimum 1,8 detik sambil membaca save. Hanya muncul pada pembukaan app.
  Kegagalan membaca storage menampilkan Retry, tanpa menimpa save dengan defaults.
- Home menampilkan selected character, wallet, best distance/score, RUN utama,
  Characters, Player Stats, Settings.
- RUN memesan ID run melalui transaksi save terlebih dahulu, lalu membuat satu
  `TimeSkipGame` dengan karakter dan settings terpilih. Double tap diblokir.
- Run pertama menampilkan empat petunjuk sederhana sebelum game berjalan.
- Fatal Game Over memicu commit reward otomatis; hasil dan navigasi menunggu
  acknowledgement save. Jika gagal, result tetap terbuka dengan Retry.
- RUN AGAIN memulai ID run baru dan mereset instance game yang sama. Wallet,
  records, selected character, dan stats permanen dipertahankan.
- HOME membersihkan run, snapshot, power-up dan semua model lewat reset existing,
  lalu melepas GameScreen/GameWidget. Splash tidak ditampilkan lagi.

Android Back: Home boleh keluar normal; secondary screen kembali Home; gameplay
membuka Pause; Game Over kembali Home setelah reward berhasil tersimpan. Saat
background, gameplay pause dan menunggu Resume eksplisit. Save event yang sedang
berjalan dibiarkan selesai; tidak ada penyimpanan setiap frame.

## PlayerProgress dan SaveService

`PlayerProgress` immutable dan terpisah dari `RunnerSession`. Schema `saveVersion=1`:

| Kelompok | Field |
|---|---|
| Wallet/record | chronoShardWallet, bestScore, bestDistance |
| Karakter | selectedCharacterId, unlockedCharacterIds |
| Tutorial | tutorialCompleted |
| Statistik | totalRuns, totalDistance, totalShardsCollected, totalTimeShifts, totalPortalsEntered, totalRewindsUsed |
| Preferensi | settings: music, sfx, vibration, graphics, reducedCameraShake |
| Transaksi internal | nextRunId, activeRunId, lastCommittedRunId |

`SaveService` bergantung pada interface `SaveStorage`. Produksi memakai
`PreferencesSaveStorage` dengan **shared_preferences 2.5.6** dan
`SharedPreferencesAsync` (backend default Android DataStore). Satu JSON disimpan
pada key `time_skip.player_progress`. Seluruh perubahan wallet/ownership/stats/ID
berada dalam satu nilai, sehingga tidak ada urutan tulis terpisah untuk debit
wallet dan unlock karakter.

`ProgressionController` diinjeksi dari app root atau dibuat di sana; tidak ada
singleton save global/framework state management tambahan. Queue asynchronous
menserialisasi operasi. State baru dipublikasikan setelah `write` berhasil;
kegagalan tidak mengubah state dalam memori dan dapat dicoba ulang. Save hanya
pada begin/abandon run, completion reward, unlock/select, perubahan settings,
penyelesaian tutorial, dan Reset Progress.

Migrasi terpusat di SaveService: schema tanpa versi/versi 0 memakai field lama
plus defaults schema 1. Field hilang memakai default aman. Field invalid seperti
wallet negatif, angka nonfinite, karakter tidak dikenal, selected character
terkunci, atau graphics invalid dinormalisasi. Field valid tetap dipertahankan.
JSON yang tidak bisa dibaca memakai default aman dengan debug warning; error I/O
berbeda dan meminta Retry. Versi tidak dikenal memulihkan field yang dipahami
serta mencatat warning; tidak ada klaim kompatibilitas penuh dengan schema masa depan.

Run aktif tidak disimpan sebagai world snapshot permanen. Setelah process restart,
run yang belum selesai ditandai ditinggalkan, tanpa reward atau penambahan totalRuns.
Progress dari transaksi sebelumnya tetap dimuat. Resume run lintas proses tidak
termasuk Tahap 8.

## Wallet dan commit reward

Shard run tetap milik `RunnerSession`; permanent wallet hanya bertambah saat
run selesai. Semua reward dihitung dari `RunResult` final setelah aturan Rewind.

`beginRun` memesan ID integer monotonik dan menyimpan activeRunId. `completeRun`
hanya menerima ID aktif yang lebih baru dari lastCommittedRunId. Dalam satu
record commit ia menambahkan shard ke wallet, memperbarui best score/distance,
menjumlahkan statistik, menandai ID sudah dibayar, lalu menghapus activeRunId.

Pemanggilan ulang akibat rebuild, Back, Run Again, Home, retry, atau reload tidak
membayar lagi. Tidak dibutuhkan daftar semua ID run, sehingga ukuran save tidak
bertambah sepanjang jumlah run. Reset Progress mempertahankan counter/high-water
ID internal untuk menolak result lama; angka ini tidak ditampilkan di UI.

Saat write gagal, tombol RUN AGAIN/HOME belum aktif dan Retry tersedia. Jika
storage sempat menulis tetapi acknowledgement gagal, retry menulis candidate
state yang sama, bukan menambahkan reward lagi. Unit test mencakup kedua jenis
kegagalan ini serta 10 permintaan completion bersamaan.

## Karakter dan unlock

| Karakter | Harga shard | Placeholder | Trail |
|---|---:|---|---|
| KAI | Free | Biru | Dash |
| NOVA | 2.500 | Cyan | Orbit |
| ZERO | 4.000 | Ungu | Split |
| REX | 6.000 | Orange | Ember |
| ASTRA | 10.000 | Gold/white | Star |

Data ID/name/description/cost/accent/trail berada di `CharacterConfig` dan
`CharacterCatalog`. Ownership/unlocked/selected tersimpan di PlayerProgress;
status SELECTED/OWNED/LOCKED dan kemampuan select/unlock diturunkan dari state
tersebut, tidak disimpan terpisah sehingga tidak bisa menyimpang. Harga bisa
diganti melalui catalog tanpa mengubah transaksi.

Unlock memeriksa ID valid, belum owned, serta saldo cukup di dalam queue yang sama.
Debit dan ownership di-save bersama. Select ditolak untuk karakter terkunci/tidak
valid. Default Kai selalu tersedia. PlayerComponent membaca config karakter
terpilih untuk warna dan variasi garis trail placeholder; Home/Characters memakai
preview Flutter. Semua karakter memakai movement, hitbox, speed dan aturan game
identik. Tidak ada stat advantage.

## Statistik dan result

Stats menampilkan best distance/score, total completed runs, total distance,
total shards, Time Shifts, portals entered, dan Rewinds used. Angka memakai
formatter existing dengan pemisah ribuan. Statistik bertambah sekali per result
yang berhasil di-commit; run yang ditinggalkan tidak dihitung sebagai completed run.

`RunResult` menambahkan counter shift/portal/rewind. Counter shift per-run terpisah
dari activationCount dalam snapshot agar Rewind tidak menghapus aktivasi yang
benar-benar terjadi. Portal memakai entry count yang tidak bisa di-rewind lintas
boundary; Rewind memakai jumlah pemakaian charge per run. Total distance memakai
final distance run setelah Rewind, bukan distance sementara yang sudah dibatalkan.

Result tetap **TIME'S UP** dengan distance, final score, shard bonus, +run shards;
setelah save, tampil best distance, wallet permanen, dan **NEW BEST!** bila distance
atau score melewati record sebelumnya. Tidak ada tombol klaim reward berulang.

## Settings dan tutorial

| Setting | Default | Integrasi Tahap 8 |
|---|---|---|
| Music | ON | Tersimpan dan diteruskan ke game; belum ada track musik |
| SFX | ON | Tersimpan dan diteruskan ke game; belum ada aset/pemutar SFX |
| Vibration | ON | Mengaktifkan haptic ringan saat request Time Shift diterima |
| Graphics | Medium | Enum Low/Medium/High diteruskan ke game untuk polish berikutnya |
| Reduced Camera Shake | OFF | Menonaktifkan zoom Boost yang sudah ada saat ON |

Graphics saat ini state/config; belum mengklaim perubahan kualitas rendering
menyeluruh. Tidak menambahkan final music atau sound asset. Settings perubahan
event disimpan otomatis, lalu dipakai run berikutnya.

Reset Progress memerlukan dialog **RESET ALL PROGRESS?** dengan CANCEL/RESET.
Confirmation menghapus wallet, ownership tambahan, selection, records, stats dan
tutorial state. Kai menjadi selected/unlocked; **settings dipertahankan**. Tombol
satu tap pertama tidak mengubah progress.

`tutorialCompleted` default false. RUN pertama menampilkan SWIPE LEFT/RIGHT,
SWIPE UP, SWIPE DOWN, dan TIME SHIFT. Tombol LET’S RUN menyimpan completed=true
sebelum membuat GameScreen. Back dari petunjuk membatalkan run yang belum dimulai;
tutorial tetap tersedia pada percobaan berikutnya. Reset Progress mengembalikannya
ke false. Tidak ada simulation tutorial baru atau obstacle khusus tutorial.

## Validasi

- `flutter pub add shared_preferences` / pub get: berhasil; dependency stable
  **2.5.6** kompatibel dan terkunci di pubspec.lock.
- `shared_preferences_platform_interface` **2.4.2** hanya dependency test langsung
  untuk menjalankan adapter produksi dengan backend pengujian in-memory.
- `flutter analyze`: **No issues found**.
- `flutter test`: **234 test lulus**, terdiri dari 201 regresi Tahap 1–7,
  22 unit/integrasi progression/persistence, dan 11 application/widget tests.
- Persistence: default/missing/corrupt/invalid field/version; round-trip production
  preferences adapter dengan backend test; write/read file nyata lewat test adapter
  dan instance service baru; wallet/records/characters/settings/tutorial tetap sama;
  duplicate completion, concurrency, failed/ambiguous write, ownership safety,
  abandoned run, reset dan stale run ID semuanya lulus.
- Navigation: Splash → Home, semua secondary screen, tutorial/Run, result → Run
  Again/Home, Android Back, no duplicate game, retry save/load, background/Resume,
  selected character dan setting injection. Tidak ada save setiap frame.
- Layout diuji 320×568, 430×932 dan 768×1024, termasuk text scale 1,3× dan scroll.
- Gameplay 201 test lama tetap lulus; helper smoke test kini memasang GameScreen
  langsung agar menguji scene/gameplay terisolasi dari Splash/persistence. Assertion
  gameplay lama dipertahankan. Root aplikasi baru diuji oleh suite terpisah.
- `flutter build apk --debug`: berhasil.
- `apksigner verify --verbose`: **Verifies**, signature v2 valid, satu signer debug.
- APK: `build/app/outputs/flutter-apk/app-debug.apk`, **191.915.009 byte**.
- SHA-256: `bf0cba5a071914016c466699f75807483b3c3125b27f23081365d96c9f9fbbdc`.

Checksum config Android dibanding baseline Tahap 7: manifest, Gradle files,
wrapper, local.properties, Kotlin host dan resource tetap sama. File generated
`GeneratedPluginRegistrant.java` berubah otomatis untuk registrasi shared_preferences
beserta JNI transitive dependency. Build Gradle mengunduh SDK Platform 35 dan
CMake 3.22.1 yang dibutuhkan dependency; target app SDK 36 dan environment script
existing tidak diubah manual.

`adb devices -l` belum menunjukkan perangkat/emulator. Belum diverifikasi langsung:
instalasi/launch APK, durability DataStore ketika process/power perangkat diputus,
Back gesture/lifecycle Android nyata, haptic perangkat, feel kontrol, performa/memori
run panjang. File persistence test di cloud dan backend preference test tidak
dinyatakan sebagai pengujian penyimpanan Android nyata.

Cuplikan Home, Characters, Stats, Settings dan Result telah ditinjau. Font default
widget test adalah Ahem, sehingga teks di cuplikan berbentuk kotak; label/status
sebenarnya diperiksa melalui widget assertion. Artwork tetap placeholder.

## File dibuat/diubah

Dibandingkan baseline Tahap 7; file registrant Android dihasilkan otomatis oleh Flutter.

### Dibuat

- [lib/app/app_shell.dart](../lib/app/app_shell.dart)
- [lib/features/characters/character_preview.dart](../lib/features/characters/character_preview.dart)
- [lib/features/characters/characters_screen.dart](../lib/features/characters/characters_screen.dart)
- [lib/features/home/home_screen.dart](../lib/features/home/home_screen.dart)
- [lib/features/home/menu_scaffold.dart](../lib/features/home/menu_scaffold.dart)
- [lib/features/home/splash_screen.dart](../lib/features/home/splash_screen.dart)
- [lib/features/progression/progression_controller.dart](../lib/features/progression/progression_controller.dart)
- [lib/features/settings/settings_screen.dart](../lib/features/settings/settings_screen.dart)
- [lib/features/stats/player_stats_screen.dart](../lib/features/stats/player_stats_screen.dart)
- [lib/models/character_config.dart](../lib/models/character_config.dart)
- [lib/models/game_settings.dart](../lib/models/game_settings.dart)
- [lib/models/player_progress.dart](../lib/models/player_progress.dart)
- [lib/services/save_service.dart](../lib/services/save_service.dart)
- [test/app/application_flow_test.dart](../test/app/application_flow_test.dart)
- [test/progression/progression_test.dart](../test/progression/progression_test.dart)
- [test/progression/test_storage.dart](../test/progression/test_storage.dart)
- [docs/stage-8.md](../docs/stage-8.md)

### Diubah

- [lib/app/time_skip_app.dart](../lib/app/time_skip_app.dart)
- [lib/features/game/components/player_component.dart](../lib/features/game/components/player_component.dart)
- [lib/features/game/models/run_result.dart](../lib/features/game/models/run_result.dart)
- [lib/features/game/presentation/game_over_overlay.dart](../lib/features/game/presentation/game_over_overlay.dart)
- [lib/features/game/presentation/game_screen.dart](../lib/features/game/presentation/game_screen.dart)
- [lib/features/game/systems/runner_session.dart](../lib/features/game/systems/runner_session.dart)
- [lib/features/game/time_skip_game.dart](../lib/features/game/time_skip_game.dart)
- [test/game_smoke_test.dart](../test/game_smoke_test.dart)
- [README.md](../README.md)
- [pubspec.yaml](../pubspec.yaml)
- [pubspec.lock](../pubspec.lock)
- [android/app/src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java](../android/app/src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java)
