import 'dart:async';
import 'dart:math';

import 'package:doenerklicker/game/game_audio.dart';
import 'package:doenerklicker/game/game_painter.dart';
import 'package:doenerklicker/game/game_screen.dart';
import 'package:doenerklicker/game/game_state.dart';
import 'package:doenerklicker/game/save_store.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'preloaded_shop_art.dart';

class _Voice implements GameAudioVoice {
  final _completed = StreamController<void>.broadcast();
  bool playing = false;
  double gain = 0;
  int starts = 0;
  double pitch = 1;

  bool get audible => playing && gain > 0;
  @override
  Stream<void> get completed => _completed.stream;
  @override
  Future<void> prepare(
    String asset, {
    required bool loop,
    required double volume,
  }) async {
    gain = volume;
  }

  @override
  Future<void> volume(double value) async {
    gain = value;
  }

  @override
  Future<void> resume() async {
    playing = true;
    starts++;
  }

  @override
  Future<void> pause() async {
    playing = false;
  }

  @override
  Future<void> stop() async {
    playing = false;
  }

  @override
  Future<void> seek(Duration position) async {}
  @override
  Future<void> rate(double value) async => pitch = value;
  @override
  Future<void> dispose() => _completed.close();
}

Future<void> _flush(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 20));
  await tester.pump(const Duration(milliseconds: 20));
}

void main() {
  setUpAll(preloadedShopArt);
  tearDownAll(disposePreloadedShopArt);
  for (final kind in [
    PointerDeviceKind.mouse,
    PointerDeviceKind.touch,
    PointerDeviceKind.stylus,
  ]) {
    testWidgets(
      '$kind knife sounds only on crisp movement and fades on raw, rest and release',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final store = await SaveStore.open();
        await store.save(const SaveData(playerName: 'Ali'));
        final shaving = _Voice();
        final audio = GameAudio.withVoices(
          _Voice(),
          _Voice(),
          _Voice(),
          shaving,
          random: Random(9),
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(splashFactory: InkRipple.splashFactory),
            home: GameScreen(
              store: store,
              audio: audio,
              preloadedArt: await preloadedShopArt(),
            ),
          ),
        );
        unawaited(audio.unlock());
        await _flush(tester);
        expect(audio.started.value, isTrue);
        final painter =
            tester
                    .widget<CustomPaint>(
                      find.byWidgetPredicate(
                        (w) => w is CustomPaint && w.painter is GamePainter,
                      ),
                    )
                    .painter!
                as GamePainter;
        final game = painter.state;
        game.applyConfig(game.config.copyWith(rotSpeed: 0, cookRate: 0));
        Offset at(double fraction) => Offset(
          game.layout!.cx,
          game.layout!.top + (game.layout!.bot - game.layout!.top) * fraction,
        );
        if (kind == PointerDeviceKind.mouse) {
          final hover = await tester.createGesture(kind: kind, pointer: 42);
          await hover.addPointer(location: at(.1));
          await hover.moveTo(at(.2));
          await _flush(tester);
          expect(shaving.playing, isFalse, reason: 'Hover alone is silent');
          expect(shaving.gain, 0);
          await hover.removePointer();
        }
        final gesture = await tester.startGesture(at(.1), kind: kind);
        await _flush(tester);
        expect(shaving.audible, isFalse);
        expect(shaving.playing, isFalse);
        expect(shaving.gain, 0);
        await gesture.moveTo(at(.3));
        expect(game.shavingContact, ShavingContact.crisp);
        await _flush(tester);
        expect(shaving.audible, isTrue);
        expect(
          shaving.pitch,
          inInclusiveRange(
            audio.mix.cuttingPitch - audio.mix.cuttingPitchVariation,
            audio.mix.cuttingPitch + audio.mix.cuttingPitchVariation,
          ),
        );

        // Continuous slow motion through one discretized row is not a new sound
        // on every event, nor does it expire while the player is still moving.
        final starts = shaving.starts;
        for (var i = 1; i <= 12; i++) {
          await gesture.moveTo(at(.3) + Offset(0, i * .01));
          await _flush(tester);
          expect(shaving.audible, isTrue);
        }
        expect(shaving.starts, starts);
        game.done.fillRange(0, game.done.length, 0);
        await gesture.moveTo(at(.6));
        expect(game.shavingContact, ShavingContact.raw);
        await gesture.moveTo(at(.8));
        for (var i = 0; i < 5; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(shaving.audible, isFalse);
        expect(shaving.playing, isFalse);
        expect(shaving.gain, 0);
        await gesture.up();
        for (var i = 0; i < 5; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(shaving.audible, isFalse);
        expect(shaving.playing, isFalse);

        game.done.fillRange(0, game.done.length, 1);
        final resumed = await tester.startGesture(at(.1), kind: kind);
        await resumed.moveTo(at(.35));
        await _flush(tester);
        expect(shaving.audible, isTrue);
        for (var i = 0; i < 4; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(
          shaving.audible,
          isFalse,
          reason: 'A stationary knife loses its movement lease',
        );
        expect(shaving.playing, isFalse);
        expect(shaving.gain, 0);
        await resumed.moveTo(at(.5));
        await _flush(tester);
        expect(shaving.audible, isTrue);
        await resumed.cancel();
        for (var i = 0; i < 5; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(shaving.audible, isFalse);
        expect(shaving.playing, isFalse);
        expect(shaving.gain, 0);

        final ended = await tester.startGesture(at(.1), kind: kind);
        game.done.fillRange(0, game.done.length, 1);
        await ended.moveTo(at(.3));
        await _flush(tester);
        expect(shaving.audible, isTrue);
        await ended.up();
        for (var i = 0; i < 5; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(shaving.audible, isFalse);
        expect(shaving.playing, isFalse);
        expect(shaving.gain, 0);
        await tester.pumpWidget(const SizedBox());
        await _flush(tester);
      },
    );
  }
}
