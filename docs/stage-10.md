# Tahap 10 — Final Polish dan Release Readiness

Validasi cloud: 4 November 2026. Stack tetap Flutter 3.47.8, Dart 3.13.7,
Flame 1.38.2; Android portrait, offline, tanpa backend/login. Tahap 1–9
dipertahankan. Tidak ada fitur Tahap 11.

## Status dan batas validasi

Implementasi polish, audio, quality settings, branding, serta regression testing
tersedia. Build release di sini untuk **validasi**, memakai debug signing existing.
Application ID masih `com.example.time_skip`; belum siap dipublikasikan ke Play
Store. Tidak dibuat production signing key. Kenyamanan bermain, output audio
native, getaran, FPS, RAM, thermal, dan baterai membutuhkan perangkat fisik.

## Visual, karakter, dan era

Art direction memakai vector prosedural stylized 2.5D: armor bergradasi, visor,
reaktor, limb articulation, neon/temporal accent, dan track dengan kedalaman.
Model bersama `RunnerAvatar` dipakai game dan preview menu. Pose mencakup idle,
running, lane switching, jump, falling, slide, Boost, hit, Rewind, portal, dan
Time Shift. Pose hanya presentasi; collider/simulasi tetap memakai aturan lama.

| Karakter | Siluet dan trail kosmetik |
| --- | --- |
| KAI | Helmet stripe, biru, dash |
| NOVA | Helmet fin, cyan, orbit |
| ZERO | Hood, violet, twin line |
| REX | Shoulder guard, orange, ember |
| ASTRA | Wing accent, gold, star |

Preview karakter diperbesar, mempunyai entry/idle motion ringan, selected/lock
indicator, deskripsi dan biaya unlock. Tidak ada stat advantage.

| Scene | Polish |
| --- | --- |
| Prehistoric | Canopy, frond/semak, batu, volcano, fog, dinosaur jauh, daun/debu di tepi track |
| Modern | Gedung berlapis, jalan background dan mobil, trotoar, lampu, billboard, crane |
| Cyber | Neon skyline/road, hologram dan signage, drone/hover traffic, digital particles |
| Timeline B | Palet alternatif, anomaly/glitch accent, varian visual obstacle existing |
| Broken Timeline | Campuran volcano, city tower, neon, vegetasi dan portal fragments; temporal cracks di tepi |

Background diperjelas; detail tidak menutupi koridor utama. Detail tambahan
digambar oleh layer tetap, bukan membuat komponen baru setiap frame.

## Efek gameplay dan UI

- Time Shift: tint singkat, cyan/magenta fragments, rays, HUD pulse, medium haptic;
  tetap memakai pergantian timeline/collider atomik existing.
- Portal: segmented rotating ring, halo/depth, orbit particles, center accent,
  transition flash dan interpolasi warna era; bentuk tetap berbeda dari pickup.
- Rewind: afterimage, reverse lines/particles, tint dan indikator REWIND; snapshot
  restore existing tetap dipakai, tanpa memutar seluruh dunia secara terbalik.
- Boost: trail, speed lines, zoom illusion ringan, phase/fracture feedback dekat
  obstacle. Magnet: aura dan koneksi visual ke shard yang tertarik; energy/power-up
  tidak ikut tertarik.
- Shard: diamond cyan berputar/pulse, burst dan counter pulse. Energy: orb amber,
  pulse, jejak pickup menuju HUD, bar beranimasi 160 ms.
- Home: temporal branding, preview karakter, RUN utama, wallet/best dan navigasi.
  Menu memakai gradient panel dan tombol minimal 48 logical pixels.
- Mission/achievement: badge, progress transition, completed/claimed indicator,
  claim feedback; transaksi anti-double-reward tetap di controller.
- Result: distance, total score, physical shards, Broken bonus, best distance/score,
  wallet reward, NEW BEST, RUN AGAIN dan HOME. Angka akhir stabil tanpa count-up.
