import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:doenerklicker/game/config.dart';
import 'package:doenerklicker/game/game_state.dart';
import 'package:doenerklicker/game/shop_art.dart';
import 'package:doenerklicker/game/shop_background.dart';
import 'package:flutter_test/flutter_test.dart';

Future<Uint8List> raster(
  ShopLayout layout, {
  ShopArt? art,
  int ingredients = 0,
}) async {
  final picture = buildShopBackground(
    layout,
    art: art,
    ingredients: ingredients,
  );
  final image = await picture.toImage(
    layout.size.width.toInt(),
    layout.size.height.toInt(),
  );
  try {
    return (await image.toByteData())!.buffer.asUint8List();
  } finally {
    image.dispose();
    picture.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  ShopArt? art;
  setUpAll(() async {
    art = await ShopArt.load();
  });
  tearDownAll(() => art?.dispose());

  for (final size in const [
    ui.Size(1448, 1086),
    ui.Size(390, 844),
    ui.Size(320, 480),
    ui.Size(844, 390),
  ]) {
    for (final withArt in [false, true]) {
      test('ingredients stay on stage stone at $size, art=$withArt', () async {
        final layout = ShopLayout.fromSize(size);
        final photo = withArt ? art : null;
        final empty = await raster(layout, art: photo);
        final stone = ui.Rect.fromLTRB(
          layout.stageBounds.left,
          layout.stageBounds.bottom - layout.stageBounds.height * 0.079,
          layout.stageBounds.right,
          layout.stageBounds.bottom,
        );
        var previous = empty;
        for (var count = 1; count <= ingredientNames.length; count++) {
          final filled = await raster(layout, art: photo, ingredients: count);
          expect(filled, isNot(orderedEquals(previous)));
          var changed = 0;
          for (var i = 0; i < filled.length; i += 4) {
            if (filled[i] == empty[i] &&
                filled[i + 1] == empty[i + 1] &&
                filled[i + 2] == empty[i + 2] &&
                filled[i + 3] == empty[i + 3]) {
              continue;
            }
            changed++;
            final pixel = i ~/ 4;
            final point = ui.Offset(
              (pixel % size.width.toInt()).toDouble() + 0.5,
              (pixel ~/ size.width.toInt()).toDouble() + 0.5,
            );
            // Allow the antialiased edge of a bowl to touch the stone boundary.
            expect(stone.inflate(1).contains(point), isTrue, reason: '$point');
          }
          expect(changed, greaterThan(0));
          previous = filled;
        }
        expect(
          await raster(layout, art: photo, ingredients: ingredientNames.length),
          orderedEquals(previous),
        );
        expect(await raster(layout, art: photo, ingredients: -1), empty);
      });
    }
  }
}
