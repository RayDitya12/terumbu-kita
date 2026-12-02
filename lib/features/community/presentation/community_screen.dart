import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/widgets/sea_app_bar.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/providers.dart';
import '../../../data/mock/mock_data.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';

/// Komunitas (spec.md §6.1 layar 9) — semua data mock (spec.md §7.4).
/// CD5: peringkat & tim; CD1: counter kolektif.
class CommunityScreen extends ConsumerWidget {
  const CommunityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final community = ref.watch(communityProvider);
    // R-01 (spec §14): baris "kamu" ikut terurut, XP sama dengan layar Home.
    final progress = ref.watch(progressProvider);
    final profile = ref.watch(profileProvider);

    return Scaffold(
      appBar: SeaAppBar(title: AppStrings.communityTitle),
      body: community.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(AppStrings.impactNoData)),
        data: (data) {
          final rows = _leaderboardRows(
            data.leaderboard,
            nickname: profile?.nickname,
            userXp: progress.xp,
          );
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              16,
              SeaAppBar.contentTopPadding,
              16,
              16,
            ),
            children: [
              Card(
                color: AppColors.seaTint,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        Formatters.grams(data.nationalCounterGrams.toDouble()),
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.teal,
                        ),
                      ),
                      Text(
                        '${AppStrings.communityNationalLabel} · ${data.joinHint}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _SectionTitle(AppStrings.communityLeaderboard),
              for (final row in rows)
                ListTile(
                  tileColor: row.isYou ? AppColors.seaTint : null,
                  leading: CircleAvatar(
                    child: Text(row.entry.name.characters.first),
                  ),
                  title: Text(row.entry.name),
                  subtitle: row.isYou
                      ? Text(
                          AppStrings.communityYouBadge,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: AppColors.teal,
                            fontWeight: FontWeight.w800,
                          ),
                        )
                      : null,
                  trailing: Text('${row.entry.xp} XP'),
                ),
              const SizedBox(height: 12),
              _SectionTitle(AppStrings.communityTeams),
              for (final team in data.teams)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.groups),
                    title: Text(team.name),
                    subtitle: Text(
                      '${team.memberCount} anggota · '
                      '${team.weeklyContribution} aksi minggu ini',
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              _SectionTitle(AppStrings.communityChallenges),
              Card(
                child: ListTile(
                  leading: Icon(
                    Icons.flag,
                    color: AppTheme.coralText(theme.brightness),
                  ),
                  title: const Text(AppStrings.communityChallengeBody),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                icon: const Icon(Icons.card_giftcard),
                label: const Text(AppStrings.communityRewardsLink),
                onPressed: () => context.push('/rewards'),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Satu baris leaderboard: entri mock atau baris pengguna ("kamu", R-01).
class _LeaderboardRow {
  const _LeaderboardRow(this.entry, {this.isYou = false});

  final LeaderboardEntry entry;
  final bool isYou;
}

List<_LeaderboardRow> _leaderboardRows(
  List<LeaderboardEntry> mocks, {
  required String? nickname,
  required int userXp,
}) {
  final rows = [
    for (final entry in mocks) _LeaderboardRow(entry),
    if (nickname != null && nickname.isNotEmpty)
      _LeaderboardRow(
        LeaderboardEntry(name: nickname, xp: userXp, avatarId: 0),
        isYou: true,
      ),
  ];
  // XP tertinggi dulu; saat seri, entri mock mendahului baris "kamu".
  rows.sort((a, b) {
    final byXp = b.entry.xp.compareTo(a.entry.xp);
    if (byXp != 0) return byXp;
    return (a.isYou ? 1 : 0).compareTo(b.isYou ? 1 : 0);
  });
  return rows;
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
