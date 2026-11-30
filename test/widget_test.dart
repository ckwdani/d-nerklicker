import 'package:doenerklicker/game/config.dart';
import 'package:doenerklicker/game/classic_ui.dart';
import 'package:doenerklicker/game/game_painter.dart';
import 'package:doenerklicker/game/game_state.dart';
import 'package:doenerklicker/game/farm_view.dart';
import 'package:doenerklicker/game/knife_cursor.dart';
import 'package:doenerklicker/game/player_name_prompt.dart';
import 'package:doenerklicker/game/save_store.dart';
import 'package:doenerklicker/game/shop_ui.dart';
import 'package:doenerklicker/main.dart';
import 'package:doenerklicker/strings/farm_button.dart';
import 'package:doenerklicker/strings/game_screen.dart';
import 'package:doenerklicker/strings/upgrade_panel.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'preloaded_shop_art.dart';

Future<SaveStore> _pumpGame(
  WidgetTester tester, {
  SaveData data = const SaveData(playerName: 'Test'),
}) async {
  SharedPreferences.setMockInitialValues({});
  final store = await SaveStore.open();
  await store.save(data);
  await tester.pumpWidget(
    DoenerklickerApp(store: store, preloadedArt: await preloadedShopArt()),
  );
  return store;
}

Finder get _knifeImage => find.descendant(
  of: find.byType(KnifeCursor),
  matching: find.byType(Image, skipOffstage: false),
  skipOffstage: false,
);

GamePainter _gamePainter(WidgetTester tester) =>
    tester
            .widget<CustomPaint>(
              find.byWidgetPredicate(
                (widget) =>
                    widget is CustomPaint && widget.painter is GamePainter,
              ),
            )
            .painter!
        as GamePainter;

Future<void> _revealPurchase(WidgetTester tester, String id) async {
  await tester.scrollUntilVisible(
    find.byKey(ValueKey('buy-$id')),
    150,
    scrollable: find.descendant(
      of: find.byKey(const ValueKey('upgrade-list')),
      matching: find.byType(Scrollable),
    ),
  );
  await tester.pump();
}

