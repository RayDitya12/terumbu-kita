// Pemetaan fitur aplikasi → 8 Core Drives Octalysis (agent.md §3.8 traceability).
// Diperbarui setiap kali fitur gamifikasi dibuat. Sumber: spec.md §4–5.

# Octalysis Mapping — Terumbu Kita

Status kolom: `belum` = belum ada kode, `sebagian` = ada tapi belum lengkap, `jadi` = terlihat & berfungsi di prototipe.

| CD | Core Drive | Fitur (spec §5) | Layar | Status | File kode |
|---|---|---|---|---|---|
| CD1 | Epic Meaning & Calling | Narasi "Jaga laut Indonesia", counter kolektif, kartu fakta | Splash, Home, Komunitas | sebagian | `features/onboarding/presentation/splash_screen.dart` (narasi); counter belum |
| CD2 | Development & Accomplishment | XP, level, badge, target mingguan, progress terumbu | Log Aksi, Home | jadi | `core/utils/game_logic.dart`, `features/actions`, `features/home` (XP/streak/dampak hidup) |
| CD3 | Empowerment of Creativity & Feedback | Glowing Choice, pilih tantangan, ganti warna aksesoris | Onboarding, Koleksi | sebagian | `features/onboarding/presentation/glowing_choice_screen.dart`; warna aksesoris di `features/collection` |
| CD4 | Ownership & Possession | Terumbu pribadi, koleksi spesies/hewan/aksesoris | Home, Koleksi | sebagian | `shared/widgets/reef_scene.dart` + `reef_painter.dart` (terumbu hidup: tumbuh tiap aksi, spesies baru per tahap, burst saat log) |
| CD5 | Social Influence & Relatedness | Leaderboard mock, tim, share kartu | Komunitas, Dampak | jadi | `features/community` (leaderboard/tim/challenge mock), share mock di `features/impact` |
| CD6 | Scarcity & Impatience | Spesies musiman, voucher kuota terbatas | Event, Hadiah | sebagian | `features/rewards` (kuota + label simulasi); event musiman Tahap 6 |
| CD7 | Unpredictability & Curiosity | Mystery Chest (XP/freeze/aksesoris), mini-game | Quest, Home | jadi | `core/utils/chest.dart`, `features/minigame` (Pilah Cepat 30 detik) |
| CD8 | Loss & Avoidance | Karang memudar (−25/hari mulai hari ke-4, pulih dgn 1 aksi), streak + freeze | Home | jadi | `core/utils/game_logic.dart` (`reefHealthOn` + pemulihan via aksi), `reef_painter.dart` (warna memudar + cahaya/gelembung meredup) |

## Fitur Tahap 3 yang terlihat saat demo (2026-11-23)
- Layar **Catat Aksi**: 6 kartu aksi (XP per jenis sesuai spec §7.1), kebiasaan fokus dari Glowing Choice terpilih otomatis + label "Kebiasaan utamamu" (CD3), switch foto bukti simulasi (tanpa kamera).
- Logika penuh: XP + level-up berantai, streak + freeze (gap 1 hari terselamatkan, gap ≥2 putus), karang pulih ke 100, memudar dihitung saat startup via Clock. (Batas lama "10 XP/hari" sudah diganti — lihat keputusan Unit A di bawah.)
- Win-State #2: bottom sheet animasi (+XP, gram + padanan sedotan, streak, badge "Penyelam Baru"); Win-State #3 dipicu saat tahap terumbu/streak milestone naik.
- Home kini hidup: bar XP, streak, dan angka "plastik dihindari" terhubung ke data; terumbu bertambah besar saat total aksi melewati ambang tahap.
- Persistensi: ActionLog + badge Collection tersimpan lokal dan terverifikasi lewat tes.

