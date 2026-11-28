import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:doenerklicker/game/game_audio.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeVoice implements GameAudioVoice {
  final events = StreamController<void>.broadcast(sync: true);
  Completer<void>? preparing;
  Completer<void>? resuming;
  bool failResume = false;
  bool failPrepare = false;
  bool playing = false;
  bool disposed = false;
  int starts = 0;
  int overlaps = 0;
  int disposals = 0;
  double gain = 0;

  @override
  Stream<void> get completed => events.stream;
  @override
  Future<void> prepare(
    String asset, {
    required bool loop,
    required double volume,
  }) async {
    gain = volume;
    await preparing?.future;
    if (failPrepare) throw StateError('Asset temporarily unavailable');
  }

  @override
  Future<void> volume(double value) async => gain = value;
  @override
  Future<void> resume() async {
    await resuming?.future;
    if (failResume) throw StateError('Autoplay denied');
    if (disposed) throw StateError('Disposed voice resumed');
    if (playing) overlaps++;
    playing = true;
    starts++;
  }

  @override
  Future<void> pause() async => playing = false;
  @override
  Future<void> stop() async => playing = false;
  void finish() {
    playing = false;
    events.add(null);
  }

  @override
  Future<void> dispose() async {
    disposed = true;
    disposals++;
    await events.close();
  }
}