void main() {
  setUpAll(preloadedShopArt);
  tearDownAll(disposePreloadedShopArt);

  testWidgets('Closed farm does not rebuild on every shop frame', (
    tester,
  ) async {
    await _pumpGame(
      tester,
      data: const SaveData(playerName: 'Test', levels: {'farmland': 1}),
    );
    final paused = tester.widget<FarmMeadow>(find.byType(FarmMeadow)).frame;
    final before = paused.value;
    await tester.pump(const Duration(milliseconds: 120));
    expect(paused.value, before);
    await tester.tap(find.byKey(const ValueKey('farm-button')));
    await tester.pump(const Duration(milliseconds: 400));
    final active = tester.widget<FarmMeadow>(find.byType(FarmMeadow)).frame;
    final frame = active.value;
    await tester.pump(const Duration(milliseconds: 120));
    expect(active.value, greaterThan(frame));
  });
  testWidgets('Photo upgrades fill the right panel above the stone slab', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1440, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await _pumpGame(tester);
    final layout = _gamePainter(tester).state.layout!;
    expect(
      tester.getRect(find.byType(ShopUpgradeBoard)),
      Rect.fromLTRB(
        layout.stageBounds.right,
        layout.headerHeight,
        layout.size.width,
        layout.stageBounds.bottom - layout.stageBounds.height * .079,
      ),
    );
    final hint = find.text(
      UpgradePanelStrings.tierUnlockHint(nextTierUnlockLevel),
    );
    expect(hint, findsOneWidget);
    expect(
      find.descendant(of: find.byType(ShopUpgradeBoard), matching: hint),
      findsNothing,
    );
    expect(
      tester.getRect(hint).top,
      greaterThan(tester.getRect(find.byType(ShopUpgradeBoard)).bottom),
    );
    expect(tester.getRect(hint).bottom, lessThan(layout.stageBounds.bottom));
    expect(tester.takeException(), isNull);
  });

  for (final width in [280.0, 360.0, 640.0]) {
    testWidgets('Compact photo upgrade rows preserve content at width $width', (
      tester,
    ) async {
      final game = GameState(money: 1000);
      String? purchased;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                height: 560,
                child: ShopUpgradeBoard(
                  game: game,
                  onBuy: (id) => purchased = id,
                ),
              ),
            ),
          ),
        ),
      );
      final first = upgrades.first;
      expect(find.text(first.name), findsOneWidget);
      expect(find.text(first.description), findsOneWidget);
      expect(
        find.text(
          UpgradePanelStrings.effectChange(
            first.effect(game.config),
            first.effect(buildConfig({first.id: 1})),
          ),
        ),
        findsOneWidget,
      );
      final card = find.byKey(ValueKey('upgrade-${first.id}'));
      final button = find.byKey(ValueKey('buy-${first.id}'));
      expect(tester.getSize(card).height, lessThan(width < 360 ? 260 : 200));
      if (width >= 360) {
        expect(
          tester.getRect(button).left,
          greaterThan(tester.getRect(find.text(first.description)).right),
        );
      }
      await tester.tap(button);
      expect(purchased, first.id);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Oben stehen Zufriedenheit, Kasse und verfügbare Dürüm', (
    tester,
  ) async {
    await _pumpGame(tester);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Zufriedenheit'), findsOneWidget);
    expect(find.text('Kasse'), findsOneWidget);
    expect(find.text('0,00'), findsOneWidget);
    expect(find.text('Dürüm da'), findsOneWidget);
    expect(find.text('Neu starten'), findsOneWidget);
    expect(find.text('Dönerimbiss'), findsOneWidget);
    expect(find.text('Dönerpoint'), findsNothing);
    // Alle drei Werte sitzen im oberen Viertel des Bildschirms.
    for (final key in ['satisfaction', 'money']) {
      expect(tester.getCenter(find.byKey(ValueKey(key))).dy, lessThan(150));
    }
    expect(tester.getCenter(find.text('Dürüm da')).dy, lessThan(150));
  });

  testWidgets('Farm discovery survives reload until first open and resets', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1100, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final dispatcher = tester.platformDispatcher;
    dispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(dispatcher.clearAccessibilityFeaturesTestValue);
    final store = await _pumpGame(
      tester,
      data: const SaveData(
        playerName: 'Ali',
        levels: {'drehung': 5, 'heizung': 5, 'messer': 5},
        money: 2000,
      ),
    );
    Future<void> reload() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        DoenerklickerApp(store: store, preloadedArt: await preloadedShopArt()),
      );
    }

    final button = find.byKey(const ValueKey('farm-button'));
    final panel = find.byKey(const ValueKey('farm-panel'));
    expect(button, findsOneWidget);
    expect(find.text(FarmButtonText.newlyUnlocked), findsNothing);
    await tester.tap(button);
    await tester.pump();
    expect(tester.getRect(panel).right, lessThanOrEqualTo(0));
    expect(store.load().farmVisited, isFalse);

    await _revealPurchase(tester, 'farmland');
    await tester.tap(find.byKey(const ValueKey('buy-farmland')));
    await tester.pump();
    expect(store.load().levels['farmland'], 1);
    expect(store.load().farmVisited, isFalse);
    expect(find.text(FarmButtonText.newlyUnlocked), findsOneWidget);
    await reload();
    expect(find.text(FarmButtonText.newlyUnlocked), findsOneWidget);
    expect(
      tester
          .widget<Text>(find.text(FarmButtonText.newlyUnlocked))
          .semanticsLabel,
      FarmButtonText.discover,
    );
    expect(tester.getSize(button).height, greaterThanOrEqualTo(104));
    await tester.tap(button);
    await tester.pump();
    await tester.pump();
    expect(tester.getRect(panel).left, 0);
    expect(store.load().farmVisited, isTrue);
    expect(store.load().playerName, 'Ali');
    await tester.tap(button);
    await tester.pump();
    expect(find.text(FarmButtonText.farms), findsOneWidget);
    await reload();
    expect(find.text(FarmButtonText.newlyUnlocked), findsNothing);
    expect(find.text(FarmButtonText.farms), findsOneWidget);
    await tester.tap(find.text('Neu starten'));
    await tester.pump();
    await tester.tap(find.text('Wirklich?'));
    await tester.pump();
    expect(button, findsOneWidget);
    expect(store.load().levels['farmland'], isNull);
    expect(store.load().farmVisited, isFalse);
    expect(store.load().playerName, 'Ali');
    expect(find.byType(PlayerNamePrompt), findsNothing);
    expect(find.text(FarmButtonText.signAction), findsNothing);
  });

  for (final classic in [false, true]) {
    for (final size in [const Size(390, 844), const Size(320, 568)]) {
      testWidgets(
        'Owned farm sign stays visible and compact at $size, classic=$classic',
        (tester) async {
          await tester.binding.setSurfaceSize(size);
          addTearDown(() => tester.binding.setSurfaceSize(null));
          await _pumpGame(
            tester,
            data: SaveData(
              playerName: 'Ali',
              levels: const {'farmland': 1},
              classicSkin: classic,
            ),
          );
          final sign = find.byKey(const ValueKey('farm-button'));
          expect(sign, findsOneWidget);
          final rect = tester.getRect(sign);
          // Handy: groß genug zum Tippen, aber kein Riesenschild mehr.
          expect(rect.height, greaterThanOrEqualTo(48));
          expect(rect.height, lessThan(classic ? 80 : 104));
          expect(rect.width, lessThanOrEqualTo(size.width * .45));
          expect(rect.left, greaterThanOrEqualTo(0));
          expect(rect.right, lessThanOrEqualTo(size.width));
          expect(rect.bottom, lessThanOrEqualTo(size.height));
          expect(find.text(FarmButtonText.signAction), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  for (final size in [const Size(390, 844), const Size(320, 568)]) {
    for (final classic in [false, true]) {
      testWidgets(
        'Right upgrade rail and skin toggle at $size classic=$classic',
        (tester) async {
          await tester.binding.setSurfaceSize(size);
          addTearDown(() => tester.binding.setSurfaceSize(null));
          await _pumpGame(
            tester,
            data: SaveData(
              playerName: 'Ali',
              classicSkin: classic,
              levels: const {'farmland': 1},
            ),
          );
          final rail = find.byKey(const ValueKey('upgrade-rail'));
          final tab = find.byKey(const ValueKey('upgrade-tab'));
          final footer = classic
              ? find.byType(ClassicFooter)
              : find.byType(ShopFooter);
          final railRect = tester.getRect(rail);
          expect(railRect.right, size.width);
          expect(railRect.height, greaterThan(railRect.width));
          expect(
            railRect.bottom,
            lessThanOrEqualTo(tester.getRect(footer).top),
          );
          expect(find.descendant(of: footer, matching: rail), findsNothing);
          final farm = find.byKey(const ValueKey('farm-button'));
          if (classic) {
            expect(tester.getSize(farm).height, lessThan(104));
            expect(tester.getSize(farm).height, greaterThanOrEqualTo(44));
          }
          await tester.tap(farm);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          expect(
            tester.getRect(find.byKey(const ValueKey('farm-panel'))).left,
            0,
          );
          await tester.tap(tab);
          await tester.pump();
          expect(
            find.byType(classic ? ClassicUpgradeBoard : ShopUpgradeBoard),
            findsOneWidget,
          );
          expect(find.byKey(const ValueKey('upgrade-list')), findsOneWidget);
          expect(
            tester
                .getRect(
                  find.byType(classic ? ClassicUpgradeBoard : ShopUpgradeBoard),
                )
                .right,
            lessThanOrEqualTo(tester.getRect(rail).left),
          );
          await tester.tap(tab);
          await tester.pump();
          expect(find.byKey(const ValueKey('upgrade-list')), findsNothing);
          await tester.tap(tab);
          await tester.pump();
          await tester.tap(find.byTooltip('Upgrades schließen'));
          await tester.pump();
          final toggle = find.byKey(const ValueKey('skin-toggle'));
          expect(
            find.descendant(
              of: toggle,
              matching: find.byIcon(classic ? Icons.photo_camera : Icons.draw),
            ),
            findsOneWidget,
          );
          expect(
            find.descendant(
              of: toggle,
              matching: find.text(
                classic
                    ? GameScreenStrings.photoLabel
                    : GameScreenStrings.comicLabel,
              ),
            ),
            findsOneWidget,
          );
          await tester.tap(toggle);
          await tester.pump();
          expect(
            find.descendant(
              of: toggle,
              matching: find.text(
                classic
                    ? GameScreenStrings.comicLabel
                    : GameScreenStrings.photoLabel,
              ),
            ),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('Photo cutter card expands nested upgrades and saves purchases', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1100, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = await _pumpGame(
      tester,
      data: const SaveData(
        playerName: 'Ali',
        levels: {
          'drehung': 5,
          'heizung': 5,
          'messer': 5,
          'farmland': 1,
          'tierart': 1,
        },
        money: 10000,
      ),
    );
    final nested = find.byKey(const ValueKey('subs-schneider'));
    await _revealPurchase(tester, 'schneider');
    expect(nested, findsNothing);
    final previousLayout = _gamePainter(tester).state.layout;
    final previousBackground = _gamePainter(tester).background;
    await tester.tap(find.byKey(const ValueKey('buy-schneider')));
    await tester.pump();
    expect(store.load().levels['schneider'], 1);
    expect(_gamePainter(tester).state.config.cutterOwned, isTrue);
    expect(_gamePainter(tester).state.layout, same(previousLayout));
    expect(_gamePainter(tester).background, same(previousBackground));
    expect(find.byKey(const ValueKey('cutter-meat')), findsNothing);
    expect(find.byKey(const ValueKey('cutter-spit')), findsNothing);
    await tester.scrollUntilVisible(
      nested,
      200,
      scrollable: find.descendant(
        of: find.byKey(const ValueKey('upgrade-list')),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.ensureVisible(nested);
    await tester.pump();
    expect(find.byKey(const ValueKey('upgrade-schneider_tempo')), findsNothing);
    await tester.tap(nested);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      find.byKey(const ValueKey('upgrade-schneider_tempo')),
      findsOneWidget,
    );
    expect(find.textContaining('besser der Spieß durchgegart'), findsOneWidget);
    await _revealPurchase(tester, 'schneider_tempo');
    final previousInterval = _gamePainter(tester).state.config.cutterInterval;
    await tester.tap(find.byKey(const ValueKey('buy-schneider_tempo')));
    await tester.pump();
    expect(store.load().levels['schneider_tempo'], 1);
    expect(
      _gamePainter(tester).state.config.cutterInterval,
      lessThan(previousInterval),
    );
    await tester.tap(find.byKey(const ValueKey('farm-button')));
    await tester.pump(const Duration(milliseconds: 400));
    await _revealPurchase(tester, 'tierart');
    final levelName = find.byKey(const ValueKey('level-name-tierart'));
    expect(tester.widget<Text>(levelName).data, animalNames[1]);
    await tester.tap(find.byKey(const ValueKey('buy-tierart')));
    await tester.pump();
    expect(store.load().levels['tierart'], 2);
    expect(tester.widget<Text>(levelName).data, animalNames[2]);
    expect(store.load().playerName, 'Ali');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Renovation purchase invalidates the cached photo background', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1448, 1086));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = await _pumpGame(
      tester,
      data: const SaveData(
        playerName: 'Ali',
        money: 10000,
        levels: {'drehung': 5, 'heizung': 5, 'messer': 5, 'farmland': 1},
      ),
    );
    await _revealPurchase(tester, 'renovierung');
    final previousBackground = _gamePainter(tester).background;
    await tester.tap(find.byKey(const ValueKey('buy-renovierung')));
    await tester.pump();
    expect(store.load().levels['renovierung'], 1);
    expect(_gamePainter(tester).state.config.renovation, 1);
    final renovatedBackground = _gamePainter(tester).background;
    expect(renovatedBackground, isNotNull);
    expect(renovatedBackground, isNot(same(previousBackground)));
    await tester.pump(const Duration(milliseconds: 16));
    expect(_gamePainter(tester).background, same(renovatedBackground));
  });

  testWidgets('Saved cash is displayed and reset clears the earnings', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final store = await SaveStore.open();
    await store.save(
      const SaveData(
        playerName: 'Test',
        doener: 5,
        total: 9,
        money: 15,
        stock: 2,
      ),
    );
    await tester.pumpWidget(
      DoenerklickerApp(store: store, preloadedArt: await preloadedShopArt()),
    );
    final money = find.byKey(const ValueKey('money'));
    expect(
      find.descendant(of: money, matching: find.text('15,00')),
      findsOneWidget,
    );
    expect(find.text('Dürüm'), findsNothing);
    await tester.tap(find.text('Neu starten'));
    await tester.pump();
    await tester.tap(find.text('Wirklich?'));
    await tester.pump();
    expect(
      find.descendant(of: money, matching: find.text('0,00')),
      findsOneWidget,
    );
    expect(store.load().doener, 0);
    expect(store.load().money, 0);
    expect(store.load().stock, 0);
  });

  testWidgets('A kebab earns cash only when a customer buys it', (
    tester,
  ) async {
    await _pumpGame(tester);
    final game =
        tester
                .widget<CustomPaint>(
                  find.byWidgetPredicate(
                    (widget) =>
                        widget is CustomPaint && widget.painter is GamePainter,
                  ),
                )
                .painter!
            as GamePainter;
    game.state.applyConfig(game.state.config.copyWith(pricePerSatisfaction: 0));
    final zone = tester.getRect(find.byKey(const ValueKey('skewer-zone')));
    final layout = ShopLayout.fromSize(
      tester.getSize(find.byType(KnifeCursor)),
    );
    await tester.dragFrom(
      Offset(zone.center.dx, layout.top + (layout.bot - layout.top) * 0.05),
      Offset(0, (layout.bot - layout.top) * 0.9),
    );
    for (var i = 0; i < 150; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final money = find.byKey(const ValueKey('money'));
    expect(game.state.stock, 1);
    expect(
      find.descendant(of: money, matching: find.text('0,00')),
      findsOneWidget,
    );
    for (var i = 0; i < 150; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(game.state.stock, 0);
    expect(
      find.descendant(of: money, matching: find.text('3,00')),
      findsOneWidget,
    );
  });

  testWidgets('Sound control offers to enable playback before it has started', (
    tester,
  ) async {
    await _pumpGame(tester);
    expect(find.byTooltip('Ton einschalten'), findsOneWidget);
    // No audio backend exists in widget tests. A failed enable must not show
    // a misleading playing icon or turn the user's next attempt into a mute.
    await tester.tap(find.byTooltip('Ton einschalten'));
    await tester.pump();
    expect(find.byTooltip('Ton einschalten'), findsOneWidget);
  });

  for (final size in [const Size(800, 600), const Size(390, 844)]) {
    testWidgets('Knife sprite is limited to the grey skewer zone at $size', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await _pumpGame(tester);
      final cursor = tester.widget<KnifeCursor>(find.byType(KnifeCursor));
      final zone = ShopLayout.fromSize(size).skewerZone;
      expect(tester.getRect(find.byKey(const ValueKey('skewer-zone'))), zone);
      final sprite = tester.widget<Image>(_knifeImage);
      expect((sprite.image as AssetImage).assetName, KnifeCursor.asset);
      expect(cursor.position.value, isNull);

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: const Offset(20, 200));
      await tester.pump();
      expect(cursor.position.value, isNull);
      expect(
        RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1),
        SystemMouseCursors.basic,
      );

      await mouse.moveTo(zone.center);
      await tester.pump();
      expect(cursor.position.value, zone.center);
      expect(
        RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1),
        SystemMouseCursors.none,
      );

      await mouse.down(zone.center);
      await tester.pump();
      expect(cursor.position.value, zone.center);
      final dragPosition = zone.center + const Offset(0, 30);
      await mouse.moveTo(dragPosition);
      await tester.pump();
      expect(cursor.position.value, dragPosition);

      // Dragging out of any edge must restore the normal cursor.
      for (final outside in [
        zone.centerLeft - const Offset(1, 0),
        zone.centerRight + const Offset(1, 0),
        zone.topCenter - const Offset(0, 1),
        zone.bottomCenter + const Offset(0, 1),
      ]) {
        await mouse.moveTo(outside);
        await tester.pump();
        expect(cursor.position.value, isNull);
        expect(
          RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1),
          SystemMouseCursors.basic,
        );
        await mouse.moveTo(zone.center);
        await tester.pump();
        expect(cursor.position.value, zone.center);
      }
      await mouse.up();
      await tester.pump();
      expect(cursor.position.value, zone.center);

      await mouse.moveTo(tester.getCenter(find.text('Neu starten')));
      await tester.pump();
      expect(cursor.position.value, isNull);
      expect(
        RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1),
        isNot(SystemMouseCursors.none),
      );

      await mouse.moveTo(zone.center);
      await tester.pump();
      await mouse.removePointer();
      await tester.pump();
      expect(cursor.position.value, isNull);
    });
  }

  for (final kind in [PointerDeviceKind.touch, PointerDeviceKind.stylus]) {
    for (final size in [const Size(800, 600), const Size(390, 844)]) {
      testWidgets('$kind uses the same knife sprite in its zone at $size', (
        tester,
      ) async {
        await tester.binding.setSurfaceSize(size);
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await _pumpGame(tester);
        final zone = tester.getRect(find.byKey(const ValueKey('skewer-zone')));
        final cursor = tester.widget<KnifeCursor>(find.byType(KnifeCursor));
        final sprite = tester.widget<Image>(_knifeImage);
        expect((sprite.image as AssetImage).assetName, KnifeCursor.asset);
        expect(cursor.position.value, isNull);

        final gesture = await tester.startGesture(zone.center, kind: kind);
        await tester.pump();
        expect(cursor.position.value, zone.center);
        final cutPosition = zone.center + const Offset(0, 30);
        await gesture.moveTo(cutPosition);
        await tester.pump();
        expect(cursor.position.value, cutPosition);

        for (final outside in [
          zone.centerLeft - const Offset(1, 0),
          zone.centerRight + const Offset(1, 0),
          zone.topCenter - const Offset(0, 1),
          zone.bottomCenter + const Offset(0, 1),
        ]) {
          await gesture.moveTo(outside);
          await tester.pump();
          expect(cursor.position.value, isNull);
          await gesture.moveTo(zone.center);
          await tester.pump();
          expect(cursor.position.value, zone.center);
        }
        await gesture.up();
        await tester.pump();
        expect(cursor.position.value, isNull);

        final cancelled = await tester.startGesture(zone.center, kind: kind);
        await tester.pump();
        expect(cursor.position.value, zone.center);
        await cancelled.cancel();
        await tester.pump();
        expect(cursor.position.value, isNull);

        final outside = zone.centerLeft - const Offset(10, 0);
        final entering = await tester.startGesture(outside, kind: kind);
        await tester.pump();
        expect(cursor.position.value, isNull);
        await entering.moveTo(zone.center);
        await tester.pump();
        expect(cursor.position.value, zone.center);
        await entering.up();
        await tester.pump();
        expect(cursor.position.value, isNull);
      });
    }
  }

  testWidgets('A second finger cannot move or dismiss the active knife', (
    tester,
  ) async {
    await _pumpGame(tester);
    final zone = tester.getRect(find.byKey(const ValueKey('skewer-zone')));
    final cursor = tester.widget<KnifeCursor>(find.byType(KnifeCursor));
    final first = await tester.startGesture(zone.center, pointer: 1);
    final second = await tester.startGesture(
      zone.center + const Offset(20, 0),
      pointer: 2,
    );
    await second.moveTo(zone.center + const Offset(20, 40));
    await tester.pump();
    expect(cursor.position.value, zone.center);
    await second.up();
    await tester.pump();
    expect(cursor.position.value, zone.center);
    await first.moveTo(zone.center + const Offset(0, 30));
    await tester.pump();
    expect(cursor.position.value, zone.center + const Offset(0, 30));
    await first.up();
    await tester.pump();
    expect(cursor.position.value, isNull);
  });

  testWidgets('Mouse hover does not replace an active touch knife', (
    tester,
  ) async {
    await _pumpGame(tester);
    final zone = tester.getRect(find.byKey(const ValueKey('skewer-zone')));
    final cursor = tester.widget<KnifeCursor>(find.byType(KnifeCursor));
    final mouse = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
      pointer: 1,
    );
    await mouse.addPointer(location: zone.center);
    await tester.pump();
    final position = zone.center + const Offset(0, 30);
    final touch = await tester.startGesture(position, pointer: 2);
    await mouse.moveTo(zone.centerLeft - const Offset(10, 0));
    await tester.pump();
    expect(cursor.position.value, position);
    await mouse.moveTo(zone.center);
    await tester.pump();
    expect(cursor.position.value, position);
    await touch.up();
    await tester.pump();
    expect(cursor.position.value, isNull);
    await mouse.moveTo(zone.center + const Offset(10, 0));
    await tester.pump();
    expect(cursor.position.value, zone.center + const Offset(10, 0));
    await mouse.removePointer();
    await tester.pump();
    expect(cursor.position.value, isNull);
  });

  testWidgets('Upgrade-Leiste rechts lässt sich auf dem Handy aufklappen', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await _pumpGame(tester);
    await tester.pump(const Duration(milliseconds: 100));
    final card = find.byKey(const ValueKey('upgrade-messer'));
    expect(card, findsNothing);
    await tester.tap(find.byKey(const ValueKey('upgrade-tab')));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    await tester.scrollUntilVisible(
      card,
      100,
      scrollable: find.descendant(
        of: find.byType(ShopUpgradeBoard),
        matching: find.byType(Scrollable),
      ),
    );
    final rect = tester.getRect(card);
    expect(rect.right, lessThanOrEqualTo(390));
    expect(rect.left, greaterThan(0));
    await tester.tap(find.byTooltip('Upgrades schließen'));
    await tester.pump();
    expect(card, findsNothing);
  });

  testWidgets('Farms-Knopf schiebt die Wiese von links herein', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1100, 760));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({});
    final store = await SaveStore.open();
    await store.save(
      const SaveData(
        playerName: 'Test',
        levels: {'drehung': 5, 'heizung': 5, 'messer': 5, 'farmland': 1},
        gateSpits: 1,
      ),
    );
    await tester.pumpWidget(
      DoenerklickerApp(store: store, preloadedArt: await preloadedShopArt()),
    );
    await tester.pump(const Duration(milliseconds: 100));
    final panel = find.byKey(const ValueKey('farm-panel'));
    expect(tester.getRect(panel).right, lessThanOrEqualTo(0));
    await tester.tap(find.byKey(const ValueKey('farm-button')));
    for (var i = 0; i < 25; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    final rect = tester.getRect(panel);
    expect(rect.left, 0);
    // Der Spieß bleibt am Rand der Wiese sichtbar.
    expect(rect.right, lessThan(550));
    expect(find.text(UpgradePanelStrings.farmTitle), findsOneWidget);
    expect(find.byKey(const ValueKey('upgrade-messer')), findsNothing);
    // Der Spieß liegt am Ausgang des Tors und wird angetippt.
    await tester.tap(find.byKey(const ValueKey('gate-spit-0')));
    await tester.pump(const Duration(milliseconds: 20));
    expect(find.textContaining('1 auf Lager'), findsOneWidget);
    expect(find.byKey(const ValueKey('gate-spit-0')), findsNothing);
    // Klick daneben in die Bude schließt die Wiese.
    await tester.tapAt(Offset(rect.right + 30, rect.center.dy));
    for (var i = 0; i < 25; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(tester.getRect(panel).right, lessThanOrEqualTo(0));
  });
  testWidgets(
    'A first launch requires a name, saves it and personalizes the sign',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final store = await SaveStore.open();
      await tester.pumpWidget(
        DoenerklickerApp(store: store, preloadedArt: await preloadedShopArt()),
      );
      expect(find.byType(PlayerNamePrompt), findsOneWidget);
      final painter =
          tester
                  .widget<CustomPaint>(
                    find.byWidgetPredicate(
                      (w) => w is CustomPaint && w.painter is GamePainter,
                    ),
                  )
                  .painter!
              as GamePainter;
      final time = painter.state.time;
      await tester.pump(const Duration(seconds: 1));
      expect(painter.state.time, time, reason: 'Onboarding pauses the game');
      await tester.enterText(find.byType(EditableText), '  Moritz  ');
      await tester.pump();
      await tester.tap(find.text('Laden eröffnen'));
      await tester.pump();
      expect(find.byType(PlayerNamePrompt), findsNothing);
      expect(find.text("MORITZ'S"), findsOneWidget);
      expect(find.textContaining('Beste Döner'), findsOneWidget);
      expect(store.load().playerName, 'Moritz');
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        DoenerklickerApp(store: store, preloadedArt: await preloadedShopArt()),
      );
      expect(find.byType(PlayerNamePrompt), findsNothing);
      expect(find.text("MORITZ'S"), findsOneWidget);
    },
  );

  testWidgets('Additional upgrade definitions appear without new UI code', (
    tester,
  ) async {
    final extra = Upgrade(
      id: 'sosse',
      name: 'Bessere Soße',
      description: 'Neue Spezialsoße.',
      baseCost: 10,
      costGrowth: 2,
      apply: (config, level) => config.copyWith(satisfactionBonus: level * 5),
      effect: (config) => '+${config.satisfactionBonus.toInt()} Zufriedenheit',
    );
    upgrades.add(extra);
    addTearDown(() => upgrades.remove(extra));
    await tester.binding.setSurfaceSize(const Size(1448, 1086));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = await _pumpGame(
      tester,
      data: const SaveData(playerName: 'Ali', money: 100),
    );
    final purchase = find.byKey(const ValueKey('buy-sosse'));
    await tester.scrollUntilVisible(
      purchase,
      150,
      scrollable: find.descendant(
        of: find.byType(ShopUpgradeBoard),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pump();
    await tester.tap(purchase);
    await tester.pump();
    expect(store.load().levels['sosse'], 1);
    expect(store.load().money, 90);
  });

  testWidgets('Truck status and farm upgrades remain accessible', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await _pumpGame(
      tester,
      data: const SaveData(
        playerName: 'Ali',
        levels: {'farmland': 1, 'farm_trucks': 1},
        farmWarehouse: 3,
        money: 100,
      ),
    );
    await tester.tap(find.byKey(const ValueKey('farm-button')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('farm-panel')),
        matching: find.byIcon(Icons.local_shipping),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('3 warten'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('upgrade-tab')));
    await tester.pump();
    await _revealPurchase(tester, 'farm_trucks');
    expect(find.byKey(const ValueKey('upgrade-farm_trucks')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Naming a legacy farm save preserves farm progress and stored spits',
    (tester) async {
      final store = await _pumpGame(
        tester,
        data: SaveData.fromJson({
          'money': 125,
          'levels': {'farmland': 1},
          'farms': [180],
          'spits': 2,
        }),
      );
      expect(find.byType(PlayerNamePrompt), findsOneWidget);
      await tester.enterText(find.byType(EditableText), 'Özlem');
      await tester.pump();
      await tester.tap(find.text('Laden eröffnen'));
      await tester.pump();
      expect(store.load().playerName, 'Özlem');
      expect(store.load().gateSpits, 1);
      expect(store.load().spits, 2);
      expect(store.load().money, 125);
      expect(store.load().levels['farmland'], 1);
    },
  );

  testWidgets(
    'Golden knife tier remains purchasable in the photographic board',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1448, 1086));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final store = await _pumpGame(
        tester,
        data: const SaveData(
          playerName: 'Ali',
          money: 10000,
          levels: {'drehung': 5, 'heizung': 5, 'messer': 5},
        ),
      );
      await _revealPurchase(tester, 'messer');
      expect(find.byKey(const ValueKey('golden-messer')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('buy-messer')));
      await tester.pump();
      expect(store.load().levels['messer'], 6);
      expect(_gamePainter(tester).state.config.cutBothWays, isTrue);
      expect(find.byKey(const ValueKey('golden-messer')), findsNothing);
    },
  );

  testWidgets(
    'Ingredient purchases update the photo counter and capped upgrades stay disabled',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1448, 1086));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final store = await _pumpGame(
        tester,
        data: const SaveData(
          playerName: 'Ali',
          money: 10000,
          levels: {'drehung': 5, 'heizung': 5, 'messer': 5},
        ),
      );
      final previousBackground = _gamePainter(tester).background;
      await _revealPurchase(tester, 'zutaten');
      expect(
        find.image(
          const AssetImage('assets/images/shop/upgrade_ingredient_lettuce.png'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('buy-zutaten')));
      await tester.pump();
      expect(store.load().levels['zutaten'], 1);
      expect(_gamePainter(tester).state.config.ingredients, 1);
      expect(_gamePainter(tester).background, isNot(same(previousBackground)));
      expect(
        find.image(
          const AssetImage(
            'assets/images/shop/upgrade_ingredient_tomatoes.png',
          ),
        ),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox());
      await _pumpGame(
        tester,
        data: const SaveData(
          playerName: 'Ali',
          money: 10000,
          levels: {'drehung': 5, 'heizung': 5, 'messer': 5, 'zutaten': 12},
        ),
      );
      await _revealPurchase(tester, 'zutaten');
      expect(
        tester
            .widget<ShopButton>(find.byKey(const ValueKey('buy-zutaten')))
            .onPressed,
        isNull,
      );
      expect(find.text('Alles gekauft'), findsOneWidget);
    },
  );

  testWidgets('A farm spit refills the photo skewer for free', (tester) async {
    final store = await _pumpGame(
      tester,
      data: const SaveData(playerName: 'Ali', money: 20, meatLeft: 0, spits: 1),
    );
    final useStored = find.byKey(const ValueKey('use-stored-spit'));
    expect(useStored, findsOneWidget);
    await tester.tap(useStored);
    await tester.pump();
    expect(store.load().spits, 0);
    expect(store.load().meatLeft, 1);
    expect(store.load().money, 20);
    expect(store.load().playerName, 'Ali');
  });

  testWidgets(
    'Restaurant map purchases persist alongside the photographic HUD',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1448, 1086));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final store = await _pumpGame(
        tester,
        data: const SaveData(
          playerName: 'Ali',
          levels: {
            'drehung': 5,
            'heizung': 5,
            'messer': 5,
            'farmland': 1,
            'renovierung': 5,
            'franchise': 1,
          },
          money: 50000,
        ),
      );
      final panel = find.byKey(const ValueKey('map-panel'));
      expect(tester.getRect(panel).right, lessThanOrEqualTo(0));
      expect(store.load().mapVisited, isFalse);
      await tester.tap(find.byKey(const ValueKey('map-button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.getRect(panel).left, 0);
      expect(find.text("ALI'S"), findsOneWidget);
      expect(find.byKey(const ValueKey('farm-button')), findsNothing);
      expect(
        find.byKey(const ValueKey('upgrade-filialleiter')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('upgrade-messer')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('site-vorstadt')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('site-buy')));
      await tester.pump();
      expect(store.load().restaurants, contains('vorstadt'));
      expect(store.load().mapVisited, isTrue);
      expect(store.load().playerName, 'Ali');
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        DoenerklickerApp(store: store, preloadedArt: await preloadedShopArt()),
      );
      expect(_gamePainter(tester).state.ownsSite('vorstadt'), isTrue);
      await tester.tap(find.text('Neu starten'));
      await tester.pump();
      await tester.tap(find.text('Wirklich?'));
      await tester.pump();
      expect(store.load().restaurants, isEmpty);
      expect(store.load().mapVisited, isFalse);
      expect(store.load().playerName, 'Ali');
      expect(tester.takeException(), isNull);
    },
  );

  for (final size in [
    const Size(1448, 1086),
    const Size(390, 844),
    const Size(320, 568),
  ]) {
    testWidgets('Robot shares the main skewer and farm refill at $size', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final store = await _pumpGame(
        tester,
        data: const SaveData(
          playerName: 'Ali',
          levels: {'schneider': 1},
          meatLeft: 0,
          spits: 1,
          money: 20,
        ),
      );
      expect(find.byKey(const ValueKey('cutter-meat')), findsNothing);
      expect(find.byKey(const ValueKey('cutter-spit')), findsNothing);
      expect(
        find.bySemanticsLabel(
          'Der Spieß des Geräts ist leer. Neuen Spieß einsetzen.',
        ),
        findsNothing,
      );
      expect(find.text('Der Spieß ist leer!'), findsOneWidget);
      expect(find.byKey(const ValueKey('buy-spit')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('use-stored-spit')));
      await tester.pump();
      expect(store.load().meatLeft, 1);
      expect(store.load().spits, 0);
      expect(store.load().money, 20);
      expect(store.load().playerName, 'Ali');
      expect(find.text('Der Spieß ist leer!'), findsNothing);
      expect(find.text('Spieß 100 %'), findsOneWidget);
      final game = _gamePainter(tester).state;
      expect(game.layout!.skewerZone, ShopLayout.fromSize(size).skewerZone);
      for (var i = 0; i < 81; i++) {
        game.update(.05);
      }
      await tester.pump();
      expect(game.meatLeft, lessThan(1));
      expect(store.load().meatLeft, game.meatLeft);
      expect(game.total, greaterThan(0));
      expect(find.byKey(const ValueKey('cutter-meat')), findsNothing);
      expect(find.byKey(const ValueKey('cutter-spit')), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Robot uses the main purchased refill and resets with it', (
    tester,
  ) async {
    final store = await _pumpGame(
      tester,
      data: const SaveData(
        playerName: 'Ali',
        levels: {'schneider': 1},
        meatLeft: 0,
        money: 20,
      ),
    );
    final game = _gamePainter(tester).state;
    for (var i = 0; i < 100; i++) {
      game.update(.05);
    }
    expect(game.total, 0, reason: 'The robot cannot cut an empty main skewer');
    expect(find.byKey(const ValueKey('cutter-spit')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('buy-spit')));
    await tester.pump();
    expect(store.load().meatLeft, 1);
    expect(store.load().money, 0);
    for (var i = 0; i < 81; i++) {
      game.update(.05);
    }
    expect(game.total, greaterThan(0));
    await tester.tap(find.text('Neu starten'));
    await tester.pump();
    await tester.tap(find.text('Wirklich?'));
    await tester.pump();
    expect(store.load().meatLeft, 1);
    expect(store.load().levels, isEmpty);
    expect(store.load().total, 0);
    expect(store.load().playerName, 'Ali');
    expect(find.byKey(const ValueKey('cutter-meat')), findsNothing);
    expect(find.byKey(const ValueKey('cutter-spit')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final size in [
    const Size(1448, 1086),
    const Size(390, 844),
    const Size(320, 568),
  ]) {
    testWidgets(
      'Photographic shop UI fits $size and retains the player name on reset',
      (tester) async {
        await tester.binding.setSurfaceSize(size);
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final store = await _pumpGame(
          tester,
          data: const SaveData(playerName: 'Maximilian12', money: 100),
        );
        await tester.pump();
        expect(find.text("MAXIMILIAN12'S"), findsOneWidget);
        expect(find.textContaining('Beste Döner'), findsOneWidget);
        if (size.width >= 900) {
          expect(find.byKey(const ValueKey('upgrade-drehung')), findsOneWidget);
          await tester.tap(find.byKey(const ValueKey('buy-drehung')));
          await tester.pump();
          expect(store.load().levels['drehung'], 1);
        }
        await tester.tap(find.text('Neu starten'));
        await tester.pump();
        await tester.tap(find.text('Wirklich?'));
        await tester.pump();
        expect(store.load().playerName, 'Maximilian12');
        expect(find.byType(PlayerNamePrompt), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final classic in [false, true]) {
    testWidgets(
      'Phone shows upgrades as a bar on the right, classic=$classic',
      (tester) async {
        const size = Size(390, 844);
        await tester.binding.setSurfaceSize(size);
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final store = await _pumpGame(
          tester,
          data: SaveData(playerName: 'Ali', money: 100, classicSkin: classic),
        );
        final rail = find.byKey(const ValueKey('upgrade-rail'));
        expect(rail, findsOneWidget);
        final rect = tester.getRect(rail);
        expect(rect.right, size.width);
        expect(rect.width, lessThan(size.width * .25));
        final layout = ShopLayout.fromSize(
          tester.getSize(find.byType(Scaffold)),
        );
        expect(layout.skewerZone.right, lessThanOrEqualTo(rect.left));
        // Ein Tipp auf eine bezahlbare Kachel kauft direkt.
        await tester.tap(find.byKey(const ValueKey('rail-drehung')));
        await tester.pump();
        expect(store.load().levels['drehung'], 1);
        // „Alle“ öffnet das große Menü links neben der Leiste und schließt es.
        await tester.tap(find.byKey(const ValueKey('upgrade-tab')));
        await tester.pump();
        final board = find.byType(
          classic ? ClassicUpgradeBoard : ShopUpgradeBoard,
        );
        expect(board, findsOneWidget);
        expect(tester.getRect(board).right, lessThanOrEqualTo(rect.left));
        await tester.tap(find.byKey(const ValueKey('upgrade-tab')));
        await tester.pump();
        expect(board, findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('Wide screens keep the upgrade column without the bar', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1448, 1086));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await _pumpGame(tester, data: const SaveData(playerName: 'Ali'));
    expect(find.byKey(const ValueKey('upgrade-rail')), findsNothing);
    expect(find.byType(ShopUpgradeBoard), findsOneWidget);
  });
}
