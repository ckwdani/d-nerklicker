import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import '../tool/shaving_audio.dart';

double rms(Iterable<double> values) {
  var energy = 0.0;
  var count = 0;
  for (final value in values) {
    energy += value * value;
    count++;
  }
  return sqrt(energy / count);
}

void main() {
  const rate = 22050;
  late ByteData wave;
  late List<double> samples;

  setUpAll(() {
    final bytes = File('assets/audio/shave.wav').readAsBytesSync();
    wave = ByteData.sublistView(bytes);
    samples = List<double>.generate(
      (bytes.length - 44) ~/ 2,
      (i) => wave.getInt16(44 + i * 2, Endian.little) / 32767,
    );
  });

  test('build asset is exactly eight seconds of mono 22050 Hz PCM16', () {
    expect(wave.getUint32(0), 0x52494646); // RIFF
    expect(wave.getUint32(8), 0x57415645); // WAVE
    expect(wave.getUint32(12), 0x666d7420); // fmt
    expect(wave.getUint16(20, Endian.little), 1);
    expect(wave.getUint16(22, Endian.little), 1);
    expect(wave.getUint32(24, Endian.little), rate);
    expect(wave.getUint16(32, Endian.little), 2);
    expect(wave.getUint16(34, Endian.little), 16);
    expect(wave.getUint32(36), 0x64617461); // data
    expect(wave.getUint32(40, Endian.little), 8 * rate * 2);
    expect(wave.lengthInBytes, 44 + 8 * rate * 2);
    expect(samples.length, 8 * rate);
  });

  test('independent seeded synthesis reproduces every built PCM sample', () {
    final first = synthesizeShaving(rate);
    final second = synthesizeShaving(rate);
    expect(first, orderedEquals(second));
    for (var i = 0; i < first.length; i++) {
      expect(
        wave.getInt16(44 + 2 * i, Endian.little),
        (first[i] * 32767).round(),
        reason: 'sample $i',
      );
    }
  });

  test('active varied scraping throughout, with headroom and no seam dip', () {
    expect(rms(samples), inInclusiveRange(.16, .24));
    final peak = samples.map((v) => v.abs()).reduce(max);
    expect(peak, inInclusiveRange(.65, .84));
    expect(samples.reduce((a, b) => a + b) / samples.length, closeTo(0, .005));
    final windows = <double>[];
    for (var i = 0; i < samples.length; i += 441) {
      windows.add(rms(samples.skip(i).take(441)));
    }
    expect(windows.reduce(min), greaterThan(.025));
    expect(windows.reduce(max) / windows.reduce(min), greaterThan(2));
    final differences = List<double>.generate(
      samples.length - 1,
      (i) => samples[i + 1] - samples[i],
    );
    // A circular noise seam may change sample value, but not by an outlier
    // compared with normal adjacent-sample changes. No fade-to-silence seam.
    expect(
      (samples.first - samples.last).abs(),
      lessThan(3 * rms(differences)),
    );
    expect(rms(samples.take(441)), greaterThan(.05));
    expect(rms(samples.skip(samples.length - 441)), greaterThan(.05));
    for (final lag in [220, 441, 1103, 2205, 5513]) {
      var product = 0.0;
      var energy = 0.0;
      for (var i = lag; i < samples.length; i++) {
        product += samples[i] * samples[i - lag];
        energy += samples[i] * samples[i];
      }
      expect((product / energy).abs(), lessThan(.15), reason: 'lag $lag');
    }
  });

  test('broadband texture retains midrange body and bright crackle', () {
    final bands = List<double>.filled(4, 0);
    const size = 512;
    for (var window = 0; window < 8; window++) {
      final start = window * rate;
      for (var bin = 1; bin < size ~/ 2; bin++) {
        var real = 0.0;
        var imaginary = 0.0;
        for (var i = 0; i < size; i++) {
          final value =
              samples[start + i] * (.5 - .5 * cos(2 * pi * i / (size - 1)));
          final phase = 2 * pi * bin * i / size;
          real += value * cos(phase);
          imaginary -= value * sin(phase);
        }
        final hz = bin * rate / size;
        final band = hz < 300 ? 0 : (hz < 1200 ? 1 : (hz < 4000 ? 2 : 3));
        bands[band] += real * real + imaginary * imaginary;
      }
    }
    final total = bands.reduce((a, b) => a + b);
    expect(bands[0] / total, lessThan(.15));
    expect(bands[1] / total, inInclusiveRange(.25, .65));
    expect(bands[2] / total, inInclusiveRange(.2, .6));
    expect(bands[3] / total, inInclusiveRange(.07, .35));
  });
}
