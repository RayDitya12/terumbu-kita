import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terumbu_kita/core/constants/app_strings.dart';
import 'package:terumbu_kita/core/utils/chest.dart';
import 'package:terumbu_kita/features/quests/presentation/chest_reveal_dialog.dart';

import '../helpers.dart';

void main() {
  Future<void> mountDialog(WidgetTester tester, ChestReward reward) async {
    installSfxRecorder();
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              showDialog<void>(
                context: context,
                barrierDismissible: false,
                builder: (_) => ChestRevealDialog(reward: reward),
              );
            });
            return const Scaffold();
          },
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> openRevealed(WidgetTester tester, ChestReward reward) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    await mountDialog(tester, reward);
    await tester.pumpAndSettle();
    // Klik pertama pada chest memulai reveal (T-08); dengan
    // disableAnimations reveal langsung ke frame akhir.
    await tester.tap(find.byKey(const Key('chest-reveal-box')));
    await tester.pumpAndSettle();
  }

  testWidgets('hadiah XP: ikon bintang, tanpa sinar berputar', (tester) async {
    await openRevealed(tester, const ChestReward(ChestRewardType.xp, 10));
    expect(find.text(AppStrings.chestRewardTitle), findsOneWidget);
    expect(find.byIcon(Icons.star), findsOneWidget);
    expect(find.byKey(const Key('chest-reveal-rays')), findsNothing);
  });

  testWidgets('hadiah freeze: ikon keping salju', (tester) async {
    await openRevealed(tester, const ChestReward(ChestRewardType.freeze, 1));
    expect(find.byIcon(Icons.ac_unit), findsOneWidget);
    expect(find.byKey(const Key('chest-reveal-rays')), findsNothing);
  });

  testWidgets('base aksesoris baru: ikon + sinar berputar (T-03)', (
    tester,
  ) async {
    await openRevealed(
      tester,
      const ChestReward(
        ChestRewardType.accessoryBase,
        0,
        accessoryKey: 'udang:0:kuning',
      ),
    );
    expect(find.textContaining('Topi Krill'), findsOneWidget);
    expect(find.byIcon(Icons.auto_awesome), findsOneWidget);
    expect(find.byKey(const Key('chest-reveal-rays')), findsOneWidget);
    // Ikon memakai warna asli item yang didapat: kuning (0xFFFFC94D).
    expect(
      tester.widget<Icon>(find.byIcon(Icons.auto_awesome)).color,
      const Color(0xFFFFC94D),
    );
  });

  testWidgets('warna aksesoris baru: ikon palet + sinar berputar', (
    tester,
  ) async {
    await openRevealed(
      tester,
      const ChestReward(
        ChestRewardType.accessoryColor,
        0,
        accessoryKey: 'nemo:0:hijau',
      ),
    );
    expect(find.byIcon(Icons.palette), findsOneWidget);
    expect(find.byKey(const Key('chest-reveal-rays')), findsOneWidget);
    // Topi Krill Hijau → ikon di-tint warna hijau hadiah (0xFF63E6A6).
    expect(
      tester.widget<Icon>(find.byIcon(Icons.palette)).color,
      const Color(0xFF63E6A6),
    );
  });

  // T-16 (spec §15): SFX buka main saat klik pertama, denting hadiah tepat
  // saat letupan (45% dari animasi 3000 ms), bukan setelah jam dinding berlalu.
  testWidgets('SFX chest: buka saat klik pertama, denting saat letupan', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures();
    await mountDialog(tester, const ChestReward(ChestRewardType.xp, 10));

    await tester.tap(find.byKey(const Key('chest-reveal-box')));
    await tester.pump();
    expect(sfxLog, ['chest_open']);

    await tester.pump(const Duration(milliseconds: 1000));
    expect(sfxLog, ['chest_open'], reason: 'letupan belum terjadi');

    await tester.pump(const Duration(milliseconds: 400));
    expect(sfxLog, ['chest_open', 'chest_reward']);

    await tester.pump(const Duration(milliseconds: 1600));
    expect(sfxLog, [
      'chest_open',
      'chest_reward',
    ], reason: 'denting hanya sekali');
  });

  testWidgets('SFX chest: kliklewati langsung memicu denting sekali', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures();
    await mountDialog(tester, const ChestReward(ChestRewardType.freeze, 1));

    await tester.tap(find.byKey(const Key('chest-reveal-box')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(sfxLog, ['chest_open']);

    // Klik kedua melewati animasi: nilai controller langsung 1 sehingga
    // letupan — dan dentingnya — terjadi pada detik itu juga.
    await tester.tap(find.byKey(const Key('chest-reveal-box')));
    await tester.pump();
    expect(sfxLog, ['chest_open', 'chest_reward']);

    await tester.pump(const Duration(milliseconds: 500));
    expect(sfxLog, ['chest_open', 'chest_reward']);
  });
}
