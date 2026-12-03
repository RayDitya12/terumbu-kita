import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/widgets/sea_app_bar.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/constants/game_rules.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/streak_rewards.dart';
import '../../../shared/widgets/companion_art.dart';
import '../../../shared/widgets/reward_banner.dart';

/// Koleksi pengguna (spec.md §6.1 layar 8): spesies, hewan + aksesoris, badge.
/// CD4: rasa memiliki; spesies terbuka bertahap lewat total aksi.
/// T-02 (spec §15): layar tujuan banner reward — item hadiah terbaru diberi
/// penanda (pil NEW / glow / titik merah) dan halaman meng-scrol otomatis
/// ke jangkar yang dibuka lewat panah banner.
class CollectionScreen extends ConsumerStatefulWidget {
  const CollectionScreen({super.key});

  @override
  ConsumerState<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends ConsumerState<CollectionScreen> {
  String? _pendingFocus;

  @override
  void initState() {
    super.initState();
    _pendingFocus = ref.read(rewardFocusProvider);
    if (_pendingFocus != null) {
      // Tulis-ulang provider tidak boleh terjadi saat pohon widget masih
      // dibangun; jadwalkan ke post-frame (clear + scroll).
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToPrize());
    }
  }

  void _scrollToPrize() {
    final id = _pendingFocus;
    if (id == null || !mounted) return;
    ref.read(rewardFocusProvider.notifier).set(null);
    final anchor = RewardAnchor.of(id).currentContext;
    if (anchor == null) return;
    Scrollable.ensureVisible(
      anchor,
      alignment: 0.3,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final species = ref.watch(speciesProvider);
    final totalActions = ref.watch(progressProvider).totalActions;
    final collection = ref.watch(collectionProvider);
    final profile = ref.watch(profileProvider);
    final marks = ref.watch(rewardMarksProvider);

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
            _SectionTitle(AppStrings.collectionCompanions),
            for (final companion in streakCompanions)
              _CompanionTile(
                companion: companion,
                displayName: companionDisplay(collection, companion.id),
                owned: collection.animalsOwned.contains(companion.id),
                accessoryKeys: collection.accessoriesOwned
                    .where((key) => key.startsWith('${companion.id}:'))
                    .toList(),
                equippedKeys: collection.equipped
                    .where((key) => key.startsWith('${companion.id}:'))
                    .toList(),
                markedKeys: marks,
                showNew: marks.contains('animal-${companion.id}'),
                onEquip: (key) =>
                    ref.read(collectionProvider.notifier).equip(key),
                onUnequip: (key) =>
                    ref.read(collectionProvider.notifier).unequip(key),
                isAvatar: profile?.selectedCompanion == companion.id,
                onMakeAvatar: () {
                  if (profile == null) return;
                  ref
                      .read(profileProvider.notifier)
                      .save(profile.copyWith(selectedCompanion: companion.id));
                },
                onRename: (name) => ref
                    .read(collectionProvider.notifier)
                    .renameAnimal(companion.id, name),
              ),
            const SizedBox(height: 16),
            _SectionTitle(AppStrings.collectionBadges),
            Text(
              AppStrings.collectionBadgeHint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final id in collection.badges)
                  _BadgeChip(
                    badgeId: id,
                    label: AppStrings.badgeNames[id] ?? id,
                    marked: marks.contains('badge-$id'),
                    worn: collection.badgesEquipped.contains(id),
                    accent: AppTheme.coralText(theme.brightness),
                    onToggle: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final ok = await ref
                          .read(collectionProvider.notifier)
                          .toggleBadgeEquip(id);
                      if (ok) return;
                      messenger
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          const SnackBar(
                            content: Text(AppStrings.collectionBadgeLimit),
                          ),
                        );
                    },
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
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(fontWeight: FontWeight.w800),
      ),
    );
  }
}

/// Chip badge yang bisa diketuk untuk dipasang/dilepas dari header Profil
/// (spec §15 T-12); titik merah + jangkar scroll saat badge baru dibuka.
class _BadgeChip extends StatelessWidget {
  const _BadgeChip({
    required this.badgeId,
    required this.label,
    required this.marked,
    required this.worn,
    required this.accent,
    required this.onToggle,
  });

