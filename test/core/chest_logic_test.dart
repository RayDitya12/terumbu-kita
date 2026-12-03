import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:terumbu_kita/core/constants/app_strings.dart';
import 'package:terumbu_kita/core/utils/chest.dart';
import 'package:terumbu_kita/core/utils/game_logic.dart';
import 'package:terumbu_kita/data/models/collection.dart';
import 'package:terumbu_kita/data/models/progress.dart';

/// Random tertutup: nextDouble selalu [next], nextInt selalu 0 (pilihan
/// kandidat/warna pertama) agar tiap bucket undian teruji pasti.
class _SealedRandom implements math.Random {
  _SealedRandom(this.next);
  final double next;

  @override
  double nextDouble() => next;

  @override
  int nextInt(int max) => 0;

  @override
  bool nextBool() => next >= 0.5;

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('applyXp (level-up berantai, spec.md §7.2)', () {
    test('XP di bawah ambang tidak menaikkan level', () {
      final outcome = applyXp(const Progress(xp: 10, level: 1), 20);
      expect(outcome.progress.xp, 30);
      expect(outcome.progress.level, 1);
      expect(outcome.leveledUp, isFalse);
    });

    test('XP 100 dari level 1: 50 + 75 → level 3 sisa 0', () {
      final outcome = applyXp(const Progress(xp: 0, level: 1), 125);
      expect(outcome.progress.level, 3);
      expect(outcome.progress.xp, 0);
      expect(outcome.leveledUp, isTrue);
    });
  });

  group('dailyQuestFor statis (spec.md §15 T-07)', () {
    test('id deterministik per tanggal kalender', () {
      final a = dailyQuestFor(DateTime(2026, 11, 23, 9));
      final b = dailyQuestFor(DateTime(2026, 11, 23, 21));
      expect(a.id, b.id);
      expect(a.rewardXp, 15);
    });

    test('judul dan target seragam tiap hari, tanpa varian mustahil', () {
      final gasal = dailyQuestFor(DateTime(2026, 11, 23));
      final genap = dailyQuestFor(DateTime(2026, 11, 24));
      expect(gasal.title, AppStrings.questDailyToday);
      expect(genap.title, AppStrings.questDailyToday);
      expect(gasal.targetCount, 2);
      expect(genap.targetCount, 2);
      expect(gasal.rewardXp, 15);
      expect(genap.rewardXp, 15);
    });
  });

  group('chest (spec.md §7.2, CD7)', () {
    test('hanya tersedia setelah quest selesai dan belum dibuka hari ini', () {
      final today = DateTime(2026, 11, 23);
      expect(
        chestAvailable(
          dailyQuestCompleted: false,
          lastChestDate: null,
          today: today,
        ),
        isFalse,
      );
      expect(
        chestAvailable(
          dailyQuestCompleted: true,
          lastChestDate: null,
          today: today,
        ),
        isTrue,
      );
      expect(
        chestAvailable(
          dailyQuestCompleted: true,
          lastChestDate: today,
          today: today,
        ),
        isFalse,
      );
      expect(
        chestAvailable(
          dailyQuestCompleted: true,
          lastChestDate: today.subtract(const Duration(days: 1)),
          today: today,
        ),
        isTrue,
      );
    });

    test('tabel peluang di UI menjumlah 100%', () {
      expect(chestDropRates.values.reduce((a, b) => a + b), closeTo(1.0, 1e-9));
      expect(chestDropRates[ChestRewardType.xp], 0.40);
      expect(chestDropRates[ChestRewardType.accessoryBase], 0.075);
      expect(chestDropRates[ChestRewardType.accessoryColor], 0.15);
    });

    test('undian dengan seed menghasilkan distribusi berbobot', () {
      final rng = math.Random(42);
      final collection = Collection(
        animalsOwned: ['udang', 'nemo', 'bluetang'],
        accessoriesOwned: ['udang:0:kuning'],
      );
      final counts = <ChestRewardType, int>{};
      for (var i = 0; i < 1000; i++) {
        final reward = pickChestReward(rng, collection: collection);
        counts[reward.type] = (counts[reward.type] ?? 0) + 1;
      }
      // Collection statis: kedua slot aksesoris selalu bisa keluar.
      expect(counts[ChestRewardType.xp], greaterThan(330));
      expect(counts[ChestRewardType.freeze], greaterThan(110));
      expect(counts[ChestRewardType.decoration], greaterThan(70));
      expect(counts[ChestRewardType.fact], greaterThan(90));
      expect(counts[ChestRewardType.accessoryBase], greaterThan(40));
      expect(counts[ChestRewardType.accessoryColor], greaterThan(100));
      expect(counts.values.reduce((a, b) => a + b), 1000);
    });

    test('setiap bucket sesuai tabel; slot aksesoris penuh jatuh ke XP 25', () {
      final stocked = Collection(
        animalsOwned: ['udang'],
        accessoriesOwned: ['udang:0:kuning'],
      );
      expect(
        pickChestReward(_SealedRandom(0.30), collection: stocked).type,
        ChestRewardType.xp,
      );
      final baseDrop = pickChestReward(
        _SealedRandom(0.41),
        collection: stocked,
      );
      expect(baseDrop.type, ChestRewardType.accessoryBase);
      expect(baseDrop.accessoryKey, 'udang:3:kuning');

      final colorDrop = pickChestReward(
        _SealedRandom(0.50),
        collection: stocked,
      );
      expect(colorDrop.type, ChestRewardType.accessoryColor);
      expect(colorDrop.accessoryKey, 'udang:0:biru');

      expect(
        pickChestReward(_SealedRandom(0.70), collection: stocked).type,
        ChestRewardType.freeze,
      );
      expect(
        pickChestReward(_SealedRandom(0.80), collection: stocked).type,
        ChestRewardType.decoration,
      );
      expect(
        pickChestReward(_SealedRandom(0.90), collection: stocked).type,
        ChestRewardType.fact,
      );

      // Koleksi kosong: tak ada hewan → base & warna mustahil → XP 25.
      final fallback = pickChestReward(
        _SealedRandom(0.41),
        collection: const Collection(),
      );
      expect(fallback.type, ChestRewardType.xp);
      expect(fallback.value, 25);
      final colorFallback = pickChestReward(
        _SealedRandom(0.50),
        collection: const Collection(),
      );
      expect(colorFallback.type, ChestRewardType.xp);
      expect(colorFallback.value, 25);
    });

    test('freeze tidak melebihi maks 2', () {
      expect(
        freezesAfterOpen(2, const ChestReward(ChestRewardType.freeze, 1)),
        2,
      );
      expect(
        freezesAfterOpen(0, const ChestReward(ChestRewardType.freeze, 1)),
        1,
      );
      expect(freezesAfterOpen(1, const ChestReward(ChestRewardType.xp, 10)), 1);
    });
  });
}