- HUD: panel gradient, hierarki distance/score/shard/energy; instruksi swipe permanen
  dihapus, tutorial first-run dipertahankan. Power timer hanya muncul saat aktif.

HUD sekarang menampilkan **live total score** yang sama dengan hasil akhir:

```text
baseScore = floor(distance × 10 × 1)
shardScoreBonus = physicalShards × 50
brokenScoreBonus = floor(brokenDistance × 2.5)
totalScore = baseScore + shardScoreBonus + brokenScoreBonus
walletReward = physicalShards + floor(shardsCollectedDuringBroken × 0.25)
```

Reward claim mission/achievement terpisah dari reward run. Bonus wallet Broken
tidak dihitung lagi sebagai physical shard untuk bonus score.

## Audio dan haptic

Audio offline asli dihasilkan `tools/generate_audio.py` menggunakan Python/ffmpeg.
Lisensi dan asal audio ada di `assets/audio/LICENSE.md` (CC0); tidak memakai
rekaman atau commercial music. Total **19 Ogg/Vorbis mono 22.05 kHz**, **204.441
byte**: lima loop Home/Prehistoric/Modern/Cyber/Broken dan 14 SFX shard, energy,
power-up, jump, slide, Time Shift, portal, collision, Boost, Magnet, Rewind,
button, mission complete, achievement unlocked. Broken memakai tempo lebih tinggi.

`FeedbackDirector` mengatur mute, haptic, throttling dan crossfade 0,8 detik
(16 langkah × 50 ms), terpisah dari clock simulasi. `PlatformAudioBackend`
preload semua asset, lima music players dan 14 low-latency SFX voices tetap.
Tidak membuat player baru saat collision/pickup. Maksimum delapan operasi SFX
pending; music mix memakai latest-value coalescing. Mute/pause menghentikan SFX,
generation guard mencegah resume terlambat. Dispose membatalkan timer, menunggu
pekerjaan pending, melepas player/cache. Kegagalan audio tidak menghentikan run.

Music, SFX, Vibration independen dan mengikuti save settings sebelum Home mulai.
Background/pause menyenyapkan output; foreground gameplay menunggu RESUME.
Native players memakai audio focus `none` agar loop yang sedang crossfade tidak
saling menghentikan. Akibatnya soundtrack dapat bercampur dengan audio aplikasi
lain saat Time Skip tetap foreground; exclusive audio-focus arbitration belum
ditambahkan. Panggilan/interruption tetap masuk checklist perangkat fisik.
Music antar-era crossfade; result/menu kembali Home. Feedback berdasarkan event
yang benar-benar terjadi, bukan hanya request input. Notice completion mengikuti
antrean UI agar tidak membunyikan semua reward bersamaan.

Haptic: button subtle, Time Shift/portal medium, collision heavy, Rewind light
impact yang berbeda dari shift. Shard tidak diberi getaran rutin. Global interval
minimal 100 ms; cue audio juga di-throttle. Vibration OFF memblokir haptic milik
game. Rewind menggunakan satu system pulse, belum custom vibration waveform.

## Graphics dan accessibility

| Pengaturan | Budget detail per layer | Budget partikel per efek | Parallax | Distortion |
| --- | ---: | ---: | ---: | ---: |
| Low | 4 | 2 | 0,45 | 0,2 |
| Medium (default) | 8 | 6 | 1 | 0,6 |
| High | 12 | 10 | 1,15 | 1 |

Budget bukan jumlah total seluruh partikel layar. Efek shard juga memiliki cap
`particles × 4`. Quality tidak masuk konfigurasi collision/spawn/reward.
Reduced Camera Motion menonaktifkan Boost zoom, mengurangi gerak tambahan,
parallax, rotasi portal, flash dan distortion. Gerak maju core runner tetap ada.
Menu mendukung text scaling; HUD membatasi skala maksimum 1,2 agar layout stabil.
Pada layar sempit caption CHRONO dihilangkan, ikon/value/semantics tetap ada.
Obstacle dibedakan lewat siluet/tinggi/pola, bukan hanya warna.

