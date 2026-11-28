// Original procedural sound design; no recordings or third-party samples.
// Run from the project root: dart run tool/generate_audio.dart
// Bubble/microexplosion inspiration: https://www.eurekalert.org/news-releases/955037
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'shaving_audio.dart';

const rate = 22050;
final random = Random(73191);
double noise() => random.nextDouble() * 2 - 1;
double tone(double hz, double t) => sin(2 * pi * hz * t);

void writeWave(String name, Float64List samples, {bool loop = false}) {
  final data = ByteData(44 + samples.length * 2);
  void text(int offset, String value) {
    for (var i = 0; i < value.length; i++) {
      data.setUint8(offset + i, value.codeUnitAt(i));
    }
  }

  text(0, 'RIFF');
  data.setUint32(4, data.lengthInBytes - 8, Endian.little);
  text(8, 'WAVEfmt ');
  data.setUint32(16, 16, Endian.little);
  data.setUint16(20, 1, Endian.little);
  data.setUint16(22, 1, Endian.little);
  data.setUint32(24, rate, Endian.little);
  data.setUint32(28, rate * 2, Endian.little);
  data.setUint16(32, 2, Endian.little);
  data.setUint16(34, 16, Endian.little);
  text(36, 'data');
  data.setUint32(40, samples.length * 2, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    // Only the noise/transients need a short seam taper; the mains harmonics
    // already have integer periods across the 12-second loop.
    final edge = loop ? 1.0 : min(1.0, min(i, samples.length - 1 - i) / 220);
    final sample = (samples[i] * edge).clamp(-.95, .95);
    data.setInt16(44 + i * 2, (sample * 32767).round(), Endian.little);
  }
  File('assets/audio/$name.wav').writeAsBytesSync(data.buffer.asUint8List());
  stdout.writeln(
    '$name: ${samples.length / rate}s, ${data.lengthInBytes} bytes',
  );
}

void main() {
  Directory('assets/audio').createSync(recursive: true);
  final grill = Float64List(12 * rate);
  var low = 0.0;
  for (var i = 0; i < grill.length; i++) {
    final t = i / rate;
    final n = noise();
    low += .16 * (n - low);
    final seam = min(1.0, min(i, grill.length - 1 - i) / 450);
    // High-passed, slowly breathing sizzle over restrained 50/100 Hz hum.
    grill[i] =
        .04 * tone(50, t) +
        .035 * tone(100, t) +
        .022 * tone(150, t) +
        (n - low) * .14 * (1 + .16 * tone(.25, t)) * seam;
  }
  // Small irregular bursts, then larger drips that bloom into sputtering fat.
  for (var event = 0; event < 550; event++) {
    final start = random.nextInt(grill.length);
    final drip = event % 24 == 0;
    final length = (rate * (drip ? .24 : .012 + random.nextDouble() * .04))
        .round();
    final hz = drip
        ? 550 + random.nextDouble() * 350
        : 1400 + random.nextDouble() * 3800;
    final gain = drip ? .21 : .035 + random.nextDouble() * .10;
    for (var j = 0; j < length; j++) {
      final t = j / rate;
      final envelope = (1 - exp(-t * 1800)) * exp(-t * (drip ? 25 : 140));
      final ring = tone(hz, t) * exp(-t * 90);
      final hiss = noise() * (drip ? .65 : .9);
      // Wrap transients so the stochastic texture itself loops continuously.
      grill[(start + j) % grill.length] += gain * envelope * (hiss + ring * .5);
    }
  }
  // Match the noise floor at the exact seam without fading out the whole bed.
  const blend = 440;
  for (var i = 0; i < blend; i++) {
    final weight = i / (blend - 1);
    final index = grill.length - blend + i;
    grill[index] = grill[index] * (1 - weight) + grill[0] * weight;
  }
  writeWave('grill', grill, loop: true);

  final fly = Float64List((1.35 * rate).round());
  var phase = 0.0;
  for (var i = 0; i < fly.length; i++) {
    final t = i / rate;
    final progress = t / 1.35;
    final frequency = 185 + 28 * sin(pi * progress) + 7 * tone(7, t);
    phase += 2 * pi * frequency / rate;
    final pass = pow(sin(pi * progress), 2).toDouble();
    fly[i] =
        pass *
        .22 *
        (sin(phase) +
            .45 * sin(phase * 2) +
            .22 * sin(phase * 3) +
            .09 * noise()) *
        (1 + .1 * tone(34, t));
  }
  writeWave('fly', fly);

  final sale = Float64List((.58 * rate).round());
  for (var i = 0; i < sale.length; i++) {
    final t = i / rate;
    // Register key/clack, followed by two bright inharmonic metallic strikes.
    var value = .26 * noise() * exp(-t * 130);
    for (final strike in [(0.025, 1760.0), (.13, 2637.0)]) {
      final s = t - strike.$1;
      if (s < 0) continue;
      final envelope = (1 - exp(-s * 1600)) * exp(-s * 13);
      value +=
          .24 *
          envelope *
          (tone(strike.$2, s) +
              .42 * tone(strike.$2 * 1.498, s) +
              .22 * tone(strike.$2 * 2.71, s) * exp(-s * 8));
    }
    sale[i] = value;
  }
  writeWave('sale', sale);
  writeWave('shave', synthesizeShaving(rate), loop: true);
}
