/// Seluruh teks yang tampil ke pengguna disimpan di sini (agent.md §2.5).
/// Bahasa Indonesia saja. Jangan hardcode teks di widget.
library;

import 'game_rules.dart';

abstract final class AppStrings {
  // Identitas — "Terumbu Kita" adalah nama sementara (spec.md §13.1).
  static const appName = 'Terumbu Kita';
  static const appTagline = 'Satu aksi bebas plastik, satu karang tumbuh.';

  // Navigasi bawah (spec.md §6.3).
  static const navHome = 'Rumah';
  static const navQuest = 'Misi';
  static const navImpact = 'Dampak';
  static const navCommunity = 'Komunitas';
  static const navProfile = 'Profil';

  // Splash / Discovery (spec.md §6.1, §4.4 fase 1).
  static const splashNarration =
      'Terlalu banyak plastik sekali pakai berakhir di laut Indonesia. '
      'Kebiasaan kecilmu bisa memulihkannya.';
  static const splashJoinHint = '34 teman sekampusmu sudah bergabung';
  static const splashCta = 'Mulai Perjalanan';

  // Slide intro onboarding (spec.md §6.1).
  static const introSlide1Title = 'Kenapa terumbu karang?';
  static const introSlide1Body =
      'Karang adalah rumah bagi ribuan ikan. Saat plastik menumpuk, '
      'karang memudar dan ikan kehilangan rumahnya.';
  static const introSlide2Title = 'Aksimu, karangmu';
  static const introSlide2Body =
      'Setiap kali kamu menolak plastik sekali pakai, terumbu karang '
      'pribadimu tumbuh dan semakin hidup.';
  static const introSlide3Title = 'Mulai dari satu kebiasaan';
  static const introSlide3Body =
      'Tidak perlu sempurna. Pilih satu kebiasaan kecil, kami bantu kamu '
      'konsisten.';
  static const introNext = 'Lanjut';
  static const introStart = 'Ayo, pilih kebiasaan pertamaku';

  // Glowing Choice (spec.md §3.4.1). CD3: satu pilihan terang, tanpa formulir.
  static const choicePrompt = 'Mulai dari kebiasaan mana?';
  static const choiceRecommended = 'Disarankan untuk pemula';
  static const choiceConfirm = 'Mulai dengan kebiasaan ini';

  // Deskripsi fokus kebiasaan, per ActionType.id.
  static const habitLabels = {
    'tumbler': 'Bawa Tumbler',
    'tote': 'Bawa Tas Belanja',
    'no_straw': 'Tolak Sedotan',
    'own_container': 'Bawa Wadah Makan',
  };
  static const habitDescriptions = {
    'tumbler': 'Isi ulang minuman dengan botol/gelas sendiri.',
    'tote': 'Tolak kantong plastik, pakai tas sendiri.',
    'no_straw': 'Langsung minum dari gelasnya, tanpa sedotan.',
    'own_container': 'Kebiasan lama yang paling hemat plastik.',
  };

  // Input profil (spec.md §6.1 layar 2).
  static const profileTitle = 'Hampir selesai!';
  static const profileNicknameLabel = 'Nama panggilan';
  static const profileNicknameHint = 'Contoh: Rani';
  static const profileAvatarLabel = 'Pilih avatarmu';
  static const profileDone = 'Lahirnya terumbuku';

  // Home / Terumbu (spec.md §6.1 layar 3).
  static const homeGreetingPrefix = 'Hai';
  static const homeLevel = 'Level';
  static const homeStreakDays = 'hari beruntun';
  static const streakRoadmapOpen = 'Lihat roadmap hadiah streak';

  // Roadmap streak dari ikon api Home (spec.md §15 T-05).
  static const streakRoadmapTitle = 'Roadmap Streak';
  static const streakRoadmapSubtitle = 'Jadwal pasti hadiah hari 1–30';
  static const streakRoadmapReached = 'Tercapai';
  static const streakRoadmapNext = 'Berikutnya';
  static const streakRoadmapLocked = 'Terkunci';
  static const streakRoadmapDay = 'Hari';
  static const streakRoadmapCurrent = 'Streak kamu sekarang: ';
  static const streakRoadmapCurrentSuffix = ' hari';
  static const streakRoadmapFooter =
      'Setelah hari 30 hadiah streak selesai — Mystery Chest dan badge '
      'masih terus menantimu.';
  static const homeImpactCompact = 'plastik dihindari';
  static const homeLogAction = 'Catat Aksi';
  static const reefStageNames = {
    'tunas': 'Tunas Karang',
    'tumbuh': 'Karang Tumbuh',
    'subur': 'Terumbu Subur',
    'ekosistem': 'Ekosistem Laut',
  };

