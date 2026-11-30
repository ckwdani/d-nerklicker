import 'dart:ui' as ui;
import 'dart:typed_data';

import 'package:flutter/services.dart';

/// Photographic scene layers and the original manual-knife upgrade art.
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
      knife = images[10],
      robotRail = images[11],
      robotArm = images[12],
      robotBlade = images[13],
      shaft = images[14],
      ingredients = images.sublist(15);

  final ui.Image scene, meat, meatTexture, menu, chef;
  final ui.Image metal, yellow, counter, rotation, heater, knife;
  final ui.Image robotRail, robotArm, robotBlade;
  final ui.Image shaft;
  final List<ui.Image> ingredients;
  ui.ImageShader? _meatShader;

  ui.ImageShader get meatShader => _meatShader ??= ui.ImageShader(
    meatTexture,
    ui.TileMode.repeated,
    ui.TileMode.clamp,
    Float64List.fromList([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]),
  );

  static const ingredientNames = [
    'lettuce',
    'tomatoes',
    'cucumbers',
    'garlic',
    'hot',
    'herbs',
  ];

  static Future<ShopArt> load({
    void Function(int loaded, int total)? onProgress,
  }) async {
    final images = <ui.Image>[];
    final names = [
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
      'robot_rail',
      'robot_arm',
      'robot_blade',
      'skewer_shaft',
      ...ingredientNames.map((name) => 'ingredient_$name'),
    ];
    try {
      onProgress?.call(0, names.length);
      for (final name in names) {
        final bytes = await rootBundle.load('assets/images/shop/$name.png');
        final codec = await ui.instantiateImageCodec(
          bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
        );
        try {
          images.add((await codec.getNextFrame()).image);
          onProgress?.call(images.length, names.length);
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
    _meatShader?.dispose();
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
      robotRail,
      robotArm,
      robotBlade,
      shaft,
      ...ingredients,
    ]) {
      image.dispose();
    }
  }
}
