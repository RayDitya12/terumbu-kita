import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:terumbu_kita/core/constants/app_strings.dart';
import 'package:terumbu_kita/core/constants/game_rules.dart';
import 'package:terumbu_kita/core/providers.dart';
import 'package:terumbu_kita/core/utils/clock.dart';
import 'package:terumbu_kita/data/models/app_settings.dart';
import 'package:terumbu_kita/data/models/collection.dart';
import 'package:terumbu_kita/data/models/progress.dart';
import 'package:terumbu_kita/data/models/user_profile.dart';
import 'package:terumbu_kita/data/repositories/local_storage_repository.dart';
import 'package:terumbu_kita/shared/widgets/reward_banner.dart';

import '../helpers.dart';

/// spec.md §15 T-12: badge dapat dipakai (maks 3 aktif), pilihan tersimpan
/// di storage, dan header Profil menampilkan badge pilihan.
void main() {
  UserProfile rani() => UserProfile(
    nickname: 'Rani',
    avatarId: 1,
    focusHabit: ActionType.tumbler,
    onboardingDone: true,
    createdAt: DateTime(2026, 11, 1),
  );

  Collection fourBadges() => const Collection(
    badges: [
      'penyelam_baru',
      'streak_3',
      'streak_7',
      'stage_tumbuh',
      'penyelam_handal',
    ],
  );

  Future<void> openCollection(WidgetTester tester) async {
    await tester.tap(find.text(AppStrings.navProfile));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.profileCollectionLink));
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.text(AppStrings.collectionBadgeHint),
      find.byType(ListView),
      const Offset(0, -120),
    );
    await tester.pumpAndSettle();
  }

  FilterChip chip(WidgetTester tester, String badgeId) =>
      tester.widget<FilterChip>(find.byKey(RewardAnchor.of('badge-$badgeId')));

  testWidgets('chip badge dapat diketuk dan profil menampilkan pilihan', (
    tester,
  ) async {
    await pumpTerumbuApp(tester, profile: rani(), collection: fourBadges());

    await openCollection(tester);
    // Awal: belum ada badge terpakai.
    expect(chip(tester, 'penyelam_baru').selected, isFalse);

    await tester.tap(find.byKey(RewardAnchor.of('badge-penyelam_baru')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(RewardAnchor.of('badge-penyelam_handal')));
    await tester.pumpAndSettle();
    expect(chip(tester, 'penyelam_baru').selected, isTrue);
    expect(chip(tester, 'penyelam_handal').selected, isTrue);

    // Header Profil kini menampilkan badge pilihan, bukan teks statis saja.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('profile-badge-penyelam_baru')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('profile-badge-penyelam_handal')),
      findsOneWidget,
    );
    expect(find.text('Penyelam Baru'), findsOneWidget);
    expect(find.text('Penyelam Handal'), findsOneWidget);
    // Badge yang belum dipakai tidak tampil di header.
    expect(find.text('Konsisten 3 Hari'), findsNothing);
  });

  testWidgets('maksimal 3 badge aktif; badge keempat ditolak + petunjuk', (
    tester,
  ) async {
    await pumpTerumbuApp(tester, profile: rani(), collection: fourBadges());
    await openCollection(tester);

    for (final id in ['penyelam_baru', 'streak_3', 'streak_7']) {
      await tester.tap(find.byKey(RewardAnchor.of('badge-$id')));
      await tester.pumpAndSettle();
      expect(chip(tester, id).selected, isTrue, reason: id);
    }

    await tester.tap(find.byKey(RewardAnchor.of('badge-stage_tumbuh')));
    await tester.pumpAndSettle();
    expect(chip(tester, 'stage_tumbuh').selected, isFalse);
    expect(find.text(AppStrings.collectionBadgeLimit), findsOneWidget);

    // Lepas satu → badge keempat bisa dipasang.
    await tester.tap(find.byKey(RewardAnchor.of('badge-streak_3')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(RewardAnchor.of('badge-stage_tumbuh')));
    await tester.pumpAndSettle();
    expect(chip(tester, 'streak_3').selected, isFalse);
    expect(chip(tester, 'stage_tumbuh').selected, isTrue);
    expect(chip(tester, 'stage_tumbuh').avatar, isNotNull);
  });

  testWidgets('pilihan badge tersimpan di storage koleksi', (tester) async {
    await pumpTerumbuApp(tester, profile: rani(), collection: fourBadges());
    await openCollection(tester);
    await tester.tap(find.byKey(RewardAnchor.of('badge-penyelam_baru')));
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('terumbu.collection');
    expect(raw, isNotNull);
    expect(raw!, contains('"badgesEquipped":["penyelam_baru"]'));
  });

  test(
    'jalur aksi penuh: hari 30 memberi endgame badge + banner T-02',
    () async {
      SharedPreferences.setMockInitialValues({});
      final repository = await LocalStorageRepository.create();
      final yesterday = Clock(offsetDays: 0).today
          .subtract(const Duration(days: 1));
      final c = ProviderContainer(
        overrides: [
          storageRepositoryProvider.overrideWithValue(repository),
          settingsProvider.overrideWith(
            () => SettingsNotifier(repository, const AppSettings()),
          ),
          profileProvider.overrideWith(() => ProfileNotifier(repository, null)),
          progressProvider.overrideWith(
            () => ProgressNotifier(
              repository,
              Progress(streak: 29, lastActionDate: yesterday, totalActions: 29),
            ),
          ),
          actionLogsProvider.overrideWith(
            () => ActionLogsNotifier(repository, const []),
          ),
          collectionProvider.overrideWith(
            () => CollectionNotifier(repository, const Collection()),
          ),
          questsProvider.overrideWith(
            () => QuestsNotifier(repository, const []),
          ),
        ],
      );
      addTearDown(c.dispose);

      final outcome = await c
          .read(gameOrchestratorProvider)
          .recordAction(ActionType.tumbler);
      expect(outcome?.streakMilestone, 30);
      expect(
        c.read(collectionProvider).badges,
        containsAll(['streak_30', 'penyelam_handal']),
      );
      // DoD §15.3: setiap grant memicu banner — badge endgame ikut diumumkan.
      expect(c.read(rewardBannerProvider).map((i) => i.id), [
        'bluetang:2:pink',
        'badge-streak_30',
        'badge-penyelam_handal',
      ]);
      expect(
        c
            .read(rewardBannerProvider)
            .lastWhere((i) => i.id == 'badge-penyelam_handal')
            .label,
        AppStrings.rewardBannerBadge('Penyelam Handal'),
      );
    },
  );
}
