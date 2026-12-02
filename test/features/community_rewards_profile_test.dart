import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terumbu_kita/core/constants/app_strings.dart';
import 'package:terumbu_kita/core/constants/game_rules.dart';
import 'package:terumbu_kita/core/theme/app_colors.dart';
import 'package:terumbu_kita/core/theme/app_theme.dart';
import 'package:terumbu_kita/data/models/app_settings.dart';
import 'package:terumbu_kita/data/models/progress.dart';
import 'package:terumbu_kita/data/models/user_profile.dart';

import '../helpers.dart';

void main() {
  final profile = UserProfile(
    nickname: 'Rani',
    avatarId: 1,
    focusHabit: ActionType.tumbler,
    onboardingDone: true,
    createdAt: DateTime(2026, 11, 1),
  );

  testWidgets('layar komunitas menampilkan counter, leaderboard, dan tim', (
    tester,
  ) async {
    await pumpTerumbuApp(tester, profile: profile);

    await tester.tap(find.text(AppStrings.navCommunity));
    await tester.pumpAndSettle();

    // 1284500 g → 1284,5 kg (format Indonesia).
    expect(find.text('1284,5 kg'), findsOneWidget);
    expect(find.text('Dina'), findsOneWidget);
    expect(find.textContaining('5 anggota'), findsOneWidget);
    await tester.dragUntilVisible(
      find.text(AppStrings.communityRewardsLink),
      find.byType(ListView),
      const Offset(0, -100),
    );
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.communityRewardsLink), findsOneWidget);
  });

  testWidgets('baris kamu ikut terurut di leaderboard sesuai XP (R-01)', (
    tester,
  ) async {
    // Fixture: Dina 120 XP. pengguna 500 XP harus berada di atasnya.
    await pumpTerumbuApp(
      tester,
      profile: profile,
      progress: const Progress(xp: 500),
    );

    await tester.tap(find.text(AppStrings.navCommunity));
    await tester.pumpAndSettle();

    expect(find.text('Rani'), findsOneWidget);
    expect(find.text(AppStrings.communityYouBadge), findsOneWidget);
    expect(find.text('500 XP'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Rani')).dy,
      lessThan(tester.getTopLeft(find.text('Dina')).dy),
    );

    // R-15: nomor peringkat tampil dan pembeda visual tiap peringkat.
    expect(find.byKey(const Key('rank-1')), findsOneWidget);
    expect(find.byKey(const Key('rank-2')), findsOneWidget);
    expect(find.text('1'), findsWidgets);
    Color badgeColor(String key) =>
        (tester.widget<Container>(find.byKey(Key(key))).decoration!
                as BoxDecoration)
            .color!;

    expect(badgeColor('rank-1'), isNot(badgeColor('rank-2')));
  });

  testWidgets('baris kamu turun ke bawah saat XP lebih kecil (R-01)', (
    tester,
  ) async {
    await pumpTerumbuApp(
      tester,
      profile: profile,
      progress: const Progress(xp: 50),
    );

    await tester.tap(find.text(AppStrings.navCommunity));
    await tester.pumpAndSettle();

    expect(
      tester.getTopLeft(find.text('Rani')).dy,
      greaterThan(tester.getTopLeft(find.text('Dina')).dy),
    );
    // Angka XP sama dengan yang dipakai layar Home (progress.xp).
    expect(find.text('50 XP'), findsOneWidget);
  });

  testWidgets('layar hadiah menampilkan voucher mock dengan kuota', (
    tester,
  ) async {
    await pumpTerumbuApp(tester, profile: profile);

    await tester.tap(find.text(AppStrings.navCommunity));
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.text(AppStrings.communityRewardsLink),
      find.byType(ListView),
      const Offset(0, -100),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.communityRewardsLink));
    await tester.pumpAndSettle();

    expect(find.text('Diskon 20%'), findsOneWidget);
    expect(find.textContaining('12/50'), findsOneWidget);
    expect(find.textContaining('Simulasi prototipe'), findsOneWidget);

    await tester.tap(find.text(AppStrings.rewardsRedeem));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.rewardsRedeemMock), findsOneWidget);
  });

  testWidgets('koleksi membuka spesies sesuai total aksi', (tester) async {
    await pumpTerumbuApp(
      tester,
      profile: profile,
      progress: const Progress(totalActions: 31),
    );

    await tester.tap(find.text(AppStrings.navProfile));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.profileCollectionLink));
    await tester.pumpAndSettle();

    expect(find.text('Karang Tanduk'), findsOneWidget);
    expect(find.text('Karang Otak'), findsOneWidget);
    expect(find.text(AppStrings.collectionLocked), findsNothing);
  });

  testWidgets('koleksi mengunci spesies yang belum tercapai', (tester) async {
    await pumpTerumbuApp(tester, profile: profile);

    await tester.tap(find.text(AppStrings.navProfile));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.profileCollectionLink));
    await tester.pumpAndSettle();

    // Hewan pendamping menambah baris "Terkunci" lain; tes ini khusus
    // spesies karang.
    expect(
      find.textContaining('${AppStrings.collectionLocked} · Terbuka pada'),
      findsOneWidget,
    );
  });

  testWidgets('demo mode maju 7 hari menggeser offset tersimpan', (
    tester,
  ) async {
    final repository = await pumpTerumbuApp(tester, profile: profile);

    await tester.tap(find.text(AppStrings.navProfile));
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.text(AppStrings.demoAdvance7),
      find.byType(ListView),
      const Offset(0, -100),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.demoAdvance7));
    await tester.pumpAndSettle();

    final settings = await repository.loadSettings();
    expect(settings.simulatedDateOffsetDays, 7);
    expect(find.text('Offset waktu saat ini: 7 hari'), findsOneWidget);
  });

  testWidgets('tombol utilitas Demo Mode tidak seekeras CTA koral (R-08)', (
    tester,
  ) async {
    await pumpTerumbuApp(tester, profile: profile);

    await tester.tap(find.text(AppStrings.navProfile));
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.text(AppStrings.demoAdvance1),
      find.byType(ListView),
      const Offset(0, -100),
    );
    await tester.pumpAndSettle();

    Color? bgOf(String label) => tester
        .widget<FilledButton>(
          find.ancestor(
            of: find.text(label),
            matching: find.byType(FilledButton),
          ),
        )
        .style
        ?.backgroundColor
        ?.resolve(const <WidgetState>{});

    expect(bgOf(AppStrings.demoAdvance1), isNot(AppColors.coral));
    expect(bgOf(AppStrings.demoSampleData), isNot(AppColors.coral));
    // Destruktif dibedakan: bukan koral dan bukan kuning lama.
    expect(bgOf(AppStrings.demoReset), isNot(AppColors.coral));
    expect(bgOf(AppStrings.demoReset), isNot(AppColors.sunYellow));
    expect(
      bgOf(AppStrings.demoReset),
      AppTheme.light().colorScheme.errorContainer,
    );
  });

  testWidgets(
    'demo mode reset data mengembalikan ke splash setelah konfirmasi',
    (tester) async {
      await pumpTerumbuApp(
        tester,
        profile: profile,
        progress: const Progress(totalActions: 12),
        settings: const AppSettings(simulatedDateOffsetDays: 3),
      );

      await tester.tap(find.text(AppStrings.navProfile));
      await tester.pumpAndSettle();
      await tester.dragUntilVisible(
        find.text(AppStrings.demoReset),
        find.byType(ListView),
        const Offset(0, -100),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.demoReset));
      await tester.pumpAndSettle();

      // Dialog menyebut akibatnya, termasuk offset Demo Mode (R-02).
      expect(find.text(AppStrings.demoResetConfirmTitle), findsOneWidget);
      expect(
        find.textContaining('Offset Demo Mode ikut hilang'),
        findsOneWidget,
      );

      await tester.tap(find.text(AppStrings.demoResetConfirmYes));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.splashCta), findsOneWidget);
    },
  );

  testWidgets('reset tidak berjalan tanpa konfirmasi (R-02)', (tester) async {
    final repository = await pumpTerumbuApp(
      tester,
      profile: profile,
      progress: const Progress(totalActions: 12),
      settings: const AppSettings(simulatedDateOffsetDays: 3),
    );

    await tester.tap(find.text(AppStrings.navProfile));
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.text(AppStrings.demoReset),
      find.byType(ListView),
      const Offset(0, -100),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.demoReset));
    await tester.pumpAndSettle();

    // Batal: tetap di Profil, offset Demo Mode masih tampil, tidak ada reset.
    await tester.tap(find.text(AppStrings.demoResetConfirmNo));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.splashCta), findsNothing);
    expect(find.text(AppStrings.profileScreenTitle), findsOneWidget);
    expect(find.text('Offset waktu saat ini: 3 hari'), findsOneWidget);

    // Reset tidak dipanggil: repository tetap kosong seperti saat boot.
    final progress = await repository.loadProgress();
    expect(progress.totalActions, 0);
    expect(await repository.loadProfile(), isNull);
  });

  testWidgets('demo mode isi data contoh menghasilkan riwayat 2 minggu', (
    tester,
  ) async {
    final repository = await pumpTerumbuApp(tester, profile: profile);

    await tester.tap(find.text(AppStrings.navProfile));
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.text(AppStrings.demoSampleData),
      find.byType(ListView),
      const Offset(0, -100),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.demoSampleData));
    await tester.pumpAndSettle();

    final logs = await repository.loadActionLogs();
    expect(logs, hasLength(28));
    final progress = await repository.loadProgress();
    expect(progress.totalActions, 28);
    expect(progress.streak, greaterThanOrEqualTo(1));
  });

  testWidgets(
    'happy path Demo Mode utuh: isi → geser waktu → reset (spec §6.2)',
    (tester) async {
      final repository = await pumpTerumbuApp(tester, profile: profile);

      // 1. Isi data contoh langsung terlihat di layar Dampak.
      await tester.tap(find.text(AppStrings.navProfile));
      await tester.pumpAndSettle();
      await tester.dragUntilVisible(
        find.text(AppStrings.demoSampleData),
        find.byType(ListView),
        const Offset(0, -100),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.demoSampleData));
      await tester.pumpAndSettle();

      await tester.tap(find.text(AppStrings.navImpact));
      await tester.pumpAndSettle();
      // 14 hari × (tumbler 30 g + sedotan 1 g) = 434 g.
      expect(find.text('434 g'), findsOneWidget);
      expect(find.text(AppStrings.impactNoData), findsNothing);

      // 2. Geser waktu +7 hari: offset tampil dan dapat dibaca pengguna.
      await tester.tap(find.text(AppStrings.navProfile));
      await tester.pumpAndSettle();
      await tester.dragUntilVisible(
        find.text(AppStrings.demoAdvance7),
        find.byType(ListView),
        const Offset(0, -100),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.demoAdvance7));
      await tester.pumpAndSettle();
      expect(find.text('Offset waktu saat ini: 7 hari'), findsOneWidget);

      // 3. Reset dengan konfirmasi → kembali ke splash dan penyimpanan kosong.
      await tester.dragUntilVisible(
        find.text(AppStrings.demoReset),
        find.byType(ListView),
        const Offset(0, -100),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.demoReset));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.demoResetConfirmYes));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.splashCta), findsOneWidget);

      expect(await repository.loadActionLogs(), isEmpty);
      expect((await repository.loadProgress()).totalActions, 0);
      expect(await repository.loadProfile(), isNull);
    },
  );
}
