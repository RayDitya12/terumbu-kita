import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:terumbu_kita/core/constants/game_rules.dart';
import 'package:terumbu_kita/core/providers.dart';
import 'package:terumbu_kita/core/utils/clock.dart';
import 'package:terumbu_kita/core/utils/game_logic.dart';
import 'package:terumbu_kita/data/models/action_log.dart';
import 'package:terumbu_kita/data/models/app_settings.dart';
import 'package:terumbu_kita/data/models/collection.dart';
import 'package:terumbu_kita/data/models/progress.dart';
import 'package:terumbu_kita/data/repositories/local_storage_repository.dart';

/// R-09 (spec.md §14.2): QuestsNotifier tidak lagi mengubah ProgressNotifier;
/// hadiah quest dibayar satu arah oleh GameOrchestrator.
void main() {
  Future<ProviderContainer> containerWithThreeActionsToday() async {
    SharedPreferences.setMockInitialValues({});
    final repository = await LocalStorageRepository.create();
    final today = Clock(offsetDays: 0).today;
    final types = [ActionType.tumbler, ActionType.tote, ActionType.noStraw];
    final logs = [
      for (var i = 0; i < types.length; i++)
        ActionLog(
          id: 'q-$i',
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
          () => CollectionNotifier(repository, const Collection()),
        ),
        questsProvider.overrideWith(() => QuestsNotifier(repository, const [])),
      ],
    );
  }

  test(
    'refreshDailyQuest menyelesaikan quest tanpa menyentuh progress (R-09)',
    () async {
      final container = await containerWithThreeActionsToday();
      addTearDown(container.dispose);
      final today = Clock(offsetDays: 0).today;

      final completed = await container
          .read(questsProvider.notifier)
          .refreshDailyQuest(today);

      expect(completed, isNotNull);
      expect(completed!.completed, isTrue);
      // Siklus putus: notifier quest tidak lagi memanggil addBonusXp.
      expect(container.read(progressProvider).xp, 0);
    },
  );

  test('orchestrator membayar hadiah quest tepat sekali (R-09)', (() async {
    final container = await containerWithThreeActionsToday();
    addTearDown(container.dispose);
    final today = Clock(offsetDays: 0).today;
    final orchestrator = container.read(gameOrchestratorProvider);

    await orchestrator.syncQuests(today);
    final xpAfterFirst = container.read(progressProvider).xp;
    expect(xpAfterFirst, greaterThan(0));

    await orchestrator.syncQuests(today);
    expect(container.read(progressProvider).xp, xpAfterFirst);
  }));
}
