import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/sound.dart';
import '../../core/utils/streak_rewards.dart';
import '../../data/models/collection.dart';

/// Banner reward global (spec.md §15 T-02): setiap hadiah — hewan/aksesoris
/// streak, aksesoris/warna chest, badge, freeze, bonus XP — mengumumkan
/// "Kamu mendapatkan X" di atas layar. Panah kanan membuka halaman terkait
/// dan meng-scrol ke item berpenanda baru; silang kiri menutup tanpa pindah.
///
/// CD2 + CD4: hadiah terasa segera dan mengundang pemiliknya melihat koleksi.
class RewardBannerItem {
  const RewardBannerItem({
    required this.id,
    required this.label,
    required this.icon,
    required this.sound,
    this.route,
    this.focusId,
    this.markerIds = const [],
  });

  /// Id stabil; dipakai membatalkan antrean saat hadiah ditarik kembali.
  final String id;
  final String label;
  final IconData icon;

  /// Suara pengumuman hadiah. Hadiah yang tidak punya SFX kejadian sendiri
  /// (hewan/aksesoris streak, badge, freeze) berbunyi dari banner ini; hadiah
  /// yang event-nya sudah bersuara memakai jingle kejadian itu — XP quest
  /// harian `quest` — supaya satu kejadian tetap satu suara (T-16, §15).
  final Sfx sound;

  /// Halaman yang dibuka panah kanan; null = banner tanpa navigasi.
  final String? route;

  /// Id jangkar auto-scroll di Koleksi ([RewardBannerOverlay]).
  final String? focusId;

  /// Penanda "baru" yang langsung aktif begitu hadiah diumumkan.
  final List<String> markerIds;
}

/// Registry jangkar auto-scroll banner. Flutter ini membandingkan
/// [GlobalObjectKey] dengan `identical(value)`, sehingga kunci yang dibuat
/// ulang dari string yang tidak sama persis tidak pernah resolve; satu
/// instans [GlobalKey] per id menjaga `currentContext` tetap berfungsi.
abstract final class RewardAnchor {
  static final Map<String, GlobalKey> _keys = <String, GlobalKey>{};

  static GlobalKey of(String id) => _keys.putIfAbsent(id, GlobalKey.new);
}

/// Pembangun item per jenis hadiah; satu tempat untuk label, rute, dan id
/// jangkar supaya orkestrator dan layar tidak meniru-niru aturan ini.
abstract final class RewardBannerItems {
  /// T-13 (spec §15): label hewan memakai nama kustom dari Koleksi bila
  /// pemiliknya sudah pernah mengganti nama.
  static RewardBannerItem animal(String animalId, Collection collection) =>
      RewardBannerItem(
        id: 'animal-$animalId',
        label: companionDisplay(collection, animalId),
        icon: Icons.pets,
        sound: Sfx.streak,
        route: '/collection',
        focusId: 'animal-$animalId',
        markerIds: ['animal-$animalId'],
      );

  static RewardBannerItem streakAccessory(String key) => RewardBannerItem(
    id: key,
    label: accessoryLabel(key),
    icon: Icons.auto_awesome,
    sound: Sfx.streak,
    route: '/collection',
    // T-10: kartu Koleksi dikelompokkan per base — jangkar = base-nya.
    focusId: basePart(key),
    markerIds: [key],
  );

  static RewardBannerItem chestAccessory(String key, {required bool base}) =>
      RewardBannerItem(
        id: key,
        label: accessoryLabel(key),
        icon: base ? Icons.auto_awesome : Icons.palette,
        sound: Sfx.notify,
        route: '/collection',
        focusId: basePart(key),
        markerIds: [key],
      );

  static RewardBannerItem badge(String badgeId) => RewardBannerItem(
    id: 'badge-$badgeId',
    label: AppStrings.rewardBannerBadge(
      AppStrings.badgeNames[badgeId] ?? badgeId,
    ),
    icon: Icons.workspace_premium,
    sound: Sfx.notify,
    route: '/collection',
    focusId: 'badge-$badgeId',
    markerIds: ['badge-$badgeId'],
  );

  static RewardBannerItem freeze() => const RewardBannerItem(
    id: 'freeze',
    label: AppStrings.rewardBannerFreeze,
    icon: Icons.ac_unit,
    sound: Sfx.notify,
    route: '/home',
  );

  static RewardBannerItem xp(
    int amount, {
    required String route,
    Sfx sound = Sfx.notify,
  }) => RewardBannerItem(
    id: 'xp-$amount-$route',
    label: AppStrings.rewardBannerXp(amount),
    icon: Icons.star,
    sound: sound,
    route: route,
  );
}

/// Antrean banner FIFO: satu item tampil pada satu waktu; tanpa auto-hide —
/// hadiah tidak boleh hilang diam-diam sebelum pengguna melihatnya.
class RewardBannerQueue extends Notifier<List<RewardBannerItem>> {
  @override
  List<RewardBannerItem> build() => const [];

  void enqueue(Iterable<RewardBannerItem> items) {
    if (items.isEmpty) return;
    state = [...state, ...items];
  }

  void dismissCurrent() {
    if (state.isEmpty) return;
    state = state.sublist(1);
  }

  /// Batalkan pengumuman hadiah yang ditarik kembali (mis. "Batalkan aksi").
  void removeWhere(bool Function(RewardBannerItem item) test) {
    final kept = state.where((item) => !test(item)).toList();
    if (kept.length != state.length) state = kept;
  }
}

final rewardBannerProvider =
    NotifierProvider<RewardBannerQueue, List<RewardBannerItem>>(
      RewardBannerQueue.new,
    );