## Balancing konservatif

`lib/config/game_balance.dart` menjadi entry point konfigurasi produksi bertipe.
Nilai numerik gameplay dan ekonomi dipertahankan dari Tahap 9 karena belum ada
human playtest yang membenarkan perubahan. Simulasi memverifikasi determinisme
dan safe corridor; tidak membuktikan kenyamanan pemain.

| Parameter | Nilai produksi |
| --- | --- |
| Lane switch / jump / slide | 0,2 s / 0,8 s, tinggi 1,35 / 0,65 s |
| Starting / maximum normal speed | 12 / 24 m/s |
| Spawn interval | 4 → 2,8 s; Broken × 0,85 |
| Reaction + safety margin | 0,45 + 0,25 s |
| Energy / Shift | 100 awal/maks, cost 25, cooldown 1,5 s |
| Orb | +20 energy, chance 0,35 per kesempatan spawn yang aman |
| Magnet | 8 s, radius 12, pull speed 28 |
| Boost | 5 s, speed × 1,75, exit safety 0,8 s |
| Power spawn | Chance 0,55; spacing 180–280 m, mengikuti safety filter |
| Rewind | Restore 3 s, buffer 5 s/0,1 s; maksimum satu/run; safety 0,8 s |
| Portal | Pertama 750 m, interval 750–1.200 m, transition 1,2 s |
| Broken | Aktif 5.000 m, warning 72 m, bonus shard 25%, score 2,5/m |
| Character cost | KAI 0, NOVA 2.500, ZERO 4.000, REX 6.000, ASTRA 10.000 |
| Mission rewards | 200–800 shard; katalog/reward achievement tetap |

Prioritas device tuning: reaction margin pada max speed/Boost, timing jump/slide,
jarak telegraph, cadence orb/Shift, keterjangkauan 5.000 m dan grind unlock.

## Performance dan memory

Audit berfokus pada loop yang memang dipanggil per simulation step/frame:

- `TimelineObstacleSet.all` menjadi iterator lazy; collision mengiterasi grup dan
  varian langsung, menghindari concatenated list + enabled-ID set setiap step.
- Power-up HUD diquantize 0,1 s, cooldown 0,1 s, progress 0,01, effect 0,05;
  clock gameplay tetap presisi. Tes membatasi update power HUD ≤13/detik pada 120 Hz.
- Live score memakai getter integer, tidak membuat run metrics untuk setiap publish.
- Dekorasi vector dan effect layer tetap; particle lifecycle/cap eksplisit.
  Pool dunia tambahan tidak diperlukan untuk jumlah objek yang sudah bounded.
- Snapshot Rewind maksimum 51; ledger di-prune, presenter membersihkan komponen
  lama. Single objective listener tetap; listener UI/audio dan timer dilepas.
- Save/checkpoint cadence existing dipertahankan; autosave tidak memainkan button SFX.
- Native SFX voices dipakai ulang; timer crossfade satu, queue playback dibatasi.
- Position updater milik audioplayers dinonaktifkan untuk semua music/SFX players:
  game tidak memakai playback-position stream, sehingga tidak perlu memanggil
  native `getCurrentPosition` setiap frame.

Ini hasil inspeksi dan tes headless, bukan allocation trace/GPU profile perangkat.
Masih ada alokasi Paint/Path kecil pada vector rendering; jangan mengklaim zero
allocation atau frame time tertentu tanpa profil Android.

## Dependency dan asset audit