  // Catat Aksi (spec.md §6.1 layar 4).
  static const logActionTitle = 'Aksi apa yang baru kamu lakukan?';
  static const logActionSubtitle =
      'Satu centang kecil = satu langkah nyata untuk laut.';
  static const actionLabels = {
    'tumbler': 'Bawa Tumbler',
    'tote': 'Bawa Tas Belanja',
    'no_straw': 'Tolak Sedotan',
    'own_container': 'Bawa Wadah Makan',
    'refill': 'Isi Ulang Minuman',
    'no_cutlery': 'Tolak Alat Makan Plastik',
  };
  static const logActionRecommended = 'Kebiasaan utamamu';
  static const logActionDoneToday = 'Selesai hari ini';
  static const logActionAlreadyLogged =
      'Aksi ini sudah tercatat hari ini. Satu centang per hari sudah cukup!';
  static const logActionAllDone =
      'Semua aksi tercatat hari ini. Karangmu tumbuh — sampai jumpa besok!';
  static const logActionCancel = 'Batalkan aksi terakhir hari ini';
  static const logActionCancelDone = 'Aksi terakhir dibatalkan.';
  static const logActionCancelGone =
      'Aksi terakhir tidak lagi bisa dibatalkan.';
  static const logActionPhoto = 'Lampirkan foto bukti (simulasi)';
  static const logActionPhotoNote =
      'Foto hanya simulasi prototipe, tidak memakai kamera.';
  static const logActionSubmit = 'Simpan aksi';

  // Win-State #2: animasi setelah aksi dicatat (spec.md §3.3).
  static String winActionXp(int xp) => xp > 0 ? '+$xp XP' : 'Aksi tercatat';
  static const winActionImpactLabel = 'plastik dihindari aksi ini';
  static const winActionStreakLabel = 'hari beruntun';
  static const winActionFreezeNote =
      'Streak terselamatkan oleh streak freeze. Hebat, kamu konsisten!';
  static const winActionLevelUp = 'Naik level! Sekarang Level ';
  static String winActionBadgeNew(String name) => 'Badge "$name" terbuka!';
  static const winActionPerfectDay =
      'Hari Sempurna! Semua 6 jenis aksi tercatat — bonus +10 XP.';
  static const winActionCta = 'Lihat terumbuku';
  static const winActionClose = 'Tutup';

  static const badgeNames = {
    'penyelam_baru': 'Penyelam Baru',
    'streak_3': 'Konsisten 3 Hari',
    'streak_7': 'Konsisten 7 Hari',
    'streak_30': 'Konsisten 30 Hari',
    'penyelam_handal': 'Penyelam Handal',
    'stage_tumbuh': 'Karang Tumbuh',
    'stage_subur': 'Terumbu Subur',
    'stage_ekosistem': 'Ekosistem Laut',
  };

  // Banner reward global (spec.md §15 T-02).
  static const rewardBannerTitle = 'Kamu mendapatkan';
  static const rewardBannerClose = 'Tutup hadiah';
  static const rewardBannerOpen = 'Lihat hadiahnya';
  static const rewardBannerNew = 'NEW';
  static const rewardBannerFreeze = 'Streak freeze';
  static String rewardBannerXp(int amount) => 'bonus $amount XP';
  static String rewardBannerBadge(String name) => 'Badge "$name"';

  // Win-State #1: terumbu pertama lahir (spec.md §3.3).
  static const winReefBornTitle = 'Terumbu pertamamu lahir!';
  static const winReefBornBody =
      'Mulai sekarang, setiap aksi bebas plastik akan menumbuhkannya.';
  static const winReefBornCta = 'Ayo mulai';