/// Penanda "baru" persisten selama sesi: id hewan (`animal-udang`), key
/// aksesoris (`udang:0:kuning`), badge (`badge-penyelam_baru`).
class RewardMarksNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void add(Iterable<String> ids) {
    if (ids.isEmpty) return;
    state = {...state, ...ids};
  }

  void remove(Iterable<String> ids) {
    if (ids.isEmpty || state.isEmpty) return;
    final next = state.difference(ids.toSet());
    if (next.length != state.length) state = next;
  }
}

final rewardMarksProvider = NotifierProvider<RewardMarksNotifier, Set<String>>(
  RewardMarksNotifier.new,
);

/// Jangkar yang harus di-scrol saat layar Koleksi berikutnya terbuka.
class RewardFocusNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String? id) => state = id;
}

final rewardFocusProvider = NotifierProvider<RewardFocusNotifier, String?>(
  RewardFocusNotifier.new,
);

/// Rute shell ditandai dengan `go` (pindah tab), sisanya `push` (layar baru
/// di atas tumpukan) — sama seperti tombol aplikasi sendiri.
const _shellRoutes = {'/home', '/quest', '/impact', '/community', '/profile'};

/// Overlay global; dipasang di builder `MaterialApp.router` sehingga berada
/// di atas semua rute, termasuk dialog dan bottom sheet. Navigasi panah lewat
/// [navigate] karena context builder berada di atas Router go_router.
class RewardBannerOverlay extends ConsumerWidget {
  const RewardBannerOverlay({super.key, required this.navigate});

  /// `replace: true` memindah tab shell (go), `false` mendorong layar baru
  /// (push) — sama seperti tombol aplikasi sendiri.
  final void Function(String route, {required bool replace}) navigate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(rewardBannerProvider);
    if (items.isEmpty) return const SizedBox.shrink();
    final item = items.first;
    return Positioned(
      top: MediaQuery.paddingOf(context).top + 8,
      left: 12,
      right: 12,
      child: SafeArea(
        bottom: false,
        child: KeyedSubtree(
          // Kartu baru tiap item → SFX sekali per hadiah yang tampil.
          key: ValueKey(item.id),
          child: _RewardBannerCard(
            item: item,
            pending: items.length - 1,
            onClose: () =>
                ref.read(rewardBannerProvider.notifier).dismissCurrent(),
            onOpen: () {
              final route = item.route;
              if (route == null) return;
              ref.read(rewardFocusProvider.notifier).set(item.focusId);
              ref.read(rewardBannerProvider.notifier).dismissCurrent();
              navigate(route, replace: _shellRoutes.contains(route));
            },
          ),
        ),
      ),
    );
  }
}

class _RewardBannerCard extends StatefulWidget {
  const _RewardBannerCard({
    required this.item,
    required this.pending,
    required this.onClose,
    required this.onOpen,
  });

  final RewardBannerItem item;
  final int pending;
  final VoidCallback onClose;
  final VoidCallback onOpen;

  @override
  State<_RewardBannerCard> createState() => _RewardBannerCardState();
}

class _RewardBannerCardState extends State<_RewardBannerCard> {
  @override
  void initState() {
    super.initState();
    // DoD §15.3: setiap grant terlihat DAN terdengar; suara mengikuti
    // banner yang muncul, bukan saat hadiah dihitung.
    const SoundService().play(widget.item.sound);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = AppTheme.coralText(theme.brightness);
    return Material(
      elevation: 8,
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        key: const Key('reward-banner'),
        borderRadius: BorderRadius.circular(18),
        // Tap badan banner = sama dengan panah: buka halaman terkait.
        onTap: widget.item.route == null ? null : widget.onOpen,
        child: Container(
          padding: const EdgeInsets.fromLTRB(4, 4, 4, 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: accent, width: 2),
          ),
          child: Row(
            children: [
              // Tanpa Tooltip: overlay banner berada di atas Navigator akar
              // (MaterialApp.builder), tempat RawTooltip tidak menemukan
              // Overlay. Ganti dengan label Semantics.
              Semantics(
                button: true,
                label: AppStrings.rewardBannerClose,
                child: IconButton(
                  key: const Key('reward-banner-close'),
                  icon: const Icon(Icons.close),
                  onPressed: widget.onClose,
                ),
              ),
              Icon(widget.item.icon, color: accent),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      AppStrings.rewardBannerTitle,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      widget.item.label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.pending > 0)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    '+${widget.pending}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              if (widget.item.route != null)
                Semantics(
                  button: true,
                  label: AppStrings.rewardBannerOpen,
                  child: IconButton(
                    key: const Key('reward-banner-open'),
                    icon: const Icon(Icons.arrow_forward_ios, size: 18),
                    color: AppColors.coralInk,
                    onPressed: widget.onOpen,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ekor visual: pil "NEW" (hewan + aksesoris streak/chest) atau titik merah
/// koral (badge) — spec.md §15 T-02.
class NewMarkPill extends StatelessWidget {
  const NewMarkPill({super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(
      color: AppColors.amberTint,
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: AppColors.amberInk),
    ),
    child: Text(
      AppStrings.rewardBannerNew,
      style: TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w800,
        color: AppColors.amberInk,
      ),
    ),
  );
}

class NewDotMark extends StatelessWidget {
  const NewDotMark({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      child,
      Positioned(
        top: -3,
        right: -3,
        child: Container(
          width: 11,
          height: 11,
          decoration: BoxDecoration(
            color: AppColors.coral,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.foam, width: 2),
          ),
        ),
      ),
    ],
  );
}
