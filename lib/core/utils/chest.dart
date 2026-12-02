import 'dart:math' as math;

import '../constants/game_rules.dart';
import '../../data/models/collection.dart';
import 'clock.dart';
import 'streak_rewards.dart';

/// Mystery Chest harian (spec.md §7.2). CD7: kejutan acak berbobot.
enum ChestRewardType {
  xp,
  freeze,
  decoration,
  fact,

  /// Base aksesoris chest baru (3..7) + warna, dari hewan yang belum penuh.
  accessoryBase,

  /// Varian warna baru untuk base aksesoris yang sudah terbuka.
  accessoryColor,
}

class ChestReward {
  const ChestReward(this.type, this.value, {this.accessoryKey});

  final ChestRewardType type;

  /// Isi hadiah: jumlah XP, id dekorasi, atau indeks fakta.
  final int value;

  /// Key aksesoris terenkoded untuk tipe accessoryBase/accessoryColor.
  final String? accessoryKey;
}

/// Peluang hadiah untuk tabel transparansi (tombol "?" di UI).
const Map<ChestRewardType, double> chestDropRates = {
  ChestRewardType.xp: 0.40,
  ChestRewardType.freeze: 0.15,
  ChestRewardType.decoration: 0.10,
  ChestRewardType.fact: 0.125,
  ChestRewardType.accessoryBase: 0.075,
  ChestRewardType.accessoryColor: 0.15,
};

/// Undian berbobot: 40% XP, 15% freeze, 10% dekorasi, 12,5% fakta,
/// 7,5% base aksesoris chest baru, 15% warna aksesoris. Slot aksesoris
/// yang sudah penuh jatuh ke spin warna, lalu ke XP 25 bila semuanya
/// sudah lengkap. [rng] injeksi agar tes deterministik (agent.md §4).
ChestReward pickChestReward(
  math.Random rng, {
  Collection collection = const Collection(),
}) {
  final roll = rng.nextDouble();
  if (roll < 0.40) return const ChestReward(ChestRewardType.xp, 10);
  if (roll < 0.475) {
    final baseDrop = rollChestBaseDrop(collection, rng);
    if (baseDrop != null) {
      return ChestReward(
        ChestRewardType.accessoryBase,
        0,
        accessoryKey: baseDrop,
      );
    }
    return _colorOrXp(rng, collection);
  }
  if (roll < 0.625) return _colorOrXp(rng, collection);
  if (roll < 0.775) return const ChestReward(ChestRewardType.freeze, 1);
  if (roll < 0.875) {
    return ChestReward(ChestRewardType.decoration, rng.nextInt(3) + 1);
  }
  return ChestReward(ChestRewardType.fact, rng.nextInt(4) + 1);
}

ChestReward _colorOrXp(math.Random rng, Collection collection) {
  final colorDrop = rollChestColorDrop(collection, rng);
  if (colorDrop != null) {
    return ChestReward(
      ChestRewardType.accessoryColor,
      0,
      accessoryKey: colorDrop,
    );
  }
  return const ChestReward(ChestRewardType.xp, 25);
}

/// Chest hanya 1x/hari dan hanya setelah Daily Quest selesai (spec.md §7.2).
bool chestAvailable({
  required bool dailyQuestCompleted,
  required DateTime? lastChestDate,
  required DateTime today,
}) =>
    dailyQuestCompleted &&
    (lastChestDate == null ||
        Clock.dateOnly(lastChestDate) != Clock.dateOnly(today));

/// Kapasitas freeze mengikuti aturan streak (maks 2).
int freezesAfterOpen(int currentFrezes, ChestReward reward) =>
    reward.type == ChestRewardType.freeze
    ? math.min(GameRules.maxFreezes, currentFrezes + reward.value)
    : currentFrezes;
