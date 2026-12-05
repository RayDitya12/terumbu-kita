import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/constants/visual_config.dart';
import '../../core/utils/game_logic.dart';
import '../../data/models/app_settings.dart';
import 'reef_painter.dart';

/// Terumbu orang lain yang dirender sekali, tanpa animasi ambient
/// (spec.md §15 T-17).
///
/// Memakai ulang [ReefPainter] dan [ReefLayout] milik Home tetapi tidak
/// menyentuh provider pengguna: hewan, aksesoris, tahap, dan kesehatan
/// karang datang dari data mock yang diberikan pemanggil.
class MockReefScene extends StatefulWidget {
  const MockReefScene({
    super.key,
    required this.companions,
    required this.companionNames,
    required this.accessories,
    required this.totalActions,
    required this.reefHealth,
    this.quality = EffectQuality.full,
  });

  /// id hewan yang dimiliki orang itu (or = urutan ia membuka).
  final List<String> companions;

  /// Nama tampil per id hewan.
  final Map<String, String> companionNames;

  /// Key aksesoris terpasang (`hewan:base:warna`).
  final List<String> accessories;

  final int totalActions;
  final int reefHealth;
  final EffectQuality quality;

  @override
  State<MockReefScene> createState() => _MockReefSceneState();
}

class _MockReefSceneState extends State<MockReefScene> {
  late ReefVisualState _visual;
  late ReefPainter _painter;

  @override
  void initState() {
    super.initState();
    _build();
  }

  void _build() {
    final quality = widget.quality;
    // Frame statis: waktu scene yang sama dipakai ReefScene saat animasi
    // dibekukan, jadi terumbu contoh tampil utuh tanpa perlu Ticker.
    _visual =
        ReefVisualState(
            layout: ReefLayout.build(
              stage: reefStageFor(widget.totalActions),
              bubbleCount: VisualConfig.bubblesFor(quality),
            ),
          )
          ..time = VisualConfig.staticFrameSeconds
          ..health = widget.reefHealth
          ..growth = reefGrowthFraction(widget.totalActions)
          ..companions = widget.companions
          ..companionNames = widget.companionNames
          ..accessories = widget.accessories
          ..showCaustics = VisualConfig.causticsFor(quality)
          ..showRays = VisualConfig.raysFor(quality);
    _painter = ReefPainter(_visual);
  }

  @override
  void didUpdateWidget(MockReefScene oldWidget) {
    super.didUpdateWidget(oldWidget);
    final unchanged =
        widget.quality == oldWidget.quality &&
        widget.totalActions == oldWidget.totalActions &&
        widget.reefHealth == oldWidget.reefHealth &&
        listEquals(widget.companions, oldWidget.companions) &&
        listEquals(widget.accessories, oldWidget.accessories) &&
        mapEquals(widget.companionNames, oldWidget.companionNames);
    if (unchanged) return;
    _visual.dispose();
    _build();
  }

  @override
  void dispose() {
    _visual.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(painter: _painter, size: Size.infinite),
  );
}
