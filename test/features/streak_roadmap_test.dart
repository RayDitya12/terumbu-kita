import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terumbu_kita/core/constants/app_strings.dart';
import 'package:terumbu_kita/core/constants/game_rules.dart';
import 'package:terumbu_kita/core/theme/app_colors.dart';
import 'package:terumbu_kita/data/models/collection.dart';
import 'package:terumbu_kita/data/models/progress.dart';
import 'package:terumbu_kita/data/models/user_profile.dart';

import '../helpers.dart';

void main() {
  final profile = UserProfile(
    nickname: 'Sari',
    avatarId: 0,
    focusHabit: ActionType.tumbler,
    onboardingDone: true,
    createdAt: DateTime(2026, 11, 1),
  );

  Collection midStreakCollection() => const Collection(
    animalsOwned: ['udang', 'nemo'],
    accessoriesOwned: ['udang:0:kuning', 'nemo:0:hijau', 'udang:1:biru'],
  );

  testWidgets('api streak 0 hari tampil abu-abu di kanan atas', (tester) async {
    await pumpTerumbuApp(tester, profile: profile, progress: const Progress());
    final idleFlame = find.byIcon(Icons.local_fire_department_outlined);
    expect(idleFlame, findsOneWidget);
    expect(tester.widget<Icon>(idleFlame).color, AppColors.ashGray);
    expect(find.text('0'), findsOneWidget);
  });

  testWidgets(
    'api streak aktif kuning + angka hari; label tahap pindah ke kartu',
    (tester) async {
      await pumpTerumbuApp(
        tester,
        profile: profile,
        progress: const Progress(streak: 5),
        collection: midStreakCollection(),
      );
      final litFlame = find.byIcon(Icons.local_fire_department);
      expect(litFlame, findsOneWidget);
      expect(tester.widget<Icon>(litFlame).color, AppColors.sunYellow);
      expect(find.text('5'), findsOneWidget);
      // T-06: label tahap tetap ada, kini di kartu ringkasan.
      expect(find.text(AppStrings.reefStageNames['tunas']!), findsOneWidget);
    },
  );

  testWidgets('ketuk api membuka roadmap: tercapai, berikutnya, terkunci', (
    tester,
  ) async {
    await pumpTerumbuApp(
      tester,
      profile: profile,
      progress: const Progress(streak: 5),
      collection: midStreakCollection(),
    );
    await tester.tap(find.byIcon(Icons.local_fire_department));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.streakRoadmapTitle), findsOneWidget);
    // Hari 1..5 tercapai; hari 7 (Blue Tang) berikutnya.
    expect(find.text(AppStrings.streakRoadmapReached), findsNWidgets(5));
    expect(find.text(AppStrings.streakRoadmapNext), findsOneWidget);
    expect(find.text('Blue Tang'), findsOneWidget);
    expect(find.text('Topi Krill (Kuning)'), findsOneWidget);
    expect(
      find.text(
        '${AppStrings.streakRoadmapSubtitle} · '
        '${AppStrings.streakRoadmapCurrent}5'
        '${AppStrings.streakRoadmapCurrentSuffix}',
      ),
      findsOneWidget,
    );

    // Sisa jadwal (termasuk entri terakhir hari 30) tampil saat di-scroll.
    for (
      var i = 0;
      i < 5 && find.text('Jubah Planaria (Merah Muda)').evaluate().isEmpty;
      i++
    ) {
      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pumpAndSettle();
    }
    expect(find.text('Jubah Planaria (Merah Muda)'), findsOneWidget);
    expect(find.text(AppStrings.streakRoadmapLocked), findsWidgets);
  });

  testWidgets('roadmap streak 0: tanpa yang tercapai, hari 1 berikutnya', (
    tester,
  ) async {
    await pumpTerumbuApp(tester, profile: profile, progress: const Progress());
    await tester.tap(find.byIcon(Icons.local_fire_department_outlined));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.streakRoadmapTitle), findsOneWidget);
    expect(find.text(AppStrings.streakRoadmapReached), findsNothing);
    expect(find.text(AppStrings.streakRoadmapNext), findsOneWidget);
    expect(find.text('Udang'), findsOneWidget);
    expect(find.text(AppStrings.streakRoadmapLocked), findsWidgets);
  });
}