  // Quest harian & Mystery Chest (spec.md §6.1 layar 5).
  static const questTitle = 'Misi Harian';
  static const questDailyLoading = 'Misi harian hari ini';
  static const questDailyReward = 'Hadiah selesai: +15 XP';
  static const questCompleted = 'Selesai! Hadiah XP sudah masuk.';
  static const questProgressFormat = 'progress hari ini';
  // T-07 (spec §15): syarat chest seragam tiap hari, tanpa rotasi varian.
  static const questDailyToday = 'Catat 2 aksi bebas plastik hari ini';
  static const questWeeklyTitle = 'Target Mingguan';
  static const questWeeklyBody = 'Kumpulkan 12 aksi minggu ini.';
  static const questWeeklyDone =
      'Target mingguan tercapai! Spesies baru menantimu di Koleksi.';
  static const chestOpen = 'Buka Mystery Chest';
  static const chestLockedHint =
      'Selesaikan misi harian dulu untuk membuka chest hari ini.';
  static const chestOpenedToday =
      'Chest hari ini sudah dibuka. Sampai jumpa besok!';
  static const chestRewardTitle = 'Isi chest untukmu:';
  static const chestRewardXp = 'bonus XP dari laut.';
  static const chestRewardFreeze =
      'Streak freeze! Satu hari terlewat tidak akan memutus streak.';
  static const chestRewardAccessoryBase =
      'Aksesoris baru untuk hewan temanimu: ';
  static const chestRewardAccessoryColor =
      'Warna baru untuk aksesoris yang sudah terbuka: ';
  static const chestRatesTitle = 'Peluang isi Mystery Chest';
  static const chestTapToOpen = 'Ketuk chest untuk membuka';
  static const chestTapToSkip = 'Ketuk untuk lewati animasi';
  static const chestRatesNote =
      'Hadiah aksesoris hanya keluar bila masih ada yang belum terkumpul; '
      'saat penuh, slot-nya jatuh ke spin warna atau bonus 25 XP.';
  static const chestRateXp = 'Bonus XP 10';
  static const chestRateFreeze = 'Streak Freeze';
  static const chestRateAccessoryBase = 'Aksesoris baru (base + warna)';
  static const chestRateAccessoryColor = 'Warna aksesoris baru';
  static const companionFromStreak = 'streak';
  static const companionFromChest = 'Mystery Chest';

  // Layar Dampak (spec.md §6.1 layar 7).
  static const impactTitle = 'Dampak Nyata Aksimu';
  static const impactTotalLabel = 'total plastik dihindari';
  static const impactWeekLabel = '7 hari terakhir (gram)';
  static const impactNoData =
      'Belum ada aksi tercatat. Satu aksi pun sudah berarti.';
  static const impactNoDataHint =
      'Catat aksi pertamamu lewat tombol "Catat Aksi" di halaman Rumah, '
      'lalu grafik ini akan mengisi otomatis.';
  static const impactShare = 'Bagikan kartu dampak';
  static const impactFactTitle = 'Fakta laut untukmu';
  static const impactFactSourcePrefix = 'Sumber: ';
  static const impactShareMock =
      'Kartu dampak (simulasi prototipe) siap dibagikan.';

  // Komunitas (spec.md §6.1 layar 9, mock §7.4).
  static const communityTitle = 'Komunitas';
  static const communityNationalLabel = 'Plastik dihindari bersama (mock)';
  static const communityLeaderboard = 'Peringkat Teman Kampus';
  static const communityTeams = 'Tim Karang';
  static const communityChallenges = 'Tantangan Bersama';
  static const communityChallengeBody =
      'Kumpulkan 500 aksi se-kampus minggu ini untuk membuka spesies musiman.';
  static const communityRewardsLink = 'Lihat Hadiah';
  static const communityYouBadge = 'Kamu';
  static const communityMembersLabel = 'Anggota';

  // Kunjungan profil orang lain (spec.md §15 T-17) — semuanya data mock.
  static const visitTitle = 'Kunjungan Terumbu';
  static const visitOpenLabel = 'Kunjungi terumbu ';
  static const visitMockNote =
      'Profil dan terumbu di halaman ini data contoh. Tidak ada akun '
      'sungguhan di baliknya.';
  static const visitReefLabel = 'Terumbu';
  static const visitCompanionsTitle = 'Hewan & aksesoris terpasang';
  static const visitBadgesTitle = 'Badge';
  static const visitNoBadges = 'Belum ada badge';
  static const visitNoCompanions = 'Belum punya hewan pendamping';
  static const visitNoAccessory = 'Tanpa aksesoris';

  // Hadiah (spec.md §6.1 layar 10, mock).
  static const rewardsTitle = 'Hadiah';
  static const rewardsRedeem = 'Tukar';
  static const rewardsQuotaLabel = 'kuota tersisa';
  static const rewardsRedeemMock =
      'Penukaran voucher hanya simulasi prototipe.';

  // Koleksi (spec.md §6.1 layar 8).
  static const collectionTitle = 'Koleksi';
  static const collectionSpecies = 'Spesies Karang';
  static const collectionBadges = 'Badge';
  static const collectionLocked = 'Terkunci';
  static const collectionSpeciesHint = 'Terbuka pada ';
  static const collectionSpeciesHintSuffix = ' aksi';
  static const collectionCompanions = 'Hewan Pendamping';
  // T-12 (spec §15): badge bisa dipakai maks 3 dan tampil di header Profil.
  static const collectionBadgeHint =
      'Ketuk badge untuk memakainya di header Profil (maksimal 3 aktif).';
  static const collectionBadgeLimit =
      'Badge aktif sudah 3. Lepas satu dulu untuk ganti.';
  static const companionLockedHint = 'Hadiah streak hari ';
  // T-10 (spec §15): kartu dikelompokkan per base; warna dipilih lewat popup.
  static const companionCollectedSuffix =
      'base aksesoris terkumpul · ketuk untuk ganti warna';
  static const companionColorPopupHint =
      'Warna redup dengan gembok belum terkumpul. '
      'Ketuk warna terang untuk memakainya.';
  static const companionMakeAvatar = 'Jadikan avatar';
  static const companionAvatarActive = 'Dipakai sebagai avatar';
  // T-13 (spec §15): nama hewan bisa diganti dari Koleksi.
  static const companionRename = 'Ganti nama hewan';
  static const companionRenameTitle = 'Nama hewan ini';
  static const companionRenameSave = 'Simpan nama';
  static const companionRenameCancel = 'Batal';

