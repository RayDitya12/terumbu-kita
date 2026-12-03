import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terumbu_kita/core/constants/app_strings.dart';
import 'package:terumbu_kita/core/utils/chest.dart';
import 'package:terumbu_kita/features/quests/presentation/chest_reveal_dialog.dart';

void main() {
  Future<void> openRevealed(WidgetTester tester, ChestReward reward) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('terumbu_kita/sfx'),
          (call) async => true,
        );
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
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
}
