import 'dart:math' as math;

import '../constants/app_strings.dart';
import '../constants/game_rules.dart';
import '../constants/impact_constants.dart';
import '../../data/models/action_log.dart';
import '../../data/models/collection.dart';
import '../../data/models/progress.dart';
import '../../data/models/quest.dart';
import 'clock.dart';
import 'streak_rewards.dart';

/// Fungsi murni logika game — terpisah dari UI agar mudah diuji
/// (agent.md §4). Tahap terumbu dihitung dari total aksi (spec.md §7.2).
///
/// CD2 + CD4: progres terumbu adalah feedback pencapaian milik pribadi.
ReefStage reefStageFor(int totalActions) {
  var stage = ReefStage.tunas;
  for (final candidate in ReefStage.values) {
    if (totalActions >= candidate.minActions) stage = candidate;
  }
  return stage;
}

/// Jumlah aksi menuju tahap terumbu berikutnya; null jika sudah maksimum.
int? actionsUntilNextReefStage(int totalActions) {
  final current = reefStageFor(totalActions);
  final nextIndex = ReefStage.values.indexOf(current) + 1;
  if (nextIndex >= ReefStage.values.length) return null;
  return ReefStage.values[nextIndex].minActions - totalActions;
}

/// Proporsi pertumbuhan (0..1) di dalam tahap terumbu saat ini.
///
/// Unit B: tiap aksi memperbesar karang sedikit meski belum berganti tahap.
/// Tahap maksimum (Ekosistem) memakai rentang imajiner 20 aksi terakhir.
double reefGrowthFraction(int totalActions) {
  final stages = ReefStage.values;
  final stage = reefStageFor(totalActions);
  final index = stages.indexOf(stage);
  final lo = stage.minActions;
  final hi = index + 1 < stages.length ? stages[index + 1].minActions : lo + 20;
  return ((totalActions - lo + 1) / (hi - lo)).clamp(0.0, 1.0);
}

/// Kesehatan karang yang tampil pada [today] (spec.md §7.2 "karang memudar").
///
/// CD8: memudar linear -25/hari mulai hari ke-4 tanpa aksi, bisa pulih
/// penuh dengan 1 aksi — tidak pernah ada hukuman permanen.
int reefHealthOn({required DateTime? lastActionDate, required DateTime today}) {
  if (lastActionDate == null) return GameRules.maxReefHealth;
  final idleDays = Clock.daysBetween(lastActionDate, today);
  if (idleDays <= GameRules.idleDaysBeforeFading) {
    return GameRules.maxReefHealth;
  }
  final dropped =
      (idleDays - GameRules.idleDaysBeforeFading) * GameRules.healthDropPerDay;
  return math.max(GameRules.minReefHealth, GameRules.maxReefHealth - dropped);
}

/// Hasil satu aksi yang dicatat, dihitung oleh [applyAction].
class ActionOutcome {
  const ActionOutcome({
    required this.progress,
    required this.xpGained,
    required this.grams,
    required this.leveledUp,
    required this.firstAction,
    required this.freezeUsed,
    this.perfectDay = false,
    this.stageUp,
    this.streakMilestone,
    this.streakGrant = const StreakGrant(),
  });

  final Progress progress;
  final int xpGained;
  final double grams;
  final bool leveledUp;

  /// Win-State #2: aksi pertama pengguna (badge "Penyelam Baru").
  final bool firstAction;

  /// Freeze dipakai untuk menyelamatkan streak dari 1 hari terlewat.
  final bool freezeUsed;

  /// Win-State #5b: keenam jenis aksi tercatat hari ini (+10 XP).
  final bool perfectDay;

  /// Tahap terumbu baru jika tahap naik karena aksi ini (Win-State #3).
  final ReefStage? stageUp;

  /// 3/7/30 bila streak menyentuh penanda Win-State #3.
  final int? streakMilestone;

  /// Hadiah hewan/aksesoris streak hari ini sesuai jadwal pasti
  /// (spec §15 T-04); kosong bila streak tak naik atau hari itu tanpa
  /// entri jadwal.
  final StreakGrant streakGrant;

