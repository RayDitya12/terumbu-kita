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
import '../../../core/utils/game_logic.dart';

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
            data: data,
            nickname: profile?.nickname,
            // XP kumulatif, bukan sisa XP di level sekarang — angka
            // dalam-level membuat pengguna level tinggi selalu terbawah.
            userXp: totalXp(progress),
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
              for (var i = 0; i < rows.length; i++)
                ListTile(
                  tileColor: rows[i].isYou ? AppColors.seaTint : null,
                  // T-17 (spec §15): baris teman dapat diketuk membuka
                  // halaman kunjungan; baris "kamu" tidak — itu tabmu sendiri.
                  onTap: rows[i].visitId == null
                      ? null
                      : () => context.push('/visit/${rows[i].visitId}'),
                  leading: _RankAvatar(rank: i + 1, entry: rows[i].entry),
                  title: Text(rows[i].entry.name),
                  subtitle: rows[i].isYou
                      ? Text(
                          AppStrings.communityYouBadge,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: AppColors.teal,
                            fontWeight: FontWeight.w800,
                          ),
                        )
                      : null,
                  trailing: _VisitTrailing(
                    label: '${rows[i].entry.xp} XP',
                    tappable: rows[i].visitId != null,
                    hint: AppStrings.visitOpenLabel + rows[i].entry.name,
                  ),
                ),
              const SizedBox(height: 12),
              _SectionTitle(AppStrings.communityTeams),
              // T-17: tiap anggota yang datanya ada di mock dapat diketuk;
              // tim tanpa profil mock tetap tampil utuh.
              for (final team in data.teams)
                _TeamCard(team: team, members: _teamMembers(data, team)),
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

/// Avatar + nomor peringkat (R-15, spec §14): warna avatar berputar per
/// peringkat dan lencana angka membedakan tiga besar tanpa warna saja.
class _RankAvatar extends StatelessWidget {
  const _RankAvatar({required this.rank, required this.entry});

  final int rank;
  final LeaderboardEntry entry;

  Color get _badgeColor => switch (rank) {
    1 => AppColors.sunYellow,
    2 => AppColors.seaGreen,
    3 => AppColors.coral,
    _ => AppColors.inkSoft,
  };

  Color get _badgeTextColor => rank == 1 ? AppColors.ink : AppColors.foam;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 46,
    height: 46,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        CircleAvatar(
          backgroundColor: AppColors
              .avatarPalette[(rank - 1) % AppColors.avatarPalette.length],
          child: Text(
            entry.name.characters.first,
            style: const TextStyle(color: AppColors.foam),
          ),
        ),
        Positioned(
          bottom: 0,
          right: 0,
          child: Container(
            key: Key('rank-$rank'),
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: _badgeColor,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$rank',
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w800,
                color: _badgeTextColor,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Satu baris leaderboard: entri mock atau baris pengguna ("kamu", R-01).
class _LeaderboardRow {
  const _LeaderboardRow(this.entry, {this.isYou = false, this.visitId});

  final LeaderboardEntry entry;
  final bool isYou;

  /// Id profil mock yang bisa dikunjungi; null bila barisnya hanya teks.
  final String? visitId;
}

List<_LeaderboardRow> _leaderboardRows(
  List<LeaderboardEntry> mocks, {
  required String? nickname,
  required int userXp,
  required CommunityData data,
}) {
  final rows = [
    for (final entry in mocks)
      _LeaderboardRow(
        entry,
        // T-17: hanya baris yang profil mock-nya benar-benar ada yang bisa
        // dibuka, supaya mengetuk tidak berakhir pada layar kosong.
        visitId: data.profileById(entry.profileId)?.id,
      ),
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

/// Anggota tim yang datanya tersedia, urut seperti di berkas mock.
List<VisitProfile> _teamMembers(CommunityData data, TeamInfo team) {
  final members = <VisitProfile>[];
  for (final id in team.memberIds) {
    final profile = data.profileById(id);
    if (profile != null) members.add(profile);
  }
  return members;
}

/// Kartu satu tim: ringkasan di atas, daftar anggota yang bisa dikunjungi
/// di bawah (spec.md §15 T-17).
class _TeamCard extends StatelessWidget {
  const _TeamCard({required this.team, required this.members});

  final TeamInfo team;
  final List<VisitProfile> members;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            leading: const Icon(Icons.groups),
            title: Text(team.name),
            subtitle: Text(
              '${team.memberCount} anggota · '
              '${team.weeklyContribution} aksi minggu ini',
            ),
          ),
          if (members.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: Text(
                AppStrings.communityMembersLabel,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: AppColors.inkSoft,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            for (final member in members)
              ListTile(
                key: ValueKey('team-member-${member.id}'),
                dense: true,
                onTap: () => context.push('/visit/${member.id}'),
                leading: CircleAvatar(
                  radius: 14,
                  backgroundColor:
                      AppColors.avatarPalette[member.name.hashCode.abs() %
                          AppColors.avatarPalette.length],
                  child: Text(
                    member.name.isEmpty ? '?' : member.name.characters.first,
                    style: const TextStyle(fontSize: 12, color: AppColors.foam),
                  ),
                ),
                title: Text(member.name, style: theme.textTheme.bodyMedium),
                subtitle: Text(
                  '${AppStrings.homeLevel} ${levelFromTotalXp(member.xp)}',
                ),
                trailing: Tooltip(
                  message: AppStrings.visitOpenLabel + member.name,
                  child: const Icon(
                    Icons.chevron_right,
                    size: 20,
                    color: AppColors.inkSoft,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// Angka XP di ujung baris, diikuti tanda panah bila barisnya bisa diketuk.
class _VisitTrailing extends StatelessWidget {
  const _VisitTrailing({
    required this.label,
    required this.tappable,
    required this.hint,
  });

  final String label;
  final bool tappable;
  final String hint;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(label),
      if (tappable)
        Tooltip(
          message: hint,
          child: const Icon(
            Icons.chevron_right,
            size: 20,
            color: AppColors.inkSoft,
          ),
        ),
    ],
  );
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
