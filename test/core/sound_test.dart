import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terumbu_kita/core/utils/sound.dart';

/// Batas panjang suara per kelas kejadian (SKILL §7.1 create-sound: transient
/// pendek, hadiah boleh lebih panjang, langit-langit mutlak 3 detik).
const _maxMs = <String, int>{
  'action': 500,
  'error': 500,
  'notify': 1500,
  'levelup': 1500,
  'streak': 1500,
  'quest': 1500,
  'chest_open': 2000,
  'chest_reward': 2000,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channelName = 'terumbu_kita/sfx';

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel(channelName), null);
  });

  test(
    'setiap Sfx punya WAV web-kits mono 16-bit di dalam batas durasinya',
    () {
      for (final sfx in Sfx.values) {
        final name = SoundService.assetName(sfx);
        final file = File('assets/sounds/$name.wav');
        expect(file.existsSync(), isTrue, reason: 'hilang: ${file.path}');
        final bytes = file.readAsBytesSync();
        expect(String.fromCharCodes(bytes.take(4)), 'RIFF');
        expect(String.fromCharCodes(bytes.skip(8).take(4)), 'WAVE');
        final ByteData wav = ByteData.sublistView(bytes);
        expect(wav.getUint16(20, Endian.little), 1, reason: 'PCM: $name');
        expect(wav.getUint16(22, Endian.little), 1, reason: 'mono: $name');
        expect(wav.getUint32(24, Endian.little), 44100, reason: 'sample rate');
        expect(wav.getUint16(34, Endian.little), 16, reason: 'bit depth');
        final dataBytes = wav.getUint32(40, Endian.little);
        final ms = dataBytes * 1000 ~/ (44100 * 2);
        expect(ms, greaterThan(100), reason: 'terlalu pendek: $name $ms ms');
        expect(
          ms,
          lessThanOrEqualTo(_maxMs[name]!),
          reason: 'kelamaan: $name $ms',
        );
      }
    },
  );

  test('kunci patch web-kits sama persis dengan daftar Sfx', () {
    final patch = jsonDecode(
      File('tool/sfx/patch.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final sounds = (patch['sounds'] as Map<String, dynamic>).keys.toSet();
    expect(sounds, Sfx.values.map(SoundService.assetName).toSet());
  });

  test('suara pindah tab dihapus: tidak ada aset maupun kunci "tap"', () {
    expect(File('assets/sounds/tap.wav').existsSync(), isFalse);
    final patch = jsonDecode(
      File('tool/sfx/patch.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    expect(
      (patch['sounds'] as Map<String, dynamic>).keys,
      isNot(contains('tap')),
    );
    expect(Sfx.values.map(SoundService.assetName), isNot(contains('tap')));
  });

  test('nama aset unik dan sesuai konvensi berkas native', () {
    final names = Sfx.values.map(SoundService.assetName).toSet();
    expect(names.length, Sfx.values.length);
    expect(
      names,
      containsAll(<String>['levelup', 'chest_open', 'chest_reward', 'notify']),
    );
    // MainActivity memuat daftar yang sama; senarai ini dijaga tetap sinkron.
    final native = File(
      'android/app/src/main/kotlin/id/terumbu/terumbu_kita/MainActivity.kt',
    ).readAsStringSync();
    for (final name in names) {
      expect(native, contains('"$name"'), reason: 'native skip: $name');
    }
    expect(native, isNot(contains('"tap"')));
  });

  test('play mengirim invokeMethod dengan nama aset', () async {
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel(channelName), (
          call,
        ) async {
          calls.add(call);
          return true;
        });

    await const SoundService().play(Sfx.chestOpen);
    await const SoundService().play(Sfx.error);

    expect(calls, hasLength(2));
    expect(calls[0].method, 'play');
    expect(calls[0].arguments['name'], 'chest_open');
    expect(calls[1].arguments['name'], 'error');
  });

  test('play diam tanpa handler (MissingPluginException ditelan)', () async {
    await expectLater(const SoundService().play(Sfx.notify), completes);
  });
}
