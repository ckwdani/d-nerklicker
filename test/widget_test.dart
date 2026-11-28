import 'package:doenerklicker/game/game_painter.dart';
import 'package:doenerklicker/game/game_state.dart';
import 'package:doenerklicker/game/knife_cursor.dart';
import 'package:doenerklicker/game/save_store.dart';
import 'package:doenerklicker/main.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('App startet mit Zähler bei 0', (tester) async {
    await tester.pumpWidget(const DoenerklickerApp());
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('0'), findsOneWidget);
    expect(find.text('€'), findsOneWidget);
    expect(find.text('Neu starten'), findsOneWidget);
  });

  testWidgets('Saved kebabs display euros and reset clears the earnings', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final store = await SaveStore.open();
    await store.save(const SaveData(doener: 5, total: 9));
    await tester.pumpWidget(DoenerklickerApp(store: store));
    expect(find.text('15'), findsOneWidget);
    expect(find.text('€'), findsOneWidget);
    expect(find.text('Dürüm'), findsNothing);
    await tester.tap(find.text('Neu starten'));
    await tester.pump();
    await tester.tap(find.text('Wirklich?'));
    await tester.pump();
    expect(find.text('0'), findsOneWidget);
    expect(store.load().doener, 0);
  });

  testWidgets('A completed kebab updates the visible euro balance by three', (
    tester,
  ) async {
    await tester.pumpWidget(const DoenerklickerApp());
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
    expect(find.text('3'), findsOneWidget);
    expect(find.text('€'), findsOneWidget);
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
      final game =
          tester
                  .widget<CustomPaint>(
                    find.byWidgetPredicate(
                      (widget) =>
                          widget is CustomPaint &&
                          widget.painter is GamePainter,
                    ),
                  )
                  .painter!
              as GamePainter;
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
      expect(
        game.state.knife,
        isNull,
        reason: 'The sprite is the only mouse knife',
      );
      final dragPosition = zone.center + const Offset(0, 30);
      await mouse.moveTo(dragPosition);
      await tester.pump();
      expect(cursor.position.value, dragPosition);
      expect(game.state.knife, isNull);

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
        expect(game.state.knife, isNull);
        expect(
          RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1),
          SystemMouseCursors.basic,
        );
        await mouse.moveTo(zone.center);
        await tester.pump();
        expect(cursor.position.value, zone.center);
      }
      await mouse.up();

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

  testWidgets('Touch gestures do not show a mouse knife', (tester) async {
    await tester.pumpWidget(const DoenerklickerApp());
    final zone = tester.getRect(find.byKey(const ValueKey('skewer-zone')));
    final touch = await tester.startGesture(zone.center);
    await touch.moveTo(zone.center + const Offset(0, 30));
    await tester.pump();
    final cursor = tester.widget<KnifeCursor>(find.byType(KnifeCursor));
    expect(cursor.position.value, isNull);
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
    expect(game.state.knife, zone.center + const Offset(0, 30));
    await touch.up();
    expect(game.state.knife, isNull);
  });
}
