import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/action_log.dart';
import '../data/models/app_settings.dart';
import '../data/models/collection.dart';
import '../data/models/progress.dart';
import '../data/models/quest.dart';
import '../data/models/user_profile.dart';
import '../data/mock/mock_data.dart';
import '../data/repositories/local_storage_repository.dart';
import '../shared/widgets/reward_banner.dart';
import 'constants/game_rules.dart';
import 'utils/chest.dart';
import 'utils/clock.dart';
import 'utils/game_logic.dart';
import 'utils/sound.dart';
import 'utils/streak_rewards.dart';

/// Wiring dependensi utama (agent.md §4 arsitektur).

final storageRepositoryProvider = Provider<LocalStorageRepository>(
  (ref) => throw UnimplementedError('di-override di main()'),
);

class SettingsNotifier extends Notifier<AppSettings> {
  SettingsNotifier(this._repository, this._initial);

  final LocalStorageRepository _repository;
  final AppSettings _initial;

  @override
  AppSettings build() => _initial;

  Future<void> update(AppSettings next) async {
    state = next;
    await _repository.saveSettings(next);
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(
  () => throw UnimplementedError('di-override di main()'),
);

/// Satu-satunya sumber waktu untuk logika game (agent.md §2.4).
/// CD8: offset Demo Mode membuat memudar/streak bisa didemokan.
final clockProvider = Provider<Clock>(
  (ref) =>
      Clock(offsetDays: ref.watch(settingsProvider).simulatedDateOffsetDays),
);

class ProfileNotifier extends Notifier<UserProfile?> {
  ProfileNotifier(this._repository, this._initial);

  final LocalStorageRepository _repository;
  final UserProfile? _initial;

  /// Sisa satu kali: Home menampilkan Win-State "terumbu lahir" setelah
  /// onboarding selesai (spec.md §3.3 Win-State #1).
  bool winStatePending = false;

  @override
  UserProfile? build() => _initial;

  Future<void> completeOnboarding(UserProfile profile) async {
    state = profile;
    winStatePending = true;
    await _repository.saveProfile(profile);
  }

  void consumeWinState() => winStatePending = false;

  Future<void> save(UserProfile profile) async {
    state = profile;
    await _repository.saveProfile(profile);
  }

  Future<void> clear() async {
    state = null;
    await _repository.removeProfile();
  }
}

final profileProvider = NotifierProvider<ProfileNotifier, UserProfile?>(
  () => throw UnimplementedError('di-override di main()'),
);

/// Keadaan sebelum aksi terakhir, supaya "Batalkan" bisa mengembalikan
/// XP/level/streak/totalActions secara persis (spec.md §7.2 Unit A).
class LastActionSnapshot {
  const LastActionSnapshot({
    required this.logId,
    required this.progress,
    required this.badges,
    this.rewards = const [],
  });

  factory LastActionSnapshot.fromJson(Map<String, dynamic> json) =>
      LastActionSnapshot(
        logId: json['logId'] is String ? json['logId'] as String : '',
        progress: json['progress'] is Map<String, dynamic>
            ? Progress.fromJson(json['progress'] as Map<String, dynamic>)
            : const Progress(),
        badges: json['badges'] is List
            ? (json['badges'] as List).whereType<String>().toList()
            : const [],
        rewards: json['rewards'] is List
            ? (json['rewards'] as List).whereType<String>().toList()
            : const [],
      );

  final String logId;
  final Progress progress;
  final List<String> badges;

  /// Hadiah streak yang diberikan aksi ini: `animal:udang` atau key
  /// aksesoris `udang:0:kuning`; ditarik lagi saat aksi dibatalkan.
  final List<String> rewards;

  Map<String, dynamic> toJson() => {
    'logId': logId,
    'progress': progress.toJson(),
    'badges': badges,
    'rewards': rewards,
  };
}

class ProgressNotifier extends Notifier<Progress> {
  ProgressNotifier(this._repository, this._initial, [this._snapshot]);

  final LocalStorageRepository _repository;
  final Progress _initial;

  LastActionSnapshot? _snapshot;

  /// Snapshot aksi terakhir; dibaca GameOrchestrator untuk menarik kembali
  /// pengumuman banner saat aksi dibatalkan (spec §15 T-02).
  LastActionSnapshot? get pendingSnapshot => _snapshot;

  @override
  Progress build() => _initial;

  /// Tombol "Batalkan" aktif hanya untuk log terakhir hari ini (spec §7.2
  /// Unit A, poin 10). Hadiah quest yang sudah dikumpulkan tidak ditarik.
  bool get canCancelLastAction {
    final snapshot = _snapshot;
    if (snapshot == null || snapshot.logId.isEmpty) return false;
    final today = ref.read(clockProvider).today;
    final todayLogs = ref
        .read(actionLogsProvider)
        .where((l) => Clock.dateOnly(l.timestamp) == today)
        .toList();
    if (todayLogs.isEmpty) return false;
    final target = todayLogs.where((l) => l.id == snapshot.logId).firstOrNull;
    if (target == null) return false;
    final last = todayLogs.reduce(
      (a, b) => a.timestamp.isAfter(b.timestamp) ? a : b,
    );
    return last.id == target.id;
  }

  Future<void> save(Progress progress) async {
    state = progress;
    await _repository.saveProgress(progress);
  }

  /// CD8: karang memudar mengikuti hari tanpa aksi; dihitung ulang saat
  /// aplikasi dibuka atau Demo Mode menggeser tanggal.
  Future<void> applyDecay(DateTime today) async {
    final health = reefHealthOn(
      lastActionDate: state.lastActionDate,
      today: today,
    );
    if (health != state.reefHealth) {
      await save(state.copyWith(reefHealth: health));
    }
  }

  /// Mencatat satu aksi bebas plastik (spec.md §6.1 layar 4).
  /// Mengembalikan [ActionOutcome] untuk animasi Win-State, atau null jika
  /// jenis ini sudah dicatat hari ini (1×/jenis/hari, spec.md §7.2 Unit A).
  Future<ActionOutcome?> logAction(ActionType type) async {
    final clock = ref.read(clockProvider);
    final today = clock.today;
    final loggedTypes = loggedTypeIdsOnDay(ref.read(actionLogsProvider), today);
    if (loggedTypes.contains(type.id)) return null;

    final progressBefore = state;
    final collectionBefore = ref.read(collectionProvider);
    final outcome = applyAction(
      progress: state,
      type: type,
      today: today,
      typesCompletedToday: loggedTypes.length + 1,
      collection: collectionBefore,
    );

    final log = ActionLog(
      id: 'log-${clock.now.microsecondsSinceEpoch}',
      actionType: type.id,
      timestamp: clock.now,
      xpGained: outcome.xpGained,
      plasticGrams: outcome.grams,
    );
    final addedBadges = outcome.addedBadges;
    final grant = outcome.streakGrant;
    _snapshot = LastActionSnapshot(
      logId: log.id,
      progress: progressBefore,
      badges: addedBadges,
      rewards: [
        if (grant.animalId != null) 'animal:${grant.animalId}',
        if (grant.accessoryKey != null) grant.accessoryKey!,
      ],
    );
    await _repository.saveActionSnapshot(_snapshot!.toJson());

    await save(outcome.progress);
    await ref.read(actionLogsProvider.notifier).add(log);

    final collection = ref.read(collectionProvider.notifier);
    for (final id in addedBadges) {
      await collection.addBadge(id);
    }
    await collection.addStreakGrant(grant);

    // R-09 (spec §14.2): sinkronisasi quest harian dipindah ke
    // GameOrchestrator — Notifier tidak lagi mengubah Notifier lain.
    return outcome;
  }

  /// Membatalkan aksi terakhir hari ini (spec.md §7.2 Unit A): memulihkan
  /// snapshot progres, menghapus log, dan menarik badge. Penyegaran quest
  /// dilakukan GameOrchestrator setelah panggilan ini (R-09).
  Future<bool> cancelLastAction() async {
    if (!canCancelLastAction) return false;
    final snapshot = _snapshot!;
    await save(snapshot.progress);
    await ref.read(actionLogsProvider.notifier).remove(snapshot.logId);
    final collection = ref.read(collectionProvider.notifier);
    for (final id in snapshot.badges) {
      await collection.removeBadge(id);
    }
    for (final entry in snapshot.rewards) {
      await collection.removeStreakReward(entry);
    }
    _snapshot = null;
    await _repository.clearActionSnapshot();
    return true;
  }

  /// XP bonus dari luar aksi (hadiah quest). Level-up berantai berlaku sama.
  Future<XpOutcome> addBonusXp(int amount) async {
    final outcome = applyXp(state, amount);
    await save(outcome.progress);
    return outcome;
  }

  /// Menambah streak freeze dari Mystery Chest, dibatasi maks 2 (spec §7.2).
  Future<void> addFreeze(int amount) async {
    final total = math.min(GameRules.maxFreezes, state.freezes + amount);
    await save(state.copyWith(freezes: total));
  }

  /// Demo Mode "isi data contoh" (spec.md §8): riwayat 2 minggu, 2 aksi/hari.
  Future<void> loadSampleData() async {
    final clock = ref.read(clockProvider);
    final today = clock.today;
    final logs = <ActionLog>[];
    var progress = const Progress();
    // Hadiah streak jadwal pasti (T-04): hasil demo selalu sama tanpa seed.
    final demoGrants = <StreakGrant>[];
    var demoCollection = const Collection();
    final types = [ActionType.tumbler, ActionType.noStraw];
    for (var back = 13; back >= 0; back--) {
      final day = today.subtract(Duration(days: back));
      for (var i = 0; i < types.length; i++) {
        final outcome = applyAction(
          progress: progress,
          type: types[i],
          today: day,
          typesCompletedToday: i + 1,
          collection: demoCollection,
        );
        progress = outcome.progress;
        if (!outcome.streakGrant.isEmpty) {
          demoGrants.add(outcome.streakGrant);
          demoCollection = outcome.streakGrant.applyTo(demoCollection);
        }
        logs.add(
          ActionLog(
            id: 'sample-${day.millisecondsSinceEpoch}-$i',
            actionType: types[i].id,
            timestamp: day.add(Duration(hours: 8 + i)),
            xpGained: outcome.xpGained,
            plasticGrams: outcome.grams,
          ),
        );
      }
    }
    await ref.read(actionLogsProvider.notifier).replaceAll(logs);
    _snapshot = null;
    await save(progress);
    final profile = ref.read(profileProvider);
    if (profile == null || !profile.onboardingDone) {
      await ref
          .read(profileProvider.notifier)
          .save(
            UserProfile(
              nickname: 'Rani',
              avatarId: 1,
              focusHabit: ActionType.tumbler,
              onboardingDone: true,
              createdAt: today.subtract(const Duration(days: 14)),
            ),
          );
    }
    final badges = ref.read(collectionProvider.notifier);
    await badges.addBadge('penyelam_baru');
    for (final grant in demoGrants) {
      await badges.addStreakGrant(grant);
    }
  }

  /// Demo Mode "reset data" (spec.md §8): kosongkan penyimpanan & state.
  Future<void> resetAll() async {
    await _repository.clearAll();
    _snapshot = null;
    await save(const Progress());
    await ref.read(actionLogsProvider.notifier).replaceAll(const []);
    await ref.read(questsProvider.notifier).replaceAll(const []);
    await ref.read(collectionProvider.notifier).replaceAll();
    await ref.read(profileProvider.notifier).clear();
    await ref.read(settingsProvider.notifier).update(const AppSettings());
  }
}

final progressProvider = NotifierProvider<ProgressNotifier, Progress>(
  () => throw UnimplementedError('di-override di main()'),
);

class ActionLogsNotifier extends Notifier<List<ActionLog>> {
  ActionLogsNotifier(this._repository, this._initial);

  final LocalStorageRepository _repository;
  final List<ActionLog> _initial;

  @override
  List<ActionLog> build() => _initial;

  Future<void> add(ActionLog log) async {
    state = [...state, log];
    await _repository.saveActionLogs(state);
  }

  Future<void> replaceAll(List<ActionLog> logs) async {
    state = List.unmodifiable(logs);
    await _repository.saveActionLogs(state);
  }

  Future<void> remove(String id) async {
    state = state.where((log) => log.id != id).toList(growable: false);
    await _repository.saveActionLogs(state);
  }
}

final actionLogsProvider =
    NotifierProvider<ActionLogsNotifier, List<ActionLog>>(
      () => throw UnimplementedError('di-override di main()'),
    );

class CollectionNotifier extends Notifier<Collection> {
  CollectionNotifier(this._repository, this._initial);

  final LocalStorageRepository _repository;
  final Collection _initial;

  @override
  Collection build() => _initial;

  Future<void> addBadge(String badgeId) async {
    if (state.badges.contains(badgeId)) return;
    state = state.copyWith(badges: [...state.badges, badgeId]);
    await _repository.saveCollection(state);
  }

  Future<void> removeBadge(String badgeId) async {
    if (!state.badges.contains(badgeId)) return;
    state = state.copyWith(
      badges: state.badges.where((b) => b != badgeId).toList(),
      badgesEquipped: state.badgesEquipped.where((b) => b != badgeId).toList(),
    );
    await _repository.saveCollection(state);
  }

  /// Pasang/lepas badge untuk header Profil (spec §15 T-12). Menolak dan
  /// mengembalikan false bila badge belum dimiliki atau kuota
  /// [GameRules.maxEquippedBadges] sudah penuh.
  Future<bool> toggleBadgeEquip(String badgeId) async {
    if (!state.badges.contains(badgeId)) return false;
    if (state.badgesEquipped.contains(badgeId)) {
      state = state.copyWith(
        badgesEquipped: state.badgesEquipped
            .where((b) => b != badgeId)
            .toList(),
      );
    } else {
      if (state.badgesEquipped.length >= GameRules.maxEquippedBadges) {
        return false;
      }
      state = state.copyWith(
        badgesEquipped: [...state.badgesEquipped, badgeId],
      );
    }
    await _repository.saveCollection(state);
    return true;
  }

  /// Simpan hadiah streak hasil roll (idempoten terhadap duplikat).
  Future<void> addStreakGrant(StreakGrant grant) async {
    if (grant.isEmpty) return;
    final animals = grant.animalId == null
        ? state.animalsOwned
        : {...state.animalsOwned, grant.animalId!}.toList();
    final accessories = grant.accessoryKey == null
        ? state.accessoriesOwned
        : {...state.accessoriesOwned, grant.accessoryKey!}.toList();
    state = state.copyWith(
      animalsOwned: animals,
      accessoriesOwned: accessories,
    );
    await _repository.saveCollection(state);
  }

  /// Tarik kembali satu entri hadiah ([LastActionSnapshot.rewards]).
  Future<void> removeStreakReward(String entry) async {
    if (entry.startsWith('animal:')) {
      final id = entry.substring('animal:'.length);
      if (!state.animalsOwned.contains(id)) return;
      // T-13: nama kustom ikut hilang saat hewan ditarik kembali.
      final names = {...state.animalNames}..remove(id);
      state = state.copyWith(
        animalsOwned: state.animalsOwned.where((a) => a != id).toList(),
        animalNames: names,
      );
    } else {
      if (!state.accessoriesOwned.contains(entry)) return;
      state = state.copyWith(
        accessoriesOwned: state.accessoriesOwned
            .where((k) => k != entry)
            .toList(),
      );
    }
    await _repository.saveCollection(state);
  }

  /// Simpan hasil drop chest (base baru atau warna baru); otomatis terpasang
  /// bila slot visual hewan masih kosong.
  Future<void> addChestDrop(String key) async {
    if (state.accessoriesOwned.contains(key)) return;
    state = autoEquipGrant(
      state.copyWith(
        accessoriesOwned: {...state.accessoriesOwned, key}.toList(),
      ),
      key,
    );
    await _repository.saveCollection(state);
  }

  /// Pasang/lepas aksesoris dari layar koleksi; hanya key milik sendiri.
  Future<void> equip(String key) async {
    if (!state.accessoriesOwned.contains(key) || state.equipped.contains(key)) {
      return;
    }
    state = equipAccessory(state, key);
    await _repository.saveCollection(state);
  }

  Future<void> unequip(String key) async {
    if (!state.equipped.contains(key)) return;
    state = unequipAccessory(state, key);
    await _repository.saveCollection(state);
  }

  /// Ganti nama hewan dari layar Koleksi (spec §15 T-13). Nama kosong,
  /// hanya spasi, atau sama dengan nama bawaan menghapus entri kustom —
  /// hewan kembali ke nama bawaan.
  Future<void> renameAnimal(String animalId, String rawName) async {
    final name = rawName.trim();
    final names = {...state.animalNames};
    if (name.isEmpty || name == companionName(animalId)) {
      names.remove(animalId);
    } else {
      names[animalId] = name.length > GameRules.maxCompanionNameLength
          ? name.substring(0, GameRules.maxCompanionNameLength)
          : name;
    }
    state = state.copyWith(animalNames: names);
    await _repository.saveCollection(state);
  }

  Future<void> replaceAll() async {
    state = const Collection();
    await _repository.saveCollection(state);
  }
}

final collectionProvider = NotifierProvider<CollectionNotifier, Collection>(
  () => throw UnimplementedError('di-override di main()'),
);

class QuestsNotifier extends Notifier<List<Quest>> {
  QuestsNotifier(this._repository, this._initial);

  final LocalStorageRepository _repository;
  final List<Quest> _initial;

  @override
  List<Quest> build() => _initial;

  Future<void> replaceAll(List<Quest> quests) async {
    state = List.unmodifiable(quests);
    await _repository.saveQuests(state);
  }

  Quest? _findDaily(DateTime day) {
    final date = Clock.dateOnly(day);
    for (final quest in state) {
      if (quest.date == date && quest.id.startsWith('daily-')) return quest;
    }
    return null;
  }

  /// Progres hari [day] dihitung ulang dari log (bukan delta): jumlah
  /// aksi yang tercatat pada hari itu (spec.md §15 T-07, quest statis).
  int _progressFromLogs(DateTime day) {
    final logs = ref.read(actionLogsProvider);
    return logs
        .where((l) => Clock.dateOnly(l.timestamp) == Clock.dateOnly(day))
        .length;
  }

  /// Pastikan quest harian hari [day] ada, lalu sinkronkan progresnya
  /// dengan log hari ini. Mengembalikan quest yang baru selesai (Win-State
  /// #4), tetapi tidak membayar hadiahnya — pembayaran dilakukan pemanggil
  /// lewat GameOrchestrator (R-09, spec §14.2).
  Future<Quest?> refreshDailyQuest(DateTime day) async {
    final base = dailyQuestFor(day);
    final existing = _findDaily(day);
    final progress = math.min(base.targetCount, _progressFromLogs(day));
    final updated = (existing ?? base).copyWith(progress: progress);
    final nowCompleted = !updated.completed && progress >= base.targetCount;
    final quest = nowCompleted ? updated.copyWith(completed: true) : updated;
    state = [...state.where((q) => q.id != quest.id), quest];
    await _repository.saveQuests(state);
    return nowCompleted ? quest : null;
  }

  /// Membuka Mystery Chest hari [today]; null jika belum berhak. Hanya
  /// menandai chest terbuka — penerapan hadiah dilakukan GameOrchestrator
  /// (R-09, spec §14.2).
  Future<ChestReward?> openChest(DateTime today, {math.Random? rng}) async {
    final quest = _findDaily(today);
    final settings = ref.read(settingsProvider);
    if (!chestAvailable(
      dailyQuestCompleted: quest?.completed ?? false,
      lastChestDate: settings.lastChestDate,
      today: today,
    )) {
      return null;
    }
    final reward = pickChestReward(
      rng ?? math.Random(),
      collection: ref.read(collectionProvider),
    );
    await ref
        .read(settingsProvider.notifier)
        .update(settings.copyWith(lastChestDate: Clock.dateOnly(today)));
    return reward;
  }
}

final questsProvider = NotifierProvider<QuestsNotifier, List<Quest>>(
  () => throw UnimplementedError('di-override di main()'),
);

/// Controller orkestrasi satu arah (R-09, spec.md §14.2): alur yang menyentuh
/// beberapa Notifier (catat aksi, hadiah quest, hadiah chest) hidup di sini,
/// supaya tidak ada Notifier yang memanggil Notifier lain untuk mengubah
/// state. Notifier tetap milik domainnya masing-masing.
class GameOrchestrator {
  GameOrchestrator(this._ref);

  final Ref _ref;

  /// Alur lengkap "catat aksi" (CD2 + CD7): log + progres, sinkron quest,
  /// bayar hadiah quest bila baru selesai, umumkan hadiah lewat banner.
  Future<ActionOutcome?> recordAction(ActionType type) async {
    final outcome = await _ref.read(progressProvider.notifier).logAction(type);
    if (outcome == null) return null;
    await syncQuests(_ref.read(clockProvider).today);
    // T-02 (spec §15): hewan/aksesoris streak yang dulu tanpa pop-up dan
    // badge baru wajib muncul di banner global.
    final grant = outcome.streakGrant;
    final collection = _ref.read(collectionProvider);
    _show([
      if (grant.animalId != null)
        RewardBannerItems.animal(grant.animalId!, collection),
      if (grant.accessoryKey != null)
        RewardBannerItems.streakAccessory(grant.accessoryKey!),
      for (final badge in outcome.addedBadges) RewardBannerItems.badge(badge),
    ]);
    return outcome;
  }

  /// Alur "batalkan aksi": pulihkan progres, segarkan quest, lalu tarik
  /// pengumuman + penanda banner hadiah yang di-undo.
  Future<bool> cancelLastAction() async {
    final today = _ref.read(clockProvider).today;
    final snapshot = _ref.read(progressProvider.notifier).pendingSnapshot;
    final done = await _ref.read(progressProvider.notifier).cancelLastAction();
    if (done) {
      await syncQuests(today);
      _withdraw(snapshot);
    }
    return done;
  }

  /// Sinkronkan quest harian [today] dan bayar XP bila quest baru selesai
  /// (Win-State #4).
  Future<void> syncQuests(DateTime today) async {
    final completed = await _ref
        .read(questsProvider.notifier)
        .refreshDailyQuest(today);
    if (completed != null) {
      await _ref.read(progressProvider.notifier).addBonusXp(completed.rewardXp);
      // T-16 (spec §15): quest harian bersuara lewat banner-nya sendiri
      // (jingle `quest`), bukan chime terpisah, agar satu kejadian satu suara.
      _show([
        RewardBannerItems.xp(
          completed.rewardXp,
          route: '/quest',
          sound: Sfx.quest,
        ),
      ]);
    }
  }

  /// Klaim XP mini-game; lewat orkestrator supaya jalur grant tunggal
  /// selalu memicu banner T-02 (DoD §15.3).
  Future<void> claimMiniGameXp(int amount) async {
    if (amount <= 0) return;
    await _ref.read(progressProvider.notifier).addBonusXp(amount);
    _show([RewardBannerItems.xp(amount, route: '/profile')]);
  }

  /// Umumkan hadiah chest di banner. Dipanggil PEMANGGIL setelah dialog
  /// reveal selesai (quests_screen) agar banner tidak menimpa animasi
  /// buka chest.
  void announceChestReward(ChestReward reward) {
    final item = switch (reward.type) {
      ChestRewardType.xp => RewardBannerItems.xp(reward.value, route: '/quest'),
      ChestRewardType.freeze => RewardBannerItems.freeze(),
      ChestRewardType.accessoryBase =>
        reward.accessoryKey == null
            ? null
            : RewardBannerItems.chestAccessory(
                reward.accessoryKey!,
                base: true,
              ),
      ChestRewardType.accessoryColor =>
        reward.accessoryKey == null
            ? null
            : RewardBannerItems.chestAccessory(
                reward.accessoryKey!,
                base: false,
              ),
    };
    if (item != null) _show([item]);
  }

  void _show(List<RewardBannerItem> items) {
    if (items.isEmpty) return;
    _ref.read(rewardMarksProvider.notifier).add([
      for (final item in items) ...item.markerIds,
    ]);
    _ref.read(rewardBannerProvider.notifier).enqueue(items);
  }

  void _withdraw(LastActionSnapshot? snapshot) {
    if (snapshot == null) return;
    final markIds = {
      for (final entry in snapshot.rewards)
        if (entry.startsWith('animal:'))
          'animal-${entry.substring('animal:'.length)}'
        else
          entry,
      for (final badge in snapshot.badges) 'badge-$badge',
    };
    if (markIds.isEmpty) return;
    _ref.read(rewardMarksProvider.notifier).remove(markIds);
    _ref
        .read(rewardBannerProvider.notifier)
        .removeWhere((item) => markIds.contains(item.id));
  }

  /// Buka Mystery Chest lalu terapkan hadiahnya ke provider terkait.
  Future<ChestReward?> openChest(DateTime today, {math.Random? rng}) async {
    final reward = await _ref
        .read(questsProvider.notifier)
        .openChest(today, rng: rng);
    if (reward == null) return null;
    switch (reward.type) {
      case ChestRewardType.xp:
        await _ref.read(progressProvider.notifier).addBonusXp(reward.value);
      case ChestRewardType.freeze:
        await _ref.read(progressProvider.notifier).addFreeze(reward.value);
      case ChestRewardType.accessoryBase:
      case ChestRewardType.accessoryColor:
        if (reward.accessoryKey != null) {
          await _ref
              .read(collectionProvider.notifier)
              .addChestDrop(reward.accessoryKey!);
        }
    }
    return reward;
  }
}

final gameOrchestratorProvider = Provider<GameOrchestrator>(
  (ref) => GameOrchestrator(ref),
);

/// Loader data mock (spec.md §7.4). Tes mengganti provider ini dengan
/// reader fixture agar tidak menyentuh aset.
final mockDataProvider = Provider<MockDataLoader>(
  (ref) => const MockDataLoader(),
);

final communityProvider = FutureProvider<CommunityData>(
  (ref) => ref.watch(mockDataProvider).loadCommunity(),
);

final rewardsProvider = FutureProvider<RewardData>(
  (ref) => ref.watch(mockDataProvider).loadRewards(),
);

final speciesProvider = FutureProvider<List<CoralSpecies>>(
  (ref) => ref.watch(mockDataProvider).loadSpecies(),
);

final factsProvider = FutureProvider<List<ImpactFact>>(
  (ref) => ref.watch(mockDataProvider).loadFacts(),
);
