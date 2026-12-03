import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:terumbu_kita/core/constants/app_strings.dart';
import 'package:terumbu_kita/core/constants/game_rules.dart';
import 'package:terumbu_kita/core/providers.dart';
import 'package:terumbu_kita/core/utils/streak_rewards.dart';
import 'package:terumbu_kita/data/models/app_settings.dart';
import 'package:terumbu_kita/data/models/collection.dart';
import 'package:terumbu_kita/data/models/progress.dart';
import 'package:terumbu_kita/data/models/user_profile.dart';
import 'package:terumbu_kita/data/repositories/local_storage_repository.dart';
import 'package:terumbu_kita/shared/widgets/reward_banner.dart';

import '../helpers.dart';

/// spec.md §15 T-13: hewan dapat diganti namanya dari Koleksi dan nama itu
/// tampil konsisten di kartu, header Profil, roadmap streak, dan banner.
void main() {
  UserProfile rani() => UserProfile(
    nickname: 'Rani',
    avatarId: 1,
    focusHabit: ActionType.tumbler,
    onboardingDone: true,
    createdAt: DateTime(2026, 11, 1),
    selectedCompanion: 'udang',
  );

  Collection udangOwned() => const Collection(animalsOwned: ['udang']);

  Future<void> openRoadmap(WidgetTester tester) async {
    await tester.tap(find.byIcon(Icons.local_fire_department));
    await tester.pumpAndSettle();
  }

  Future<void> closeSheet(WidgetTester tester) async {
    await tester.tapAt(const Offset(5, 5)); // barrier
    await tester.pumpAndSettle();
  }

  testWidgets('ganti nama dari Koleksi: kartu, Profil, roadmap ikut', (
    tester,
  ) async {
    await pumpTerumbuApp(
      tester,
      profile: rani(),
      progress: const Progress(streak: 1, totalActions: 1),
      collection: udangOwned(),
    );

    // Awal: roadmap menyebut nama bawaan "Udang".
    await openRoadmap(tester);
    expect(find.text('Udang'), findsWidgets);
    await closeSheet(tester);

    // Koleksi → ikon pensil → dialog → simpan "Bubi".
    await tester.tap(find.text(AppStrings.navProfile));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.profileCollectionLink));
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.byKey(const ValueKey('companion-rename-udang')),
      find.byType(ListView),
      const Offset(0, -100),
    );
    await tester.tap(find.byKey(const ValueKey('companion-rename-udang')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('companion-rename-dialog-udang')),
      findsOneWidget,
    );
    await tester.enterText(
      find.byKey(const ValueKey('companion-rename-field')),
      'Bubi',
    );
    await tester.tap(find.byKey(const ValueKey('companion-rename-save-udang')));
    await tester.pumpAndSettle();

    // Kartu Koleksi kini memakai nama kustom.
    expect(find.text('Bubi'), findsOneWidget);

    // Header Profil: "Pendamping: Bubi".
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Pendamping: Bubi'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('profile-companion-name')),
      findsOneWidget,
    );

    // Roadmap streak: baris hari 1 ikut nama kustom.
    await tester.tap(find.text(AppStrings.navHome));
    await tester.pumpAndSettle();
    await openRoadmap(tester);
    expect(find.text('Bubi'), findsWidgets);

    // Persisten di storage koleksi.
    final prefs = await SharedPreferences.getInstance();
    expect(
      prefs.getString('terumbu.collection'),
      contains('"animalNames":{"udang":"Bubi"}'),
    );
  });

  testWidgets(
    'nama bawaan menyimpan ulang = reset; kartu tanpa hewan tanpa pensil',
    (tester) async {
      await pumpTerumbuApp(tester, profile: rani(), collection: udangOwned());
      await tester.tap(find.text(AppStrings.navProfile));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.profileCollectionLink));
      await tester.pumpAndSettle();
      await tester.dragUntilVisible(
        find.byKey(const ValueKey('companion-rename-udang')),
        find.byType(ListView),
        const Offset(0, -100),
      );
      // Hewan terkunci (nemo) tidak mendapat akses rename.
      expect(find.byKey(const ValueKey('companion-rename-nemo')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('companion-rename-udang')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('companion-rename-field')),
        'Udang',
      );
      await tester.tap(
        find.byKey(const ValueKey('companion-rename-save-udang')),
      );
      await tester.pumpAndSettle();

      final prefs = await SharedPreferences.getInstance();
      // Reset = entri hilang; peta nama tersimpan kosong.
      expect(
        prefs.getString('terumbu.collection'),
        contains('"animalNames":{}'),
      );
    },
  );

  test(
    'renameAnimal menormalkan input; batal menarik nama; label banner',
    () async {
      SharedPreferences.setMockInitialValues({});
      final repository = await LocalStorageRepository.create();
      final c = ProviderContainer(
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
            () => ActionLogsNotifier(repository, const []),
          ),
          collectionProvider.overrideWith(
            () => CollectionNotifier(repository, udangOwned()),
          ),
          questsProvider.overrideWith(
            () => QuestsNotifier(repository, const []),
          ),
        ],
      );
      addTearDown(c.dispose);
      final notifier = c.read(collectionProvider.notifier);

      await notifier.renameAnimal('udang', '  Bubi  ');
      expect(c.read(collectionProvider).animalNames, {'udang': 'Bubi'});

      // Nama sama dengan bawaan = kembali ke default (entri dihapus).
      await notifier.renameAnimal('udang', 'Udang');
      expect(c.read(collectionProvider).animalNames, isEmpty);

      // Dipotong ke maksimum.
      await notifier.renameAnimal('udang', 'x' * 40);
      expect(
        c.read(collectionProvider).animalNames['udang'],
        'x' * GameRules.maxCompanionNameLength,
      );

      // Kosong = reset.
      await notifier.renameAnimal('udang', '   ');
      expect(c.read(collectionProvider).animalNames, isEmpty);

      // Resolver + label banner T-02 memakai nama kustom bila ada.
      await notifier.renameAnimal('udang', 'Bubi');
      expect(
        RewardBannerItems.animal('udang', c.read(collectionProvider)).label,
        'Bubi',
      );
      expect(
        RewardBannerItems.animal('udang', const Collection()).label,
        'Udang',
      );
      expect(companionDisplay(const Collection(), 'nemo'), 'Ikan Nemo');
      expect(companionDisplay(const Collection(), 'misteri'), 'misteri');

      // "Batalkan aksi" menarik hewan dan namanya sekaligus.
      await notifier.removeStreakReward('animal:udang');
      final after = c.read(collectionProvider);
      expect(after.animalsOwned, isNot(contains('udang')));
      expect(after.animalNames, isEmpty);
    },
  );
}
