import 'package:doenerklicker/game/game_painter.dart';
import 'package:doenerklicker/game/game_audio.dart';
import 'package:doenerklicker/game/game_screen.dart';
import 'package:doenerklicker/game/player_name_prompt.dart';
import 'package:doenerklicker/game/save_store.dart';
import 'package:doenerklicker/strings/game_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SilentVoice implements GameAudioVoice {
  @override
  Stream<void> get completed => const Stream.empty();
  @override
  Future<void> prepare(
    String asset, {
    required bool loop,
    required double volume,
  }) async {}
  @override
  Future<void> volume(double value) async {}
  @override
  Future<void> seek(Duration position) async {}
  @override
  Future<void> rate(double value) async {}
  @override
  Future<void> resume() async {}
  @override
  Future<void> pause() async {}
  @override
  Future<void> stop() async {}
  @override
  Future<void> dispose() async {}
}

Widget _app(SaveStore store) => MaterialApp(
  home: GameScreen(
    store: store,
    audio: GameAudio.withVoices(
      _SilentVoice(),
      _SilentVoice(),
      _SilentVoice(),
      _SilentVoice(),
    ),
  ),
);

void main() {
  testWidgets('Photos finish decoding before the game is shown', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final store = await SaveStore.open();
    await tester.pumpWidget(_app(store));
    expect(find.text(GameScreenStrings.loadingImages), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) => widget is CustomPaint && widget.painter is GamePainter,
      ),
      findsNothing,
    );
    expect(find.byType(PlayerNamePrompt), findsNothing);

    for (
      var i = 0;
      i < 120 &&
          find.byKey(const ValueKey('shop-loading')).evaluate().isNotEmpty;
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
    }
    expect(find.text(GameScreenStrings.loadingFailed), findsNothing);
    expect(find.byKey(const ValueKey('shop-loading')), findsNothing);
    expect(find.byType(PlayerNamePrompt), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Splash fits narrow phones before art is ready', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 480));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({});
    final store = await SaveStore.open();
    await tester.pumpWidget(_app(store));
    expect(find.byKey(const ValueKey('shop-loading')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
