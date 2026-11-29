import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:doenerklicker/game/config.dart';
import 'package:doenerklicker/game/game_painter.dart';
import 'package:doenerklicker/game/game_state.dart';
import 'package:doenerklicker/game/shop_art.dart';
import 'package:doenerklicker/game/shop_background.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

Future<Uint8List> raster(
  ShopLayout layout, {
  ShopArt? art,
  int ingredients = 0,
  int renovation = 0,
}) async {
  final picture = buildShopBackground(
    layout,
    art: art,
    ingredients: ingredients,
    renovation: renovation,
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

// Ignore tiny antialiasing differences when checking visible renovations.
double changedFraction(Uint8List a, Uint8List b, int width, ui.Rect area) {
  var changed = 0, total = 0;
  for (var y = area.top.ceil(); y < area.bottom.floor(); y++) {
    for (var x = area.left.ceil(); x < area.right.floor(); x++) {
      final i = (y * width + x) * 4;
      if ((a[i] - b[i]).abs() > 12 ||
          (a[i + 1] - b[i + 1]).abs() > 12 ||
          (a[i + 2] - b[i + 2]).abs() > 12) {
        changed++;
      }
      total++;
    }
  }
  return changed / total;
}

Future<Uint8List> rasterGame(
  GameState state, {
  ShopArt? art,
  bool reduceMotion = true,
}) async {
  final recorder = ui.PictureRecorder();
  final repaint = ChangeNotifier();
  final size = state.layout!.size;
  GamePainter(
    state: state,
    background: null,
    art: art,
    reduceMotion: reduceMotion,
    repaint: repaint,
  ).paint(ui.Canvas(recorder), size);
  final picture = recorder.endRecording();
  try {
    final image = await picture.toImage(
      size.width.toInt(),
      size.height.toInt(),
    );
    try {
      return Uint8List.sublistView((await image.toByteData())!);
    } finally {
      image.dispose();
    }
  } finally {
    picture.dispose();
    repaint.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  ShopArt? art;
  setUpAll(() async {
    art = await ShopArt.load();
  });
  tearDownAll(() => art?.dispose());

  for (final withArt in [false, true]) {
    test('cutter and delayed meat rendering, art=$withArt', () async {
      final state = GameState(random: math.Random(7))
        ..layout = ShopLayout.fromSize(const ui.Size(390, 844));
      final photo = withArt ? art : null;
      final full = await rasterGame(state, art: photo);
      expect(await rasterGame(state, art: photo), orderedEquals(full));
      // Logic can exhaust a spit before the visible half-second shrink ends.
      state.meatLeft = 0;
      expect(state.spitEmpty, isTrue);
      expect(state.shownMeatScale, 1);
      expect(await rasterGame(state, art: photo), orderedEquals(full));
      final empty = GameState(random: math.Random(7), meatLeft: 0)
        ..layout = state.layout;
      final bare = await rasterGame(empty, art: photo);
      expect(bare, isNot(orderedEquals(full)));
      state.config = state.config.copyWith(cutterOwned: true);
      state.layout = ShopLayout.fromSize(
        const ui.Size(390, 844),
        withCutter: true,
      );
      final cutter = await rasterGame(state, art: photo);
      expect(cutter, isNot(orderedEquals(full)));
      expect(await rasterGame(state, art: photo), orderedEquals(cutter));
      empty.config = state.config;
      empty.layout = state.layout;
      expect(await rasterGame(empty, art: photo), isNot(orderedEquals(bare)));
    });
    test('renovation removes fly from level two, art=$withArt', () async {
      final state = GameState(random: math.Random(7))
        ..layout = ShopLayout.fromSize(const ui.Size(390, 844));
      final photo = withArt ? art : null;
      final still = await rasterGame(state, art: photo);
      final fly = await rasterGame(state, art: photo, reduceMotion: false);
      expect(fly, isNot(orderedEquals(still)));
      state.config = state.config.copyWith(renovation: 1);
      expect(
        await rasterGame(state, art: photo, reduceMotion: false),
        orderedEquals(fly),
      );
      for (var level = 2; level <= 5; level++) {
        state.config = state.config.copyWith(renovation: level);
        expect(
          await rasterGame(state, art: photo, reduceMotion: false),
          orderedEquals(still),
        );
      }
    });
  }

  for (final size in const [
    ui.Size(1448, 1086),
    ui.Size(390, 844),
    ui.Size(320, 480),
    ui.Size(844, 390),
  ]) {
    for (final withArt in [false, true]) {
      test(
        'six visible repeatable renovations at $size, art=$withArt',
        () async {
          final layout = ShopLayout.fromSize(size);
          final photo = withArt ? art : null;
          final w = size.width.toInt();
          final stage = layout.stageBounds;
          final wall = ui.Rect.fromLTRB(
            stage.left,
            stage.top,
            stage.right,
            layout.skewerZone.bottom,
          );
          final stone = ui.Rect.fromLTRB(
            stage.left,
            stage.bottom - stage.height * .079,
            stage.right,
            stage.bottom,
          );
          final previous = <Uint8List>[];
          for (var level = 0; level < 6; level++) {
            final pixels = await raster(
              layout,
              art: photo,
              renovation: level,
              ingredients: ingredientNames.length,
            );
            expect(pixels.length, w * size.height.toInt() * 4);
            expect(
              await raster(
                layout,
                art: photo,
                renovation: level,
                ingredients: ingredientNames.length,
              ),
              orderedEquals(pixels),
              reason: 'Re-recording level $level must preserve every pixel',
            );
            final empty = await raster(layout, art: photo, renovation: level);
            expect(
              changedFraction(empty, pixels, w, stone),
              greaterThan(.01),
              reason: 'Ingredients must remain visible at level $level',
            );
            for (var earlier = 0; earlier < previous.length; earlier++) {
              expect(
                changedFraction(previous[earlier], pixels, w, wall),
                greaterThan(.01),
                reason:
                    'Levels $earlier and $level need visibly different walls',
              );
              if (withArt) {
                expect(
                  changedFraction(
                    previous[earlier],
                    pixels,
                    w,
                    layout.skewerZone.deflate(1),
                  ),
                  0,
                  reason: 'Renovations must not replace the photo grill',
                );
                expect(
                  changedFraction(
                    previous[earlier],
                    pixels,
                    w,
                    ui.Rect.fromLTWH(0, 0, size.width, layout.headerHeight),
                  ),
                  0,
                  reason: 'Renovations must not replace the photo sign',
                );
                expect(
                  changedFraction(
                    previous[earlier],
                    pixels,
                    w,
                    ui.Rect.fromLTWH(
                      0,
                      size.height - layout.footerHeight,
                      size.width,
                      layout.footerHeight,
                    ),
                  ),
                  greaterThan(.01),
                  reason: 'Renovations should change counter joinery as well',
                );
              }
            }
            previous.add(pixels);
          }
          expect(
            await raster(
              layout,
              art: photo,
              renovation: -1,
              ingredients: ingredientNames.length,
            ),
            orderedEquals(previous.first),
          );
          expect(
            await raster(
              layout,
              art: photo,
              renovation: 99,
              ingredients: ingredientNames.length,
            ),
            orderedEquals(previous.last),
          );
        },
      );
      test('ingredients stay on the counter at $size, art=$withArt', () async {
        final layout = ShopLayout.fromSize(size);
        final photo = withArt ? art : null;
        final empty = await raster(layout, art: photo);
        final stone = withArt
            ? ingredientCounterBounds(layout).inflate(3)
            : ui.Rect.fromLTRB(
                layout.stageBounds.left,
                layout.stageBounds.bottom - layout.stageBounds.height * 0.079,
                layout.stageBounds.right,
                layout.stageBounds.bottom,
              );
        var previous = empty;
        var lastAdditionLeft = -1;
        for (var count = 1; count <= ingredientNames.length; count++) {
          final filled = await raster(layout, art: photo, ingredients: count);
          expect(filled, isNot(orderedEquals(previous)));
          var changed = 0;
          var additionLeft = size.width.toInt();
          for (var i = 0; i < filled.length; i += 4) {
            if (filled[i] != previous[i] ||
                filled[i + 1] != previous[i + 1] ||
                filled[i + 2] != previous[i + 2]) {
              additionLeft = math.min(
                additionLeft,
                (i ~/ 4) % size.width.toInt(),
              );
            }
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
            final counterArea = withArt && count > 6
                ? stone.expandToInclude(
                    stone.shift(
                      ui.Offset(0, -ingredientCounterBounds(layout).height),
                    ),
                  )
                : stone;
            expect(
              counterArea.inflate(1).contains(point),
              isTrue,
              reason: '$point',
            );
          }
          expect(changed, greaterThan(0));
          if (withArt && count <= 6) {
            expect(
              additionLeft,
              greaterThan(lastAdditionLeft),
              reason:
                  'Each new tray adds to the right without moving old trays',
            );
            lastAdditionLeft = additionLeft;
          }
          previous = filled;
        }
        if (withArt) {
          final counter = ingredientCounterBounds(layout);
          expect(counter.height, greaterThan(layout.stageBounds.height * .079));
          var gaps = 0;
          final y = counter.center.dy.floor();
          for (
            var x = counter.left.ceil() + 1;
            x < counter.right.floor() - 1;
            x++
          ) {
            final index = (y * size.width.toInt() + x) * 4;
            if (previous[index] == empty[index] &&
                previous[index + 1] == empty[index + 1] &&
                previous[index + 2] == empty[index + 2]) {
              gaps++;
            }
          }
          expect(gaps, 0, reason: 'Adjacent ingredient pans must have no gaps');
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
