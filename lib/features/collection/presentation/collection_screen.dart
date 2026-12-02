import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/widgets/sea_app_bar.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/streak_rewards.dart';
import '../../../shared/widgets/companion_art.dart';

/// Koleksi pengguna (spec.md §6.1 layar 8): spesies, dekorasi, badge.
/// CD4: rasa memiliki; spesies terbuka bertahap lewat total aksi.
class CollectionScreen extends ConsumerWidget {
  const CollectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final species = ref.watch(speciesProvider);
    final totalActions = ref.watch(progressProvider).totalActions;
    final collection = ref.watch(collectionProvider);
    final profile = ref.watch(profileProvider);

    return Scaffold(
      appBar: SeaAppBar(title: AppStrings.collectionTitle),
      body: species.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(AppStrings.impactNoData)),
        data: (all) => ListView(
          padding: const EdgeInsets.fromLTRB(
            16,
            SeaAppBar.contentTopPadding,
            16,
            16,
          ),
          children: [
            _SectionTitle(AppStrings.collectionSpecies),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final s in all)
                  _SpeciesTile(
                    name: s.name,
                    rarity: s.rarity,
                    unlocked: totalActions >= s.minActions,
                    hint:
                        '${AppStrings.collectionSpeciesHint}'
                        '${s.minActions}'
                        '${AppStrings.collectionSpeciesHintSuffix}',
                  ),
              ],
            ),
            const SizedBox(height: 16),
            _SectionTitle(AppStrings.collectionDecorations),
            Text(
              '${collection.decorationsOwned.length} dekorasi tersimpan '
              '(dari Mystery Chest).',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            _SectionTitle(AppStrings.collectionCompanions),
            for (final companion in streakCompanions)
              _CompanionTile(
                companion: companion,
                owned: collection.animalsOwned.contains(companion.id),
                accessoryKeys: collection.accessoriesOwned
                    .where((key) => key.startsWith('${companion.id}:'))
                    .toList(),
                isAvatar: profile?.selectedCompanion == companion.id,
                onMakeAvatar: () {
                  if (profile == null) return;
                  ref
                      .read(profileProvider.notifier)
                      .save(profile.copyWith(selectedCompanion: companion.id));
                },
              ),
            const SizedBox(height: 16),
            _SectionTitle(AppStrings.collectionBadges),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final id in collection.badges)
                  Chip(
                    avatar: Icon(
                      Icons.workspace_premium,
                      color: AppTheme.coralText(theme.brightness),
                    ),
                    label: Text(AppStrings.badgeNames[id] ?? id),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Text(
      text,
      style: Theme.of(context).textTheme.titleMedium
          ?.copyWith(fontWeight: FontWeight.w800),
    ),
  );
}

/// Ubin satu hewan pendamping: terkunci, terbuka (dengan aksesoris + warna
/// hasil roll), dan tombol memakai hewan sebagai avatar.
class _CompanionTile extends StatelessWidget {
  const _CompanionTile({
    required this.companion,
    required this.owned,
    required this.accessoryKeys,
    required this.isAvatar,
    required this.onMakeAvatar,
  });

  final CompanionDef companion;
  final bool owned;
  final List<String> accessoryKeys;
  final bool isAvatar;
  final VoidCallback onMakeAvatar;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: owned
            ? AppColors.coralTint
            : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (owned)
                CompanionAvatar(
                  animalId: companion.id,
                  accessoryKeys: accessoryKeys,
                )
              else
                const Icon(Icons.lock_outline),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  companion.name,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: owned ? AppColors.ink : null,
                  ),
                ),
              ),
              if (owned && !isAvatar)
                TextButton(
                  key: ValueKey('companion-avatar-${companion.id}'),
                  onPressed: onMakeAvatar,
                  child: const Text(AppStrings.companionMakeAvatar),
                ),
              if (owned && isAvatar)
                Text(
                  AppStrings.companionAvatarActive,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.teal,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            owned
                ? '${accessoryKeys.length} dari $maxAccessoriesPerAnimal aksesoris terkumpul'
                : '${AppStrings.collectionLocked} · '
                      '${AppStrings.companionLockedHint}'
                      '${companion.unlockStreakDay}',
            style: theme.textTheme.labelSmall,
          ),
          if (accessoryKeys.isNotEmpty)
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final key in accessoryKeys)
                  Chip(
                    visualDensity: VisualDensity.compact,
                    avatar: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(accessoryColorOf(key)?.argb ?? 0xFF888888),
                      ),
                    ),
                    label: Text(accessoryLabel(key)),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _SpeciesTile extends StatelessWidget {
  const _SpeciesTile({
    required this.name,
    required this.rarity,
    required this.unlocked,
    required this.hint,
  });

  final String name;
  final String rarity;
  final bool unlocked;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: 150,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: unlocked
            ? AppColors.coralTint
            : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            unlocked ? Icons.eco : Icons.lock_outline,
            color: unlocked ? AppColors.teal : null,
          ),
          const SizedBox(height: 6),
          Text(
            name,
            // Latar ubin terbuka selalu coralTint terang, jadi tinta gelap.
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: unlocked ? AppColors.ink : null,
            ),
          ),
          Text(
            unlocked ? rarity : '${AppStrings.collectionLocked} · $hint',
            style: theme.textTheme.labelSmall?.copyWith(
              color: unlocked ? AppColors.ink : null,
            ),
          ),
        ],
      ),
    );
  }
}