  final String badgeId;
  final String label;
  final bool marked;
  final bool worn;
  final Color accent;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final chip = FilterChip(
      key: RewardAnchor.of('badge-$badgeId'),
      selected: worn,
      onSelected: (_) => onToggle(),
      avatar: Icon(
        worn ? Icons.check_circle : Icons.workspace_premium,
        color: accent,
      ),
      label: Text(label),
    );
    return marked ? NewDotMark(child: chip) : chip;
  }
}

/// Ubin satu hewan pendamping: terkunci, terbuka (dengan 8 kartu base —
/// 0-2 dari streak, 3-7 dari Mystery Chest). Setiap kartu base membuka
/// popup ganti warna (T-10): warna terkumpul terang, warna belum ada
/// redup bergembok; tombol memakai hewan sebagai avatar tetap ada.
class _CompanionTile extends StatelessWidget {
  const _CompanionTile({
    required this.companion,
    required this.displayName,
    required this.owned,
    required this.accessoryKeys,
    required this.equippedKeys,
    required this.onEquip,
    required this.onUnequip,
    required this.isAvatar,
    required this.onMakeAvatar,
    required this.onRename,
    this.markedKeys = const {},
    this.showNew = false,
  });

  final CompanionDef companion;

  /// Nama kustom bila pernah diganti (T-13), selain itu nama bawaan.
  final String displayName;
  final bool owned;
  final List<String> accessoryKeys;
  final List<String> equippedKeys;
  final ValueChanged<String> onEquip;
  final ValueChanged<String> onUnequip;
  final bool isAvatar;
  final VoidCallback onMakeAvatar;
  final ValueChanged<String> onRename;

  /// Key aksesoris hadiah baru (T-02) → chip-nya diberi glow.
  final Set<String> markedKeys;

