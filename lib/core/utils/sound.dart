import 'package:flutter/services.dart';

/// Efek suara aplikasi (didesain lewat tool/generate_sounds.dart, diputar
/// via SoundPool di Android). Di platform tanpa kanal SFX — termasuk test —
/// semua panggilan diam tanpa exception.
enum Sfx { tap, action, levelUp, streak, quest, chestOpen, chestReward, error }

class SoundService {
  const SoundService();

  static const MethodChannel _channel = MethodChannel('terumbu_kita/sfx');

  /// Nama berkas (tanpa ekstensi) untuk tiap kejadian.
  static String assetName(Sfx s) => switch (s) {
    Sfx.tap => 'tap',
    Sfx.action => 'action',
    Sfx.levelUp => 'levelup',
    Sfx.streak => 'streak',
    Sfx.quest => 'quest',
    Sfx.chestOpen => 'chest_open',
    Sfx.chestReward => 'chest_reward',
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
