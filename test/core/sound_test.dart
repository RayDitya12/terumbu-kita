import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terumbu_kita/core/utils/sound.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channelName = 'terumbu_kita/sfx';

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel(channelName), null);
  });

  test('setiap Sfx punya berkas WAV tersetifikasi di assets/sounds', () {
    for (final sfx in Sfx.values) {
      final file = File('assets/sounds/${SoundService.assetName(sfx)}.wav');
      expect(file.existsSync(), isTrue, reason: 'hilang: ${file.path}');
      final bytes = file.readAsBytesSync();
      expect(
        bytes.length,
        greaterThan(1000),
        reason: 'terlalu kecil: ${file.path}',
      );
      expect(String.fromCharCodes(bytes.take(4)), 'RIFF');
      expect(String.fromCharCodes(bytes.skip(8).take(4)), 'WAVE');
    }
  });

  test('nama aset unik dan sesuai konvensi berkas native', () {
    final names = Sfx.values.map(SoundService.assetName).toSet();
    expect(names.length, Sfx.values.length);
    expect(
      names,
      containsAll(<String>['levelup', 'chest_open', 'chest_reward']),
    );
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
    await expectLater(const SoundService().play(Sfx.tap), completes);
  });
}