  /// Badge yang lahir dari aksi ini (Win-State #2/#3) — dipakai Collection
  /// maupun banner reward T-02 agar daftarnya tidak ditulis dua kali.
  /// T-12 (spec §15): streak yang menyentuh hari 30 sekaligus memberi badge
  /// endgame "Penyelam Handal"; streak hanya naik 1 per hari, jadi momen
  /// ini terjadi tepat sekali per capaian 30 hari.
  List<String> get addedBadges => [
    if (firstAction) 'penyelam_baru',
    if (streakMilestone != null) 'streak_$streakMilestone',
    if (streakMilestone == 30) 'penyelam_handal',
    if (stageUp != null) 'stage_${stageUp!.name}',
  ];
}

/// Hasil penambahan XP bonus (mis. dari Daily Quest) ke progress.
class XpOutcome {
  const XpOutcome({
    required this.progress,
    required this.leveledUp,
    required this.xpGranted,
  });

  final Progress progress;
  final bool leveledUp;
  final int xpGranted;
}

/// Menambahkan [amount] XP dengan kenaikan level berantai (spec.md §7.2).
XpOutcome applyXp(Progress progress, int amount) {
  var xp = progress.xp + amount;
  var level = progress.level;
  while (xp >= GameRules.xpNeededForLevel(level)) {
    xp -= GameRules.xpNeededForLevel(level);
    level += 1;
  }
  return XpOutcome(
    progress: progress.copyWith(xp: xp, level: level),
    leveledUp: level > progress.level,
    xpGranted: amount,
  );
}

/// XP total lintas level: seluruh ambang level yang sudah dilewati + xp
/// saat ini. [Progress.xp] sendiri hanya sisa di dalam level (angka yang
/// dipakai bar Home), jadi tidak cocok untuk membandingkan pengguna.
int totalXp(Progress progress) {
  var total = progress.xp;
  for (var level = 1; level < progress.level; level++) {
    total += GameRules.xpNeededForLevel(level);
  }
  return total;
}

/// Level untuk sejumlah [xp] XP kumulatif, memakai ambang yang sama dengan
/// [applyXp]. Dipakai layar kunjungan (spec.md §15 T-17) supaya level orang
/// mock dihitung dari XP mock-nya, bukan angka karangan terpisah.
/// CD2: satu aturan pencapaian untuk semua orang yang tampil di aplikasi.
int levelFromTotalXp(int xp) {
  var remaining = xp;
  var level = 1;
  while (remaining >= GameRules.xpNeededForLevel(level)) {
    remaining -= GameRules.xpNeededForLevel(level);
    level += 1;
  }
  return level;
}

/// Daily Quest statis untuk hari [day] (spec.md §15 T-07): syarat buka
/// chest seragam tiap hari — "catat minimal 2 aksi hari ini". Varian
/// rotasi "coba 2 jenis baru" dihapus karena ada hari yang mustahil.
Quest dailyQuestFor(DateTime day) {
  final date = Clock.dateOnly(day);
  return Quest(
    id: 'daily-${date.year}-${date.month}-${date.day}',
    title: AppStrings.questDailyToday,
    targetCount: GameRules.dailyQuestCountTarget,
    date: date,
    rewardXp: GameRules.dailyQuestRewardXp,
  );
}

/// ID jenis aksi yang sudah dicatat pada hari [day] (spec.md §7.2 Unit A:
/// 1 aksi per jenis per hari). Status dihitung dari log, bukan disimpan.
Set<String> loggedTypeIdsOnDay(List<ActionLog> logs, DateTime day) => {
  for (final log in logs)
    if (Clock.dateOnly(log.timestamp) == Clock.dateOnly(day)) log.actionType,
};

/// Spesies yang sudah terbuka berdasarkan total aksi (spec.md §7.2
/// Win-State #5). CD4: koleksi milik pengguna, terbuka bertahap.
List<T> unlockedFrom<T extends SpeciesThreshold>(
  List<T> all,
  int totalActions,
) => all.where((s) => totalActions >= s.minActions).toList(growable: false);

/// Abstraksi kecil agar helper koleksi tidak bergantung tipe mock.
abstract interface class SpeciesThreshold {
  int get minActions;
}

/// Gelar pengguna (spec.md §3.5 status). CD2: gelar mengikuti prestasi.
String userTitle({required int level, required Set<String> badges}) {
  if (level >= 10) return 'Penjaga Karang';
  if (badges.contains('penyelam_baru')) return 'Penyelam Baru';
  return 'Calon Penyelam';
}

