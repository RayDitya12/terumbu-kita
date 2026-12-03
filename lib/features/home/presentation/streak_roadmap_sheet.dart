import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/streak_rewards.dart';
import '../../../data/models/collection.dart';

enum _RoadmapState { reached, next, locked }

/// Roadmap streak (spec.md §15 T-05): bottom sheet timeline jadwal pasti
/// hari 1–30 yang dibuka dari ketukan ikon api di Home — status tercapai,
/// hadiah berikutnya, dan sisa jadwal terkunci.
///
/// CD6: hadiah yang sudah pasti dan terlihat bikin pengguna menanti hari
/// berikutnya; tanpa spoiler acak karena jadwal memang deterministik.
class StreakRoadmapSheet extends StatelessWidget {
  const StreakRoadmapSheet({
    super.key,
    required this.streak,
    required this.collection,
  });

  final int streak;
  final Collection collection;

  static bool _achieved(StreakScheduleEntry entry, Collection collection) =>
      entry.isAnimal
      ? collection.animalsOwned.contains(entry.animalId)
      : collection.accessoriesOwned.contains(entry.accessoryKey);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final achieved = [
      for (final entry in streakRewardSchedule) _achieved(entry, collection),
    ];
    final nextIndex = achieved.indexOf(false);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.local_fire_department,
                  color: streak > 0 ? AppColors.sunYellow : AppColors.ashGray,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    AppStrings.streakRoadmapTitle,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            Text(
              '${AppStrings.streakRoadmapSubtitle} · '
              '${AppStrings.streakRoadmapCurrent}$streak'
              '${AppStrings.streakRoadmapCurrentSuffix}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                itemCount: streakRewardSchedule.length,
                separatorBuilder: (context, index) => const SizedBox(height: 6),
                itemBuilder: (context, index) {
                  final entry = streakRewardSchedule[index];
                  return _RoadmapRow(
                    entry: entry,
                    // T-13 (spec §15): hewan memakai nama kustom bila ada.
                    label: entry.isAnimal
                        ? companionDisplay(collection, entry.animalId)
                        : accessoryLabel(entry.accessoryKey!),
                    state: achieved[index]
                        ? _RoadmapState.reached
                        : index == nextIndex
                        ? _RoadmapState.next
                        : _RoadmapState.locked,
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            Text(
              AppStrings.streakRoadmapFooter,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoadmapRow extends StatelessWidget {
  const _RoadmapRow({
    required this.entry,
    required this.label,
    required this.state,
  });

  final StreakScheduleEntry entry;
  final String label;
  final _RoadmapState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reached = state == _RoadmapState.reached;
    final next = state == _RoadmapState.next;
    final accent = reached
        ? AppColors.teal
        : next
        ? AppColors.coral
        : AppColors.ashGray;
    final status = reached
        ? AppStrings.streakRoadmapReached
        : next
        ? AppStrings.streakRoadmapNext
        : AppStrings.streakRoadmapLocked;
    final accessoryColor = entry.isAnimal
        ? null
        : accessoryColorOf(entry.accessoryKey!)?.argb;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: accent.withValues(
          alpha: next
              ? 0.14
              : reached
              ? 0.10
              : 0.06,
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accent.withValues(alpha: 0.18),
              border: Border.all(color: accent, width: 1.6),
            ),
            child: reached
                ? Icon(Icons.check, size: 18, color: accent)
                : Text(
                    '${entry.day}',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
          ),
          const SizedBox(width: 10),
          Icon(
            entry.isAnimal
                ? Icons.pets
                : next
                ? Icons.card_giftcard
                : Icons.auto_awesome,
            size: 18,
            color: state == _RoadmapState.locked
                ? AppColors.ashGray
                : accessoryColor == null
                ? accent
                : Color(accessoryColor),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: state == _RoadmapState.locked
                    ? theme.colorScheme.onSurfaceVariant
                    : null,
              ),
            ),
          ),
          Text(
            '${AppStrings.streakRoadmapDay} ${entry.day}',
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            status,
            style: theme.textTheme.labelSmall?.copyWith(
              color: accent,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
