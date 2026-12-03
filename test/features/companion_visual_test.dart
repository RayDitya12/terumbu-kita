import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terumbu_kita/core/constants/app_strings.dart';
import 'package:terumbu_kita/core/constants/game_rules.dart';
import 'package:terumbu_kita/data/models/collection.dart';
import 'package:terumbu_kita/data/models/user_profile.dart';
import 'package:terumbu_kita/shared/widgets/companion_art.dart';

import '../helpers.dart';

void main() {
  UserProfile rani({String? companion}) => UserProfile(
    nickname: 'Rani',
    avatarId: 1,
    focusHabit: ActionType.tumbler,
    onboardingDone: true,
    createdAt: DateTime(2026, 11, 1),
    selectedCompanion: companion,
  );

  Future<void> openCollection(WidgetTester tester) async {
    await tester.tap(find.text(AppStrings.navProfile));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.profileCollectionLink));
    await tester.pumpAndSettle();
  }

  testWidgets('layar Koleksi menampilkan tiga hewan dengan status terkunci', (
    tester,
  ) async {
    await pumpTerumbuApp(tester, profile: rani());
    await openCollection(tester);

    for (final name in ['Udang', 'Ikan Nemo', 'Blue Tang']) {
      expect(find.text(name), findsOneWidget);
    }
    expect(find.textContaining('Hadiah streak hari 1'), findsOneWidget);
    expect(find.textContaining('Hadiah streak hari 7'), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline), findsNWidgets(4)); // 3 + spesies.
  });

  testWidgets('ubin hewan terbuka: kartu per base, jadikan avatar', (
    tester,
  ) async {
    final repository = await pumpTerumbuApp(
      tester,
      profile: rani(),
      collection: const Collection(
        animalsOwned: ['udang'],
        accessoriesOwned: ['udang:0:kuning'],
      ),
    );
    await openCollection(tester);

    // T-10: kartu = base aksesoris, bukan varian warna.
    expect(find.text('Topi Krill'), findsOneWidget);
    expect(find.textContaining('(Kuning)'), findsNothing);
    expect(
      find.textContaining('1 dari 8 base aksesoris terkumpul'),
      findsOneWidget,
    );
    // Base chest yang belum terbuka ditampilkan terkunci.
    expect(
      find.textContaining('Baret Nakhoda · Mystery Chest'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('companion-avatar-udang')));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.companionAvatarActive), findsOneWidget);

    final saved = await repository.loadProfile();
    expect(saved!.selectedCompanion, 'udang');
  });

  testWidgets('ketuk kartu base membuka popup; warna terang memasang equip', (
    tester,
  ) async {
    final repository = await pumpTerumbuApp(
      tester,
      profile: rani(),
      collection: const Collection(
        animalsOwned: ['udang'],
        accessoriesOwned: ['udang:0:kuning', 'udang:3:biru'],
        equipped: ['udang:0:kuning'],
      ),
    );
    await openCollection(tester);

    final card = find.byKey(const ValueKey('accessory-base-udang-3'));
    await tester.ensureVisible(card);
    await tester.pumpAndSettle();
    await tester.tap(card);
    await tester.pumpAndSettle();

    // Popup terbuka: warna terkumpul (Biru) terang, sisanya bergembok.
    final blue = find.byKey(const ValueKey('color-udang:3:biru'));
    expect(blue, findsOneWidget);
    expect(
      find.byKey(const ValueKey('color-locked-udang:3:kuning')),
      findsOneWidget,
    );

    // Slot kepala sudah dipakai udang:0:kuning → memindahkan equip.
    await tester.tap(blue);
    await tester.pumpAndSettle();
    var saved = await repository.loadCollection();
    expect(saved.equipped, ['udang:3:biru']);

    // Ketuk warna yang sedang dipakai → lepas.
    await tester.tap(find.byKey(const ValueKey('accessory-base-udang-3')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('color-udang:3:biru')));
    await tester.pumpAndSettle();
    saved = await repository.loadCollection();
    expect(saved.equipped, isEmpty);
    // Kepemilikan tidak hilang saat melepas.
    expect(saved.accessoriesOwned, hasLength(2));
  });

  testWidgets('satu kartu per base walau banyak warna terkumpul', (
    tester,
  ) async {
    await pumpTerumbuApp(
      tester,
      profile: rani(),
      collection: const Collection(
        animalsOwned: ['udang'],
        accessoriesOwned: ['udang:0:kuning', 'udang:0:biru', 'udang:0:ungu'],
      ),
    );
    await openCollection(tester);

    expect(find.text('Topi Krill'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('accessory-base-udang-0')));
    await tester.pumpAndSettle();
    // Tiga warna terbuka terang, tiga sisanya tetap bergembok.
    expect(find.byKey(const ValueKey('color-udang:0:kuning')), findsOneWidget);
    expect(find.byKey(const ValueKey('color-udang:0:biru')), findsOneWidget);
    expect(find.byKey(const ValueKey('color-udang:0:ungu')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('color-locked-udang:0:oranye')),
      findsOneWidget,
    );
  });

  testWidgets('warna terkunci redup dan tidak bisa dipasang', (tester) async {
    final repository = await pumpTerumbuApp(
      tester,
      profile: rani(),
      collection: const Collection(
        animalsOwned: ['udang'],
        accessoriesOwned: ['udang:0:kuning'],
      ),
    );
    await openCollection(tester);
    await tester.tap(find.byKey(const ValueKey('accessory-base-udang-0')));
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const ValueKey('color-locked-udang:0:pink')),
      warnIfMissed: false,
    );
    await tester.pumpAndSettle();

    // Tidak ada equip baru; popup tetap terbuka (chip inert bergembok).
    final saved = await repository.loadCollection();
    expect(saved.equipped, isEmpty);
    expect(
      find.byKey(const ValueKey('color-locked-udang:0:pink')),
      findsOneWidget,
    );
  });

  testWidgets('avatar hewan tampil di header Profil', (tester) async {
    await pumpTerumbuApp(
      tester,
      profile: rani(companion: 'nemo'),
      collection: const Collection(
        animalsOwned: ['udang', 'nemo'],
        accessoriesOwned: ['nemo:1:pink'],
      ),
    );

    await tester.tap(find.text(AppStrings.navProfile));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('profile-companion-avatar')),
      findsOneWidget,
    );
  });

  testWidgets('ReefScene menggambar hewan tanpa exception', (tester) async {
    await pumpTerumbuApp(
      tester,
      profile: rani(),
      collection: const Collection(
        animalsOwned: ['udang', 'nemo', 'bluetang'],
        accessoriesOwned: [
          'udang:0:kuning',
          'udang:1:biru',
          'udang:2:ungu',
          'nemo:0:pink',
          'bluetang:2:hijau',
        ],
        equipped: ['udang:1:biru', 'nemo:0:pink', 'bluetang:2:hijau'],
      ),
    );

    // Home = ReefScene; pumpAndSettle menjalankan beberapa frame.
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(CustomPaint), findsWidgets);
  });

  testWidgets('CompanionAvatar merender tanpa exception untuk semua hewan', (
    tester,
  ) async {
    await pumpTerumbuApp(tester, profile: rani());
    for (final id in ['udang', 'nemo', 'bluetang']) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: CompanionAvatar(
                animalId: id,
                accessoryKeys: const ['x:0:kuning', 'x:1:biru', 'x:2:ungu'],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });
}
