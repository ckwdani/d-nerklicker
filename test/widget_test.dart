import 'package:doenerklicker/game/game_painter.dart';
import 'package:doenerklicker/game/game_state.dart';
import 'package:doenerklicker/game/knife_cursor.dart';
import 'package:doenerklicker/game/save_store.dart';
import 'package:doenerklicker/main.dart';
import 'package:doenerklicker/strings/farm_button.dart';
import 'package:doenerklicker/strings/upgrade_panel.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Oben stehen Zufriedenheit, Kasse und verfügbare Dürüm', (
    tester,
  ) async {
    await tester.pumpWidget(const DoenerklickerApp());
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Zufriedenheit'), findsOneWidget);
    expect(find.text('Kasse'), findsOneWidget);
    expect(find.text('0,00'), findsOneWidget);
    expect(find.text('Dürüm da'), findsOneWidget);
    expect(find.text('Neu starten'), findsOneWidget);
    // Alle drei Werte sitzen im oberen Viertel des Bildschirms.
    for (final key in ['satisfaction', 'money']) {
      expect(tester.getCenter(find.byKey(ValueKey(key))).dy, lessThan(150));
    }
    expect(tester.getCenter(find.text('Dürüm da')).dy, lessThan(150));
  });

  testWidgets('Saved cash is displayed and reset clears the earnings', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final store = await SaveStore.open();
    await store.save(const SaveData(doener: 5, total: 9, money: 15, stock: 2));
    await tester.pumpWidget(DoenerklickerApp(store: store));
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
    await tester.pumpWidget(const DoenerklickerApp());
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
    await tester.pumpWidget(const DoenerklickerApp());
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
      await tester.pumpWidget(const DoenerklickerApp());
      final cursor = tester.widget<KnifeCursor>(find.byType(KnifeCursor));
      final zone = ShopLayout.fromSize(size).skewerZone;
      expect(tester.getRect(find.byKey(const ValueKey('skewer-zone'))), zone);
      final sprite = tester.widget<Image>(
        find.byType(Image, skipOffstage: false),
      );
      expect((sprite.image as AssetImage).assetName, 'example art/knife.png');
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
        await tester.pumpWidget(const DoenerklickerApp());
        final zone = tester.getRect(find.byKey(const ValueKey('skewer-zone')));
        final cursor = tester.widget<KnifeCursor>(find.byType(KnifeCursor));
        final sprite = tester.widget<Image>(
          find.byType(Image, skipOffstage: false),
        );
        expect((sprite.image as AssetImage).assetName, 'example art/knife.png');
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
    await tester.pumpWidget(const DoenerklickerApp());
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
    await tester.pumpWidget(const DoenerklickerApp());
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
    await tester.pumpWidget(const DoenerklickerApp());
    await tester.pump(const Duration(milliseconds: 100));
    final card = find.byKey(const ValueKey('upgrade-messer'));
    // Zu: die Karte liegt rechts außerhalb des Bildschirms.
    expect(tester.getRect(card).left, greaterThanOrEqualTo(390));
    await tester.tap(find.byKey(const ValueKey('upgrade-tab')));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    final rect = tester.getRect(card);
    expect(rect.right, lessThanOrEqualTo(390));
    expect(rect.left, greaterThan(0));
  });

  testWidgets('Farm unlock stays highlighted across reload until first open', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1100, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final dispatcher = tester.platformDispatcher;
    dispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(dispatcher.clearAccessibilityFeaturesTestValue);
    SharedPreferences.setMockInitialValues({});
    final store = await SaveStore.open();
    await store.save(
      const SaveData(
        levels: {'drehung': 5, 'heizung': 5, 'messer': 5},
        money: 2000,
      ),
    );
    Future<void> reload() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(DoenerklickerApp(store: store));
    }

    await reload();
    final button = find.byKey(const ValueKey('farm-button'));
    expect(button, findsNothing);
    final buy = find.byKey(const ValueKey('buy-farmland'));
    await tester.scrollUntilVisible(
      buy,
      200,
      scrollable: find.descendant(
        of: find.byKey(const ValueKey('upgrade-list')),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.ensureVisible(buy);
    await tester.pump();
    await tester.tap(buy);
    await tester.pump();
    expect(find.text(FarmButtonText.newlyUnlocked), findsOneWidget);
    await reload();
    expect(find.text(FarmButtonText.newlyUnlocked), findsOneWidget);
    expect(
      tester.getSemantics(button),
      matchesSemantics(
        label: FarmButtonText.discover,
        isButton: true,
        hasTapAction: true,
        isEnabled: true,
        hasEnabledState: true,
        isFocusable: true,
        hasFocusAction: true,
      ),
    );
    expect(tester.getSize(button).height, greaterThanOrEqualTo(104));
    await tester.tap(button);
    await tester.pump();
    await tester.pump();
    expect(tester.getRect(find.byKey(const ValueKey('farm-panel'))).left, 0);
    expect(store.load().farmVisited, isTrue);
    await tester.tap(button);
    await tester.pump();
    expect(find.text(FarmButtonText.farms), findsOneWidget);
    await reload();
    expect(find.text(FarmButtonText.farms), findsOneWidget);
    await tester.tap(find.text('Neu starten'));
    await tester.pump();
    await tester.tap(find.text('Wirklich?'));
    await tester.pump();
    expect(button, findsNothing);
    expect(store.load().farmVisited, isFalse);
  });

  testWidgets('Farms-Knopf schiebt die Wiese von links herein', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1100, 760));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({});
    final store = await SaveStore.open();
    await store.save(
      const SaveData(
        levels: {'drehung': 5, 'heizung': 5, 'messer': 5, 'farmland': 1},
        gateSpits: 1,
      ),
    );
    await tester.pumpWidget(DoenerklickerApp(store: store));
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
    expect(
      find.text(UpgradePanelStrings.farmTitle.toUpperCase()),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('upgrade-messer')), findsNothing);
    // Der Spieß liegt am Ausgang des Tors und wird angetippt.
    await tester.tap(find.byKey(const ValueKey('gate-spit-0')));
    await tester.pump(const Duration(milliseconds: 20));
    expect(find.textContaining('1 auf Lager'), findsOneWidget);
    expect(find.byKey(const ValueKey('gate-spit-0')), findsNothing);
    // Klick daneben in die Bude schließt die Wiese.
    await tester.tapAt(const Offset(800, 400));
    for (var i = 0; i < 25; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(tester.getRect(panel).right, lessThanOrEqualTo(0));
  });

  testWidgets('Farm-Aushang bleibt auf schmalem Bildschirm sichtbar', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({});
    final store = await SaveStore.open();
    await store.save(const SaveData(levels: {'farmland': 1}));
    await tester.pumpWidget(DoenerklickerApp(store: store));
    final sign = find.byKey(const ValueKey('farm-button'));
    expect(sign, findsOneWidget);
    expect(tester.getSize(sign).height, greaterThanOrEqualTo(104));
    expect(tester.getRect(sign).right, lessThan(390));
    expect(find.text(FarmButtonText.signAction), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Truck-Status und Upgrade erscheinen auf der Farm', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({});
    final store = await SaveStore.open();
    await store.save(
      const SaveData(
        levels: {'farmland': 1, 'farm_trucks': 1},
        farmWarehouse: 3,
        money: 100,
      ),
    );
    await tester.pumpWidget(DoenerklickerApp(store: store));
    await tester.tap(find.byKey(const ValueKey('farm-button')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byIcon(Icons.local_shipping), findsOneWidget);
    expect(find.textContaining('3 warten'), findsOneWidget);
    expect(find.byKey(const ValueKey('upgrade-farm_trucks')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Gerät-Karte klappt seine Upgrades auf', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1100, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({});
    final store = await SaveStore.open();
    await store.save(
      const SaveData(
        levels: {
          'drehung': 5,
          'heizung': 5,
          'messer': 5,
          'farmland': 1,
          'schneider': 1,
          'dichte': 1,
        },
        money: 5000,
      ),
    );
    await tester.pumpWidget(DoenerklickerApp(store: store));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('subs-schneider')),
      200,
      scrollable: find.descendant(
        of: find.byKey(const ValueKey('upgrade-list')),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.ensureVisible(find.byKey(const ValueKey('subs-schneider')));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byKey(const ValueKey('upgrade-schneider_tempo')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('subs-schneider')));
    await tester.pump(const Duration(milliseconds: 50));
    expect(
      find.byKey(const ValueKey('upgrade-schneider_tempo')),
      findsOneWidget,
    );
    expect(find.textContaining('besser der Spieß durchgegart'), findsOneWidget);
    expect(find.text('Separatoren', skipOffstage: false), findsOneWidget);
  });
}
