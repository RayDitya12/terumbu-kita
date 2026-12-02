import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/widgets/sea_app_bar.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/constants/game_rules.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/chest.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/sound.dart';
import '../../../core/utils/streak_rewards.dart';
import '../../../data/models/quest.dart';

/// Quest harian + target mingguan + Mystery Chest (spec.md §6.1 layar 5).
/// CD7: chest sebagai elemen kejutan; CD2: progres misi terlihat.
class QuestsScreen extends ConsumerStatefulWidget {
  const QuestsScreen({super.key});

  @override
  ConsumerState<QuestsScreen> createState() => _QuestsScreenState();
}

class _QuestsScreenState extends ConsumerState<QuestsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final today = ref.read(clockProvider).today;
      ref.read(gameOrchestratorProvider).syncQuests(today);
    });
  }

  Future<void> _openChest() async {
    final today = ref.read(clockProvider).today;
    final reward = await ref.read(gameOrchestratorProvider).openChest(today);
    if (!mounted || reward == null) return;
    await const SoundService().play(Sfx.chestOpen);
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ChestRevealDialog(rewardText: _rewardText(reward)),
    );
  }

  String _rewardText(ChestReward reward) => switch (reward.type) {
    ChestRewardType.xp => '${reward.value} ${AppStrings.chestRewardXp}',
    ChestRewardType.freeze => AppStrings.chestRewardFreeze,
    ChestRewardType.decoration => AppStrings.chestRewardDecoration,
    ChestRewardType.fact => '${AppStrings.chestRewardFact} #${reward.value}',
    ChestRewardType.accessoryBase =>
      '${AppStrings.chestRewardAccessoryBase}${accessoryLabel(reward.accessoryKey ?? '')}',
    ChestRewardType.accessoryColor =>
      '${AppStrings.chestRewardAccessoryColor}${accessoryLabel(reward.accessoryKey ?? '')}',
  };

  void _showDropRates() {
    final theme = Theme.of(context);
    final labels = {
      ChestRewardType.xp: AppStrings.chestRateXp,
      ChestRewardType.freeze: AppStrings.chestRateFreeze,
      ChestRewardType.decoration: AppStrings.chestRateDecoration,
      ChestRewardType.fact: AppStrings.chestRateFact,
      ChestRewardType.accessoryBase: AppStrings.chestRateAccessoryBase,
      ChestRewardType.accessoryColor: AppStrings.chestRateAccessoryColor,
    };
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(AppStrings.chestRatesTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final entry in chestDropRates.entries)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  '${labels[entry.key]}: ${_percentLabel(entry.value)}',
                ),
              ),
            const SizedBox(height: 8),
            Text(
              AppStrings.chestRatesNote,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  static String _percentLabel(double fraction) {
    final percent = fraction * 100;
    if (percent == percent.roundToDouble()) return '${percent.round()}%';
    return '${percent.toStringAsFixed(1).replaceAll('.', ',')}%';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final today = ref.watch(clockProvider).today;
    final quests = ref.watch(questsProvider);
    final daily = quests
        .where((q) => q.date == today && q.id.startsWith('daily-'))
        .firstOrNull;
    final logs = ref.watch(actionLogsProvider);
    final weekStart = Clock.dateOnly(today)
        .subtract(Duration(days: today.weekday - 1));
    final weeklyCount = logs
        .where(
          (l) =>
              Clock.dateOnly(l.timestamp)
                  .isAfter(weekStart.subtract(const Duration(days: 1))),
        )
        .length;
    final chestToday = ref.watch(settingsProvider).lastChestDate;
    final chestOpenable =
        daily?.completed == true &&
        (chestToday == null || Clock.dateOnly(chestToday) != today);
    // R-17: keadaan terkunci ditandai visual (ikon kunci + kartu redup),
    // bukan hanya teks hint.
    final chestLocked = daily?.completed != true;

    return Scaffold(
      appBar: SeaAppBar(title: AppStrings.questTitle),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          16,
          SeaAppBar.contentTopPadding,
          16,
          16,
        ),
        children: [
          _DailyQuestCard(daily: daily),
          const SizedBox(height: 12),
          _WeeklyCard(count: weeklyCount),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.card_giftcard,
                        color: chestLocked
                            ? theme.colorScheme.onSurfaceVariant
                            : AppTheme.coralText(theme.brightness),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Mystery Chest',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: chestLocked
                              ? theme.colorScheme.onSurfaceVariant
                              : null,
                        ),
                      ),
                      IconButton(
                        key: const Key('chest-rates'),
                        tooltip: AppStrings.chestRatesTitle,
                        icon: const Icon(Icons.help_outline, size: 20),
                        color: theme.colorScheme.onSurfaceVariant,
                        onPressed: _showDropRates,
                      ),
                      if (chestLocked) ...[
                        const Spacer(),
                        Icon(
                          Icons.lock,
                          size: 18,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (chestOpenable)
                    FilledButton.icon(
                      icon: const Icon(Icons.bolt),
                      label: const Text(AppStrings.chestOpen),
                      onPressed: _openChest,
                    )
                  else if (daily?.completed == true)
                    Text(
                      AppStrings.chestOpenedToday,
                      style: theme.textTheme.bodyMedium,
                    )
                  else
                    Text(
                      AppStrings.chestLockedHint,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          // CD6: event musiman (banner simulasi) + pintu mini-game (CD7).
          Card(
            color: AppColors.coralTint,
            child: ListTile(
              // Latar tint selalu terang, jadi teks & ikon pakai tinta gelap.
              textColor: AppColors.ink,
              iconColor: AppColors.coralInk,
              leading: const Icon(Icons.local_activity),
              title: const Text(AppStrings.eventTitle),
              subtitle: const Text(AppStrings.eventBody),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/minigame'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Animasi pembukaan chest selama 3 detik: kotak bergoyang, meletup, lalu
/// hadiahnya muncul (CD7: kejutan terasa bernilai, bukan dialog instan).
/// Ketuk dialog untuk melewati animasi; ketuk lagi (atau Simpan) untuk tutup.
class _ChestRevealDialog extends StatefulWidget {
  const _ChestRevealDialog({required this.rewardText});

  final String rewardText;

  @override
  State<_ChestRevealDialog> createState() => _ChestRevealDialogState();
}

class _ChestRevealDialogState extends State<_ChestRevealDialog>
    with SingleTickerProviderStateMixin {
  static const _totalMs = 3000;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: _totalMs),
  )..forward();

  Timer? _rewardCue;

  @override
  void initState() {
    super.initState();
    // Denting hadiah menyatu dengan letupan (±45% animasi).
    _rewardCue = Timer(
      const Duration(milliseconds: 1350),
      () => const SoundService().play(Sfx.chestReward),
    );
  }

  @override
  void dispose() {
    _rewardCue?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onTapDialog() {
    if (_controller.value < 1) {
      _controller.stop();
      _controller.value = 1;
      return;
    }
    Navigator.of(context).pop();
  }

  static double _easeOut(double t) => 1 - math.pow(1 - t, 3).toDouble();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final coral = AppTheme.coralText(theme.brightness);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        final shaking = t < 0.45;
        final angle = shaking ? math.sin(t * 70) * 0.16 : 0.0;
        final pop = shaking
            ? 1.0
            : 1 + 0.5 * _easeOut(((t - 0.45) / 0.15).clamp(0.0, 1.0));
        final boxFading = t > 0.6;
        final boxOpacity = boxFading
            ? (1 - (t - 0.6) / 0.15).clamp(0.0, 1.0)
            : 1.0;
        final reveal = _easeOut(((t - 0.55) / 0.35).clamp(0.0, 1.0));
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _onTapDialog,
          child: Dialog(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: 150,
                    width: double.infinity,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Letupan cahaya saat kotak terbuka.
                        Opacity(
                          opacity: t < 0.45
                              ? 0
                              : (reveal * 0.9).clamp(0.0, 1.0),
                          child: Container(
                            width: 120 * (0.6 + reveal),
                            height: 120 * (0.6 + reveal),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  coral.withValues(alpha: 0.55),
                                  coral.withValues(alpha: 0.0),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Opacity(
                          opacity: boxOpacity,
                          child: Transform.rotate(
                            angle: angle,
                            child: Transform.scale(
                              scale: shaking ? 1.0 : pop * boxOpacity,
                              child: Icon(
                                Icons.card_giftcard,
                                size: 72,
                                color: coral,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Opacity(
                    opacity: reveal,
                    child: Column(
                      children: [
                        Text(
                          AppStrings.chestRewardTitle,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          widget.rewardText,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 16),
                        if (reveal > 0.99)
                          FilledButton(
                            key: const Key('chest-reveal-confirm'),
                            onPressed: () => Navigator.of(context).pop(),
                            child: const Text('Simpan'),
                          ),
                      ],
                    ),
                  ),
                  // Petunjuk lewati selama animasi berjalan.
                  if (t < 1)
                    Text(
                      AppStrings.chestTapToSkip,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DailyQuestCard extends StatelessWidget {
  const _DailyQuestCard({required this.daily});

  final Quest? daily;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final quest = daily;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              quest?.title ?? AppStrings.questDailyLoading,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: quest == null
                    ? 0
                    : (quest.progress / quest.targetCount).clamp(0.0, 1.0),
                minHeight: 10,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              quest == null
                  ? AppStrings.questDailyReward
                  : quest.completed
                  ? AppStrings.questCompleted
                  : '${quest.progress}/${quest.targetCount} '
                        '${AppStrings.questProgressFormat} · '
                        '${AppStrings.questDailyReward}',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _WeeklyCard extends StatelessWidget {
  const _WeeklyCard({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final done = count >= GameRules.weeklyActionTarget;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppStrings.questWeeklyTitle,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              done
                  ? AppStrings.questWeeklyDone
                  : '${AppStrings.questWeeklyBody} ($count/'
                        '${GameRules.weeklyActionTarget})',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 10),
            // R-14 (spec §14): bar seperti XP bar Home, bukan teks saja.
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                key: const Key('weekly-progress'),
                value: (count / GameRules.weeklyActionTarget).clamp(0.0, 1.0),
                minHeight: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
