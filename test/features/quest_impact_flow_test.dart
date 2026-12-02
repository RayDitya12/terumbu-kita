import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terumbu_kita/core/constants/app_strings.dart';
import 'package:terumbu_kita/core/providers.dart';
import 'package:terumbu_kita/core/constants/game_rules.dart';
import 'package:terumbu_kita/core/utils/game_logic.dart';
import 'package:terumbu_kita/data/models/action_log.dart';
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

  /// Catat 3 jenis berbeda (aturan Unit A: 1×/jenis/hari) lewat notifier;
  /// satu siklus UI penuh untuk membuktikan layar tetap berfungsi.
  Future<void> logThreeActions(WidgetTester tester) async {
    // Alur UI sekarang lewat orkestrator (R-09): recordAction = log +
    // sinkron quest + bayar hadiah.
    final orchestrator = ProviderScope.containerOf(
      tester.element(find.byType(Navigator).first),
    ).read(gameOrchestratorProvider);
    await orchestrator.recordAction(ActionType.tumbler);
    await orchestrator.recordAction(ActionType.tote);
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.homeLogAction));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(GridView), const Offset(0, -120));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('action-no_straw')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('action-no_straw')));
    await tester.pump();
    await tester.tap(find.text(AppStrings.logActionSubmit));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.winActionCta));
    await tester.pumpAndSettle();
  }

  testWidgets('3 aksi menyelesaikan daily quest (rotasi) dan membuka chest', (
    tester,
  ) async {
    await pumpTerumbuApp(tester, profile: profile);
    await logThreeActions(tester);

    await tester.tap(find.text(AppStrings.navQuest));
    await tester.pumpAndSettle();

    // Quest hari ini (count atau variety) keduanya tercapai oleh 3 jenis
    // baru: count 3/3, variety 3→min(2)=2/2.
    expect(find.text(AppStrings.questCompleted), findsOneWidget);
    await tester.tap(find.text(AppStrings.chestOpen));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.chestRewardTitle), findsOneWidget);
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    // Chest hanya 1x/hari.
    expect(find.text(AppStrings.chestOpenedToday), findsOneWidget);
  });

  testWidgets('tombol ? chest membuka tabel peluang drop', (tester) async {
    await pumpTerumbuApp(tester, profile: profile);
    await tester.tap(find.text(AppStrings.navQuest));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('chest-rates')));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.chestRatesTitle), findsOneWidget);
    expect(find.text('Bonus XP 10: 40%'), findsOneWidget);
    expect(find.text('Streak Freeze: 15%'), findsOneWidget);
    expect(find.text('Dekorasi terumbu: 10%'), findsOneWidget);
    expect(find.text('Fakta laut: 12,5%'), findsOneWidget);
    expect(find.text('Aksesoris baru (base + warna): 7,5%'), findsOneWidget);
    expect(find.text('Warna aksesoris baru: 15%'), findsOneWidget);

    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.chestRatesTitle), findsNothing);
  });

  testWidgets('animasi reveal chest tampil lalu Simpan menutup dialog', (
    tester,
  ) async {
    await pumpTerumbuApp(tester, profile: profile);
    await logThreeActions(tester);
    await tester.tap(find.text(AppStrings.navQuest));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.chestOpen));
    // Catatan: helper mengaktifkan disableAnimations, jadi animasi reveal
    // langsung ke frame akhir saat settle.
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.chestRewardTitle), findsOneWidget);
    expect(find.byIcon(Icons.card_giftcard), findsWidgets);
    await tester.tap(find.byKey(const Key('chest-reveal-confirm')));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.chestRewardTitle), findsNothing);
  });

  testWidgets('animasi chest 3 detik dapat dilewati dengan tap', (
    tester,
  ) async {
    await pumpTerumbuApp(tester, profile: profile);
    await logThreeActions(tester);
    await tester.tap(find.text(AppStrings.navQuest));
    await tester.pumpAndSettle();

    // Helper mematikan animasi agar settle; nyalakan lagi supaya durasi
    // 3 detik berlaku dan fase tengah bisa diuji.
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures();
    await tester.tap(find.text(AppStrings.chestOpen));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final dialog = find.byType(Dialog);
    expect(dialog, findsOneWidget);
    expect(find.text(AppStrings.chestTapToSkip), findsOneWidget);
    expect(find.byKey(const Key('chest-reveal-confirm')), findsNothing);

    // Tap dialog → animasi melompat ke frame akhir.
    await tester.tap(
      find.descendant(of: dialog, matching: find.byIcon(Icons.card_giftcard)),
    );
    await tester.pump();
    expect(find.text(AppStrings.chestTapToSkip), findsNothing);
    expect(find.text(AppStrings.chestRewardTitle), findsOneWidget);
    expect(find.byKey(const Key('chest-reveal-confirm')), findsOneWidget);

    // Tap lagi (lewat tombol Simpan) → dialog tertutup.
    await tester.tap(find.byKey(const Key('chest-reveal-confirm')));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(Dialog), findsNothing);
  });

  testWidgets('target mingguan menampilkan hitungan terhadap 12 aksi', (
    tester,
  ) async {
    await pumpTerumbuApp(tester, profile: profile);
    await logThreeActions(tester);

    await tester.tap(find.text(AppStrings.navQuest));
    await tester.pumpAndSettle();
    expect(find.textContaining('(3/12)'), findsOneWidget);
    expect(find.textContaining('12 aksi minggu ini'), findsOneWidget);

    // R-14: bar progres mingguan seperti XP bar Home.
    final bar = tester.widget<LinearProgressIndicator>(
      find.byKey(const Key('weekly-progress')),
    );
    expect(bar.value, closeTo(3 / 12, 0.001));
  });

  testWidgets('bar mingguan penuh saat target 12 aksi tercapai (R-14)', (
    tester,
  ) async {
    final now = DateTime.now();
    final logs = [
      for (var i = 0; i < 12; i++)
        ActionLog(
          id: 'week-$i',
          actionType: 'tumbler',
          timestamp: now,
          xpGained: 10,
          plasticGrams: 10,
        ),
    ];
    await pumpTerumbuApp(tester, profile: profile, actionLogs: logs);

    await tester.tap(find.text(AppStrings.navQuest));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.questWeeklyDone), findsOneWidget);
    final bar = tester.widget<LinearProgressIndicator>(
      find.byKey(const Key('weekly-progress')),
    );
    expect(bar.value, 1.0);
  });

  testWidgets('layar dampak menampilkan total dan grafik', (tester) async {
    await pumpTerumbuApp(tester, profile: profile);
    await logThreeActions(tester);

    await tester.tap(find.text(AppStrings.navImpact));
    await tester.pumpAndSettle();

    // tumbler 30 g + tote 8 g + sedotan 1 g = 39 g.
    expect(find.text('39 g'), findsOneWidget);
    expect(find.text('≈ 39 sedotan'), findsOneWidget);
    expect(find.text(AppStrings.impactWeekLabel), findsOneWidget);
    expect(find.text(AppStrings.impactNoData), findsNothing);
  });

  testWidgets(
    'grafik dampak: garis bantu, label di atas batang, kartu fakta (R-06)',
    (tester) async {
      await pumpTerumbuApp(tester, profile: profile);
      await logThreeActions(tester);

      await tester.tap(find.text(AppStrings.navImpact));
      await tester.pumpAndSettle();

      final data = tester.widget<BarChart>(find.byType(BarChart)).data;
      expect(data.gridData.show, isTrue);
      expect(data.gridData.drawVerticalLine, isFalse);
      expect(data.titlesData.leftTitles.sideTitles.showTitles, isTrue);
      // Offset positif = label duduk di atas ujung batang, bukan menimpanya.
      var visibleLabels = 0;
      for (final group in data.barGroups) {
        for (final rod in group.barRods) {
          if (rod.label.show) {
            visibleLabels++;
            expect(rod.label.offset.dy, greaterThan(0));
          }
        }
      }
      expect(visibleLabels, greaterThan(0));

      // Ruang bawah diisi kartu fakta dari fixture (spec §7.4).
      expect(find.text(AppStrings.impactFactTitle), findsOneWidget);
      expect(find.text('Fakta A'), findsOneWidget);
      expect(find.textContaining('Sumber: sumber'), findsOneWidget);
    },
  );

  testWidgets('layar dampak kosong memberi pesan memotivasi', (tester) async {
    await pumpTerumbuApp(tester, profile: profile);

    await tester.tap(find.text(AppStrings.navImpact));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.impactNoData), findsOneWidget);
    expect(find.text(AppStrings.impactNoDataHint), findsOneWidget);
  });

  testWidgets('chest terkunci menampilkan ikon kunci dan hint (R-17)', (
    tester,
  ) async {
    await pumpTerumbuApp(tester, profile: profile);

    await tester.tap(find.text(AppStrings.navQuest));
    await tester.pumpAndSettle();

    // Belum ada aksi → quest harian belum selesai → chest terkunci.
    expect(find.byIcon(Icons.lock), findsOneWidget);
    expect(find.text(AppStrings.chestLockedHint), findsOneWidget);
    expect(find.text(AppStrings.chestOpen), findsNothing);
  });

  testWidgets('kartu quest memakai judul rotasi harian (spec §7.2 Unit A)', (
    tester,
  ) async {
    await pumpTerumbuApp(tester, profile: profile);

    await tester.tap(find.text(AppStrings.navQuest));
    await tester.pumpAndSettle();

    final today = DateTime.now();
    final expected = dailyQuestKind(today) == DailyQuestKind.count
        ? AppStrings.questDailyThree
        : AppStrings.questDailyVariety;
    expect(find.text(expected), findsOneWidget);
  });
}
