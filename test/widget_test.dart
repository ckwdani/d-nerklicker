import 'package:doenerklicker/game/game_state.dart';
import 'package:doenerklicker/game/knife_cursor.dart';
import 'package:doenerklicker/main.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Oben stehen Zufriedenheit, Kasse und verfügbare Dürüm', (
    tester,
  ) async {
    await tester.pumpWidget(const DoenerklickerApp());
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Zufriedenheit / 200'), findsOneWidget);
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
    await touch.up();
  });
}
