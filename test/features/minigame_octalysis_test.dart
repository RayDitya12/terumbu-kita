import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terumbu_kita/core/constants/app_strings.dart';
import 'package:terumbu_kita/core/constants/game_rules.dart';
import 'package:terumbu_kita/core/utils/clock.dart';
import 'package:terumbu_kita/core/utils/mini_game.dart';
import 'package:terumbu_kita/core/utils/sound.dart';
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

  /// Buka layar Pilah Cepat lewat Profil (satu-satunya jalur UI).
  Future<void> openMiniGame(WidgetTester tester) async {
    await tester.tap(find.text(AppStrings.navProfile));
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.text(AppStrings.miniGameTitle),
      find.byType(ListView),
      const Offset(0, -100),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.miniGameTitle));
    await tester.pumpAndSettle();
  }

  testWidgets('mini-game: menjawab 10 item memberi skor dan XP', (
    tester,
  ) async {
    final repository = await pumpTerumbuApp(tester, profile: profile);

    await openMiniGame(tester);

    expect(find.text(AppStrings.miniGamePrompt), findsOneWidget);

    // Jawab seluruh deck dengan kebenaran penuh memakai urutan yang sama
    // dengan layar: bank asset diacak seed tanggal (T-14).
    final deck = buildDailyDeck(quizBankFromAsset(), Clock().today);
    expect(deck, hasLength(GameRules.miniGameDeckSize));
    for (final item in deck) {
      await tester.tap(
        item.recyclable
            ? find.byKey(const Key('answer-reuse'))
            : find.byKey(const Key('answer-once')),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();

    expect(
      find.text(AppStrings.miniGameScoreText(GameRules.miniGameDeckSize)),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('claim-reward')));
    await tester.pumpAndSettle();

    final progress = await repository.loadProgress();
    expect(
      progress.xp,
      GameRules.miniGameDeckSize * GameRules.miniGameXpPerCorrect,
    );
    final settings = await repository.loadSettings();
    expect(Clock.dateOnly(settings.miniGameDate!), Clock().today);
    expect(settings.miniGameBestScore, GameRules.miniGameDeckSize);
  });

  testWidgets(
    'mini-game: setelah selesai, hari yang sama tampil "kembali besok"',
    (tester) async {
      await pumpTerumbuApp(tester, profile: profile);

      await openMiniGame(tester);
      final deck = buildDailyDeck(quizBankFromAsset(), Clock().today);
      for (final item in deck) {
        await tester.tap(
          item.recyclable
              ? find.byKey(const Key('answer-reuse'))
              : find.byKey(const Key('answer-once')),
        );
        await tester.pump();
      }
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('claim-reward')));
      await tester.pumpAndSettle();

      // Banner XP global menutupi bagian atas layar; tutup dulu supaya
      // tombol Profil dapat diketuk lagi.
      await tester.tap(find.byKey(const Key('reward-banner-close')));
      await tester.pumpAndSettle();

      await openMiniGame(tester);

      expect(find.text(AppStrings.miniGameLockedTitle), findsOneWidget);
      expect(
        find.text(AppStrings.miniGameLockedBody(GameRules.miniGameDeckSize)),
        findsOneWidget,
      );
      expect(find.text(AppStrings.miniGamePrompt), findsNothing);
      expect(find.byKey(const Key('answer-once')), findsNothing);
    },
  );

  testWidgets('mini-game: SFX benar/salah/selesai diputar (T-15)', (
    tester,
  ) async {
    await pumpTerumbuApp(tester, profile: profile);

    await openMiniGame(tester);
    final deck = buildDailyDeck(quizBankFromAsset(), Clock().today);

    // Salah di soal pertama, benar di sisanya sampai deck habis.
    final first = deck.first;
    await tester.tap(
      first.recyclable
          ? find.byKey(const Key('answer-once'))
          : find.byKey(const Key('answer-reuse')),
    );
    await tester.pump();
    expect(sfxLog, contains(SoundService.assetName(Sfx.error)));

    for (final item in deck.skip(1)) {
      await tester.tap(
        item.recyclable
            ? find.byKey(const Key('answer-reuse'))
            : find.byKey(const Key('answer-once')),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();

    expect(sfxLog, contains(SoundService.assetName(Sfx.action)));
    expect(sfxLog, contains(SoundService.assetName(Sfx.levelUp)));
  });

  testWidgets('layar octalysis menampilkan radar dan keseimbangan', (
    tester,
  ) async {
    await pumpTerumbuApp(tester, profile: profile);

    await tester.tap(find.text(AppStrings.navProfile));
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.text(AppStrings.octalysisTitle),
      find.byType(ListView),
      const Offset(0, -100),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.octalysisTitle));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.octalysisIntro), findsOneWidget);
    expect(find.textContaining('White Hat'), findsOneWidget);

    // R-07: dua seri (target §4.2 + penilaian tim) dengan legenda.
    final radar = tester.widget<RadarChart>(find.byType(RadarChart));
    final sets = radar.data.dataSets;
    expect(sets, hasLength(2));
    expect(sets.first.dataEntries.map((e) => e.value).toList(), <double>[
      8,
      8,
      6,
      8,
      7,
      4,
      5,
      5,
    ]);
    expect(find.text(AppStrings.octalysisLegendTarget), findsOneWidget);
    expect(find.text(AppStrings.octalysisLegendAchieved), findsOneWidget);
  });

  testWidgets('banner event musiman tampil di layar Misi', (tester) async {
    await pumpTerumbuApp(tester, profile: profile);

    await tester.tap(find.text(AppStrings.navQuest));
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.text(AppStrings.eventTitle),
      find.byType(ListView),
      const Offset(0, -100),
    );
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.eventBody), findsOneWidget);
  });
}
