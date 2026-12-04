import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/chest.dart';
import '../../../core/utils/sound.dart';
import '../../../core/utils/streak_rewards.dart';

/// Animasi pembukaan chest, dikendalikan klik (spec.md §15 T-08):
/// klik pertama pada chest memulai animasi 3 detik (plus SFX buka),
/// klik kedua melewati, klik ketiga atau tombol Simpan menutup dialog.
/// Ikon hadiah per jenis + sinar berputar untuk aksesoris/warna (T-03).
class ChestRevealDialog extends StatefulWidget {
  const ChestRevealDialog({super.key, required this.reward});

  final ChestReward reward;

  @override
  State<ChestRevealDialog> createState() => ChestRevealDialogState();
}

class ChestRevealDialogState extends State<ChestRevealDialog>
    with TickerProviderStateMixin {
  static const _totalMs = 3000;

  /// Titik letupan hadiah: denting dan sinar muncul pada fase ini.
  static const _burstAt = 0.45;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: _totalMs),
  );

  /// Sinar berputar mengelilingi ikon hadiah aksesoris; berputar terus
  /// selama dialog terbuka, tetapi dibungkam saat animasi sistem mati
  /// (test helper dan mode hemat gerak) agar tidak tak pernah settle.
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );

  bool _started = false;
  bool _rewardCued = false;

  bool get _raysVisible =>
      _started &&
      _controller.value >= _burstAt &&
      _isAccessory(widget.reward.type);

  static bool _isAccessory(ChestRewardType type) =>
      type == ChestRewardType.accessoryBase ||
      type == ChestRewardType.accessoryColor;

  @override
  void dispose() {
    _controller.removeListener(_cueRewardAtBurst);
    _controller.dispose();
    _spin.dispose();
    super.dispose();
  }

  void _start() {
    if (_started) return;
    setState(() => _started = true);
    // T-16 (spec §15): SFX buka main di klik pertama, saat animasi mulai.
    const SoundService().play(Sfx.chestOpen);
    _controller.addListener(_cueRewardAtBurst);
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
      _spin.repeat();
    }
  }

  /// Denting hadiah menempel pada letupan, bukan pada jam dinding: listener
  /// ini ikut dipanggil saat nilai controller melewati [_burstAt], termasuk
  /// ketika pengguna melewati animasi (nilai langsung 1) sehingga hadiah tidak
  /// pernah berbunyi terlambat atau dobel.
  void _cueRewardAtBurst() {
    if (_rewardCued || _controller.value < _burstAt) return;
    _rewardCued = true;
    const SoundService().play(Sfx.chestReward);
  }

  void _onTapDialog() {
    if (!_started) return;
    if (_controller.value < 1) {
      _controller.stop();
      _controller.value = 1;
      return;
    }
    Navigator.of(context).pop();
  }

  static String rewardText(ChestReward reward) => switch (reward.type) {
    ChestRewardType.xp => '${reward.value} ${AppStrings.chestRewardXp}',
    ChestRewardType.freeze => AppStrings.chestRewardFreeze,
    ChestRewardType.accessoryBase =>
      '${AppStrings.chestRewardAccessoryBase}${accessoryLabel(reward.accessoryKey ?? '')}',
    ChestRewardType.accessoryColor =>
      '${AppStrings.chestRewardAccessoryColor}${accessoryLabel(reward.accessoryKey ?? '')}',
  };

  /// Warna ikon hadiah: hadiah aksesoris memakai warna asli item yang
  /// didapat (mis. Topi Krill Hijau → hijau); sisanya warna coral tema.
  Color _rewardColor(Color coral) {
    if (!_isAccessory(widget.reward.type)) return coral;
    final def = accessoryColorOf(widget.reward.accessoryKey ?? '');
    return def == null ? coral : Color(def.argb);
  }

  static IconData rewardIcon(ChestRewardType type) => switch (type) {
    ChestRewardType.xp => Icons.star,
    ChestRewardType.freeze => Icons.ac_unit,
    ChestRewardType.accessoryBase => Icons.auto_awesome,
    ChestRewardType.accessoryColor => Icons.palette,
  };

  static double _easeOut(double t) => 1 - math.pow(1 - t, 3).toDouble();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final coral = AppTheme.coralText(theme.brightness);
    return AnimatedBuilder(
      animation: Listenable.merge([_controller, _spin]),
      builder: (context, _) {
        final t = _controller.value;
        final shaking = _started && t < _burstAt;
        final angle = shaking ? math.sin(t * 70) * 0.16 : 0.0;
        final pop = shaking
            ? 1.0
            : 1 + 0.5 * _easeOut(((t - _burstAt) / 0.15).clamp(0.0, 1.0));
        final boxFading = _started && t > 0.6;
        final boxOpacity = !_started
            ? 1.0
            : boxFading
            ? (1 - (t - 0.6) / 0.15).clamp(0.0, 1.0)
            : 1.0;
        final reveal = _started
            ? _easeOut(((t - 0.55) / 0.35).clamp(0.0, 1.0))
            : 0.0;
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
                        GestureDetector(
                          key: const Key('chest-reveal-box'),
                          behavior: HitTestBehavior.opaque,
                          // Klik pertama = mulai; setelahnya tap pada chest
                          // diperlakukan sama dengan tap dialog.
                          onTap: () => _started ? _onTapDialog() : _start(),
                          child: Opacity(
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
                        ),
                        // Ikon hadiah muncul di titik chest, bukan di bawah:
                        // area 150 px tidak menyisakan ruang kosong setelah
                        // kotak pudar. Sebelum letupan tidak dibangun sama
                        // sekali agar teks tersembunyi tidak ikut ter-tap.
                        if (reveal > 0)
                          IgnorePointer(
                            child: Opacity(
                              opacity: reveal,
                              child: SizedBox(
                                height: 140,
                                width: 140,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    if (_raysVisible)
                                      IgnorePointer(
                                        child: CustomPaint(
                                          key: const Key('chest-reveal-rays'),
                                          size: const Size(140, 140),
                                          painter: _RaysPainter(
                                            rotation: _spin.value * 2 * math.pi,
                                            color: _rewardColor(coral),
                                          ),
                                        ),
                                      ),
                                    Icon(
                                      rewardIcon(widget.reward.type),
                                      size: 96,
                                      color: _rewardColor(coral),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  // Bagian teks hadiah dibangun hanya setelah letupan.
                  if (reveal > 0)
                    Opacity(
                      opacity: reveal,
                      child: Column(
                        children: [
                          const SizedBox(height: 8),
                          Text(
                            AppStrings.chestRewardTitle,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            rewardText(widget.reward),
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
                  // Petunjuk interaksi sesuai fase dialog.
                  if (!_started)
                    Text(
                      AppStrings.chestTapToOpen,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    )
                  else if (t < 1)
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

/// Sinar berputar mengelilingi ikon hadiah (spec.md §15 T-03): sektor
/// meruncing bolak-balik transparan, dijaga rotasi oleh [rotation].
class _RaysPainter extends CustomPainter {
  const _RaysPainter({required this.rotation, required this.color});

  final double rotation;
  final Color color;

  static const _spokes = 12;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [color.withValues(alpha: 0.45), color.withValues(alpha: 0)],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    for (var i = 0; i < _spokes; i++) {
      final a = rotation + i * (2 * math.pi / _spokes);
      const halfWidth = 0.11;
      final path = Path()
        ..moveTo(center.dx, center.dy)
        ..lineTo(
          center.dx + radius * math.cos(a - halfWidth),
          center.dy + radius * math.sin(a - halfWidth),
        )
        ..lineTo(
          center.dx + radius * math.cos(a + halfWidth),
          center.dy + radius * math.sin(a + halfWidth),
        )
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_RaysPainter old) =>
      old.rotation != rotation || old.color != color;
}
