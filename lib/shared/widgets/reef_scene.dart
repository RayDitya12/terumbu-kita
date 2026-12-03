import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/game_rules.dart';
import '../../core/constants/visual_config.dart';
import '../../core/providers.dart';
import '../../core/utils/game_logic.dart';
import '../../data/models/app_settings.dart';
import 'reef_painter.dart';

/// Scene terumbu hidup untuk Home.
///
/// Satu [AnimationController] menggerakkan semua animasi ambient; painter
/// tidak pernah dibuat ulang per frame (item kinerja 7). Animasi berhenti
/// saat tab lain aktif (IndexedStack men-mute Ticker), aplikasi di
/// background, atau pada mode Minimal. `MediaQuery.disableAnimations`
/// diperlakukan seperti Minimal penuh (tanpa feedback gerak).
///
/// CD4/CD6: mencatat aksi memicu burst gelembung + karang baru tumbuh
/// (scale-in) + haptic — umpan balik instan bahwa dunia bereaksi.
class ReefScene extends ConsumerStatefulWidget {
  const ReefScene({super.key});

  @override
  ConsumerState<ReefScene> createState() => _ReefSceneState();
}

class _ReefSceneState extends ConsumerState<ReefScene>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  static const _shaderAsset = 'assets/shaders/caustics.frag';

  late final AnimationController _controller;
  late final ReefVisualState _visual;
  late final ReefPainter _painter;

  ui.FragmentProgram? _program;
  ReefLayout? _layout;

  /// Waktu (detik scene) saat efek dimulai; efek selesai bila lewat durasinya.
  /// Semua start & progres memakai [_elapsed] yang MONOTON — waktu loop
  /// yang membungkus 0 tiap siklus membuat progres efek jadi negatif dan
  /// karang baru hilang ("stuck") sampai siklus berikutnya.
  double _burstStart = -100;
  double _popStart = -100;
  double _flashStart = -100;
  double _elapsed = 0;
  double _lastWrapped = 0;

  int _lastActions = -1;
  int _lastLevel = -1;
  ReefStage? _layoutStage;
  int _layoutBubbles = -1;
  bool _motionAllowed = true;
  bool _pausedByLifecycle = false;

  @override
  void initState() {
    super.initState();
    _visual = ReefVisualState(
      layout: ReefLayout.build(
        stage: ReefStage.tunas,
        bubbleCount: VisualConfig.bubblesFor(EffectQuality.full),
      ),
    );
    _controller = AnimationController(
      vsync: this,
      duration: Duration(
        milliseconds: (VisualConfig.loopSeconds * 1000).round(),
      ),
    )..addListener(_onTick);
    _painter = ReefPainter(_visual);
    WidgetsBinding.instance.addObserver(this);
    _loadShader();
  }

  Future<void> _loadShader() async {
    try {
      final program = await ui.FragmentProgram.fromAsset(_shaderAsset);
      if (!mounted) return;
      _program = program;
      _visual.mutate(() => _visual.causticsProgram = _effectiveProgram);
    } catch (error) {
      // Shader gagal dimuat: painter otomatis memakai fallback pita cahaya.
      // R-11 (spec §14.2): kegagalan dicatat, tidak ditelan diam-diam.
      debugPrint('ReefScene: shader gagal dimuat, pakai fallback: $error');
    }
  }

  /// Muat ulang shader saat resume dari background: beberapa GPU membuang
  /// program yang dipegang aplikasi, dan memakainya lagi bisa gagal.
  Future<void> _reloadShader() async {
    if (_quality == EffectQuality.minimal) return;
    _program = null;
    _visual.mutate(() => _visual.causticsProgram = null);
    await _loadShader();
  }

  ui.FragmentProgram? get _effectiveProgram =>
      VisualConfig.shaderFor(_quality) ? _program : null;

  EffectQuality _quality = EffectQuality.full;

  void _onTick() {
    final wrapped = _controller.value * VisualConfig.loopSeconds;
    var dt = wrapped - _lastWrapped;
    if (dt < 0) dt += VisualConfig.loopSeconds;
    _lastWrapped = wrapped;
    _elapsed += dt;
    _visual.mutate(() {
      // Gerak ambient periodik tetap memakai waktu loop; efek satu kali
      // memakai _elapsed agar tidak melompat mundur saat wrap.
      _visual.time = wrapped;
      _visual.burst = (_elapsed - _burstStart) / VisualConfig.burstSeconds;
      _visual.pop = (_elapsed - _popStart) / VisualConfig.popSeconds;
      _visual.flash = (_elapsed - _flashStart) / VisualConfig.flashSeconds;
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _motionAllowed = !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    _syncController();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _pausedByLifecycle =
        state != AppLifecycleState.resumed &&
        state != AppLifecycleState.inactive;
    if (state == AppLifecycleState.resumed && _program != null) {
      _reloadShader();
    }
    _syncController();
  }

  void _syncController() {
    final ambient =
        _motionAllowed &&
        !_pausedByLifecycle &&
        _quality != EffectQuality.minimal;
    if (ambient) {
      _controller.repeat();
    } else {
      _controller.stop();
      // Render satu frame statis agar terumbu tetap tampil utuh.
      _visual.mutate(() {
        _visual.time = VisualConfig.staticFrameSeconds;
        _visual.burst = 1;
        _visual.pop = 1;
        _visual.flash = 1;
      });
    }
  }

  void _handleActionLogged() {
    final minimal = _quality == EffectQuality.minimal;
    if (minimal) {
      // Minimal membeku di frame statis; feedback harus mulai dari frame
      // itu, bukan dari nilai controller terakhir kali ambient berhenti.
      final wrapped =
          VisualConfig.staticFrameSeconds % VisualConfig.loopSeconds;
      _controller.value = wrapped / VisualConfig.loopSeconds;
      _lastWrapped = wrapped;
    }
    _burstStart = _elapsed;
    _popStart = _elapsed;
    HapticFeedback.lightImpact();
    if (minimal) {
      // Minimal: animasi hanya segaris feedback singkat lalu berhenti lagi.
      final span =
          VisualConfig.minimalFeedbackSeconds / VisualConfig.loopSeconds;
      _controller
          .animateTo(
            _controller.value + span,
            duration: Duration(
              milliseconds: (VisualConfig.minimalFeedbackSeconds * 1000)
                  .round(),
            ),
          )
          .then((_) {
            if (mounted) _syncController();
          });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    _visual.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final progress = ref.watch(progressProvider);
    final collection = ref.watch(collectionProvider);
    final stage = reefStageFor(progress.totalActions);
    final growth = reefGrowthFraction(progress.totalActions);
    // disableAnimations sistem diperlakukan seperti Minimal penuh.
    final effectiveQuality = _motionAllowed
        ? settings.effectQuality
        : EffectQuality.minimal;
    if (effectiveQuality != _quality) {
      _quality = effectiveQuality;
      _syncController();
    }

    // Susunan karang hanya dibangun ulang saat tahap/jumlah gelembung berubah.
    final bubbleTarget = _bubbleTarget(progress.reefHealth, _quality);
    if (stage != _layoutStage || bubbleTarget != _layoutBubbles) {
      _layoutStage = stage;
      _layoutBubbles = bubbleTarget;
      _layout = ReefLayout.build(stage: stage, bubbleCount: bubbleTarget);
    }

    // Hook state permainan (item 5 Unit B).
    var eventsChanged = false;
    if (_lastActions >= 0 && progress.totalActions > _lastActions) {
      if (_motionAllowed && !_pausedByLifecycle) {
        _handleActionLogged();
      }
      eventsChanged = true;
    }
    if (_lastLevel >= 0 &&
        progress.level > _lastLevel &&
        _motionAllowed &&
        _quality != EffectQuality.minimal) {
      _flashStart = _elapsed;
      eventsChanged = true;
    }
    _lastActions = progress.totalActions;
    _lastLevel = progress.level;

    _visual.mutate(() {
      _visual.health = progress.reefHealth;
      _visual.growth = growth;
      _visual.layout = _layout!;
      _visual.companions = collection.animalsOwned;
      _visual.companionNames = collection.animalNames;
      _visual.accessories = collection.equipped;
      _visual.causticsProgram = _effectiveProgram;
      _visual.showCaustics = VisualConfig.causticsFor(_quality);
      _visual.showRays = VisualConfig.raysFor(_quality);
      if (eventsChanged) {
        _visual.burst = (_elapsed - _burstStart) / VisualConfig.burstSeconds;
        _visual.pop = (_elapsed - _popStart) / VisualConfig.popSeconds;
        _visual.flash = (_elapsed - _flashStart) / VisualConfig.flashSeconds;
      }
    });

    return RepaintBoundary(
      child: CustomPaint(size: Size.infinite, painter: _painter),
    );
  }

  /// Jumlah gelembung per mode, lalu dikurangi saat karang memudar.
  int _bubbleTarget(int health, EffectQuality quality) {
    final base = VisualConfig.bubblesFor(quality);
    if (base == 0) return 0;
    final vitality = 0.6 + 0.4 * (health / 100).clamp(0.0, 1.0);
    return (base * vitality).round();
  }
}
