import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:doenerklicker/game/game_painter.dart';
import 'package:doenerklicker/game/game_state.dart';
import 'package:doenerklicker/game/shop_art.dart';
import 'package:doenerklicker/game/shop_background.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'photographic robot travels, spins, and respects reduced motion',
    () async {
      final art = await ShopArt.load();
      final repaint = ChangeNotifier();
      addTearDown(art.dispose);
      addTearDown(repaint.dispose);
      expect(art.robotRail.height, 972);
      expect(art.robotArm.width, 834);
      expect(art.robotBlade.width, art.robotBlade.height);
      expect(art.ingredients, hasLength(6));
      final scene = Uint8List.sublistView((await art.scene.toByteData())!);
      // Every third of the uncovered heater must contain glowing mesh, not the
      // old solid steel patch that hid the left side of the heating elements.
      for (var section = 0; section < 3; section++) {
        var hot = 0;
        for (var y = 175; y < 535; y++) {
          for (var x = 318 + section * 76; x < 394 + section * 76; x++) {
            final i = (y * art.scene.width + x) * 4;
            if (scene[i] - scene[i + 1] > 30 && scene[i] - scene[i + 2] > 45) {
              hot++;
            }
          }
        }
        expect(hot / (360 * 76), greaterThan(.15));
      }

      for (final size in const [
        ui.Size(1448, 1086),
        ui.Size(390, 844),
        ui.Size(320, 480),
        ui.Size(844, 390),
      ]) {
        var state = GameState(random: math.Random(7))
          ..layout = ShopLayout.fromSize(size, withCutter: true);
        state.config = state.config.copyWith(cutterOwned: true, renovation: 2);
        final background = buildShopBackground(
          state.layout!,
          art: art,
          ingredients: 6,
        );
        addTearDown(background.dispose);

        Future<Uint8List> render(String name, {bool reduced = false}) async {
          final recorder = ui.PictureRecorder();
          GamePainter(
            state: state,
            background: background,
            art: art,
            reduceMotion: reduced,
            repaint: repaint,
          ).paint(ui.Canvas(recorder), size);
          final picture = recorder.endRecording();
          final image = await picture.toImage(
            size.width.toInt(),
            size.height.toInt(),
          );
          try {
            final output = Platform.environment['ROBOT_ART_PREVIEW_DIR'];
            if (output != null) {
              final png = (await image.toByteData(
                format: ui.ImageByteFormat.png,
              ))!;
              await File('$output/robot_${size.width.toInt()}_$name.png')
                  .writeAsBytes(Uint8List.sublistView(png));
            }
            return Uint8List.sublistView((await image.toByteData())!);
          } finally {
            image.dispose();
            picture.dispose();
          }
        }

        final top = await render('top');
        final layout = state.layout!;
        final topCentre =
            ((layout.top - 3).round() * size.width.toInt() +
                layout.cx.round()) *
            4;
        expect(
          top[topCentre],
          greaterThan(top[topCentre + 1]),
          reason:
              'Photographic meat must occlude the shaft, with no grey top disc',
        );
        expect(top[topCentre + 1], greaterThan(top[topCentre + 2]));
        state.cutterMotionPhase = .5;
        final bottom = await render('bottom');
        expect(bottom, isNot(orderedEquals(top)));
        state.cutterMotionPhase = .25;
        final middle = await render('middle');
        expect(middle, isNot(orderedEquals(bottom)));
        state.time = .035;
        expect(await render('spinning'), isNot(orderedEquals(middle)));
        final still = await render('still', reduced: true);
        state.cutterMotionPhase = .8;
        state.time = 1.2;
        final changed = await render('still_later', reduced: true);
        expect(changed, orderedEquals(still));
        state.cutterMotionPhase = 0;
        state.config = state.config.copyWith(
          rotSpeed: 0,
          cookRate: 0,
          cutterInterval: 4,
          wearPerFullCut: 0,
        );
        state.update(1.5);
        expect(state.done, everyElement(1));
        expect(state.cutterSpit.done, contains(0));
        await render('shaved_down');
        state.update(1);
        await render('shaved_up');
        state = GameState(cutterMeatLeft: 0, random: math.Random(7))
          ..layout = state.layout
          ..config = state.config;
        final empty = await render('empty');
        expect(empty, isNot(orderedEquals(still)));
        state.time = .035;
        expect(await render('empty_later'), orderedEquals(empty));
        state = GameState(meatLeft: 0, random: math.Random(7))
          ..layout = state.layout
          ..config = state.config;
        final emptyMain = await render('empty_main');
        state.time = .035;
        expect(
          await render('empty_main_spinning'),
          isNot(orderedEquals(emptyMain)),
          reason: 'An empty manual spit must not stop the rear robot blade',
        );
      }
    },
  );
}
