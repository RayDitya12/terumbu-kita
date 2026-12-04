import 'dart:math' as math;

import '../../data/mock/mock_data.dart';
import '../constants/game_rules.dart';
import 'clock.dart';

/// Logika murni deck harian "Pilah Cepat" (spec.md §15 T-14), terpisah dari
/// UI agar dapat diuji tanpa widget.

/// Seed dari tanggal kalender: urutan soal sama sepanjang satu hari dan
/// berganti besoknya.
int miniGameSeedFor(DateTime day) {
  final d = Clock.dateOnly(day);
  return d.year * 10000 + d.month * 100 + d.day;
}

/// Bank cadangan bila aset `assets/mock/quiz.json` kosong/korup
/// (agent.md §4: jangan crash, fallback ke default).
const fallbackQuizBank = <QuizQuestion>[
  QuizQuestion(label: 'Tumbler stainless', recyclable: true),
  QuizQuestion(label: 'Sedotan plastik', recyclable: false),
  QuizQuestion(label: 'Tas kain', recyclable: true),
  QuizQuestion(label: 'Kantong kresek', recyclable: false),
  QuizQuestion(label: 'Botol isi ulang', recyclable: true),
  QuizQuestion(label: 'Gelas styrofoam', recyclable: false),
  QuizQuestion(label: 'Wadah makan sendiri', recyclable: true),
  QuizQuestion(label: 'Sendok plastik sekali pakai', recyclable: false),
  QuizQuestion(label: 'Botol PET', recyclable: false),
  QuizQuestion(label: 'Sedotan stainless', recyclable: true),
];

/// Ambil [size] soal dari bank, diacak deterministik dengan seed [day].
List<QuizQuestion> buildDailyDeck(
  List<QuizQuestion> bank,
  DateTime day, {
  int size = GameRules.miniGameDeckSize,
}) {
  final source = bank.isEmpty ? fallbackQuizBank : bank;
  final deck = [...source]..shuffle(math.Random(miniGameSeedFor(day)));
  return deck.take(math.min(size, deck.length)).toList(growable: false);
}

/// Apakah Pilah Cepat sudah dimainkan pada [day] (sekali sehari).
bool miniGamePlayedOn(DateTime? playedDate, DateTime day) =>
    playedDate != null && Clock.dateOnly(playedDate) == Clock.dateOnly(day);

/// Nilai tersimpan setelah ronde berskor [score] pada [day]: skor baru
/// menggantikan catatan hari sebelumnya; bila hari sama, terbaik dipertahankan.
int recordMiniGameScore({
  required DateTime? playedDate,
  required int storedBest,
  required DateTime day,
  required int score,
}) => miniGamePlayedOn(playedDate, day) ? math.max(storedBest, score) : score;