  /// Hewan ini hadiah baru (T-02) → pil NEW di samping nama.
  final bool showNew;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      key: RewardAnchor.of('animal-${companion.id}'),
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
                  accessoryKeys: equippedKeys,
                )
              else
                const Icon(Icons.lock_outline),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: owned ? AppColors.ink : null,
                  ),
                ),
              ),
              if (showNew) ...[const SizedBox(width: 8), const NewMarkPill()],
              if (owned)
                IconButton(
                  key: ValueKey('companion-rename-${companion.id}'),
                  tooltip: AppStrings.companionRename,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _showRenameDialog(context),
                ),
              const Spacer(),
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
                ? '$baseCount dari $totalAccessoryBases '
                      '${AppStrings.companionCollectedSuffix}'
                : '${AppStrings.collectionLocked} · '
                      '${AppStrings.companionLockedHint}'
                      '${companion.unlockStreakDay}',
            style: theme.textTheme.labelSmall,
          ),
          if (owned)
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (var base = 0; base < totalAccessoryBases; base++)
                  _baseCard(context, base),
              ],
            ),
        ],
      ),
    );
  }

  int get baseCount => accessoryKeys.map(baseIndexOf).toSet().length;

  /// Dialog ganti nama hewan (spec §15 T-13). Kosong = kembali ke nama
  /// bawaan; penyimpanan dan pemotongan panjang ditangani notifier.
  void _showRenameDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => _RenameDialog(
        companion: companion,
        displayName: displayName,
        onSave: (name) {
          onRename(name);
          Navigator.of(dialogContext).pop();
        },
      ),
    );
  }

  /// Satu kartu per base aksesoris (T-10, spec §15): warna tidak lagi
  /// tampil sebagai item terpisah; ketuk base membuka popup ganti warna.
  Widget _baseCard(BuildContext context, int base) {
    final theme = Theme.of(context);
    final baseKey = '${companion.id}:$base';
    final variants = accessoryKeys
        .where((key) => baseIndexOf(key) == base)
        .toList();
    if (variants.isEmpty) {
      return Chip(
        visualDensity: VisualDensity.compact,
        backgroundColor: Colors.transparent,
        side: BorderSide(color: theme.colorScheme.outlineVariant),
        avatar: Icon(
          Icons.lock,
          size: 14,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        label: Text(
          '${companion.accessoryNames[base]} · '
          '${base < streakAccessoryBases ? AppStrings.companionFromStreak : AppStrings.companionFromChest}',
          style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
        ),
      );
    }
    final wornKey = equippedKeys
        .where((key) => basePart(key) == baseKey)
        .firstOrNull;
    final dotColor = Color(
      accessoryColorOf(wornKey ?? _firstOwnedKey(base, variants))?.argb ??
          0xFF888888,
    );
    final chip = ActionChip(
      key: ValueKey('accessory-base-${companion.id}-$base'),
      visualDensity: VisualDensity.compact,
      onPressed: () => _showColorPopup(context, base, variants),
      avatar: wornKey == null
          ? Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: dotColor,
              ),
            )
          : Icon(Icons.check_circle, size: 16, color: dotColor),
      label: Text(companion.accessoryNames[base]),
    );
    return KeyedSubtree(
      // Jangkar auto-scroll banner (T-02) kini per base, bukan per warna.
      key: RewardAnchor.of(baseKey),
      child: markedKeys.any(variants.contains)
          // T-02: glow kuning di sekitar kartu hadiah baru.
          ? DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.sunYellow.withValues(alpha: 0.95),
                    blurRadius: 10,
                    spreadRadius: 1.5,
                  ),
                ],
              ),
              child: chip,
            )
          : chip,
    );
  }

  /// Varian pertama dalam urutan palet — dipakai titik warna bila base
  /// terbuka tetapi belum dipasang.
  String _firstOwnedKey(int base, List<String> variants) {
    for (final color in accessoryColors) {
      final key = accessoryKey(companion.id, base, color.id);
      if (variants.contains(key)) return key;
    }
    return variants.first;
  }

  /// Popup ganti warna (T-10): warna terbuka tampil terang dan bisa
  /// dipilih; warna terkunci redup dengan gembok, tidak bisa diketuk.
  void _showColorPopup(BuildContext context, int base, List<String> variants) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(companion.accessoryNames[base]),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppStrings.companionColorPopupHint,
              style: Theme.of(dialogContext).textTheme.bodySmall,
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final color in accessoryColors)
                  _colorOption(dialogContext, base, color, variants),
              ],
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text(AppStrings.winActionClose),
          ),
        ],
      ),
    );
  }

  Widget _colorOption(
    BuildContext dialogContext,
    int base,
    AccessoryColorDef color,
    List<String> variants,
  ) {
    final theme = Theme.of(dialogContext);
    final key = accessoryKey(companion.id, base, color.id);
    if (!variants.contains(key)) {
      return Opacity(
        opacity: 0.45,
        child: Chip(
          key: ValueKey('color-locked-$key'),
          visualDensity: VisualDensity.compact,
          backgroundColor: Colors.transparent,
          side: BorderSide(color: theme.colorScheme.outlineVariant),
          avatar: Icon(
            Icons.lock,
            size: 14,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          label: Text(
            color.name,
            style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
          ),
        ),
      );
    }
    final worn = equippedKeys.contains(key);
    final chip = ActionChip(
      key: ValueKey('color-$key'),
      visualDensity: VisualDensity.compact,
      onPressed: () {
        if (worn) {
          onUnequip(key);
        } else {
          onEquip(key);
        }
        Navigator.of(dialogContext).pop();
      },
      avatar: worn
          ? Icon(Icons.check_circle, size: 16, color: Color(color.argb))
          : Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Color(color.argb),
              ),
            ),
      label: Text(color.name),
    );
    return markedKeys.contains(key) ? NewDotMark(child: chip) : chip;
  }
}

/// Dialog ganti nama; [TextEditingController] milik State ini agar baru
/// dibuang ketika rute dialog benar-benar lepas dari pohon widget.
class _RenameDialog extends StatefulWidget {
  const _RenameDialog({
    required this.companion,
    required this.displayName,
    required this.onSave,
  });

  final CompanionDef companion;
  final String displayName;
  final ValueChanged<String> onSave;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.displayName == widget.companion.name ? '' : widget.displayName,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    key: ValueKey('companion-rename-dialog-${widget.companion.id}'),
    title: const Text(AppStrings.companionRenameTitle),
    content: TextField(
      key: const ValueKey('companion-rename-field'),
      controller: _controller,
      maxLength: GameRules.maxCompanionNameLength,
      decoration: InputDecoration(hintText: widget.companion.name),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text(AppStrings.companionRenameCancel),
      ),
      FilledButton(
        key: ValueKey('companion-rename-save-${widget.companion.id}'),
        onPressed: () => widget.onSave(_controller.text),
        child: const Text(AppStrings.companionRenameSave),
      ),
    ],
  );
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