| Dependency langsung | Pemakaian / keputusan |
| --- | --- |
| Flutter SDK | App, UI, platform services; dipertahankan |
| Flame 1.38.2 | Game loop/components; dipertahankan |
| shared_preferences 2.5.6 | Local progress/settings; dipertahankan |
| audioplayers 6.8.1 | Baru, backend audio native; tanpa wrapper flame_audio tambahan |
| flutter_test / flutter_lints | Development/testing saja |
| shared_preferences_platform_interface | Adapter fake pada test; development saja |

Plugin audio membawa dependensi transitive/platform implementations; tidak
menambahkan backend atau jaringan aplikasi. Lockfile dipertahankan dan
`flutter pub get --enforce-lockfile` berhasil. Paket lain tidak di-upgrade tanpa
kebutuhan. Android release permission diperiksa pada hasil build.

Art/branding vector tidak membutuhkan sprite atlas besar. Hanya folder Ogg music
dan SFX didaftarkan sebagai asset aplikasi; generator, dokumentasi, screenshot,
test dan temporary WAV tidak dibundel. Tidak ditemukan duplicate/unused audio;
semua 19 cue/track direferensikan enum. Launcher PNG Flutter lama diganti vector.
Release tree-shaking mengurangi font MaterialIcons dari 1.645.184 ke 4.000 byte.

## Ukuran build dan release settings

Semua command berikut berhasil: `flutter build apk --debug`,
`flutter build apk --release`, `flutter build apk --release --split-per-abi`, dan
`flutter build appbundle --release`. Tidak perlu `flutter clean` atau perubahan
toolchain. MiB = byte / 1.048.576; angka MB yang dicetak Flutter menggunakan unit
desimal sehingga tampak berbeda.

| Artifact | Byte | MiB | Path dari root project |
| --- | ---: | ---: | --- |
| Debug Tahap 9 (catatan baseline) | 191.915.009 | 183,024 | Referensi `docs/stage-9.md` |
| Debug Tahap 10 | 158.158.241 | 150,831 | `build/app/outputs/flutter-apk/app-debug.apk` |
| Release universal | 50.879.958 | 48,523 | `build/app/outputs/flutter-apk/app-release.apk` |
| Release ARMv7 | 15.399.112 | 14,686 | `build/app/outputs/flutter-apk/app-armeabi-v7a-release.apk` |
| Release ARM64 | 18.012.524 | 17,178 | `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk` |
| Release x86_64 | 19.503.984 | 18,600 | `build/app/outputs/flutter-apk/app-x86_64-release.apk` |
| Release AAB | 50.135.218 | 47,813 | `build/app/outputs/bundle/release/app-release.aab` |

Audit mesin tersedia di [stage-10-size-audit.json](stage-10-size-audit.json).
Debug turun 17,59% terhadap catatan Tahap 9; jangan mengatribusikan seluruh selisih
ini pada optimasi kode karena bukan eksperimen packaging terkontrol dengan APK
baseline yang dibangun ulang. Native debug tiga ABI sendiri sekitar 121,7 MiB,
ditambah compressed kernel sekitar 18,9 MiB, DEX, snapshot dan font. Kernel debug
uncompressed sekitar 56 MiB, serta Vulkan validation library ARM64 sekitar 14,5 MiB.
Ini penyebab utama debug besar, bukan asset permainan yang hanya sekitar 200 KiB.

Release memakai AOT, shrinking dan tree-shaking default toolchain. APK release
tidak memuat kernel debug atau Vulkan validation layer. Universal menyertakan
tiga ABI; split memuat satu ABI sehingga ARM64 hanya 17,18 MiB. Semua jauh di
bawah target 200 MB. AAB merupakan **upload bundle**, bukan ukuran download
per-device atau installed size. Sekitar 25,6 MiB compressed AAB berupa
`BUNDLE-METADATA` (native symbols, mapping/profiles, tool metadata) untuk layanan
build/diagnosis; metadata itu bukan payload APK yang dikirim ke pemain. Metadata
berguna ini tidak dihapus hanya agar ukuran upload tampak lebih kecil.

