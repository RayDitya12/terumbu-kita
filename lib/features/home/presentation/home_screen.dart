import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/constants/game_rules.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/game_logic.dart';
import '../../../data/models/collection.dart';
import '../../../data/models/progress.dart';
import '../../../data/models/user_profile.dart';
import '../../../shared/widgets/reef_scene.dart';
import 'streak_roadmap_sheet.dart';

/// Home (Terumbu) — spec.md §6.1 layar 3.
/// Tahap 2: visual statis; angka XP/streak/dampak sudah terhubung ke
/// provider agar Tahap 3 tinggal mengisi logikanya.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    // Win-State #1: tampilkan dialog "terumbu lahir" sekali setelah
    // onboarding selesai (spec.md §3.3).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final notifier = ref.read(profileProvider.notifier);
      if (notifier.winStatePending) {
        notifier.consumeWinState();
        _showReefBornDialog();
      }
    });
  }

  // T-05 (spec §15): ketukan ikon api membuka roadmap streak hari 1–30.
  void _openStreakRoadmap(
    BuildContext context, {
    required int streak,
    required Collection collection,
  }) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) =>
          StreakRoadmapSheet(streak: streak, collection: collection),
    );
  }

  void _showReefBornDialog() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Row(
            children: [
              const Icon(Icons.waves, color: AppColors.coral),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  AppStrings.winReefBornTitle,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          content: Text(AppStrings.winReefBornBody),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text(AppStrings.winReefBornCta),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final profile = ref.watch(profileProvider);
    final progress = ref.watch(progressProvider);
    final totalGrams = ref
        .watch(actionLogsProvider)
        .fold<double>(0, (sum, log) => sum + log.plasticGrams);
    final collection = ref.watch(collectionProvider);
    final stage = reefStageFor(progress.totalActions);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Scene Home gelap; AppBar layar lain mengatur dirinya sendiri.
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            const DecoratedBox(
              decoration: BoxDecoration(gradient: reefBackgroundGradient),
            ),
            // Area terumbu: dari bawah judul sampai tepat di atas kartu ringkasan.
            Positioned(
              left: 0,
              right: 0,
              bottom: 268,
              top: MediaQuery.sizeOf(context).height * 0.16,
              child: const ReefScene(),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _HeaderRow(
                      profile: profile,
                      progress: progress,
                      onStreakTap: () => _openStreakRoadmap(
                        context,
                        streak: progress.streak,
                        collection: collection,
                      ),
                    ),
                    const Spacer(),
                    _ReefSummaryCard(
                      progress: progress,
                      stage: stage,
                      totalGrams: totalGrams,
                      theme: theme,
                    ),
                    const SizedBox(height: 12),
                    // Tombol jempol paling bawah: aksi utama paling dekat.
                    FilledButton.icon(
                      icon: const Icon(Icons.add_circle_outline),
                      label: const Text(AppStrings.homeLogAction),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.coral,
                        foregroundColor: AppColors.ink,
                        minimumSize: const Size(0, 60),
                      ),
                      onPressed: () => context.push('/log-action'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderRow extends StatelessWidget {
  const _HeaderRow({
    required this.profile,
    required this.progress,
    required this.onStreakTap,
  });

  final UserProfile? profile;
  final Progress progress;
  final VoidCallback onStreakTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lit = progress.streak > 0;
    // T-06 (spec §15): api besar + angka hari menempati kanan atas;
    // streak 0 hari membuat api abu-abu. CD8: api padam mengajak menyalakan
    // lagi, bukan menghukum. Ketukan membuka roadmap streak (T-05).
    return Row(
      children: [
        Expanded(
          child: Text(
            '${AppStrings.homeGreetingPrefix} ${profile?.nickname ?? ''}',
            style: theme.textTheme.titleLarge?.copyWith(
              color: AppColors.foam,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Semantics(
          button: true,
          label: AppStrings.streakRoadmapOpen,
          child: GestureDetector(
            onTap: onStreakTap,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    lit
                        ? Icons.local_fire_department
                        : Icons.local_fire_department_outlined,
                    size: 34,
                    color: lit ? AppColors.sunYellow : AppColors.ashGray,
                  ),
                  const SizedBox(width: 4),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${progress.streak}',
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: lit ? AppColors.foam : AppColors.ashGray,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        AppStrings.homeStreakDays,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: lit ? AppColors.foam : AppColors.ashGray,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ReefSummaryCard extends StatelessWidget {
  const _ReefSummaryCard({
    required this.progress,
    required this.stage,
    required this.totalGrams,
    required this.theme,
  });

  final Progress progress;
  final ReefStage stage;
  final double totalGrams;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final xpNeeded = GameRules.xpNeededForLevel(progress.level);
    final nextStageActions = actionsUntilNextReefStage(progress.totalActions);
    return Card(
      color: theme.colorScheme.surface.withValues(alpha: 0.94),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${AppStrings.homeLevel} ${progress.level}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  '${progress.xp} / $xpNeeded XP',
                  style: theme.textTheme.labelMedium,
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: (progress.xp / xpNeeded).clamp(0.0, 1.0),
                minHeight: 10,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                // T-06 (spec §15): label tahap pindah ke kartu, tempat api
                // kecil sebelumnya.
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.teal.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    AppStrings.reefStageNames[stage.name]!,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: AppColors.teal,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  '${Formatters.grams(totalGrams)} '
                  '${AppStrings.homeImpactCompact}',
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
            if (nextStageActions != null) ...[
              const SizedBox(height: 10),
              Text(
                Formatters.nextReefStageHint(nextStageActions),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
