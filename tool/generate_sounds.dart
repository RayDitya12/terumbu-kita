// Generator aset SFX aplikasi: mensintesis WAV PCM 16-bit mono ke
// assets/sounds/ tanpa dependency eksternal. Jalankan:
//   dart run tool/generate_sounds.dart
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

const int rate = 44100;

void main() {
  final dir = Directory('assets/sounds');
  dir.createSync(recursive: true);

  final sounds = <String, Float64List>{
    'tap': _mix([_tone(freq: 880, ms: 70, gain: 0.22, decay: 14)]),
    'action': _mix([
      _tone(freq: 660, ms: 120, gain: 0.3, decay: 7, startMs: 0),
      _tone(freq: 880, ms: 150, gain: 0.3, decay: 6, startMs: 110),
    ]),
    'levelup': _mix([
      for (final (i, f) in const [523.25, 659.25, 783.99, 1046.5].indexed)
        _tone(freq: f, ms: 220, gain: 0.3, decay: 6, startMs: i * 150),
    ]),
    'streak': _mix([
      _tone(freq: 739.99, ms: 500, gain: 0.26, decay: 4),
      _tone(freq: 1108.73, ms: 500, gain: 0.18, decay: 4, attackMs: 20),
    ]),
    'quest': _mix([
      _tone(freq: 587.33, ms: 130, gain: 0.3, decay: 6, startMs: 0),
      _tone(freq: 698.46, ms: 130, gain: 0.3, decay: 6, startMs: 120),
      _tone(freq: 880.0, ms: 380, gain: 0.32, decay: 4, startMs: 240),
    ]),
    'chest_open': _chestOpen(),
    'chest_reward': _mix([
      _gliss(from: 520, to: 1040, ms: 180, gain: 0.3),
      _tone(freq: 1567.98, ms: 300, gain: 0.16, decay: 7, startMs: 160),
      _tone(freq: 2093.0, ms: 320, gain: 0.12, decay: 7, startMs: 240),
      _tone(freq: 2637.0, ms: 320, gain: 0.08, decay: 8, startMs: 330),
    ]),
    'error': _gliss(from: 440, to: 300, ms: 220, gain: 0.22),
  };

  for (final entry in sounds.entries) {
    final bytes = _encodeWav(entry.value);
    File('assets/sounds/${entry.key}.wav').writeAsBytesSync(bytes);
    stdout.writeln(
      'assets/sounds/${entry.key}.wav '
      '(${entry.value.length} samples, '
      '${(entry.value.length / rate * 1000).round()} ms)',
    );
  }
}

Float64List _blank(double ms) => Float64List((rate * ms / 1000).ceil());

/// Sine murni dengan attack linear + decay eksponensial.
Float64List _tone({
  required double freq,
  required double ms,
  double gain = 0.3,
  double decay = 6,
  int startMs = 0,
  double attackMs = 4,
}) {
  final total = _blank(ms + startMs);
  final n = (rate * ms / 1000).round();
  final attack = (rate * attackMs / 1000).round();
  for (var i = 0; i < n; i++) {
    final t = i / rate;
    final env =
        math.exp(-decay * t) * (attack == 0 ? 1.0 : math.min(1.0, i / attack));
    total[startMs * (rate ~/ 1000) + i] =
        gain * env * math.sin(2 * math.pi * freq * t);
  }
  return total;
}

/// Sapuan frekuensi linear (untuk pop naik / blip turun).
Float64List _gliss({
  required double from,
  required double to,
  required double ms,
  double gain = 0.3,
  double decay = 6,
}) {
  final out = _blank(ms);
  final n = out.length;
  var phase = 0.0;
  for (var i = 0; i < n; i++) {
    final t = i / n;
    final f = from + (to - from) * t;
    phase += 2 * math.pi * f / rate;
    final env = math.exp(-decay * (i / rate)) * math.min(1.0, i / 40);
    out[i] = gain * env * math.sin(phase);
  }
  return out;
}

/// Roll gemerlap 1,2 dtk: glissando naik + tremolo + sparkle noise.
Float64List _chestOpen() {
  final ms = 1200.0;
  final out = _blank(ms);
  final n = out.length;
  final rng = math.Random(7);
  var phase = 0.0;
  for (var i = 0; i < n; i++) {
    final t = i / n;
    final f = 300 + 900 * t * t;
    phase += 2 * math.pi * f / rate;
    final tremolo = 0.7 + 0.3 * math.sin(2 * math.pi * 11 * (i / rate));
    final env = math.min(1.0, i / 800) * (1 - math.pow(t, 2.2)).toDouble();
    final noise = t > 0.55 ? (rng.nextDouble() * 2 - 1) * 0.05 * (1 - t) : 0.0;
    out[i] = 0.22 * env * tremolo * math.sin(phase) + noise;
  }
  return out;
}

Float64List _mix(List<Float64List> layers) {
  var len = 0;
  for (final l in layers) {
    len = math.max(len, l.length);
  }
  final out = Float64List(len);
  for (final l in layers) {
    for (var i = 0; i < l.length; i++) {
      out[i] += l[i];
    }
  }
  // Soft-clip agar tetap enak di speaker kecil.
  for (var i = 0; i < out.length; i++) {
    out[i] = out[i] / (1 + out[i].abs());
  }
  return out;
}

List<int> _encodeWav(Float64List samples) {
  final byteRate = rate * 2;
  final dataLen = samples.length * 2;
  final builder = BytesBuilder();
  void u32(int v) => builder.add([
    v & 0xFF,
    (v >> 8) & 0xFF,
    (v >> 16) & 0xFF,
    (v >> 24) & 0xFF,
  ]);
  void u16(int v) => builder.add([v & 0xFF, (v >> 8) & 0xFF]);

  builder.add('RIFF'.codeUnits);
  u32(36 + dataLen);
  builder.add('WAVE'.codeUnits);
  builder.add('fmt '.codeUnits);
  u32(16);
  u16(1); // PCM
  u16(1); // mono
  u32(rate);
  u32(byteRate);
  u16(2); // block align
  u16(16); // bits
  builder.add('data'.codeUnits);
  u32(dataLen);
  final pcm = Int16List(samples.length);
  for (var i = 0; i < samples.length; i++) {
    pcm[i] = (samples[i] * 32767).clamp(-32768, 32767).toInt();
  }
  builder.add(pcm.buffer.asUint8List());
  return builder.toBytes();
}