// Flush controller/platform-style asynchronous operations without wall timers.
Future<void> settle() async {
  for (var i = 0; i < 100; i++) {
    await Future<void>.value();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeVoice grill;
  late FakeVoice register;
  late FakeVoice fly;
  late GameAudio audio;

  setUp(() {
    grill = FakeVoice();
    register = FakeVoice();
    fly = FakeVoice();
    audio = GameAudio.withVoices(grill, register, fly, random: Random(1));
  });
  tearDown(() => audio.dispose());

  test(
    'production controller degrades safely when platform audio is absent',
    () async {
      final production = GameAudio();
      await production.unlock();
      production.sale();
      production.setActive(false);
      await production.dispose();
    },
  );

  test(
    'preloads silently, unlocks every voice once, keeps only ambience',
    () async {
      audio.sale();
      audio.update(100);
      await settle();
      expect([grill.starts, register.starts, fly.starts], [0, 0, 0]);
      expect(audio.started.value, isFalse);
      await Future.wait([audio.unlock(), audio.unlock(), audio.unlock()]);
      await audio.unlock();
      expect([grill.starts, register.starts, fly.starts], [1, 1, 1]);
      expect(grill.playing, isTrue);
      expect(register.playing || fly.playing, isFalse);
      expect(audio.started.value, isTrue);
      expect(grill.gain, .65);
      expect(register.gain, .8);
      expect(fly.gain, .35);
    },
  );

  test(
    'ten thousand rapid sales coalesce without overlap or stale backlog',
    () async {
      await audio.unlock();
      for (var i = 0; i < 10000; i++) {
        audio.sale();
      }
      await settle();
      expect(register.starts, 2); // Includes silent unlock priming.
      expect(register.overlaps, 0);
      register.finish();
      await settle();
      audio.sale();
      await settle();
      expect(register.starts, 2); // Short post-cue cooldown.
      audio.update(.2);
      audio.sale();
      await settle();
      expect(register.starts, 3);
      expect(register.overlaps, 0);
    },
  );

  test(
    'fly waits ten seconds then stays single with a fresh cooldown',
    () async {
      await audio.unlock();
      for (var i = 0; i < 39; i++) {
        audio.update(.25);
      }
      await settle();
      expect(fly.starts, 1);
      audio.update(.25);
      await settle();
      expect(fly.starts, 2);
      for (var i = 0; i < 10000; i++) {
        audio.update(.25);
      }
      await settle();
      expect(fly.starts, 2);
      fly.finish();
      for (var i = 0; i < 55; i++) {
        audio.update(.25);
      }
      await settle();
      expect(fly.starts, 2);
      for (var i = 0; i < 80; i++) {
        audio.update(.25);
      }
      await settle();
      expect(fly.starts, 3);
      expect(fly.overlaps, 0);
    },
  );

  test('invalid dt and background jumps cannot produce a fly burst', () async {
    await audio.unlock();
    for (final dt in [double.nan, double.infinity, -1.0, 0.0, 100000.0]) {
      audio.update(dt);
    }
    await settle();
    expect(fly.starts, 1);
  });

  test(
    'mute and lifecycle stop effects and resume only one ambience',
    () async {
      await audio.unlock();
      audio.sale();
      await settle();
      audio.toggleMute();
      await settle();
      expect(
        [grill.playing, register.playing, fly.playing],
        [false, false, false],
      );
      audio.sale();
      audio.toggleMute();
      await settle();
      expect(grill.starts, 2);
      expect(register.starts, 2);
      audio.setActive(false);
      await settle();
      audio.setActive(true);
      audio.setActive(true);
      await settle();
      expect(grill.starts, 3);
      expect(grill.overlaps, 0);
    },
  );

  test('a failed preload can recover on a later user gesture', () async {
    await audio.dispose();
    grill = FakeVoice()..failPrepare = true;
    register = FakeVoice();
    fly = FakeVoice();
    audio = GameAudio.withVoices(grill, register, fly);
    await settle();
    await audio.unlock();
    expect(audio.started.value, isFalse);
    expect(grill.playing, isFalse);
    grill.failPrepare = false;
    await audio.unlock();
    expect(audio.started.value, isTrue);
    expect(grill.playing, isTrue);
    expect(register.playing || fly.playing, isFalse);
  });

  test(
    'autoplay failure silences partial success and allows gesture retry',
    () async {
      fly.failResume = true;
      await audio.unlock();
      expect(audio.started.value, isFalse);
      expect(grill.playing || register.playing || fly.playing, isFalse);
      fly.failResume = false;
      await audio.unlock();
      expect(audio.started.value, isTrue);
      expect(grill.playing, isTrue);
      expect(register.playing || fly.playing, isFalse);
    },
  );

  test('dispose during pending preparation never starts audio', () async {
    // Recreate with a deliberately stalled platform load.
    await audio.dispose();
    grill = FakeVoice()..preparing = Completer<void>();
    register = FakeVoice();
    fly = FakeVoice();
    audio = GameAudio.withVoices(grill, register, fly);
    final unlock = audio.unlock();
    final disposal = audio.dispose();
    grill.preparing!.complete();
    await Future.wait([unlock, disposal]);
    expect([grill.starts, register.starts, fly.starts], [0, 0, 0]);
    expect([grill.disposals, register.disposals, fly.disposals], [1, 1, 1]);
  });

  test(
    'dispose during unlock waits for start, silences it, and is idempotent',
    () async {
      grill.resuming = Completer<void>();
      final unlock = audio.unlock();
      await settle();
      final disposal = audio.dispose();
      grill.resuming!.complete();
      await Future.wait([unlock, disposal, audio.dispose()]);
      audio.sale();
      audio.update(100);
      audio.toggleMute();
      audio.setActive(true);
      await audio.unlock();
      expect(grill.playing || register.playing || fly.playing, isFalse);
      expect([grill.disposals, register.disposals, fly.disposals], [1, 1, 1]);
    },
  );

  test('mute during pending unlock cannot leave an audible loop', () async {
    grill.resuming = Completer<void>();
    final unlock = audio.unlock();
    await settle();
    audio.toggleMute();
    grill.resuming!.complete();
    await unlock;
    await settle();
    expect(grill.playing || register.playing || fly.playing, isFalse);
  });

  test(
    'generated assets are nonclipped mono PCM with the expected lengths',
    () {
      for (final asset in [('grill', 12.0), ('fly', 1.35), ('sale', .58)]) {
        final bytes = File('assets/audio/${asset.$1}.wav').readAsBytesSync();
        final data = ByteData.sublistView(bytes);
        expect(String.fromCharCodes(bytes.sublist(0, 4)), 'RIFF');
        expect(String.fromCharCodes(bytes.sublist(8, 12)), 'WAVE');
        expect(data.getUint16(20, Endian.little), 1);
        expect(data.getUint16(22, Endian.little), 1);
        expect(data.getUint32(24, Endian.little), 22050);
        expect(data.getUint16(34, Endian.little), 16);
        final count = data.getUint32(40, Endian.little) ~/ 2;
        expect(count / 22050, closeTo(asset.$2, 1 / 22050));
        var peak = 0;
        for (var i = 0; i < count; i++) {
          peak = max(peak, data.getInt16(44 + i * 2, Endian.little).abs());
        }
        expect(peak, greaterThan(1000));
        expect(peak, lessThan(31000));
        if (asset.$1 == 'grill') {
          var sumSquares = 0.0;
          for (var i = 0; i < count; i++) {
            final sample = data.getInt16(44 + i * 2, Endian.little) / 32768;
            sumSquares += sample * sample;
          }
          // Keep ambience audible at its playback gain, not just non-silent.
          expect(sqrt(sumSquares / count) * .65, greaterThan(.04));
        }
        expect(
          (data.getInt16(44, Endian.little) -
                  data.getInt16(bytes.length - 2, Endian.little))
              .abs(),
          lessThan(2),
        );
      }
    },
  );
}
