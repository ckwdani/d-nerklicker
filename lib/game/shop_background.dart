import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import 'game_state.dart';
import 'shop_art.dart';

/// Static photographic pieces only. Sign, money, upgrades and meat stay live.
ui.Picture buildShopBackground(ShopLayout g, {ShopArt? art}) {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final full = Offset.zero & g.size;
  canvas.drawRect(full, Paint()..color = const Color(0xFF30251D));
  final header = Rect.fromLTWH(0, 0, g.size.width, g.headerHeight);
  final footer = Rect.fromLTWH(
    0,
    g.size.height - g.footerHeight,
    g.size.width,
    g.footerHeight,
  );
  if (art == null) {
    final paint = Paint()
      ..shader = ui.Gradient.linear(
        Offset.zero,
        Offset(0, g.headerHeight),
        const [Color(0xFFFFDA28), Color(0xFFE5AA05)],
      );
    canvas.drawRect(header, paint);
    canvas.drawRect(footer, paint);
    return recorder.endRecording();
  }

  void image(ui.Image image, Rect destination, {Rect? source}) {
    canvas.drawImageRect(
      image,
      source ??
          Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      destination,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  void yellow(Rect bounds) {
    canvas.save();
    canvas.clipRect(bounds);
    // Repeated photo grain rather than stretching a 35px patch across a sign.
    for (var x = bounds.left; x < bounds.right; x += 105) {
      image(art.yellow, Rect.fromLTWH(x, bounds.top, 105, bounds.height));
    }
    canvas.restore();
  }

  yellow(header);
  yellow(footer);
  if (g.isWide) {
    image(art.menu, g.menuBounds);
    final sidebar = Rect.fromLTRB(
      g.stageBounds.right,
      g.headerHeight,
      g.size.width,
      g.stageBounds.bottom,
    );
    canvas.save();
    canvas.clipRect(sidebar);
    for (var y = sidebar.top; y < sidebar.bottom; y += 48) {
      image(art.metal, Rect.fromLTWH(sidebar.left, y, sidebar.width, 48));
    }
    canvas.restore();
  }

  // Source framing aligns the original grill centre and tray to layout geometry.
  image(art.scene, g.stageBounds);
  // A narrow stone counter continues across the entire kiosk, not just stage.
  final stoneHeight = g.stageBounds.height * 0.079;
  image(
    art.counter,
    Rect.fromLTWH(
      0,
      g.stageBounds.bottom - stoneHeight,
      g.size.width,
      stoneHeight,
    ),
  );

  // Steel structural beams keep the supplied kiosk's framed shopfront language.
  final beam = (g.headerHeight * 0.16).clamp(12.0, 32.0);
  image(art.metal, Rect.fromLTWH(0, header.bottom - beam, g.size.width, beam));
  image(art.metal, Rect.fromLTWH(0, 0, g.size.width, 7));
  for (final x
      in g.isWide
          ? [
              0.0,
              g.menuBounds.right - 7,
              g.stageBounds.right - 5,
              g.size.width - 7,
            ]
          : [0.0, g.size.width - 7]) {
    image(art.metal, Rect.fromLTWH(x, header.bottom, 7, g.stageBounds.height));
  }
  final stripe = Path()
    ..moveTo(0, footer.top + footer.height * 0.61)
    ..quadraticBezierTo(
      g.size.width * 0.55,
      footer.top + footer.height,
      g.size.width,
      footer.top + footer.height * 0.63,
    )
    ..lineTo(g.size.width, g.size.height)
    ..lineTo(0, g.size.height)
    ..close();
  canvas.drawPath(stripe, Paint()..color = const Color(0xFFB31D21));
  // Keep surface grain visible through the red enamel band.
  canvas.save();
  canvas.clipPath(stripe);
  canvas.saveLayer(footer, Paint()..blendMode = BlendMode.modulate);
  yellow(footer);
  canvas.restore();
  canvas.restore();
  return recorder.endRecording();
}
