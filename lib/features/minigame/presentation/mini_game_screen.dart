import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/constants/game_rules.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/mini_game.dart';
import '../../../core/utils/sound.dart';
import '../../../data/mock/mock_data.dart';
import '../../../shared/widgets/sea_app_bar.dart';

/// Mini-game edukatif harian "Pilah Cepat" (spec.md §6.1 layar 6,
/// §15 T-14/T-15): bank soal dari `assets/mock/quiz.json`, urutan diacak
/// dengan seed tanggal, hanya sekali per hari.
/// CD7: cepat & acak; CD2: skor → XP.
class MiniGameScreen extends ConsumerStatefulWidget {
  const MiniGameScreen({super.key});

  @override
  ConsumerState<MiniGameScreen> createState() => _MiniGameScreenState();
}

class _MiniGameScreenState extends ConsumerState<MiniGameScreen> {
  static const totalDuration = Duration(
    seconds: GameRules.miniGameDurationSeconds,
  );

  List<QuizQuestion> _deck = const [];
  int _index = 0;
  int _score = 0;
  Duration _remaining = totalDuration;
  Timer? _timer;
  bool _deckReady = false;
  bool _finished = false;
  bool _locked = false;

  @override
  void initState() {
    super.initState();
    if (miniGamePlayedOn(
      ref.read(settingsProvider).miniGameDate,
      ref.read(clockProvider).today,
    )) {
      _locked = true;
      return;
    }
    unawaited(_start());
  }

  Future<void> _start() async {
    final bank = await ref.read(mockDataProvider).loadQuizQuestions();
    if (!mounted) return;
    setState(() {
      _deck = buildDailyDeck(bank, ref.read(clockProvider).today);
      _deckReady = true;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_remaining.inSeconds <= 1) {
        t.cancel();
        setState(() => _remaining = Duration.zero);
        _finish();
      } else {
        setState(() => _remaining -= const Duration(seconds: 1));
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _answer(bool answerRecyclable) {
    if (_finished || !_deckReady) return;
    final correct = _deck[_index].recyclable == answerRecyclable;
    // T-15: SFX benar/salah memakai aset yang tersedia sekarang
    // (action/error). Swap ke aset final T-16 dilakukan di Tahap 7.
    unawaited(const SoundService().play(correct ? Sfx.action : Sfx.error));
    setState(() {
      if (correct) _score += 1;
      _index += 1;
    });
    if (_index >= _deck.length) _finish();
  }

  /// Menutup ronde: hentikan timer, putar SFX selesai (T-15, placeholder
  /// `levelUp` sampai aset final T-16), lalu simpan hasil harian (T-14).
  void _finish() {
    if (_finished) return;
    _timer?.cancel();
    setState(() => _finished = true);
    unawaited(const SoundService().play(Sfx.levelUp));
    final settings = ref.read(settingsProvider);
    final today = ref.read(clockProvider).today;
    unawaited(
      ref
          .read(settingsProvider.notifier)
          .update(
            settings.copyWith(
              miniGameDate: today,
              miniGameBestScore: recordMiniGameScore(
                playedDate: settings.miniGameDate,
                storedBest: settings.miniGameBestScore,
                day: today,
                score: _score,
              ),
            ),
          ),
    );
  }

  Future<void> _claimReward() async {
    // T-02 (spec §15): klaim XP lewat orkestrator agar banner reward global
    // ikut muncul untuk setiap grant.
    await ref
        .read(gameOrchestratorProvider)
        .claimMiniGameXp(_score * GameRules.miniGameXpPerCorrect);
    if (mounted) context.pop();
  }

  Widget _lockedView(BuildContext context) {
    final theme = Theme.of(context);
    final best = ref.watch(settingsProvider).miniGameBestScore;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.lock_outline,
          size: 72,
          color: AppTheme.coralText(theme.brightness),
        ),
        const SizedBox(height: 12),
        Text(
          AppStrings.miniGameLockedTitle,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Text(AppStrings.miniGameLockedBody(best), textAlign: TextAlign.center),
        const SizedBox(height: 24),
        FilledButton(
          key: const Key('minigame-back'),
          onPressed: () => context.pop(),
          child: const Text(AppStrings.miniGameBack),
        ),
      ],
    );
  }

  Widget _resultView(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.emoji_events,
          size: 72,
          color: AppTheme.coralText(theme.brightness),
        ),
        const SizedBox(height: 12),
        Text(
          AppStrings.miniGameScoreText(_score),
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          AppStrings.miniGameRewardNote(
            _score * GameRules.miniGameXpPerCorrect,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        FilledButton(
          key: const Key('claim-reward'),
          onPressed: _claimReward,
          child: const Text(AppStrings.miniGameClaim),
        ),
      ],
    );
  }

  Widget _playView(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(AppStrings.miniGamePrompt, style: theme.textTheme.bodyMedium),
        const Spacer(),
        Card(
          elevation: 3,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              _deck[_index].label,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        const Spacer(),
        Row(
          children: [
            Expanded(
              child: FilledButton(
                key: const Key('answer-once'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.sunYellow,
                  foregroundColor: AppColors.ink,
                  minimumSize: const Size(0, 64),
                ),
                onPressed: () => _answer(false),
                child: const Text(AppStrings.miniGameOnce),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                key: const Key('answer-reuse'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.teal,
                  foregroundColor: AppColors.foam,
                  minimumSize: const Size(0, 64),
                ),
                onPressed: () => _answer(true),
                child: const Text(AppStrings.miniGameReuse),
              ),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: SeaAppBar(
        title: AppStrings.miniGameTitle,
        actions: [
          if (!_locked && _deckReady && !_finished)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Text(
                  '${_remaining.inSeconds}s',
                  style: theme.textTheme.titleMedium,
                ),
              ),
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(
          20,
          SeaAppBar.contentTopPadding,
          20,
          20,
        ),
        child: _locked
            ? _lockedView(context)
            : !_deckReady
            ? const Center(child: CircularProgressIndicator())
            : _finished
            ? _resultView(context)
            : _playView(context),
      ),
    );
  }
}
