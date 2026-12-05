import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:terumbu_kita/core/constants/app_strings.dart';
import 'package:terumbu_kita/core/constants/game_rules.dart';
import 'package:terumbu_kita/core/providers.dart';
import 'package:terumbu_kita/core/utils/chest.dart';
import 'package:terumbu_kita/core/utils/clock.dart';
import 'package:terumbu_kita/core/utils/sound.dart';
import 'package:terumbu_kita/data/models/action_log.dart';
import 'package:terumbu_kita/data/models/app_settings.dart';
import 'package:terumbu_kita/data/models/collection.dart';
import 'package:terumbu_kita/data/models/progress.dart';
import 'package:terumbu_kita/data/models/user_profile.dart';
import 'package:terumbu_kita/data/repositories/local_storage_repository.dart';
import 'package:terumbu_kita/shared/widgets/reward_banner.dart';

import '../helpers.dart';

/// spec.md §15 T-02: banner reward global untuk SEMUA jalur grant
/// (streak, chest, badge, freeze, XP bonus) + penanda baru + navigasi.
void main() {
  Future<ProviderContainer> container() async {
    SharedPreferences.setMockInitialValues({});
    final repository = await LocalStorageRepository.create();
    final today = Clock(offsetDays: 0).today;
    // Jam "sekarang" dipatok siang hari agar log rekaman selalu sesudah
    // seed (07:00/08:00) — tanpa ini tes batalkan gagal bila CI berjalan
    // sebelum pukul 07:00 UTC.
    final noon = today.add(const Duration(hours: 12));
    final types = [ActionType.tumbler, ActionType.tote];
    return ProviderContainer(
      overrides: [
        clockProvider.overrideWith((ref) => Clock(timeSource: () => noon)),
        storageRepositoryProvider.overrideWithValue(repository),
        settingsProvider.overrideWith(
          () => SettingsNotifier(repository, const AppSettings()),
        ),
        profileProvider.overrideWith(() => ProfileNotifier(repository, null)),
        progressProvider.overrideWith(
          () => ProgressNotifier(repository, const Progress()),
        ),
        actionLogsProvider.overrideWith(
          () => ActionLogsNotifier(repository, [
            for (var i = 0; i < types.length; i++)
              ActionLog(
                id: 'seed-$i',
                actionType: types[i].id,
                timestamp: today.add(Duration(hours: 7 + i)),
                xpGained: types[i].xp,
                plasticGrams: types[i].xp.toDouble(),
              ),
          ]),
        ),
        collectionProvider.overrideWith(
          () => CollectionNotifier(repository, const Collection()),
        ),
        questsProvider.overrideWith(() => QuestsNotifier(repository, const [])),
      ],
    );
  }

  group('jalur grant mengumumkan banner (DoD §15.3)', () {
    test(
      'aksi pertama: hewan streak + badge diumumkan, penanda NEW aktif',
      () async {
        final c = await container();
        addTearDown(c.dispose);

        await c.read(gameOrchestratorProvider).recordAction(ActionType.noStraw);

        // Seed sudah 2 aksi → quest selesai dibayar lebih dulu (xp), lalu
        // hadiah streak, lalu badge.
        final queue = c.read(rewardBannerProvider);
        expect(queue.map((i) => i.id), [
          'xp-${GameRules.dailyQuestRewardXp}-/quest',
          'animal-udang',
          'badge-penyelam_baru',
        ]);
        expect(queue[1].label, 'Udang');
        expect(queue[1].route, '/collection');
        expect(queue[1].focusId, 'animal-udang');
        // T-16: banner XP quest harian membawa jingle `quest` (satu kejadian
        // satu suara, tidak ada chime terpisah di orkestrator); hadiah streak
        // punya jingle sendiri; badge memakai chime pengumuman.
        expect(queue.map((i) => i.sound).toList(), [
          Sfx.quest,
          Sfx.streak,
          Sfx.notify,
        ]);
        expect(
          c.read(rewardMarksProvider),
          containsAll(<String>['animal-udang', 'badge-penyelam_baru']),
        );
      },
    );

    test('batalkan aksi menarik pengumuman dan penanda', () async {
      final c = await container();
      addTearDown(c.dispose);
      final orchestrator = c.read(gameOrchestratorProvider);
      await orchestrator.recordAction(ActionType.noStraw);
      expect(c.read(rewardBannerProvider), isNotEmpty);

      final cancelled = await orchestrator.cancelLastAction();

      expect(cancelled, isTrue);
      // Hadiah quest yang terlanjur dibayar tidak ditarik (spec §7.2
      // Unit A); pengumuman streak + badge wajib hilang.
      expect(c.read(rewardBannerProvider).map((i) => i.id), [
        'xp-${GameRules.dailyQuestRewardXp}-/quest',
      ]);
      expect(c.read(rewardMarksProvider), isEmpty);
    });

    test('quest selesai: banner XP bonus menuju halaman Misi', () async {
      final c = await container();
      addTearDown(c.dispose);

      await c
          .read(gameOrchestratorProvider)
          .syncQuests(Clock(offsetDays: 0).today);

      final queue = c.read(rewardBannerProvider);
      expect(queue.map((i) => i.id), [
        'xp-${GameRules.dailyQuestRewardXp}-/quest',
      ]);
      expect(
        queue.single.label,
        AppStrings.rewardBannerXp(GameRules.dailyQuestRewardXp),
      );
    });

    test('klaim XP mini-game diumumkan lewat orkestrator', () async {
      final c = await container();
      addTearDown(c.dispose);

      await c.read(gameOrchestratorProvider).claimMiniGameXp(20);

      final queue = c.read(rewardBannerProvider);
      expect(queue.single.label, AppStrings.rewardBannerXp(20));
      expect(queue.single.route, '/profile');
      expect(c.read(progressProvider).xp, 20);
    });

    test('setiap jenis hadiah chest diumumkan di banner', () async {
      final c = await container();
      addTearDown(c.dispose);
      final orchestrator = c.read(gameOrchestratorProvider);

      orchestrator.announceChestReward(
        const ChestReward(ChestRewardType.xp, 10),
      );
      orchestrator.announceChestReward(
        const ChestReward(ChestRewardType.freeze, 1),
      );
      orchestrator.announceChestReward(
        const ChestReward(
          ChestRewardType.accessoryBase,
          0,
          accessoryKey: 'udang:3:pink',
        ),
      );
      orchestrator.announceChestReward(
        const ChestReward(
          ChestRewardType.accessoryColor,
          0,
          accessoryKey: 'nemo:0:hijau',
        ),
      );

      final queue = c.read(rewardBannerProvider);
      expect(queue.map((i) => i.id), [
        'xp-10-/quest',
        'freeze',
        'udang:3:pink',
        'nemo:0:hijau',
      ]);
      expect(
        c.read(rewardMarksProvider),
        containsAll(<String>['udang:3:pink', 'nemo:0:hijau']),
      );
      expect(queue.firstWhere((i) => i.id == 'freeze').markerIds, isEmpty);
    });
  });

  group('overlay banner di layar', () {
    UserProfile rani() => UserProfile(
      nickname: 'Rani',
      avatarId: 1,
      focusHabit: ActionType.tumbler,
      onboardingDone: true,
      createdAt: DateTime(2026, 11, 1),
    );

    testWidgets('hadiah streak (tanpa pop-up sebelumnya) tampil di banner', (
      tester,
    ) async {
      await pumpTerumbuApp(tester, profile: rani());

      await tester.tap(find.text(AppStrings.homeLogAction));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('action-no_straw')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.logActionSubmit));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('win-close')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('reward-banner')), findsOneWidget);
      expect(find.text(AppStrings.rewardBannerTitle), findsOneWidget);
      expect(find.text('Udang'), findsOneWidget);
      // T-16: banner yang tampil langsung bersuara (DoD "terlihat dan
      // terdengar") — aksi → jingle streak untuk hadiah hewan.
      expect(sfxLog, containsAllInOrder(['action', 'streak']));

      // Silang kiri menutup tanpa pindah: masih di layar Catat Aksi.
      await tester.tap(find.byKey(const Key('reward-banner-close')));
      await tester.pumpAndSettle();
      // Item berikutnya (badge) naik; tutup lagi untuk memastikan bersih.
      expect(sfxLog.last, SoundService.assetName(Sfx.notify));
      await tester.tap(find.byKey(const Key('reward-banner-close')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('reward-banner')), findsNothing);
      expect(find.text(AppStrings.logActionTitle), findsOneWidget);
    });

    testWidgets('panah kanan membuka Koleksi dengan penanda baru', (
      tester,
    ) async {
      await pumpTerumbuApp(tester, profile: rani());

      await tester.tap(find.text(AppStrings.homeLogAction));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('action-tumbler')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.logActionSubmit));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('win-close')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('reward-banner-open')));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.collectionTitle), findsOneWidget);
      expect(find.text('Udang'), findsWidgets);
      expect(find.text(AppStrings.rewardBannerNew), findsWidgets);
    });

    testWidgets('aksesoris chest: banner lalu jangkar glow di Koleksi', (
      tester,
    ) async {
      await pumpTerumbuApp(
        tester,
        profile: rani(),
        collection: const Collection(
          animalsOwned: ['udang'],
          accessoriesOwned: ['udang:3:pink'],
        ),
      );
      final container = ProviderScope.containerOf(
        tester.element(find.byType(Scaffold).first),
      );

      container
          .read(gameOrchestratorProvider)
          .announceChestReward(
            const ChestReward(
              ChestRewardType.accessoryBase,
              0,
              accessoryKey: 'udang:3:pink',
            ),
          );
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.rewardBannerTitle), findsOneWidget);

      await tester.tap(find.byKey(const Key('reward-banner-open')));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.collectionTitle), findsOneWidget);
      // T-10: jangkar + glow per base, bukan per warna.
      expect(find.byKey(RewardAnchor.of('udang:3')), findsOneWidget);
      expect(container.read(rewardBannerProvider), isEmpty);
    });

    testWidgets('freeze: banner tanpa jangkar, panah pindah ke Home', (
      tester,
    ) async {
      await pumpTerumbuApp(tester, profile: rani());
      // Pindah dulu ke tab Misi supaya navigasi Home terlihat berubah.
      await tester.tap(find.text(AppStrings.navQuest));
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(
        tester.element(find.byType(Scaffold).first),
      );

      container
          .read(gameOrchestratorProvider)
          .announceChestReward(const ChestReward(ChestRewardType.freeze, 1));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.rewardBannerFreeze), findsOneWidget);
      await tester.tap(find.byKey(const Key('reward-banner-open')));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.homeLogAction), findsOneWidget);
      expect(container.read(rewardBannerProvider), isEmpty);
      expect(container.read(rewardMarksProvider), isEmpty);
    });
  });
}
