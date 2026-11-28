import 'dart:ui' as ui;

import 'package:flutter/services.dart';

/// Photographic layers extracted by tool/extract_shop_art.py from supplied art.
/// The scene has no baked live meat or UI labels; those are rendered separately.
class ShopArt {
  ShopArt._(List<ui.Image> images)
    : scene = images[0],
      meat = images[1],
      meatTexture = images[2],
      menu = images[3],
      chef = images[4],
      metal = images[5],
      yellow = images[6],
      counter = images[7],
      rotation = images[8],
      heater = images[9],
      knife = images[10];

  final ui.Image scene, meat, meatTexture, menu, chef;
  final ui.Image metal, yellow, counter, rotation, heater, knife;

  static Future<ShopArt> load() async {
    final images = <ui.Image>[];
    try {
      for (final name in const [
        'scene',
        'meat',
        'meat_texture',
        'menu',
        'chef',
        'metal',
        'yellow',
        'counter',
        'upgrade_rotation',
        'upgrade_heater',
        'upgrade_knife',
      ]) {
        final bytes = await rootBundle.load('assets/images/shop/$name.png');
        final codec = await ui.instantiateImageCodec(
          bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
        );
        try {
          images.add((await codec.getNextFrame()).image);
        } finally {
          codec.dispose();
        }
      }
      return ShopArt._(images);
    } catch (_) {
      for (final image in images) {
        image.dispose();
      }
      rethrow;
    }
  }

  void dispose() {
    for (final image in [
      scene,
      meat,
      meatTexture,
      menu,
      chef,
      metal,
      yellow,
      counter,
      rotation,
      heater,
      knife,
    ]) {
      image.dispose();
    }
  }
}
