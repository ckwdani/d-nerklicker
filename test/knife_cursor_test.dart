import 'dart:ui' as ui;

import 'package:doenerklicker/game/knife_cursor.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'original manual knife is transparent with a visible blade hotspot',
    () async {
      expect(KnifeCursor.asset, 'example art/knife.png');
      final bytes = await rootBundle.load(KnifeCursor.asset);
      final codec = await ui.instantiateImageCodec(
        bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
      );
      final image = (await codec.getNextFrame()).image;
      final pixels = (await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      ))!;
      expect(image.width, 1536);
      expect(image.height, 1024);
      for (final point in [
        const Offset(0, 0),
        Offset(image.width - 1, 0),
        Offset(0, image.height - 1),
        Offset(image.width - 1, image.height - 1),
      ]) {
        expect(
          pixels.getUint8(
            (point.dy.toInt() * image.width + point.dx.toInt()) * 4 + 3,
          ),
          0,
        );
      }
      final x =
          (KnifeCursor.hotspot.dx / KnifeCursor.spriteSize.width * image.width)
              .round();
      final y =
          (KnifeCursor.hotspot.dy /
                  KnifeCursor.spriteSize.height *
                  image.height)
              .round();
      var bladeVisible = false;
      for (var dy = -3; dy <= 3; dy++) {
        for (var dx = -3; dx <= 3; dx++) {
          bladeVisible |=
              pixels.getUint8(((y + dy) * image.width + x + dx) * 4 + 3) > 128;
        }
      }
      expect(
        bladeVisible,
        isTrue,
        reason:
            'The contact point must touch the blade, not transparent padding',
      );
      image.dispose();
      codec.dispose();
    },
  );

  for (final ratio in [1.0, 3.0]) {
    testWidgets('manual knife edge follows the pointer at pixel ratio $ratio', (
      tester,
    ) async {
      tester.view.devicePixelRatio = ratio;
      addTearDown(tester.view.resetDevicePixelRatio);
      final position = ValueNotifier<Offset?>(null);
      addTearDown(position.dispose);
      var taps = 0;
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => taps++,
            child: Stack(
              fit: StackFit.expand,
              children: [KnifeCursor(position: position)],
            ),
          ),
        ),
      );
      expect(find.byType(Image), findsNothing);
      for (final tip in [
        const Offset(60, 80),
        const Offset(120, 100),
        const Offset(5, 10),
      ]) {
        position.value = tip;
        await tester.pump();
        final rect = tester.getRect(find.byType(Image));
        expect(rect.width, closeTo(KnifeCursor.spriteSize.width, 1e-8));
        expect(rect.height, closeTo(KnifeCursor.spriteSize.height, 1e-8));
        expect(
          (rect.topLeft + KnifeCursor.hotspot - tip).distance,
          lessThan(1e-8),
        );
      }
      await tester.tapAt(position.value!);
      expect(
        taps,
        1,
        reason: 'The knife sprite must never intercept cutting input',
      );
      position.value = null;
      await tester.pump();
      expect(find.byType(Image), findsNothing);
    });
  }
}
