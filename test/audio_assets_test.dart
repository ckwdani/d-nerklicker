import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('all production audio is bundled as decodable nonclipped PCM', () async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    for (final name in [
      'knife_cutting',
      'grill_ambient',
      'customer_positive',
      'customer_negative',
      'sale',
      'fly',
    ]) {
      final path = 'assets/audio/$name.wav';
      expect(manifest.listAssets(), contains(path), reason: path);
      final data = await rootBundle.load(path);
      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      expect(ascii.decode(bytes.sublist(0, 4)), 'RIFF', reason: path);
      expect(ascii.decode(bytes.sublist(8, 12)), 'WAVE', reason: path);
      ByteData? samples;
      var sampleRate = 0;
      for (var offset = 12; offset + 8 <= bytes.length;) {
        final chunk = ascii.decode(bytes.sublist(offset, offset + 4));
        final size = data.getUint32(offset + 4, Endian.little);
        if (chunk == 'fmt ') {
          expect(data.getUint16(offset + 8, Endian.little), 1);
          expect(data.getUint16(offset + 10, Endian.little), 1);
          sampleRate = data.getUint32(offset + 12, Endian.little);
          expect(data.getUint16(offset + 22, Endian.little), 16);
        }
        if (chunk == 'data') {
          samples = ByteData.sublistView(bytes, offset + 8, offset + 8 + size);
        }
        offset += 8 + size + (size % 2);
      }
      expect(sampleRate, greaterThanOrEqualTo(22050));
      expect(samples, isNotNull, reason: path);
      final pcm = samples!;
      var energy = 0.0;
      var peak = 0;
      for (var offset = 0; offset < pcm.lengthInBytes; offset += 2) {
        final value = pcm.getInt16(offset, Endian.little);
        peak = max(peak, value.abs());
        energy += pow(value / 32768, 2);
      }
      expect(peak, lessThan(32700), reason: '$path clips');
      expect(
        sqrt(energy / (pcm.lengthInBytes ~/ 2)),
        greaterThan(.025),
        reason: '$path is silent',
      );
      if (name == 'knife_cutting' || name == 'grill_ambient') {
        final step =
            (pcm.getInt16(0, Endian.little) -
                    pcm.getInt16(pcm.lengthInBytes - 2, Endian.little))
                .abs();
        expect(
          step,
          lessThan(50),
          reason: '$path has a discontinuous loop seam',
        );
      }
    }
  });
}