  // Profil & Pengaturan + Demo Mode (spec.md §6.1 layar 11, §8).
  static const profileScreenTitle = 'Profil & Pengaturan';
  static const profileTitleLabel = 'Gelar';
  static const profileCompanionLabel = 'Pendamping: ';
  static const profileNotifications = 'Notifikasi pengingat (UI saja)';
  static const profileQualityTitle = 'Kualitas efek';
  static const profileQualityFull = 'Penuh';
  static const profileQualityHemat = 'Hemat';
  static const profileQualityMinimal = 'Minimal';
  static const profileQualityHint =
      'Hemat memakai cahaya alternatif dan separuh gelembung; '
      'Minimal membekukan terumbu.';
  static const profileQualityMotionOff =
      'Animasi sistem dimatikan, jadi terumbu tampil Minimal.';
  static const profileCollectionLink = 'Buka Koleksi';
  static const profileRewardsLink = 'Buka Hadiah';
  static const demoModeTitle = 'Demo Mode';
  static const demoModeSubtitle =
      'Untuk presentasi: geser waktu dan isi data contoh.';
  static const demoAdvance1 = 'Maju 1 hari';
  static const demoAdvance7 = 'Maju 7 hari';
  static const demoBack1 = 'Mundur 1 hari';
  static const demoBack7 = 'Mundur 7 hari';
  static const demoSampleData = 'Isi data contoh 2 minggu';
  static const demoReset = 'Reset semua data';
  static const demoResetConfirmTitle = 'Reset semua data?';
  static const demoResetConfirmBody =
      'Progres, log aksi, badge, quest, koleksi, dan profil akan dihapus '
      'permanen. Offset Demo Mode ikut hilang dan tanggal kembali ke hari '
      'asli. Tindakan ini tidak bisa dibatalkan.';
  static const demoResetConfirmYes = 'Ya, reset semua';
  static const demoResetConfirmNo = 'Batal';
  static const demoOffsetLabel = 'Offset waktu saat ini: ';
  static const demoOffsetDays = ' hari';

  // Mini-game "Pilah Cepat" (spec.md §6.1 layar 6).
  static const miniGameTitle = 'Pilah Cepat';
  static const miniGamePrompt =
      'Termasuk sekali pakai atau bisa dipakai ulang?';
  static const miniGameOnce = 'Sekali Pakai';
  static const miniGameReuse = 'Bisa Dipakai Ulang';
  static const miniGameScore = 'Skor: ';
  static String miniGameScoreText(int score) =>
      '$miniGameScore$score/${GameRules.miniGameDeckSize}';
  static String miniGameRewardNote(int xp) =>
      'Benar semua? $xp XP menanti. Mini-game ini simulasi ringan '
      'berbasis pengetahuan, bukan aksi nyata.';
  static const miniGameClaim = 'Ambil XP';

  // T-14 (spec §15): sekali sehari, soal baru tiap hari.
  static const miniGameLockedTitle = 'Sudah dimainkan hari ini';
  static String miniGameLockedBody(int best) =>
      'Kembali besok untuk soal baru. Hasil terbaikmu hari ini: '
      '$best/${GameRules.miniGameDeckSize}.';
  static const miniGameBack = 'Kembali';

  // Event musiman (spec.md §6.1, CD6).
  static const eventTitle = 'Event Musiman';
  static const eventBody =
      'Spesies musiman "Karang Bulan" terbuka untuk aksi di akhir pekan '
      'ini. (Simulasi prototipe)';
  static const eventCta = 'Main Pilah Cepat untuk info';

  // Tentang Desain Octalysis (spec.md §6.1 layar 12, opsional).
  static const octalysisTitle = 'Tentang Desain Octalysis';
  static const octalysisIntro =
      'Delapan motivasi dasar (Core Drives) yang dipakai aplikasi ini, '
      'skala 0-10: target desain tim dibandingkan dengan penilaian '
      'capaian saat ini.';
  static const octalysisLegendTarget = 'Target desain';
  static const octalysisLegendAchieved = 'Penilaian tim';
}
