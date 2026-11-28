import 'dart:io';
import 'dart:ui' as ui;

import 'package:doenerklicker/game/config.dart';
import 'package:doenerklicker/game/game_state.dart';
import 'package:doenerklicker/game/shop_background.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

Future<Uint8List> _render(
  ShopLayout layout,
  int stage,
  int ingredients, {
  File? preview,
}) async {
  final picture = buildShopBackground(
    layout,
    renovation: stage,
    ingredients: ingredients,
  );
  try {
    final image = await picture.toImage(
      layout.size.width.toInt(),
      layout.size.height.toInt(),
    );
    try {
      if (preview != null) {
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        await preview.writeAsBytes(Uint8List.sublistView(png!));
      }
      final rgba = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      return Uint8List.sublistView(rgba!);
    } finally {
      image.dispose();
    }
  } finally {
    picture.dispose();
  }
}

// Count visible color differences, ignoring tiny antialiasing variations.
double _changedFraction(
  Uint8List a,
  Uint8List b,
  int width,
  int top,
  int bottom,
) {
  var changed = 0;
  for (var i = top * width * 4; i < bottom * width * 4; i += 4) {
    if ((a[i] - b[i]).abs() > 12 ||
        (a[i + 1] - b[i + 1]).abs() > 12 ||
        (a[i + 2] - b[i + 2]).abs() > 12) {
      changed++;
    }
  }
  return changed / (width * (bottom - top));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final size in [const ui.Size(390, 844), const ui.Size(844, 390)]) {
    final orientation = size.width < size.height ? 'portrait' : 'landscape';
    test(
      '$orientation: six distinct, repeatable stages with visible ingredients',
      () async {
        final layout = ShopLayout.fromSize(size);
        final w = size.width.toInt(), h = size.height.toInt();
        final counter = layout.counter.ceil();
        final stocked = <Uint8List>[];
        final previewDir = Platform.environment['SHOP_BACKGROUND_PREVIEW_DIR'];
        for (var stage = 0; stage < 6; stage++) {
          final pixels = await _render(
            layout,
            stage,
            ingredientNames.length,
            preview: previewDir == null
                ? null
                : File('$previewDir/$orientation-$stage.png'),
          );
          expect(pixels.length, w * h * 4);
          final empty = await _render(layout, stage, 0);
          expect(
            _changedFraction(empty, pixels, w, counter, h),
            greaterThan(.01),
            reason:
                'Stage $stage: stocking ingredients should change the counter',
          );
          final repeat = await _render(layout, stage, ingredientNames.length);
          expect(
            listEquals(pixels, repeat),
            isTrue,
            reason: 'Stage $stage: re-recording must produce identical pixels',
          );
          for (var earlier = 0; earlier < stage; earlier++) {
            expect(
              _changedFraction(stocked[earlier], pixels, w, 0, counter),
              greaterThan(.01),
              reason:
                  'Stages $earlier and $stage should differ above the counter',
            );
          }
          stocked.add(pixels);
        }
      },
    );
  }
}
