import 'dart:async';
import 'dart:math';

import 'package:doenerklicker/game/game_audio.dart';
import 'package:doenerklicker/game/game_state.dart';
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
  final offsets = <Duration>[];
  final rates = <double>[];
  String? asset;
  bool? loop;

  @override
  Stream<void> get completed => events.stream;
  @override
  Future<void> prepare(
    String asset, {
    required bool loop,
    required double volume,
  }) async {
    this.asset = asset;
    this.loop = loop;
    gain = volume;
    await preparing?.future;
    if (failPrepare) throw StateError('Asset temporarily unavailable');
  }

  @override
  Future<void> volume(double value) async => gain = value;
  @override
  Future<void> seek(Duration position) async => offsets.add(position);
  @override
  Future<void> rate(double value) async => rates.add(value);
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

class _SequenceRandom implements Random {
  _SequenceRandom(this.values);
  final List<double> values;
  int calls = 0;

  @override
  double nextDouble() => values[calls++];
  @override
  bool nextBool() => throw UnsupportedError('Only nextDouble is expected');
  @override
  int nextInt(int max) => throw UnsupportedError('Only nextDouble is expected');
}

class _MissingReactionVoice extends FakeVoice {
  final missing = <String>{};

  @override
  Future<void> prepare(
    String asset, {
    required bool loop,
    required double volume,
  }) async {
    await super.prepare(asset, loop: loop, volume: volume);
    if (missing.contains(asset)) throw StateError('Missing $asset');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeVoice grill, register, fly, cutter, reaction;
  late GameAudio audio;
  List<FakeVoice> voices() => [grill, register, fly, cutter, reaction];

  void create({
    AudioMix mix = const AudioMix(),
    Random? random,
    int? missing,
    bool withReaction = true,
  }) {
    grill = FakeVoice();
    register = FakeVoice();
    fly = FakeVoice();
    cutter = FakeVoice();
    reaction = FakeVoice();
    if (missing != null) voices()[missing].failPrepare = true;
    audio = GameAudio.withVoices(
      grill,
      register,
      fly,
      cutter,
      reaction: withReaction ? reaction : null,
      random: random ?? Random(1),
      mix: mix,
    );
  }

  Future<void> unlock() async {
    await audio.unlock();
    await settle();
  }

  Future<void> visible() async {
    audio.knifeVisible(true);
    audio.update(audio.mix.activation);
    await settle();
  }

  Future<void> cut() async {
    audio.knifeVisible(true);
    audio.shave(true);
    audio.update(audio.mix.activation);
    await settle();
  }

  void advance(double seconds) {
    // Small real-time steps keep watchdog boundaries explicit.
    final steps = (seconds / .125).round();
    for (var i = 0; i < steps; i++) {
      audio.update(.125);
    }
  }

  void expectSilent() {
    for (final voice in voices()) {
      expect(voice.playing, isFalse, reason: voice.asset);
      expect(voice.gain, 0, reason: voice.asset);
    }
  }

  setUp(create);
  tearDown(() async {
    await audio.dispose();
    // The optional reaction voice is not owned by the controller if omitted.
    if (!reaction.disposed) await reaction.dispose();
  });

  test(
    'prepares independent assets silently before any user gesture',
    () async {
      audio.knifeVisible(true);
      audio.shave(true);
      audio.sale();
      audio.portion(PortionOutcome.raw);
      audio.update(.1);
      await settle();
      expect(voices().map((v) => v.asset), [
        'audio/grill_ambient.wav',
        'audio/sale.wav',
        'audio/fly.wav',
        'audio/knife_cutting.wav',
        'audio/customer_positive.wav',
      ]);
      expect(voices().map((v) => v.loop), [true, false, false, true, false]);
      expect(voices().map((v) => v.starts), everyElement(0));
      expectSilent();
      expect(audio.started.value, isFalse);
    },
  );

  test(
    'concurrent unlock primes once and only ambience remains playing',
    () async {
      final first = audio.unlock();
      expect(identical(first, audio.unlock()), isTrue);
      await Future.wait([first, audio.unlock()]);
      await settle();
      await audio.unlock();
      expect(voices().map((v) => v.starts), [2, 1, 1, 1, 1]);
      expect(voices().map((v) => v.playing), [
        true,
        false,
        false,
        false,
        false,
      ]);
      expect(grill.gain, audio.mix.ambience);
      expect(cutter.gain, 0);
      expect(audio.started.value, isTrue);
    },
  );

  test(
    'visibility alone and invisible pulses stay paused and silent',
    () async {
      await unlock();
      audio.shave(true);
      audio.update(.1);
      await settle();
      expect(cutter.playing, isFalse);
      await visible();
      expect(cutter.playing, isFalse);
      expect(cutter.starts, 1);
      expect(cutter.gain, 0);
      audio.knifeVisible(true);
      audio.update(.1);
      await settle();
      expect(cutter.starts, 1);
      expect(cutter.gain, 0);
      expect(cutter.offsets, isEmpty);
    },
  );

  test(
    'custom activation and deactivation smoothly fade cutting gain',
    () async {
      await audio.dispose();
      create(
        mix: const AudioMix(
          ambience: .04,
          cutting: .6,
          cuttingPitch: .8,
          cuttingPitchVariation: 0,
          activation: .2,
          deactivation: .2,
          cuttingHold: .5,
          ui: .11,
          fly: .03,
        ),
      );
      await unlock();
      audio.knifeVisible(true);
      audio.shave(true);
      await settle();
      expect(cutter.playing, isFalse, reason: 'Contact waits for update');
      expect(cutter.gain, 0);
      audio.update(.1);
      await settle();
      expect(cutter.gain, closeTo(.3, 1e-12));
      expect(cutter.playing, isTrue);
      expect(cutter.rates.last, .8);
      audio.update(.1);
      await settle();
      expect(cutter.gain, closeTo(.6, 1e-12));
      audio.shave(false);
      audio.update(.1);
      await settle();
      expect(cutter.gain, closeTo(.3, 1e-12));
      expect(cutter.playing, isTrue);
      audio.update(.1);
      await settle();
      expect(cutter.gain, 0);
      expect(cutter.playing, isFalse);
      expect(grill.gain, .04);
      expect(register.gain, .11);
      expect(fly.gain, .03);
      expect(cutter.starts, 2);
    },
  );

  test(
    '10000 cutting pulses never restart, seek or overlap the loop',
    () async {
      await unlock();
      await visible();
      await cut();
      final rateWrites = cutter.rates.length;
      final pitch = cutter.rates.last;
      for (var i = 0; i < 10000; i++) {
        audio.shave(true);
        audio.update(.001);
      }
      await settle();
      expect(cutter.starts, 2);
      expect(cutter.overlaps, 0);
      expect(cutter.offsets, isEmpty);
      expect(cutter.rates.length, rateWrites);
      expect(cutter.gain, closeTo(audio.mix.cutting, 1e-12));
      expect(cutter.rates.last, pitch);
    },
  );

  test('release fades smoothly to silence before pausing', () async {
    await unlock();
    await cut();
    audio.shave(false);
    audio.update(audio.mix.deactivation / 2);
    await settle();
    expect(cutter.gain, closeTo(audio.mix.cutting / 2, 1e-12));
    expect(cutter.playing, isTrue);
    audio.update(audio.mix.deactivation / 2);
    await settle();
    expect(cutter.gain, 0);
    expect(cutter.playing, isFalse);
    expect(cutter.starts, 2);
  });

  test(
    'hiding fades the envelope out before pausing and can reappear',
    () async {
      await unlock();
      await cut();
      audio.knifeVisible(false);
      audio.update(audio.mix.deactivation / 2);
      await settle();
      expect(cutter.playing, isTrue);
      expect(cutter.gain, closeTo(audio.mix.cutting / 2, 1e-12));
      audio.update(audio.mix.deactivation / 2);
      await settle();
      expect(cutter.gain, 0);
      expect(cutter.playing, isFalse);
      await visible();
      expect(cutter.playing, isFalse);
      expect(cutter.starts, 2);
      await cut();
      expect(cutter.starts, 3);
      expect(cutter.overlaps, 0);
    },
  );

  test(
    'movement lease renews then expires to silence and a new gesture resumes',
    () async {
      await unlock();
      await visible();
      audio.shave(true);
      audio.update(.08);
      audio.shave(true);
      audio.update(.08);
      await settle();
      expect(cutter.gain, closeTo(audio.mix.cutting, 1e-12));
      audio.update(.041);
      audio.update(audio.mix.deactivation);
      await settle();
      expect(cutter.gain, 0);
      expect(cutter.playing, isFalse);
      expect(cutter.starts, 2);
      await cut();
      expect(cutter.starts, 3);
      expect(cutter.overlaps, 0);
      expect(cutter.offsets, isEmpty);
    },
  );

  test(
    'cutting requested while invisible is not retained for visibility',
    () async {
      await unlock();
      audio.shave(true);
      await visible();
      expect(cutter.gain, 0);
      expect(cutter.playing, isFalse);
    },
  );

  test(
    'fresh contact survives a slow frame but stationary contact expires',
    () async {
      await unlock();
      await visible();
      audio.shave(true);
      audio.update(.2);
      await settle();
      expect(cutter.playing, isTrue);
      expect(cutter.gain, closeTo(audio.mix.cutting, 1e-12));
      audio.update(.2);
      await settle();
      expect(cutter.playing, isFalse);
      expect(cutter.gain, 0);
    },
  );

  test(
    'pitch is bounded and selected only for a completely new gesture',
    () async {
      await audio.dispose();
      final random = _SequenceRandom([0, .999999]);
      create(random: random);
      await unlock();
      await cut();
      final firstPitch = cutter.rates.last;
      expect(
        firstPitch,
        closeTo(
          audio.mix.cuttingPitch - audio.mix.cuttingPitchVariation,
          1e-12,
        ),
      );
      expect(random.calls, 1);
      audio.shave(false);
      audio.update(audio.mix.deactivation / 2);
      await settle();
      audio.shave(true);
      audio.update(audio.mix.activation);
      await settle();
      expect(random.calls, 1, reason: 'A fading gesture has not fully ended');
      expect(cutter.rates.last, firstPitch);
      expect(cutter.starts, 2);
      audio.shave(false);
      audio.update(audio.mix.deactivation);
      await settle();
      await cut();
      expect(random.calls, 2);
      expect(
        cutter.rates.last,
        inInclusiveRange(
          audio.mix.cuttingPitch - audio.mix.cuttingPitchVariation,
          audio.mix.cuttingPitch + audio.mix.cuttingPitchVariation,
        ),
      );
      expect(cutter.rates.last, greaterThan(firstPitch));
      expect(cutter.starts, 3);
    },
  );

  test(
    'configurable movement hold expires without further pointer events',
    () async {
      await audio.dispose();
      create(mix: const AudioMix(cuttingHold: .5));
      await unlock();
      await cut();
      audio.update(.2);
      await settle();
      expect(cutter.playing, isTrue);
      audio.update(.2);
      await settle();
      expect(cutter.playing, isTrue);
      audio.update(.2);
      await settle();
      expect(cutter.playing, isFalse);
      expect(cutter.gain, 0);
    },
  );

  test('repeated begin and end gestures never overlap or seek', () async {
    await unlock();
    for (var i = 0; i < 30; i++) {
      await cut();
      expect(cutter.playing, isTrue);
      audio.shave(false);
      audio.update(audio.mix.deactivation);
      await settle();
      expect(cutter.playing, isFalse);
      expect(cutter.gain, 0);
    }
    expect(cutter.starts, 31);
    expect(cutter.overlaps, 0);
    expect(cutter.offsets, isEmpty);
  });

  for (final stop in ['release', 'raw', 'hide', 'expiry']) {
    for (final pending in ['queued', 'in-flight']) {
      test('$stop clears a $pending cutting onset', () async {
        await unlock();
        final blocker = Completer<void>();
        if (pending == 'queued') {
          grill.resuming = blocker;
          audio.reset();
          await settle();
        } else {
          cutter.resuming = blocker;
        }
        final starts = cutter.starts;
        audio.knifeVisible(true);
        audio.shave(true);
        audio.update(audio.mix.activation);
        await settle();
        switch (stop) {
          case 'release':
            audio.shave(false);
          case 'raw':
            audio.shave(false);
            audio.portion(PortionOutcome.raw);
          case 'hide':
            audio.knifeVisible(false);
          case 'expiry':
            audio.update(audio.mix.cuttingHold + .01);
        }
        audio.update(audio.mix.deactivation);
        blocker.complete();
        await settle();
        expect(cutter.playing, isFalse);
        expect(cutter.gain, 0);
        if (pending == 'queued') expect(cutter.starts, starts);
        expect(cutter.overlaps, 0);
      });
    }
  }

  for (final outcome in PortionOutcome.values) {
    test(
      '${outcome.name} selects correct asset, gain and randomized pitch',
      () async {
        await audio.dispose();
        final random = _SequenceRandom([0, .75]);
        create(
          random: random,
          mix: const AudioMix(
            customer: .5,
            pitchVariation: .2,
            positiveProbability: 1,
            extraProbability: 1,
          ),
        );
        await unlock();
        audio.portion(outcome);
        await settle();
        final extra = outcome == PortionOutcome.extra;
        expect(
          reaction.asset,
          outcome == PortionOutcome.raw
              ? 'audio/customer_negative.wav'
              : 'audio/customer_positive.wav',
        );
        expect(reaction.loop, isFalse);
        expect(reaction.playing, isTrue);
        expect(reaction.starts, 2);
        expect(reaction.gain, closeTo(extra ? .5 : .45, 1e-12));
        expect(reaction.rates.last, closeTo(extra ? 1.1 * 1.02 : 1.1, 1e-12));
        expect(random.calls, 2);
      },
    );
  }

  for (final outcome in [PortionOutcome.fresh, PortionOutcome.extra]) {
    for (final custom in [false, true]) {
      test(
        '${outcome.name} probability boundary (${custom ? 'custom' : 'default'} mix)',
        () async {
          await audio.dispose();
          final mix = custom
              ? const AudioMix(positiveProbability: .4, extraProbability: .6)
              : const AudioMix();
          final probability = outcome == PortionOutcome.fresh
              ? mix.positiveProbability
              : mix.extraProbability;
          final random = _SequenceRandom([
            probability,
            probability - .0001,
            .5,
          ]);
          create(random: random, mix: mix);
          await unlock();
          audio.portion(outcome);
          await settle();
          expect(reaction.starts, 1);
          expect(random.calls, 1);
          audio.portion(outcome);
          await settle();
          expect(reaction.starts, 2);
          expect(random.calls, 3);
        },
      );
    }
  }

  test('raw always reacts even when positive probabilities are zero', () async {
    await audio.dispose();
    create(
      random: _SequenceRandom([.999999, .5]),
      mix: const AudioMix(positiveProbability: 0, extraProbability: 0),
    );
    await unlock();
    audio.portion(PortionOutcome.raw);
    await settle();
    expect(reaction.playing, isTrue);
    expect(reaction.asset, 'audio/customer_negative.wav');
  });

  test(
    'reaction burst coalesces; completion still respects configured cooldown',
    () async {
      await audio.dispose();
      create(mix: const AudioMix(reactionCooldown: .5));
      await unlock();
      for (var i = 0; i < 10000; i++) {
        audio.portion(PortionOutcome.raw);
      }
      await settle();
      expect(reaction.starts, 2);
      reaction.finish();
      audio.portion(PortionOutcome.raw);
      await settle();
      expect(reaction.starts, 2);
      advance(.5);
      audio.portion(PortionOutcome.raw);
      await settle();
      expect(reaction.starts, 3);
      expect(reaction.overlaps, 0);
    },
  );

  test(
    'busy reaction blocks despite expired cooldown until completion',
    () async {
      await audio.dispose();
      create(mix: const AudioMix(reactionCooldown: .25));
      await unlock();
      audio.portion(PortionOutcome.raw);
      await settle();
      advance(.5);
      audio.portion(PortionOutcome.extra);
      await settle();
      expect(reaction.starts, 2);
      reaction.finish();
      audio.portion(PortionOutcome.raw);
      await settle();
      expect(reaction.starts, 3);
    },
  );

  test(
    'watchdog stops a reaction lacking completion and releases busy',
    () async {
      await audio.dispose();
      create(mix: const AudioMix(reactionCooldown: 0));
      await unlock();
      audio.portion(PortionOutcome.raw);
      await settle();
      advance(1.375);
      await settle();
      expect(reaction.playing, isTrue);
      audio.update(.125);
      await settle();
      expect(reaction.playing, isFalse);
      audio.portion(PortionOutcome.raw);
      await settle();
      expect(reaction.starts, 3);
      expect(reaction.overlaps, 0);
    },
  );

  test('reaction ducks other buses and completion restores them', () async {
    await audio.dispose();
    create(mix: const AudioMix(duck: .4));
    await unlock();
    await visible();
    audio.sale();
    audio.portion(PortionOutcome.raw);
    audio.shave(true);
    audio.update(.06);
    await settle();
    expect(grill.gain, closeTo(audio.mix.ambience * .5, 1e-12));
    audio.shave(true);
    audio.update(.06);
    await settle();
    expect(grill.gain, closeTo(audio.mix.ambience * .4, 1e-12));
    expect(cutter.gain, closeTo(audio.mix.cutting * .4, 1e-12));
    expect(register.gain, closeTo(audio.mix.ui * .4, 1e-12));
    expect(fly.gain, closeTo(audio.mix.fly * .4, 1e-12));
    expect(reaction.gain, closeTo(audio.mix.customer * .9, 1e-12));
    reaction.finish();
    audio.shave(true);
    audio.update(.12);
    await settle();
    expect(grill.gain, audio.mix.ambience);
    expect(cutter.gain, closeTo(audio.mix.cutting, 1e-12));
    expect(register.gain, audio.mix.ui);
    expect(fly.gain, audio.mix.fly);
  });

  test('10000 sales coalesce with busy and post-completion cooldown', () async {
    await unlock();
    for (var i = 0; i < 10000; i++) {
      audio.sale();
    }
    await settle();
    expect(register.starts, 2);
    register.finish();
    audio.sale();
    await settle();
    expect(register.starts, 2);
    audio.update(.2);
    audio.sale();
    await settle();
    expect(register.starts, 3);
    audio.update(.25);
    audio.sale();
    await settle();
    expect(register.starts, 3);
    expect(register.overlaps, 0);
  });

  test('fly waits ten seconds and never overlaps while busy', () async {
    await unlock();
    advance(9.875);
    await settle();
    expect(fly.starts, 1);
    audio.update(.125);
    await settle();
    expect(fly.starts, 2);
    advance(40);
    await settle();
    expect(fly.starts, 2);
    fly.finish();
    audio.update(.125);
    await settle();
    expect(fly.starts, 3);
    expect(fly.overlaps, 0);
  });

  test('renovation silences the fly and prevents later buzzes', () async {
    await unlock();
    advance(10);
    await settle();
    expect(fly.playing, isTrue);
    audio.setFlyEnabled(false);
    await settle();
    expect(fly.playing, isFalse);
    expect(fly.gain, 0);
    final starts = fly.starts;
    advance(100);
    await settle();
    expect(fly.starts, starts);
    audio.setFlyEnabled(true);
    advance(40);
    await settle();
    expect(fly.starts, starts + 1);
    expect(fly.overlaps, 0);
  });

  test('renovation cancels a pending fly onset', () async {
    await unlock();
    fly.resuming = Completer<void>();
    advance(10);
    await settle();
    audio.setFlyEnabled(false);
    fly.resuming!.complete();
    await settle();
    expect(fly.playing, isFalse);
    expect(fly.gain, 0);
  });

  test(
    'invalid time steps do nothing and large jumps cannot burst cues',
    () async {
      await unlock();
      await visible();
      audio.shave(true);
      audio.update(.04);
      await settle();
      final gain = cutter.gain;
      for (final dt in [double.nan, double.infinity, -1.0, 0.0]) {
        audio.update(dt);
      }
      await settle();
      expect(cutter.gain, gain);
      audio.update(100000);
      await settle();
      expect(fly.starts, 1);
      expect(cutter.gain, 0);
      expect(cutter.playing, isFalse);
    },
  );

  for (final interruption in ['mute', 'lifecycle']) {
    test(
      '$interruption silences all five voices and discards effects',
      () async {
        await unlock();
        await visible();
        advance(10);
        audio.sale();
        audio.portion(PortionOutcome.raw);
        await cut();
        await settle();
        expect(voices().map((v) => v.playing), everyElement(isTrue));
        if (interruption == 'mute') {
          audio.toggleMute();
        } else {
          audio.setActive(false);
          audio.setActive(false);
        }
        await settle();
        expectSilent();
        final starts = voices().map((v) => v.starts).toList();
        audio.sale();
        audio.portion(PortionOutcome.raw);
        audio.shave(true);
        audio.update(.25);
        await settle();
        expect(voices().map((v) => v.starts), starts);
        if (interruption == 'mute') {
          audio.toggleMute();
        } else {
          audio.setActive(true);
          audio.setActive(true);
        }
        audio.update(.1);
        await settle();
        expect(grill.playing, isTrue);
        expect(cutter.playing, isFalse);
        expect(cutter.gain, 0);
        expect([
          register.playing,
          fly.playing,
          reaction.playing,
        ], everyElement(isFalse));
        expect(voices().map((v) => v.overlaps), everyElement(0));
      },
    );
  }

  test(
    'reset clears cutting, busy and cooldown without restoring visible sound',
    () async {
      await unlock();
      await visible();
      audio.shave(true);
      audio.update(.08);
      audio.sale();
      audio.portion(PortionOutcome.raw);
      await settle();
      audio.reset();
      audio.update(.1);
      await settle();
      expect([
        register.playing,
        fly.playing,
        reaction.playing,
      ], everyElement(isFalse));
      expect(cutter.gain, 0);
      expect(cutter.playing, isFalse);
      audio.sale();
      audio.portion(PortionOutcome.raw);
      await settle();
      expect(register.playing, isTrue);
      expect(reaction.playing, isTrue);
    },
  );

  for (final interruption in ['reset', 'mute', 'lifecycle', 'dispose']) {
    for (final onset in ['sale', 'reaction', 'fly', 'cutting']) {
      test('$interruption cancels a queued $onset onset', () async {
        await unlock();
        // Stall the queue in the ambience mixer before queuing an onset.
        grill.resuming = Completer<void>();
        audio.reset();
        await settle();
        final target = switch (onset) {
          'sale' => register,
          'reaction' => reaction,
          'fly' => fly,
          _ => cutter,
        };
        final starts = target.starts;
        switch (onset) {
          case 'sale':
            audio.sale();
          case 'reaction':
            audio.portion(PortionOutcome.raw);
          case 'fly':
            advance(10);
          case 'cutting':
            audio.knifeVisible(true);
            audio.shave(true);
            audio.update(.1);
        }
        Future<void>? disposal;
        switch (interruption) {
          case 'reset':
            audio.reset();
            audio.knifeVisible(false);
          case 'mute':
            audio.toggleMute();
          case 'lifecycle':
            audio.setActive(false);
          case 'dispose':
            disposal = audio.dispose();
        }
        grill.resuming!.complete();
        await disposal;
        await settle();
        expect(target.starts, starts);
        expect(target.playing, isFalse);
        if (interruption != 'reset') expectSilent();
      });
    }
  }

  for (final onset in ['cutting', 'reaction', 'sale']) {
    for (final interruption in ['mute', 'lifecycle', 'dispose']) {
      test('$interruption silences an in-flight $onset resume', () async {
        await unlock();
        final target = switch (onset) {
          'cutting' => cutter,
          'reaction' => reaction,
          _ => register,
        };
        target.resuming = Completer<void>();
        switch (onset) {
          case 'cutting':
            audio.knifeVisible(true);
            audio.shave(true);
            audio.update(.1);
          case 'reaction':
            audio.portion(PortionOutcome.raw);
          case 'sale':
            audio.sale();
        }
        await settle();
        Future<void>? disposal;
        switch (interruption) {
          case 'mute':
            audio.toggleMute();
          case 'lifecycle':
            audio.setActive(false);
          case 'dispose':
            disposal = audio.dispose();
        }
        target.resuming!.complete();
        await disposal;
        await settle();
        expectSilent();
        expect(target.overlaps, 0);
      });
    }
  }

  for (var missing = 0; missing < 5; missing++) {
    test(
      'missing asset $missing does not disable independent voices',
      () async {
        await audio.dispose();
        create(missing: missing);
        await unlock();
        expect(audio.started.value, isTrue);
        expect(voices()[missing].starts, 0);
        expect(grill.playing, missing != 0);
        await visible();
        audio.sale();
        advance(10);
        await cut();
        await settle();
        expect(cutter.playing, missing != 3);
        expect(register.playing, missing != 1);
        expect(fly.playing, missing != 2);
        // A dynamically loaded reaction may fail without blocking the queue.
        audio.portion(PortionOutcome.raw);
        await settle();
        expect(reaction.playing, missing != 4);
        audio.update(.1);
        await settle();
        expect(grill.playing, missing != 0);
      },
    );
  }

  test('reaction voice is optional', () async {
    await audio.dispose();
    create(withReaction: false);
    await unlock();
    audio.portion(PortionOutcome.raw);
    await visible();
    audio.sale();
    await cut();
    await settle();
    expect(cutter.playing, isTrue);
    expect(register.playing, isTrue);
    expect(reaction.starts, 0);
  });

  for (final missing in [
    'audio/customer_negative.wav',
    'audio/customer_positive.wav',
  ]) {
    test(
      'missing $missing does not disable the other reaction asset',
      () async {
        await audio.dispose();
        grill = FakeVoice();
        register = FakeVoice();
        fly = FakeVoice();
        cutter = FakeVoice();
        final selective = _MissingReactionVoice()..missing.add(missing);
        reaction = selective;
        audio = GameAudio.withVoices(
          grill,
          register,
          fly,
          cutter,
          reaction: reaction,
          mix: const AudioMix(positiveProbability: 1, reactionCooldown: 0),
        );
        await unlock();
        final unavailable = missing.endsWith('negative.wav')
            ? PortionOutcome.raw
            : PortionOutcome.fresh;
        final available = unavailable == PortionOutcome.raw
            ? PortionOutcome.fresh
            : PortionOutcome.raw;
        audio.portion(unavailable);
        await settle();
        expect(reaction.playing, isFalse);
        audio.portion(available);
        await settle();
        expect(reaction.playing, isTrue);
        expect(
          reaction.asset,
          available == PortionOutcome.raw
              ? 'audio/customer_negative.wav'
              : 'audio/customer_positive.wav',
        );
        expect(grill.playing, isTrue);
      },
    );
  }

  for (final interruption in ['reset', 'mute', 'lifecycle', 'dispose']) {
    test(
      '$interruption cancels reaction onset during async preparation',
      () async {
        await unlock();
        reaction.preparing = Completer<void>();
        audio.portion(PortionOutcome.raw);
        await settle();
        expect(reaction.asset, 'audio/customer_negative.wav');
        expect(reaction.starts, 1);
        Future<void>? disposal;
        switch (interruption) {
          case 'reset':
            audio.reset();
          case 'mute':
            audio.toggleMute();
          case 'lifecycle':
            audio.setActive(false);
          case 'dispose':
            disposal = audio.dispose();
        }
        reaction.preparing!.complete();
        await disposal;
        await settle();
        expect(reaction.starts, 1);
        expect(reaction.playing, isFalse);
        expect(reaction.gain, 0);
      },
    );
  }

  test(
    'hide during pending cutting resume applies the final fade state',
    () async {
      await unlock();
      cutter.resuming = Completer<void>();
      audio.knifeVisible(true);
      audio.shave(true);
      audio.update(.1);
      await settle();
      audio.knifeVisible(false);
      audio.update(.15);
      cutter.resuming!.complete();
      await settle();
      expect(cutter.playing, isFalse);
      expect(cutter.gain, 0);
    },
  );

  test(
    'autoplay rejection silences partial success and retries on gesture',
    () async {
      fly.failResume = true;
      await unlock();
      expect(audio.started.value, isFalse);
      expectSilent();
      fly.failResume = false;
      await unlock();
      expect(audio.started.value, isTrue);
      expect(grill.playing, isTrue);
      expect([
        register.playing,
        fly.playing,
        cutter.playing,
        reaction.playing,
      ], everyElement(isFalse));
      expect(voices().map((v) => v.overlaps), everyElement(0));
    },
  );

  test('failed cutting resume can recover on a later mixer update', () async {
    await unlock();
    cutter.failResume = true;
    await cut();
    expect(cutter.playing, isFalse);
    cutter.failResume = false;
    audio.update(.01);
    await settle();
    expect(cutter.playing, isTrue);
    expect(cutter.starts, 2);
  });

  test('dispose during preparation waits and never primes any voice', () async {
    await audio.dispose();
    grill = FakeVoice()..preparing = Completer<void>();
    register = FakeVoice();
    fly = FakeVoice();
    cutter = FakeVoice();
    reaction = FakeVoice();
    audio = GameAudio.withVoices(
      grill,
      register,
      fly,
      cutter,
      reaction: reaction,
    );
    final unlocking = audio.unlock();
    final disposal = audio.dispose();
    grill.preparing!.complete();
    await Future.wait([unlocking, disposal]);
    expect(voices().map((v) => v.starts), everyElement(0));
    expect(voices().map((v) => v.disposals), everyElement(1));
  });

  for (final interruption in ['mute', 'lifecycle', 'dispose']) {
    test('$interruption during unlock leaves no late audio', () async {
      grill.resuming = Completer<void>();
      final unlocking = audio.unlock();
      await settle();
      Future<void>? disposal;
      switch (interruption) {
        case 'mute':
          audio.toggleMute();
        case 'lifecycle':
          audio.setActive(false);
        case 'dispose':
          disposal = audio.dispose();
      }
      grill.resuming!.complete();
      await unlocking;
      await disposal;
      await settle();
      expectSilent();
      if (interruption != 'dispose') expect(audio.started.value, isFalse);
    });
  }

  test('platform error streams are handled for every voice', () async {
    await unlock();
    for (final voice in voices()) {
      voice.events.addError(StateError('Decoder failed'));
    }
    await settle();
    // No unhandled zone errors, and failed loops are not retried every frame.
    final starts = [grill.starts, cutter.starts];
    audio.knifeVisible(true);
    audio.shave(true);
    for (var i = 0; i < 100; i++) {
      audio.update(.016);
    }
    await settle();
    expect([grill.starts, cutter.starts], starts);
  });

  test(
    'dispose silences every voice, is idempotent and ignores later calls',
    () async {
      await unlock();
      await visible();
      advance(10);
      audio.sale();
      audio.portion(PortionOutcome.raw);
      await settle();
      final disposal = audio.dispose();
      expect(identical(disposal, audio.dispose()), isTrue);
      await disposal;
      final starts = voices().map((v) => v.starts).toList();
      audio.reset();
      audio.knifeVisible(true);
      audio.shave(true);
      audio.sale();
      audio.portion(PortionOutcome.raw);
      audio.update(100);
      audio.toggleMute();
      audio.setActive(true);
      await audio.unlock();
      await settle();
      expectSilent();
      expect(voices().map((v) => v.starts), starts);
      expect(voices().map((v) => v.disposals), everyElement(1));
    },
  );
}