APK memiliki ZIP entry unik, tepat 19 audio, tanpa WAV/source generator/test/docs.
Semua APK lolos verifikasi tanda tangan v2. APK release tidak debuggable; manifest
tidak meminta INTERNET, display name `Time Skip`, min SDK 24, target/compile 36,
activity portrait. App ID/namespace tetap **`com.example.time_skip`**.
Versi pubspec **`1.0.0+1`**, Android versionName `1.0.0`, universal code `1`;
Flutter otomatis memberi split versionCode ARMv7 `1001`, ARM64 `2001`, x86_64 `4001`.

Bundletool memvalidasi struktur AAB. `jarsigner -verify` menghasilkan `jar verified`
dengan warning self-signed/untrusted debug certificate, tanpa timestamp serta
peringatan pembacaan streaming JarInputStream/urutan manifest. Ini tidak sama
dengan production signing atau persetujuan Play Store. APK/AAB memakai debug key
existing; tidak ada production key baru. Sebelum publikasi perlu application ID
final, production signing, device/prelaunch testing dan persyaratan listing store.

## Pengujian

- `flutter analyze`: **No issues found**.
- `flutter test`: **289 tes lulus** (270 regresi lama + 19 polish/audio/UI).
- 12 tes visual mencakup semua pose/karakter, quality versus simulasi, live total
  score, reduced motion, HUD update budget, tiga era, Broken, serta 320×568 dengan
  text scale 2× (HUD clamp). Capture headless dipakai untuk review komposisi.
- Lima tes feedback memverifikasi crossfade, mute independen, spam throttle,
  disposal, 19 asset Ogg dan cue gameplay. Dua tes lifecycle memverifikasi saved
  mute sebelum Home, background silence dan explicit Resume.
- Tes navigasi, repeated Run Again, reward claim concurrent, corrupt/migrated save,
  reset, portal/power/rewind edge cases Tahap 1–9 tetap dipertahankan.
- Fixture test app menerima audio backend silent/recording sehingga tes tidak
  memerlukan native sound device. Ini bukan bukti kualitas suara Android.
- Stress test sekarang menerima `STRESS_SECONDS` (default tetap 600). Grant power
  pada fixture menunggu lane stabil agar placement pickup valid pada run >600 s;
  tidak mengubah rule game atau menghapus assertion collision.

### Stress 30 menit

Command cloud:

```sh
source /workspace/toolchains/flutter-env.sh
flutter test test/game/broken_timeline_stress_test.dart \
  --dart-define=STRESS_SECONDS=1800 --reporter expanded
```

Ketiga simulasi 30/60/120 FPS identik:

| Metrik per simulasi | Hasil |
| --- | ---: |
| Simulation time | 1.800 s |
| Distance / Broken distance | 42.900,096816665435 / 37.900,09681672826 m |
| Physical shards / bonus shards | 1.872 / 417 |
| Time Shift / portal / Rewind | 834 / 80 / 1 |
| Total events / progress events | 4.498 / 1.704 |
| Peak root components / world models / ledger IDs | 23 / 15 / 18 |
| Snapshot cap | 51 |

Fixture menggunakan energy refill/power grant terkontrol dan interval portal
400–600 m agar banyak transisi teruji. Memeriksa safe lane, identity/reward ledger,
snapshot, objective events dan lifecycle. Ini bukan run manusia atau benchmark FPS.

## File yang ditambahkan/diubah

Daftar ini berdasarkan area implementasi Tahap 10; status Git awal proyek sudah
memuat banyak file untracked sehingga bukan seluruh `git status` adalah perubahan
Tahap 10.