/// Hasil penerapan satu aksi ke [progress] pada hari [today], dengan
/// [typesCompletedToday] = jumlah jenis aksi berbeda yang tercatat hari
/// ini termasuk [type] (pemanggil menjamin 1×/jenis/hari, spec.md §7.2).
///
/// Semua aturan dari spec.md §7.2: Hari Sempurna, streak + freeze,
/// pemulihan kesehatan karang, dan level-up berantai.
ActionOutcome applyAction({
  required Progress progress,
  required ActionType type,
  required DateTime today,
  required int typesCompletedToday,
  Collection collection = const Collection(),
}) {
  // CD2 + CD7: Hari Sempurna — keenam jenis aksi tercatat dalam sehari.
  final perfectDay = typesCompletedToday >= ActionType.values.length;
  final xpGained = type.xp + (perfectDay ? GameRules.perfectDayBonusXp : 0);

  var xp = progress.xp + xpGained;
  var level = progress.level;
  while (xp >= GameRules.xpNeededForLevel(level)) {
    xp -= GameRules.xpNeededForLevel(level);
    level += 1;
  }

  var streak = progress.streak;
  var freezes = progress.freezes;
  var freezeUsed = false;
  final gap = progress.lastActionDate == null
      ? null
      : Clock.daysBetween(progress.lastActionDate!, today);
  if (gap == null || gap >= 2) {
    if (gap == 2 && freezes > 0) {
      freezes -= 1;
      freezeUsed = true;
      streak += 1;
    } else {
      streak = 1;
    }
  } else if (gap == 1) {
    streak += 1;
  } // gap == 0: hari yang sama, streak tidak bertambah.

  final oldStage = reefStageFor(progress.totalActions);
  final newStage = reefStageFor(progress.totalActions + 1);

  final next = Progress(
    xp: xp,
    level: level,
    streak: streak,
    longestStreak: math.max(progress.longestStreak, streak),
    lastActionDate: today,
    freezes: freezes,
    // CD8: 1 aksi memulihkan karang penuh.
    reefHealth: GameRules.maxReefHealth,
    totalActions: progress.totalActions + 1,
  );

  // Hadiah streak (jadwal pasti T-04) hanya saat streak benar-benar naik
  // ke hari berikutnya; pemanggil replay log memakai hanya [progress].
  final streakWentUp = streak > progress.streak;
  final grant = streakWentUp
      ? streakRewardForDay(streak, collection: collection)
      : const StreakGrant();

  const milestones = [3, 7, 30];
  return ActionOutcome(
    progress: next,
    xpGained: xpGained,
    perfectDay: perfectDay,
    grams: ImpactConstants.gramsFor(type.id),
    leveledUp: level > progress.level,
    firstAction: progress.totalActions == 0,
    freezeUsed: freezeUsed,
    stageUp: newStage == oldStage ? null : newStage,
    streakMilestone: milestones.contains(streak) && streakWentUp
        ? streak
        : null,
    streakGrant: grant,
  );
}

/// R-10 (spec.md §14.2): ActionLog adalah sumber kebenaran. Progres lengkap
/// (XP, level, streak, totalActions) diturunkan ulang dengan me-replay log
/// secara kronologis memakai [applyAction] — pola yang sama dengan
/// _progressFromLogs pada quest. [freezes] dan [reefHealth] tidak lahir dari
/// log (hadiah chest / decay), jadi dipasok dari state tersimpan.
Progress progressFromLogs(
  List<ActionLog> logs, {
  int freezes = 0,
  int reefHealth = 100,
}) {
  final sorted = [...logs]..sort((a, b) => a.timestamp.compareTo(b.timestamp));
  var progress = Progress(freezes: freezes, reefHealth: reefHealth);
  final seenTypeIdsByDay = <DateTime, Set<String>>{};
  for (final log in sorted) {
    final type = ActionType.fromId(log.actionType);
    if (type == null) continue;
    final day = Clock.dateOnly(log.timestamp);
    final seen = seenTypeIdsByDay.putIfAbsent(day, () => <String>{});
    seen.add(type.id);
    progress = applyAction(
      progress: progress,
      type: type,
      today: day,
      typesCompletedToday: seen.length,
    ).progress;
  }
  return progress;
}
