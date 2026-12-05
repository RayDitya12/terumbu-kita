import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/game_logic.dart';
import '../../../core/utils/streak_rewards.dart';
import '../../../data/mock/mock_data.dart';
import '../../../data/models/app_settings.dart';
import '../../../shared/widgets/companion_art.dart';
import '../../../shared/widgets/mock_reef_scene.dart';
import '../../../shared/widgets/sea_app_bar.dart';

/// Halaman kunjungan profil orang lain (spec.md §15 T-17).
///
/// Seluruh isinya data mock dari `assets/mock/community.json` — tidak ada
/// akun, backend, atau orang sungguhan (spec.md §2.3). Terumbu orang itu
/// dirender dengan pelukis yang sama seperti Home supaya hewan dan aksesoris
/// terpasang benar-benar terlihat, bukan daftar teks.
///
/// CD5: melihat koleksi orang lain membuat target sosial konkret.
class VisitProfileScreen extends ConsumerWidget {
  const VisitProfileScreen({super.key, required this.profileId});

  final String profileId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quality = ref.watch(settingsProvider).effectQuality;
    final community = ref.watch(communityProvider);

    return Scaffold(
      appBar: SeaAppBar(title: AppStrings.visitTitle),
      body: community.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(AppStrings.impactNoData)),
        data: (data) {
          final profile = data.profileById(profileId);
          if (profile == null) {
            return Center(child: Text(AppStrings.impactNoData));
          }
          return _VisitBody(profile: profile, quality: quality);
        },
      ),
    );
  }
}

class _VisitBody extends StatelessWidget {
  const _VisitBody({required this.profile, required this.quality});

  final VisitProfile profile;
  final EffectQuality quality;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final level = levelFromTotalXp(profile.xp);
    final stage = reefStageFor(profile.totalActions);
    // Profil korup (nama kosong) tidak boleh membuat halaman crash.
    final initial = profile.name.isEmpty ? '?' : profile.name.characters.first;
    final avatarColor =
        AppColors.avatarPalette[profile.name.hashCode.abs() %
            AppColors.avatarPalette.length];
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        16,
        SeaAppBar.contentTopPadding,
        16,
        16,
      ),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: avatarColor,
                      child: Text(
                        initial,
                        style: const TextStyle(color: AppColors.foam),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            key: const ValueKey('visit-name'),
                            profile.name,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '${AppStrings.profileTitleLabel}: '
                            '${userTitle(level: level, badges: profile.badges.toSet())}'
                            ' · ${AppStrings.homeLevel} $level'
                            ' · ${profile.xp} XP',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  AppStrings.visitBadgesTitle,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                if (profile.badges.isEmpty)
                  Text(
                    AppStrings.visitNoBadges,
                    style: theme.textTheme.bodySmall,
                  )
                else
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final id in profile.badges)
                        KeyedSubtree(
                          key: ValueKey('visit-badge-$id'),
                          child: Chip(
                            visualDensity: VisualDensity.compact,
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            avatar: Icon(
                              Icons.workspace_premium,
                              size: 16,
                              color: AppTheme.coralText(theme.brightness),
                            ),
                            label: Text(
                              AppStrings.badgeNames[id] ?? id,
                              style: theme.textTheme.labelSmall,
                            ),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        ClipRRect(
          key: const ValueKey('visit-reef'),
          borderRadius: BorderRadius.circular(18),
          child: SizedBox(
            height: 210,
            child: DecoratedBox(
              decoration: const BoxDecoration(gradient: reefBackgroundGradient),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: MockReefScene(
                      companions: [
                        for (final c in profile.companions) c.animalId,
                      ],
                      companionNames: profile.companionNames,
                      accessories: profile.equippedKeys,
                      totalActions: profile.totalActions,
                      reefHealth: profile.reefHealth,
                      quality: quality,
                    ),
                  ),
                  Positioned(
                    left: 10,
                    bottom: 10,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.32),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        child: Text(
                          '${AppStrings.visitReefLabel}: '
                          '${AppStrings.reefStageNames[stage.name]}',
                          style: const TextStyle(
                            color: AppColors.foam,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          AppStrings.visitCompanionsTitle,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        if (profile.companions.isEmpty)
          Text(AppStrings.visitNoCompanions, style: theme.textTheme.bodySmall)
        else
          for (final companion in profile.companions)
            Card(
              child: ListTile(
                key: ValueKey('visit-companion-${companion.animalId}'),
                leading: CompanionAvatar(
                  animalId: companion.animalId,
                  accessoryKeys: companion.worn,
                  diameter: 44,
                ),
                title: Text(companion.displayName),
                subtitle: Text(
                  companion.worn.isEmpty
                      ? AppStrings.visitNoAccessory
                      : companion.worn.map(accessoryLabel).join(' · '),
                ),
              ),
            ),
        const SizedBox(height: 12),
        Card(
          color: AppColors.seaTint,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline, color: AppColors.teal),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    AppStrings.visitMockNote,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