## Fitur Tahap 4 yang terlihat saat demo (2026-11-23)
- Layar **Misi**: Daily Quest "3 aksi hari ini" dengan bar progres, hadiah +15 XP otomatis saat selesai (Win-State #4), target mingguan 5 aksi, dan **Mystery Chest** 1x/hari (undian XP/freeze/base/warna aksesoris, dialog hadiah).
- Layar **Dampak**: total gram + padanan sedotan, grafik bar 7 hari (fl_chart), tombol share kartu dampak (simulasi toast).
- Streak freeze dari chest langsung dipakai logika aksi (gap 1 hari terselamatkan).

## Fitur Tahap 5 yang terlihat saat demo (2026-11-23)
- **Komunitas** (mock): counter kolektif nasional, leaderboard teman, tim + kontribusi, tantangan; tombol ke Hadiah.
- **Hadiah** (mock): voucher dengan bar kuota terbatas + disclaimer simulasi, tombol tukar → toast simulasi.
- **Koleksi**: spesies terbuka otomatis berdasar total aksi (kunci + syarat terlihat), hewan + aksesoris dari streak/chest, badge dengan nama.
- **Profil & Demo Mode**: gelar (Calon Penyelam → Penyelam Baru → Penjaga Karang), switch notifikasi (UI), maju 1/7 hari, isi data contoh 2 minggu (28 aksi), reset total → kembali ke splash.

## Fitur Tahap 6 yang terlihat saat demo (2026-11-23)
- Mini-game **Pilah Cepat** 30 detik: 10 item diacak (seed deterministik), dua tombol kategori, skor → XP bonus via addBonusXp; diakses dari banner event di Misi dan dari Profil.
- Banner **Event Musiman** (spesies musiman simulasi, CD6) di layar Misi.
- Layar **Tentang Desain Octalysis**: radar chart 8 Core Drives (target §4.2) + kartu keseimbangan White/Black Hat — siap untuk pitch.
- Alur demo lengkap §6.2 teruji lewat tes widget (73 tes).

## Fitur Tahap 2 yang terlihat saat demo (2026-11-23)
- Alur onboarding penuh: Splash bernarasi → 3 slide intro → **Glowing Choice** (4 kartu besar, "Bawa Tumbler" disarankan & terpilih otomatis) → nama + avatar → Home.
- Win-State #1: dialog "Terumbu pertamamu lahir!" sekali setelah onboarding; profil persist (flag `onboardingDone` untuk metrik §3.1).
- Home: terumbu prosedural (CustomPainter) dengan tahap Tunas→Ekosistem, bar XP, chip streak, tombol besar "Catat Aksi" (fungsi di Tahap 3).

## Keputusan aturan game yang disetujui pengguna (2026-11-23)
- Laju karang memudar: linear, mulai hari ke-4 tanpa aksi turun 25 poin kesehatan per hari, minimum 0; 1 aksi memulihkan penuh ke 100.
- Target mingguan: 12 aksi (revisi Unit A; sebelumnya 5).
- Nama prototipe: "Terumbu Kita" (working title).

## Revisi Unit A — mekanisme "1 aksi per jenis per hari" (2026-11-23)
- **Aturan inti:** tiap jenis aksi (6 jenis, spec §7.1) hanya bisa dicatat 1× per hari kalender (via `Clock`, Demo Mode ikut). Batas lama "10 aksi/hari" dihapus — keberagaman, bukan frekuensi, yang dihargai (CD2: tantangan harian jadi "selesaikan variasi", bukan spam).
- **Plafon XP harian:** 55 XP aksi + 10 XP Hari Sempurna + 15 XP Daily Quest = maks 80/hari.
- **Hari Sempurna:** keenam jenis tercatat dalam satu hari → +10 XP + pesan perayaan (CD2 + CD7: target yang jarang tercapai memberi kejutan).
- **Daily Quest rotasi 2 hari** (CD7: variasi harian mencegah kebosanan): genap → "Catat 3 aksi bebas plastik hari ini"; gasal → "Coba 2 jenis aksi yang belum kamu catat 3 hari terakhir".
- **Ambang tahap terumbu** diturunkan agar sesuai ritme baru: Tunas 0–5, Tumbuh 6–17, Subur 18–39, Ekosistem 40+ (CD4/CD2: pertumbuhan terasa di 2 minggu uji).
- **Catatan aksi lama tidak ditulis ulang:** status "selesai hari ini" dihitung dari log hari ini; generator data contoh mematuhi aturan baru.

## Revisi Unit B — visual terumbu hidup (2026-11-23)
- **Pertumbuhan mulus dalam tahap:** tiap aksi menaikkan fraksi growth (0..1) → karang membesar, polip di ujung cabang bertambah, meski belum berganti tahap (CD4: milikku tumbuh karena aku — umpan balik per aksi, bukan per tahap saja).
- **5 spesies prosedural** (CustomPainter, tanpa aset eksternal): bercabang + rumput laut sejak Tunas; karang meja di Tumbuh; karang otak di Subur; kipas laut di Ekosistem (CD2/CD6: spesies baru = kejutan pencapaian).
- **Dasar laut:** pasir bergelombang, batu, gradien kedalaman, 3 pita cahaya tipis (CD1: dunia yang terasa hidup, bukan diagram).
- **Caustics:** fragment shader `assets/shaders/caustics.frag` (BlendMode.screen, intensitas mengikuti kesehatan karang); fallback dua lapis pita cahaya bergeser jika shader gagal dimuat.
- **Gelembung:** 26 (Penuh) / 13 (Hemat) dengan ukuran, kecepatan, goyang sinus, dan kedalaman parallax berbeda.
- **Hook state (CD6 reward loop):** aksi tercatat → burst gelembung + karang terbaru scale-in + haptic; health turun → cahaya meredup, gelembung jarang, warna pucat; naik level → kilatan cahaya singkat.
- **Kinerja:** satu AnimationController untuk semua animasi, RepaintBoundary, pause saat tab nonaktif (TickerMode IndexedStack) / app background, hormati `MediaQuery.disableAnimations`; tidak ada alokasi Paint/Path per frame (layout karang/gelembung di-cache, warna bleaching di-cache).
- **Setelan "Kualitas efek: Penuh / Hemat"** di Profil (dekat Demo Mode), tersimpan lokal, default Penuh. Hemat = fallback caustics + separuh gelembung.
- Verifikasi di emulator saja (keputusan pengguna); FPS emulator tidak mewakili HP asli — dicatat jujur di laporan.

## Revisi v0.3 Tahap 2 — banner reward global (spec §15 T-02, 2026-12-03)
- **Banner global** di atas semua layar (`shared/widgets/reward_banner.dart`, dipasang di `MaterialApp.router.builder`): SETIAP hadiah memicu baris "Kamu mendapatkan X" — hewan/aksesoris streak, base/warna aksesoris chest, badge, streak freeze, bonus XP (quest, chest, mini-game). Hadiah streak yang dulu hanya teks kecil di Win-State kini selalu terumumkan. (CD2: pencapaian tidak lewat tanpa terlihat; CD4: panah langsung mengajak melihat koleksi.)
- **Panah kanan** membuka halaman terkait + auto-scroll ke item: Koleksi (jangkar `GlobalObjectKey` + `Scrollable.ensureVisible`) atau tab Home untuk freeze; **silang kiri** menutup tanpa pindah. Antrean FIFO satu-item-sekaligus dengan penghitung "+N" — banner tidak punya auto-hide agar hadiah tak hilang diam-diam.
- **Penanda baru** (sepanjang sesi): pil "NEW" pada tile hewan, glow kuning pada chip base aksesoris, titik merah pada chip badge. "Batalkan aksi" menarik kembali pengumuman + penanda hadiah yang di-undo; hadiah quest yang terlanjur dibayar tidak ditarik (spec §7.2 Unit A).
- **SFX** pindah ke banner: satu suara per hadiah yang tampil (DoD §15.3 "terlihat dan terdengar"); SFX `streak` ganda di layar Catat Aksi dihapus. Suara final di-redesign tahap 7 (T-16).
- Data contoh Demo Mode tidak membanjiri banner (grant batch tanpa pengumuman per item).

## Revisi v0.3 Tahap 3 — jadwal pasti hadiah streak (spec §15 T-04, 2026-12-03)
- **Undian peluang dihapus.** `rollStreakRewards` + `accessoryChance` + horizon hari-50 diganti tabel pasti `streakRewardSchedule`: hewan udang (hari 1), nemo (hari 3), bluetang (hari 7), lalu 9 base aksesoris streak (3 per hewan, base terbuka urut) pada hari 2, 4, 5, 8, 10, 13, 16, 20, 30; warna sudah ditentukan per entri supaya roadmap bisa menampilkan hadiah yang akan datang. Setelah hari 30 tidak ada hadiah streak baru. (CD2: prestasi terasa adil — konsistensi, bukan keberuntungan; CD6: jadwal yang terlihat bikin menanti hari berikutnya.)
- **Engine:** `applyAction` tidak lagi menerima `rewardRng` — grant murni fungsi hari streak + koleksi (idempoten, item yang sudah dimiliki tidak diberikan ulang saat streak dibangun kembali). Demo Mode ikut deterministik tanpa seed.
- **Simulasi hari-50** di tes kini membuktikan jadwal selesai tepat di hari 30 dan hari 31..50 nihil hadiah.
- **Roadmap streak (T-05):** ikon api Home dapat diketuk dan membuka bottom sheet `StreakRoadmapSheet` — timeline 12 entri jadwal hari 1–30 dengan status Tercapai (centang), Berikutnya (sorotan), dan Terkunci; kepemilikan dibaca dari koleksi, bukan dari angka streak. (CD6: hari berikutnya yang sudah pasti membuat pengguna menanti; CD2: progres perjalanan terlihat sekaligus.)
- **Api Home (T-06):** angka streak + api besar pindah ke kanan atas header menggantikan label tahap; streak 0 hari membuat api abu-abu (token `AppColors.ashGray`), bukan kuning. Label tahap terumbu tetap ada, dipindah menjadi chip di kartu ringkasan. (CD8: api padam = ajakan menyalakan lagi tanpa menghukum.)

## Revisi v0.3 Tahap 5 — badge yang bisa dipakai (spec §15 T-12, 2026-12-04)
- **Badge punya fungsi:** chip badge di Koleksi kini `FilterChip` yang dapat diketuk untuk memasang/melepas; maksimal 3 aktif (`GameRules.maxEquippedBadges`) — badge keempat ditolak dengan petunjuk "Badge aktif sudah 3. Lepas satu dulu untuk ganti." Pilihan tersimpan sebagai `Collection.badgesEquipped` di kunci storage `terumbu.collection`. (CD4: badge bukan sekadar daftar — dipilih dan dipamerkan; CD2: pilihan terbuka lewat prestasi.)
- **Header Profil** menampilkan badge terpakai (bukan teks gelar statis): baris chip di bawah gelar + level, difilter ke badge yang masih dimiliki sehingga "Batalkan aksi" yang menarik badge ikut membersihkan header.
- **Badge endgame "Penyelam Handal"** diberikan saat streak menyentuh hari 30 (bareng `streak_30`): murni dari `ActionOutcome.addedBadges`, jadi otomatis lewat Collection, banner T-02, dan baris Win-State yang kini dibuat generik per badge. (CD2: puncak perjalanan streak 30 hari; CD6: badge langka yang dituju pengguna akhir.)

## Revisi v0.3 Tahap 5 — nama kustom hewan (spec §15 T-13, 2026-12-04)
- **Ikon pensil pada kartu hewan** di Koleksi membuka dialog "Nama hewan ini"; nama tersimpan sebagai `Collection.animalNames` (map id → nama, maksimum 24 karakter via `GameRules.maxCompanionNameLength`) di kunci storage `terumbu.collection`. Mengosongkan nama — atau mengetik ulang nama bawaan — menghapus entri sehingga hewan kembali ke nama jadwal (bukan menyimpan duplikat). (CD4: "punyaku" makin terasa ketika hewan boleh dinamai pemiliknya.)
- **Satu resolver `companionDisplay(collection, id)`** dipakai semua layar yang menyebut companion: kartu Koleksi, header Profil ("Pendamping: …" di bawah gelar), roadmap streak (baris hari hewan), banner reward T-02 (label "Kamu mendapatkan X" dibangun dari koleksi pasca-grant), dan label nama yang mengapung di atas hewan berenang pada terumbu Home (`ReefVisualState.companionNames` + TextPainter per hewan, tanpa alokasi teks per frame). (CD4/CD2: satu identitas hewan, konsisten di mana pun ia muncul.)
- **"Batalkan aksi" menarik nama kustom** bersama hewannya (`removeStreakReward` membersihkan `animalNames`), sehingga hadiah yang di-undo tidak meninggalkan nama yatim.

## Revisi v0.3 Tahap 6 — Pilah Cepat harian + SFX (spec §15 T-14/T-15, 2026-12-04)
- **Bank soal terpisah (T-14):** 44 item di `assets/mock/quiz.json` (`QuizQuestion` + `MockDataLoader.loadQuizQuestions`), dimuat lewat pola mock data yang sama dengan komunitas/voucher; bank kosong/korup fallback ke `fallbackQuizBank` tanpa crash. (CD3/CD7: variasi pengetahuan nyata, bukan 10 item berulang.)
- **Acak seed harian (T-14):** `buildDailyDeck` mengambil 10 soal (`GameRules.miniGameDeckSize`) dengan seed tanggal `YYYYMMDD` — urutan sama sepanjang hari dan baru besoknya, lewat `Clock` sehingga Demo Mode tetap berfungsi. (CD7: kejutan yang bisa dinanti; CD6: "soal hari ini" hanya ada hari ini.)
- **Sekali sehari (T-14):** hasil disimpan sebagai `AppSettings.miniGameDate` + `miniGameBestScore`; masuk kedua pada tanggal sama menampilkan layar "Sudah dimainkan hari ini" dengan hasil terbaik + tombol Kembali, tombol jawab tidak dirender sama sekali. (CD6: kelangkaan waktu tanpa menghukum — skor terbaik tetap terlihat.)
- **SFX Pilah Cepat (T-15):** jawaban benar memutar `Sfx.action`, salah `Sfx.error`, ronde selesai `Sfx.levelUp` (kanal `terumbu_kita/sfx`). Pada Tahap 6 ketiganya masih placeholder aset lama; sejak Tahap 7 pemetaan yang sama memakai aset final hasil render patch T-16. (Umpan balik instan <1 detik, DoD §15.3 "terlihat dan terdengar".)

## Revisi v0.3 Tahap 7 — SFX final dari patch @web-kits/audio (spec §15 T-16, 2026-12-05)
- **Alat render offline, nol dependency pubspec:** `tool/sfx/patch.json` adalah `SoundPatch` bahasa `@web-kits/audio` (skill `create-sound`, repo raphaelsalaja/web-kits, MIT) dan `tool/sfx/render.mjs` merendernya jadi WAV 16-bit PCM mono 44,1 kHz ke `assets/sounds/`. Web Audio di Node dipinjam dari `node-web-audio-api`; semuanya tool-only (`tool/sfx/node_modules` di-gitignore), `pubspec.yaml` tidak berubah. (CD2/CD3: hadiah terdengar, bukan cuma terlihat.)
- **Gerbang mutu tercetak:** renderer menolak patch yang tidak lolos `patch.schema.json` (ajv 2020) atau aturan SKILL §7 — total gain layer ≤ 0,6, satu layer ≤ 0,4, `decay > 0`, frekuensi 20–20.000 Hz, durasi ≤ 3 s, peak 0,25–0,9 — lalu mencetak tabel durasi/peak/dBFS/rms/onset/pita rendah-tinggi-tinggi per suara. Arah desain: "gelembung laut hangat" (naik untuk hasil baik, bell FM kaca untuk hadiah, gesekan noise untuk chest).
- **Delapan kejadian, delapan suara:** `action` 290 ms, `levelup` 883 ms, `streak` 1170 ms, `quest` 1110 ms, `chest_open` 1410 ms, `chest_reward` 1490 ms, `notify` 1000 ms, `error` 310 ms. `tap.wav` (suara pindah tab) DIHAPUS dan renderer ikut membuang aset yang tidak ada di patch; `app_shell.dart` tidak lagi memanggil SFX saat ganti tab — pindah tab bukan hadiah.
- **Waktu main chest mengikuti animasi, bukan jam dinding:** `chest_open` berbunyi pada klik pertama (animasi mulai) dan `chest_reward` tepat saat letupan, lewat listener `AnimationController` pada ambang `_burstAt = 0,45` menggantikan `Timer(1350ms)`. Klik kedua (lewati animasi) dan mode "kurangi animasi" tetap memicu denting tepat satu kali.
- **Satu kejadian satu suara:** SFX hadiah streak hanya dari banner T-02 (hewan + aksoris streak = `streak`), badge/freeze/aksesoris chest = `notify`. Banner XP quest harian kini membawa jingle `quest` sehingga pemanggilnya tidak lagi memutarnya sendiri — sebelumnya quest berbunyi dua kali (chime orkestrator + banner). Pilah Cepat memakai aset final yang sama (benar `action`, salah `error`, selesai `levelUp`).
- **Tes terpisah per kejadian:** `test/core/sound_test.dart` memindai header WAV (PCM, mono, 44,1 kHz, 16-bit, durasi per kelas kejadian) + sinkronisasi `patch.json` ↔ enum `Sfx` ↔ daftar `MainActivity.kt`; `chest_reveal_dialog_test` menguji denting pada klik pertama dan pada letupan (termasuk jalur kliklewati); `log_action_flow_test` mengurutkan `action → levelup → quest` dan `error` saat membatalkan; `reward_banner_test` mematok suara tiap item antrean; `app_smoke_test` menuntut `sfxLog` kosong setelah pindah tab.
- **Bukti di perangkat (emulator-5554, APK debug terpasang):** `dumpsys audio` mencatat `player piid:135 event:started` milik `id.terumbu.terumbu_kita` (tipe `android.media.SoundPool`) pada 01:37:06.314 saat klik pertama chest dan 01:37:07.674 saat letupan — selisih 1360 ms, sesuai ambang 45% × 3000 ms; satu event lain muncul saat win-state aksi dan saat banner quest; pindah tab Rumah → Misi **tidak** menambah event sama sekali (suara tab benar-benar hilang). Screenshots alur disimpan di `.verify/t16_*.png` (folder kerja, tidak ikut commit).
- **Batas bukti:** `dumpsys audio` hanya melaporkan player SoundPool aktif, bukan nama aset yang diputar, jadi pemetaan per kejadian (aset mana yang berbunyi) dijamin oleh tes widget, bukan oleh log perangkat.

## Revisi v0.3 Tahap 8 — kunjungan profil orang lain (spec §15 T-17, 2026-12-05)
- **Baris leaderboard dan anggota tim menjadi sasaran ketuk:** `CommunityScreen` mengirim `/visit/:profileId` (rute penuh di luar shell, sama seperti `/rewards`), jadi halaman kunjungan punya tombol kembali sendiri dan deep link tetap bekerja. Baris "kamu" dan baris tanpa data profil tidak diberi panah dan `onTap`-nya null — mengetuk tidak pernah berakhir di layar kosong. (CD5: pengaruh sosial bergerak dari daftar teks ke tempat yang bisa dilihat.)
- **Profil mock orang lain (`VisitProfile` + `VisitCompanion` di `lib/data/mock/mock_data.dart`):** id, nama, XP, total aksi, kesehatan karang, badge, dan hewan beserta aksesoris terpasang (`hewan:base:warna`, format yang sama dengan `Collection.equipped`). Semuanya fiktif dan tinggal di `assets/mock/community.json` — tidak ada akun, backend, atau penyelarasan data sungguhan (spec §2.3, agent.md §3).
- **Tidak ada angka karangan baru:** level kunjungan dihitung dari XP-nya sendiri lewat `levelFromTotalXp`, kebalikan dari `totalXp` dengan ambang `GameRules.xpNeededForLevel` yang dipakai `applyXp`; tahap dan pertumbuhan terumbu memakai `reefStageFor`/`reefGrowthFraction` dari `totalActions`. Tes data memaksa XP baris leaderboard sama dengan XP profil, jumlah `memberIds` sama dengan `memberCount`, badge terdaftar di `AppStrings.badgeNames`, dan aksesoris tidak ada yang memakai slot visual ganda (kasus yang membuat bug T-11 tersembunyi).
- **Renderer terumbu dipakai ulang, bukan digambar ulang:** `MockReefScene` (`lib/shared/widgets/mock_reef_scene.dart`) menyusun `ReefLayout` + `ReefVisualState` lalu menyerahkannya ke `ReefPainter` milik Home, pada `VisualConfig.staticFrameSeconds` (frame statis seperti saat animasi dibekukan) sehingga tidak perlu Ticker, observer lifecycle, atau pemuatan shader — jalur fallback pita cahaya yang sudah ada dipakai. Kualitas efek pengguna (`AppSettings.effectQuality`) ikut dihormati, jadi mode Hemat/Minimal tetap ringan di layar ini. Hewan berenang, nama di atasnya, dan aksesoris terpasang benar-benar terlihat, bukan disebut dalam teks. (CD4/CD5: koleksi orang lain jadi nyata; CD2: target pencapaian terlihat bentuknya.)
- **Isi halaman (urutan baca):** kartu identitas lebih dulu (nama, gelar dari `userTitle`, level, XP, badge maks tiga seperti header Profil T-12), baru terumbu contoh dengan label tahap di bawahnya, lalu daftar hewan + aksesoris terpasang lewat `CompanionAvatar` dan `accessoryLabel`, keadaan kosong ("Belum ada badge", "Belum punya hewan pendamping", "Tanpa aksesoris"), dan catatan bahwa seluruhnya data contoh. (CD1: melihat orang lain sudah 150 aksi memindahkan angka kolektif ke wajah yang konkret.)
- **Cakupan tes:** `test/features/visit_profile_test.dart` (ketuk leaderboard → badge/hewan/aksesoris/XP tampil, properti `MockReefScene` sama dengan kartu, ketuk anggota tim → keadaan kosong, baris tanpa profil dan baris "kamu" tidak membuka apa pun, `pageBack` kembali ke Komunitas) dan `test/data/mock_data_test.dart` (parse + `profileById` aman untuk id asing/kosong, koherensi aset asli). Fixture `test/helpers.dart` diperluas; satu assertion lama ikut menyesuaikan karena roster tim pada fixture kini benar-benar diisi (bukan dilonggarkan).

## Catatan
- Black Hat (CD6–8) tidak boleh menghukum: pesan kehilangan bernada ajakan, streak freeze selalu tersedia maks 2.
- Teks UI: `lib/core/constants/app_strings.dart`; angka game: `lib/core/constants/game_rules.dart`; angka dampak: `lib/core/constants/impact_constants.dart` (asumsi, perlu sumber).
