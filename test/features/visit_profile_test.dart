import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terumbu_kita/core/constants/app_strings.dart';
import 'package:terumbu_kita/core/constants/game_rules.dart';
import 'package:terumbu_kita/core/utils/streak_rewards.dart';
import 'package:terumbu_kita/data/models/user_profile.dart';
import 'package:terumbu_kita/features/community/presentation/visit_profile_screen.dart';
import 'package:terumbu_kita/shared/widgets/mock_reef_scene.dart';

import '../helpers.dart';

final _profile = UserProfile(
  nickname: 'Rani',
  avatarId: 1,
  focusHabit: ActionType.tumbler,
  onboardingDone: true,
  createdAt: DateTime(2026, 11, 1),
);

/// Buka tab Komunitas (fixture: Dina 120 XP punya profil, Oki tidak).
Future<void> openCommunity(WidgetTester tester) async {
  await pumpTerumbuApp(tester, profile: _profile);
  await tester.tap(find.text(AppStrings.navCommunity));
  await tester.pumpAndSettle();
}

/// Teks di dalam layar kunjungan saja — layar Komunitas masih menempel di
/// bawah rute yang di-push, jadi pencarian global akan menemukan dua baris.
Finder inVisit(Finder matcher) =>
    find.descendant(of: find.byType(VisitProfileScreen), matching: matcher);

void main() {
  testWidgets('baris leaderboard membuka kunjungan dengan badge dan hewan', (
    tester,
  ) async {
    await openCommunity(tester);

    await tester.tap(find.text('Dina'));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.visitTitle), findsOneWidget);
    expect(inVisit(find.text('Dina')), findsOneWidget);
    // 120 XP = Level 2 (50 XP habis untuk Level 1) dengan gelar dari spec.
    expect(
      inVisit(find.textContaining('${AppStrings.homeLevel} 2')),
      findsOneWidget,
    );
    expect(inVisit(find.textContaining('120 XP')), findsOneWidget);
    expect(
      inVisit(find.text(AppStrings.badgeNames['streak_7']!)),
      findsOneWidget,
    );
    expect(
      inVisit(find.text(AppStrings.badgeNames['penyelam_baru']!)),
      findsOneWidget,
    );
    expect(inVisit(find.text('Kiki')), findsOneWidget);
    expect(
      inVisit(find.textContaining(accessoryLabel('udang:0:kuning'))),
      findsOneWidget,
    );
    expect(
      inVisit(find.textContaining(accessoryLabel('udang:1:biru'))),
      findsOneWidget,
    );
    // Mock §2.3: halaman menyebut dirinya data contoh.
    expect(inVisit(find.text(AppStrings.visitMockNote)), findsOneWidget);
  });

  testWidgets('terumbu kunjungan dirender dari data mock orang itu', (
    tester,
  ) async {
    await openCommunity(tester);

    await tester.tap(find.text('Dina'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('visit-reef')), findsOneWidget);
    final scene = tester.widget<MockReefScene>(find.byType(MockReefScene));
    // Hewan + aksesoris terpasang yang sama dengan yang ditampilkan kartu.
    expect(scene.companions, ['udang']);
    expect(scene.companionNames, {'udang': 'Kiki'});
    expect(scene.accessories, ['udang:0:kuning', 'udang:1:biru']);
    expect(scene.totalActions, 20);
    expect(scene.reefHealth, 100);
  });

  testWidgets('kartu profil dibaca sebelum terumbu', (tester) async {
    await openCommunity(tester);

    await tester.tap(find.text('Dina'));
    await tester.pumpAndSettle();

    // Urutan halaman: identitas orangnya di atas, akuariumnya di bawah.
    final name = tester.getRect(
      inVisit(find.byKey(const ValueKey('visit-name'))),
    );
    final reef = tester.getRect(find.byKey(const ValueKey('visit-reef')));
    expect(name.bottom, lessThanOrEqualTo(reef.top));
  });

  testWidgets('anggota tim dapat diketuk dan keadaan kosong ikut tampil', (
    tester,
  ) async {
    await openCommunity(tester);

    await tester.dragUntilVisible(
      find.byKey(const ValueKey('team-member-eka')),
      find.byType(ListView),
      const Offset(0, -100),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('team-member-eka')));
    await tester.pumpAndSettle();

    expect(inVisit(find.text('Eka')), findsOneWidget);
    expect(inVisit(find.text(AppStrings.visitNoBadges)), findsOneWidget);
    expect(inVisit(find.text(AppStrings.visitNoCompanions)), findsOneWidget);
    // 25 aksi = tahap Terumbu Subur (spec §7.2).
    expect(
      inVisit(find.text('${AppStrings.visitReefLabel}: Terumbu Subur')),
      findsOneWidget,
    );
    // Aksesoris orang belum ada → tidak ada daftar kosong yang menyesatkan.
    expect(find.byType(MockReefScene), findsOneWidget);
  });

  testWidgets('baris tanpa profil mock tetap tidak dapat diketuk', (
    tester,
  ) async {
    await openCommunity(tester);

    await tester.tap(find.text('Oki'));
    await tester.pumpAndSettle();

    expect(find.byType(VisitProfileScreen), findsNothing);
    // Tanpa panah kunjungan pada baris yang memang tidak membuka apa pun.
    final trailing = tester.widget<ListTile>(
      find
          .ancestor(of: find.text('Oki'), matching: find.byType(ListTile))
          .first,
    );
    expect(trailing.onTap, isNull);
  });

  testWidgets('baris "kamu" tidak membuka halaman kunjungan', (tester) async {
    await openCommunity(tester);

    await tester.tap(find.text('Rani'));
    await tester.pumpAndSettle();

    expect(find.byType(VisitProfileScreen), findsNothing);
  });

  testWidgets('tombol kembali membawa pengguna ke Komunitas', (tester) async {
    await openCommunity(tester);

    await tester.tap(find.text('Dina'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.byType(VisitProfileScreen), findsNothing);
    expect(find.text(AppStrings.communityLeaderboard), findsOneWidget);
  });
}
