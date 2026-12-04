import 'package:flutter_test/flutter_test.dart';
import 'package:terumbu_kita/core/constants/game_rules.dart';
import 'package:terumbu_kita/core/utils/mini_game.dart';
import 'package:terumbu_kita/data/mock/mock_data.dart';

void main() {
  final bank = [
    for (var i = 0; i < 44; i++)
      QuizQuestion(label: 'Item $i', recyclable: i.isEven),
  ];

  group('buildDailyDeck (T-14)', () {
    test('urutan sama sepanjang satu tanggal', () {
      final a = buildDailyDeck(bank, DateTime(2026, 12, 4, 8));
      final b = buildDailyDeck(bank, DateTime(2026, 12, 4, 23));
      expect(a.map((q) => q.label).toList(), b.map((q) => q.label).toList());
    });

    test('tanggal berbeda menghasilkan urutan berbeda', () {
      final a = buildDailyDeck(bank, DateTime(2026, 12, 4));
      final b = buildDailyDeck(bank, DateTime(2026, 12, 5));
      expect(
        a.map((q) => q.label).toList(),
        isNot(b.map((q) => q.label).toList()),
      );
    });

    test('ukuran deck dibatasi GameRules.miniGameDeckSize', () {
      expect(
        buildDailyDeck(bank, DateTime(2026, 12, 4)),
        hasLength(GameRules.miniGameDeckSize),
      );
    });

    test('bank kosong memakai fallback, bukan crash', () {
      final deck = buildDailyDeck(const [], DateTime(2026, 12, 4));
      expect(deck, hasLength(fallbackQuizBank.length));
    });
  });

  group('sekali sehari (T-14)', () {
    test('miniGamePlayedOn hanya benar untuk tanggal yang sama', () {
      final today = DateTime(2026, 12, 4);
      expect(miniGamePlayedOn(today, today), isTrue);
      expect(miniGamePlayedOn(DateTime(2026, 12, 4, 17), today), isTrue);
      expect(miniGamePlayedOn(DateTime(2026, 12, 3), today), isFalse);
      expect(miniGamePlayedOn(null, today), isFalse);
    });

    test('hari baru mengganti skor; hari sama menyimpan yang terbaik', () {
      expect(
        recordMiniGameScore(
          playedDate: DateTime(2026, 12, 3),
          storedBest: 10,
          day: DateTime(2026, 12, 4),
          score: 4,
        ),
        4,
      );
      expect(
        recordMiniGameScore(
          playedDate: DateTime(2026, 12, 4),
          storedBest: 4,
          day: DateTime(2026, 12, 4),
          score: 7,
        ),
        7,
      );
      expect(
        recordMiniGameScore(
          playedDate: DateTime(2026, 12, 4),
          storedBest: 9,
          day: DateTime(2026, 12, 4),
          score: 2,
        ),
        9,
      );
    });
  });
}
