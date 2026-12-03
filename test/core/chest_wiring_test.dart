import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:terumbu_kita/core/constants/game_rules.dart';
import 'package:terumbu_kita/core/providers.dart';
import 'package:terumbu_kita/core/utils/chest.dart';
import 'package:terumbu_kita/core/utils/clock.dart';
import 'package:terumbu_kita/data/models/action_log.dart';
import 'package:terumbu_kita/data/models/app_settings.dart';
import 'package:terumbu_kita/data/models/collection.dart';
import 'package:terumbu_kita/data/models/progress.dart';
import 'package:terumbu_kita/data/repositories/local_storage_repository.dart';

/// Undian dengan roll tetap (bucket tertentu) dan pilihan indeks 0.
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

/// Wiring Mystery Chest → GameOrchestrator → CollectionNotifier (drop
/// aksesoris tersimpan + auto-equip; chest tetap 1x/hari).
void main() {
  Future<ProviderContainer> containerWith({
    required Collection collection,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final repository = await LocalStorageRepository.create();
    final today = Clock(offsetDays: 0).today;
    final types = [ActionType.tumbler, ActionType.tote, ActionType.noStraw];
    final logs = [
      for (var i = 0; i < types.length; i++)
        ActionLog(
          id: 'c-$i',
          actionType: types[i].id,
          timestamp: today.add(Duration(hours: 7 + i)),
          xpGained: types[i].xp,
          plasticGrams: types[i].xp.toDouble(),
        ),
    ];
    return ProviderContainer(
      overrides: [
        storageRepositoryProvider.overrideWithValue(repository),
        settingsProvider.overrideWith(
          () => SettingsNotifier(repository, const AppSettings()),
        ),
        profileProvider.overrideWith(() => ProfileNotifier(repository, null)),
        progressProvider.overrideWith(
          () => ProgressNotifier(repository, const Progress()),
        ),
        actionLogsProvider.overrideWith(
          () => ActionLogsNotifier(repository, logs),
        ),
        collectionProvider.overrideWith(
          () => CollectionNotifier(repository, collection),
        ),
        questsProvider.overrideWith(() => QuestsNotifier(repository, const [])),
      ],
    );
  }

  Future<void> completeQuest(ProviderContainer container) async {
    final today = Clock(offsetDays: 0).today;
    await container.read(gameOrchestratorProvider).syncQuests(today);
  }

  test('drop base baru tersimpan ke koleksi dan auto-terpasang', () async {
    final container = await containerWith(
      collection: Collection(
        animalsOwned: ['udang'],
        accessoriesOwned: ['udang:0:kuning'],
      ),
    );
    addTearDown(container.dispose);
    await completeQuest(container);
    final today = Clock(offsetDays: 0).today;

    final reward = await container
        .read(gameOrchestratorProvider)
        .openChest(today, rng: _SealedRandom(0.65));

    expect(reward?.type, ChestRewardType.accessoryBase);
    expect(reward?.accessoryKey, 'udang:3:kuning');
    final collection = container.read(collectionProvider);
    expect(collection.accessoriesOwned, contains('udang:3:kuning'));
    // Slot kepala (base % 3 == 0) masih kosong karena equip awal kosong →
    // hadiah baru langsung terpasang.
    expect(collection.equipped, contains('udang:3:kuning'));
  });

  test('drop warna tersimpan tanpa mengubah equip yang ada', () async {
    final container = await containerWith(
      collection: Collection(
        animalsOwned: ['udang'],
        accessoriesOwned: ['udang:0:kuning'],
        equipped: ['udang:0:kuning'],
      ),
    );
    addTearDown(container.dispose);
    await completeQuest(container);
    final today = Clock(offsetDays: 0).today;

    final reward = await container
        .read(gameOrchestratorProvider)
        .openChest(today, rng: _SealedRandom(0.75));

    expect(reward?.type, ChestRewardType.accessoryColor);
    expect(reward?.accessoryKey, 'udang:0:biru');
    final collection = container.read(collectionProvider);
    expect(collection.accessoriesOwned, contains('udang:0:biru'));
    expect(collection.equipped, ['udang:0:kuning']);
  });

  test('chest kedua di hari yang sama tidak memberi hadiah', () async {
    final container = await containerWith(
      collection: Collection(
        animalsOwned: ['udang'],
        accessoriesOwned: ['udang:0:kuning'],
      ),
    );
    addTearDown(container.dispose);
    await completeQuest(container);
    final today = Clock(offsetDays: 0).today;
    final orchestrator = container.read(gameOrchestratorProvider);

    expect(
      await orchestrator.openChest(today, rng: _SealedRandom(0.65)),
      isNotNull,
    );
    expect(
      await orchestrator.openChest(today, rng: _SealedRandom(0.65)),
      isNull,
    );
    expect(
      container
          .read(collectionProvider)
          .accessoriesOwned
          .where((k) => k.startsWith('udang:3'))
          .length,
      1,
    );
  });
}
