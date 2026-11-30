import 'dart:io';
import 'dart:ui' as ui;

import 'package:doenerklicker/game/classic_ui.dart';
import 'package:doenerklicker/game/game_audio.dart';
import 'package:doenerklicker/game/game_painter.dart';
import 'package:doenerklicker/game/game_screen.dart';
import 'package:doenerklicker/game/save_store.dart';
import 'package:doenerklicker/game/shop_art.dart';
import 'package:doenerklicker/game/shop_ui.dart';
import 'package:doenerklicker/main.dart';
import 'package:doenerklicker/strings/game_screen.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'preloaded_shop_art.dart';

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

GamePainter _painter(WidgetTester tester) =>
    tester
            .widget<CustomPaint>(
              find.byWidgetPredicate(
                (w) => w is CustomPaint && w.painter is GamePainter,
              ),
            )
            .painter!
        as GamePainter;

Future<SaveStore> _pumpGame(WidgetTester tester, SaveData data) async {
  SharedPreferences.setMockInitialValues({});
  final store = await SaveStore.open();
  await store.save(data);
  await tester.pumpWidget(
    DoenerklickerApp(store: store, preloadedArt: await preloadedShopArt()),
  );
  return store;
}

void main() {
  setUpAll(preloadedShopArt);
  tearDownAll(disposePreloadedShopArt);
  const toggle = ValueKey('skin-toggle');
  const levels = {
    'drehung': 5,
    'heizung': 5,
    'messer': 5,
    'farmland': 1,
    'schneider': 1,
    'schneiderTempo': 2,
    'schneiderMesser': 2,
    'franchise': 1,
    'renovierung': 5,
  };

  for (final size in const [
    Size(1448, 1086),
    Size(390, 844),
    Size(320, 568),
    Size(844, 390),
  ]) {
    testWidgets('Both skins fit $size and toggle without changing gameplay', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final store = await _pumpGame(
        tester,
        const SaveData(
          playerName: 'Ali',
          money: 12345,
          satisfaction: 80,
          total: 17,
          doener: 12,
          meatLeft: .7,
          spits: 3,
          farmAnimals: 2,
          levels: levels,
        ),
      );
      await tester.pump();
      expect(find.byType(ShopHeader), findsOneWidget);
      final game = _painter(tester).state;
      final layout = game.layout;
      final grid = game.done.toList();
      final phase = game.cutterMotionPhase;
      final rotation = game.rot;
      final data = store.load().toJson()..remove('classicSkin');
      final button = find.byKey(toggle);
      expect(button.hitTestable(), findsOneWidget);
      expect(tester.getRect(button).left, lessThan(30));
      expect(tester.getRect(button).bottom, greaterThan(size.height - 110));
      expect(tester.getSize(button).shortestSide, greaterThanOrEqualTo(44));

      await tester.tap(button);
      await tester.pump();
      expect(find.byType(ClassicHeader), findsOneWidget);
      expect(find.byType(ShopHeader), findsNothing);
      expect(_painter(tester).art, isNull);
      expect(store.load().classicSkin, isTrue);
      expect(find.byTooltip(GameScreenStrings.photoSkin), findsOneWidget);
      expect(tester.getSize(button).shortestSide, greaterThanOrEqualTo(44));
      expect(_painter(tester).state, same(game));
      expect(game.layout, same(layout));
      expect(game.done, orderedEquals(grid));
      expect(game.cutterMotionPhase, phase);
      expect(game.rot, rotation);
      expect(store.load().toJson()..remove('classicSkin'), data);
      expect(tester.takeException(), isNull);

      await tester.tap(button);
      await tester.pump();
      expect(find.byType(ShopHeader), findsOneWidget);
      expect(store.load().classicSkin, isFalse);
      expect(_painter(tester).state, same(game));
      expect(game.layout, same(layout));
      expect(game.done, orderedEquals(grid));
      expect(store.load().toJson()..remove('classicSkin'), data);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'Classic preference survives art loading, reload, and gameplay reset',
    (tester) async {
      final store = await _pumpGame(
        tester,
        const SaveData(
          playerName: 'Ali',
          classicSkin: true,
          money: 40,
          total: 8,
        ),
      );
      await tester.runAsync(() async {
        final art = await ShopArt.load();
        art.dispose();
      });
      await tester.pump();
      expect(_painter(tester).art, isNull);
      expect(find.byType(ClassicHeader), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        DoenerklickerApp(store: store, preloadedArt: await preloadedShopArt()),
      );
      expect(find.byType(ClassicHeader), findsOneWidget);
      await tester.tap(find.text(GameScreenStrings.restart));
      await tester.pump();
      await tester.tap(find.text(GameScreenStrings.confirmRestart));
      await tester.pump();
      expect(store.load().classicSkin, isTrue);
      expect(store.load().total, 0);
      expect(store.load().playerName, 'Ali');
      expect(find.byType(ClassicHeader), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Farm, map and mobile upgrade drawer stay open across skin changes',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await _pumpGame(
        tester,
        const SaveData(playerName: 'Ali', levels: levels, money: 100000),
      );
      await tester.tap(find.byKey(const ValueKey('farm-button')));
      await tester.pump();
      await tester.pump();
      final game = _painter(tester).state;
      final herd = game.herd;
      final farm = tester.getRect(find.byKey(const ValueKey('farm-panel')));
      await tester.tap(find.byKey(toggle));
      await tester.pump();
      expect(tester.getRect(find.byKey(const ValueKey('farm-panel'))), farm);
      expect(_painter(tester).state.herd, same(herd));
      await tester.tap(find.byKey(const ValueKey('upgrade-tab')));
      await tester.pump();
      expect(find.byType(ClassicUpgradeBoard), findsOneWidget);
      await tester.tap(find.byKey(toggle));
      await tester.pump();
      expect(find.byType(ShopUpgradeBoard), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('upgrade-tab')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('farm-button')));
      await tester.pump();
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('map-button')));
      await tester.pump();
      await tester.pump();
      final map = tester.getRect(find.byKey(const ValueKey('map-panel')));
      await tester.tap(find.byKey(toggle));
      await tester.pump();
      expect(tester.getRect(find.byKey(const ValueKey('map-panel'))), map);
      expect(_painter(tester).state, same(game));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Both skins share manual cuts and robot production', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1100, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = await _pumpGame(tester, const SaveData(playerName: 'Ali'));
    final game = _painter(tester).state;
    for (var i = 0; i < 2; i++) {
      game.done.fillRange(0, game.done.length, 1);
      final l = game.layout!;
      final start = Offset(l.cx, l.top + 4);
      final end = Offset(l.cx, l.bot - 2);
      final before = game.total;
      await tester.dragFrom(start, end - start);
      await tester.pump();
      expect(game.total, before + game.config.yieldPerCut);
      game.applyConfig(
        game.config.copyWith(
          cutterOwned: true,
          cutterInterval: 4,
          rotSpeed: 0,
          cookRate: 0,
        ),
      );
      game.done.fillRange(0, game.done.length, 1);
      game.update(4);
      expect(
        game.total,
        before + game.config.yieldPerCut + game.config.cutterYield,
      );
      await tester.tap(find.byKey(toggle));
      await tester.pump();
      expect(_painter(tester).state, same(game));
    }
    expect(store.load().classicSkin, isFalse);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Skin previews render photo and classic scenes', (tester) async {
    final output = Platform.environment['SKIN_PREVIEW_DIR'];
    if (output == null) return;
    await tester.binding.setSurfaceSize(const Size(1100, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({});
    final store = await SaveStore.open();
    await store.save(
      const SaveData(playerName: 'Ali', levels: levels, money: 15000),
    );
    final boundary = GlobalKey();
    final audio = GameAudio.withVoices(
      _SilentVoice(),
      _SilentVoice(),
      _SilentVoice(),
      _SilentVoice(),
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundary,
        child: MaterialApp(
          theme: ThemeData(
            brightness: Brightness.dark,
            colorSchemeSeed: const Color(0xFFF0A23A),
          ),
          home: GameScreen(
            store: store,
            audio: audio,
            preloadedArt: await preloadedShopArt(),
          ),
        ),
      ),
    );
    for (var i = 0; i < 100 && _painter(tester).art == null; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    expect(_painter(tester).art, isNotNull);
    for (final skin in ['photo', 'classic']) {
      await tester.runAsync(() async {
        final image =
            await (boundary.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary)
                .toImage();
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        await File('$output/skin_$skin.png')
            .writeAsBytes(bytes!.buffer.asUint8List());
      });
      await tester.tap(find.byKey(toggle));
      await tester.pump();
    }
    expect(tester.takeException(), isNull);
  });
}
