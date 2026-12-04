import 'package:flutter/services.dart';

/// Efek suara aplikasi (T-16, spec.md §15): tiap kejadian punya satu patch
/// `@web-kits/audio` di `tool/sfx/patch.json` yang dirender offline lewat Node
/// menjadi WAV di `assets/sounds/`, lalu diputar via SoundPool di Android.
/// Pindah tab sengaja tanpa suara. Di platform tanpa kanal SFX — termasuk test —
/// semua panggilan diam tanpa exception.
enum Sfx {
  action,
  levelUp,
  streak,
  quest,
  chestOpen,
  chestReward,
  notify,
  error,
}

class SoundService {
  const SoundService();

  static const MethodChannel _channel = MethodChannel('terumbu_kita/sfx');

  /// Nama berkas (tanpa ekstensi) untuk tiap kejadian = kunci patch JSON.
  static String assetName(Sfx s) => switch (s) {
    Sfx.action => 'action',
    Sfx.levelUp => 'levelup',
    Sfx.streak => 'streak',
    Sfx.quest => 'quest',
    Sfx.chestOpen => 'chest_open',
    Sfx.chestReward => 'chest_reward',
    Sfx.notify => 'notify',
    Sfx.error => 'error',
  };

  Future<void> play(Sfx s) async {
    try {
      await _channel.invokeMethod<bool>('play', {'name': assetName(s)});
    } on Object {
      // MissingPluginException (test/desktop) atau kegagalan mixer: diam.
    }
  }
}