| Area | File |
| --- | --- |
| Baru: visual bersama/branding | `lib/presentation/{runner_avatar,temporal_mark}.dart` |
| Baru: polish modular | `lib/features/game/polish/{visual_quality,scenery_details,game_feedback}.dart` |
| Baru: audio services | `lib/services/audio/{audio_cue,audio_backend,platform_audio_backend,feedback_director}.dart` |
| Baru: balance entry point | `lib/config/game_balance.dart` |
| Baru: asset/tools | `assets/audio/{music,sfx}/*.ogg`, `LICENSE.md`, `tools/{generate_audio,audit_artifacts}.py` |
| Baru: tests/docs | `test/polish/{feedback,audio_lifecycle,visual_polish}_test.dart`, dokumen ini, `docs/stage-10-size-audit.json` |
| Diubah: integrasi app | `lib/app/{app_shell,time_skip_app}.dart`, `features/game/time_skip_game.dart` |
| Diubah: komponen | Player, track, portal, shard, shift/era transition, power effect, environment layers |
| Diubah: model/systems | Timeline variants, RunnerSession, energy pickup/power activation metadata, era palettes |
| Diubah: UI | Home/splash/menu, preview/characters, objective card, settings, HUD/energy/power/result/game screen |
| Diubah: tests existing | `test/app/application_flow_test.dart`, `test/game/broken_timeline_stress_test.dart` |
| Diubah: packaging | `pubspec.yaml`, `pubspec.lock`, Android launcher/splash resources, generated plugin registrant, README |

Android resource additions: `drawable/time_skip_foreground.xml`,
`values/time_skip_colors.xml`, `mipmap-anydpi/ic_launcher.xml`, adaptive launcher
variants `mipmap-anydpi-v26`/`v33`, `values-v31`/`values-night-v31` launch styles.
Launch backgrounds diperbarui. Gradle signing, SDK/toolchain, namespace dan
application ID tidak diganti.

## Known limitations dan checklist Android fisik

Procedural artwork/audio merupakan polished original placeholders, belum final
art direction yang disetujui melalui human playtest. Music loop seam, crossfade,
SoundPool latency, focus/interruption, volume balance dan kemampuan haptic setiap
OEM belum terverifikasi secara audible/tactile. Reduced motion mengurangi efek,
bukan menghilangkan gerak endless runner. Tidak ada klaim WCAG/full screen-reader
support atau FPS stabil sebelum device profiling.

- [ ] **Installation:** install APK ABI yang sesuai, launch, cold start, icon adaptive/
  monochrome, splash Android sebelum/sesudah API 31, display name dan portrait lock.
- [ ] **Input:** swipe kiri/kanan, jump, slide, tap kecil, spam input, Time Shift,
  pause/resume; latency pada 30/60/120 Hz dan berbagai touch sampling rate.
- [ ] **Gameplay:** readability semua obstacle/era/timeline; reaction margin;
  Shift tepat sebelum portal, Boost masuk portal, Magnet hanya shard, Rewind setelah
  portal/dekat milestone Broken, long run dan repeated Run Again.
- [ ] **Performance:** profile build di low/mid/high device; FPS, frame pacing,
  RAM/native audio memory, shader warmup, thermal dan baterai selama ≥30 menit.
- [ ] **Lifecycle:** background/resume saat normal/portal/Rewind, incoming call/audio
  focus, process kill/reopen, musik tidak tertinggal, paused run tidak auto-resume.
- [ ] **Save:** wallet, unlock, mission, achievement, settings, repeated reward claim,
  reset dan reopen; reward tidak double setelah kill atau tap berulang.
- [ ] **Audio/haptic:** lima tema, 14 cues, transisi, mute masing-masing/persistensi,
  offline airplane mode, volume rendah/tinggi/headphone, haptic OFF dan intensitas.
- [ ] **Screen/accessibility:** notch, gesture inset, aspect ratio pendek/panjang,
  tablet portrait, text scale menu, HUD, Low/Medium/High, Reduced Camera Motion.
- [ ] **Production release:** tentukan application ID final lewat instruksi eksplisit,
  production signing terpisah, version code berikutnya, store/device prelaunch review.
