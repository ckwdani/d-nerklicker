import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../strings/shop.dart';
import 'config.dart';
import 'game_state.dart';
import 'shop_art.dart';

part 'shop_walls.dart';

/// Stable ingredient textures across background rebuilds.
class _Lcg {
  _Lcg(this.seed);
  int seed;
  double next() {
    seed = (seed * 16807) % 2147483647;
    return seed / 2147483647;
  }
}

/// Static photographic pieces only. Sign, money, upgrades and meat stay live.
ui.Picture buildShopBackground(
  ShopLayout g, {
  ShopArt? art,
  int ingredients = 0,
  int renovation = 0,
}) {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final level = renovation.clamp(0, _counterInks.length - 1);
  ingredients = ingredients.clamp(0, ingredientNames.length);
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
    canvas.save();
    canvas.clipRect(g.stageBounds);
    _drawShopWall(canvas, g, level, bounds: g.stageBounds);
    if (g.withCutter) _backGrill(canvas, g.backSpit);
    _grillCase(canvas, g);
    _menuStrip(canvas, g, level);
    _counterFront(canvas, g, level);
    _prepStation(canvas, g, 0);
    canvas.restore();
    if (ingredients > 0) _ingredientBar(canvas, g, ingredients, _Lcg(7));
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
  if (g.withCutter) _backGrill(canvas, g.backSpit);
  if (level > 0) {
    // Renovate the exposed wall, not the photographed grill, tray or bottles.
    final stage = g.stageBounds;
    final bays = Path()
      ..addRect(
        Rect.fromLTWH(
          stage.left + stage.width * .035,
          stage.top + stage.height * .065,
          stage.width * .235,
          stage.height * .56,
        ),
      )
      ..addRect(
        Rect.fromLTWH(
          stage.left + stage.width * .95,
          stage.top + stage.height * .065,
          stage.width * .035,
          stage.height * .56,
        ),
      );
    canvas.save();
    canvas.clipPath(bays);
    _drawShopWall(canvas, g, level, bounds: stage);
    canvas.restore();
  }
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
  if (level > 0) _counterFront(canvas, g, level);
  canvas.saveLayer(footer, Paint()..blendMode = BlendMode.modulate);
  yellow(footer);
  canvas.restore();
  canvas.restore();
  if (ingredients > 0) {
    _ingredientBar(canvas, g, ingredients, _Lcg(7), art: art);
  }
  return recorder.endRecording();
}

/// Six adjoining photographic pans, sitting on the front edge of the counter.
Rect ingredientCounterBounds(ShopLayout g) {
  final stage = g.stageBounds;
  final width = (stage.width - 20) / 6;
  final height = math.min(112.0, math.min(stage.height * .14, width * 1.2));
  return Rect.fromLTWH(
    stage.left + 10,
    stage.bottom - height - 2,
    width * 6,
    height,
  );
}

/// Kühltheke vorn im Tresen: Edelstahlwanne mit Gastro-Behältern, von oben.
void _ingredientBar(Canvas c, ShopLayout g, int count, _Lcg r, {ShopArt? art}) {
  final stage = g.stageBounds;
  if (art != null) {
    final counter = ingredientCounterBounds(g);
    final trayWidth = counter.width / art.ingredients.length;
    // Reserve all six positions so purchases add a tray without moving old ones.
    c.save();
    c.clipRect(stage);
    for (var i = 0; i < count; i++) {
      final destination = Rect.fromLTWH(
        counter.left + trayWidth * (i % 6),
        counter.top - (i ~/ 6) * counter.height,
        trayWidth,
        counter.height,
      );
      if (i >= art.ingredients.length) {
        c.save();
        c.translate(destination.left, destination.top);
        c.scale(destination.width / 50, destination.height / 40);
        _foodPan(c, i);
        c.restore();
        continue;
      }
      c.drawOval(
        Rect.fromLTWH(
          destination.left + 3,
          destination.bottom - 5,
          trayWidth - 6,
          5,
        ),
        Paint()
          ..color = const Color(0x990F0B08)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      );
      final image = art.ingredients[i];
      c.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        destination,
        Paint()..filterQuality = FilterQuality.medium,
      );
    }
    c.restore();
    return;
  }
  // Scale the complete bar, including rims, onto the visible stone above footer.
  const ih = 34.0, iw = 46.0;
  const gap = 6.0;
  final total = count * iw + (count - 1) * gap;
  final scale = math.min(
    1.0,
    math.min(
      (stage.width - 24) / (total + 16),
      stage.height * 0.079 / (ih + 16),
    ),
  );
  if (scale <= 0) return;
  c.save();
  c.clipRect(stage);
  c.translate(stage.center.dx, stage.bottom - 2 * scale);
  c.scale(scale);
  final x0 = -total / 2, y0 = -ih - 6;
  // Wanne
  c.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(x0 - 8, y0 - 6, total + 16, ih + 12),
      const Radius.circular(6),
    ),
    Paint()
      ..shader = ui.Gradient.linear(
        Offset(0, y0 - 6),
        Offset(0, y0 + ih + 6),
        const [Color(0xFFC9CDD0), Color(0xFF7D8388)],
      ),
  );
  for (var i = 0; i < count; i++) {
    final rect = Rect.fromLTWH(x0 + i * (iw + gap), y0, iw, ih);
    c.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(4)),
      Paint()..color = const Color(0xFF5E6266),
    );
    final inner = rect.deflate(3);
    c.save();
    c.clipRRect(RRect.fromRectAndRadius(inner, const Radius.circular(3)));
    if (i < 6) {
      _fillIngredient(c, i, inner, r);
    } else {
      c.translate(inner.left, inner.top);
      c.scale(inner.width / 50, inner.height / 40);
      _foodPan(c, i);
    }
    c.restore();
  }
  c.restore();
}

void _fillIngredient(Canvas c, int kind, Rect a, _Lcg r) {
  final p = Paint();
  final s = math.min(a.width, a.height);
  switch (kind) {
    case 0: // Salat: grüne Streifen
      c.drawRect(a, p..color = const Color(0xFF4E8A2E));
      p
        ..strokeWidth = math.max(1.5, s / 16)
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 26; i++) {
        final x = a.left + r.next() * a.width, y = a.top + r.next() * a.height;
        final ang = r.next() * math.pi;
        final l = s * (0.15 + r.next() * 0.25);
        p.color = r.next() < .5
            ? const Color(0xFF9BD46A)
            : const Color(0xFFD8EFB0);
        c.drawLine(
          Offset(x, y),
          Offset(x + math.cos(ang) * l, y + math.sin(ang) * l),
          p,
        );
      }
    case 1: // Tomaten: Scheiben
      c.drawRect(a, p..color = const Color(0xFFA8261C));
      for (var i = 0; i < 9; i++) {
        final o = Offset(
          a.left + r.next() * a.width,
          a.top + r.next() * a.height,
        );
        final rad = s * (0.16 + r.next() * 0.06);
        c.drawCircle(o, rad, p..color = const Color(0xFFE0402F));
        c.drawCircle(o, rad * 0.62, p..color = const Color(0xFFF0806A));
        p.color = const Color(0xFFF6D27A);
        for (var k = 0; k < 3; k++) {
          final ang = k * tau / 3 + r.next();
          c.drawCircle(
            o + Offset(math.cos(ang), math.sin(ang)) * rad * 0.35,
            rad * 0.1,
            p,
          );
        }
      }
    case 2: // Gurken: Scheiben mit dunkler Schale
      c.drawRect(a, p..color = const Color(0xFF3F6B2A));
      for (var i = 0; i < 11; i++) {
        final o = Offset(
          a.left + r.next() * a.width,
          a.top + r.next() * a.height,
        );
        final rad = s * (0.13 + r.next() * 0.04);
        c.drawCircle(o, rad, p..color = const Color(0xFF2F5A1E));
        c.drawCircle(o, rad * 0.82, p..color = const Color(0xFFCFE6A4));
        c.drawCircle(o, rad * 0.35, p..color = const Color(0xFFB4D488));
      }
    default: // Saucen: cremige Oberfläche mit Wirbel
      const sauces = [
        [Color(0xFFF4F0E2), Color(0xFFDCD5BE), Color(0x00000000)],
        [Color(0xFFD8452A), Color(0xFFB02E18), Color(0xFF7A1A0C)],
        [Color(0xFFEDEFD9), Color(0xFFCFD7B0), Color(0xFF4F8A34)],
      ];
      final col = sauces[(kind - 3) % sauces.length];
      c.drawRect(a, p..color = col[0]);
      final swirl = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.5, s / 14)
        ..color = col[1];
      for (var k = 1; k <= 3; k++) {
        c.drawArc(
          Rect.fromCenter(
            center: a.center,
            width: a.width * k / 3.6,
            height: a.height * k / 3.6,
          ),
          r.next() * tau,
          math.pi * 1.4,
          false,
          swirl,
        );
      }
      if (col[2].a > 0) {
        // Kräuter oder Chiliflocken
        p.color = col[2];
        for (var i = 0; i < 18; i++) {
          c.drawCircle(
            Offset(a.left + r.next() * a.width, a.top + r.next() * a.height),
            math.max(0.8, s / 28),
            p,
          );
        }
      }
      // Glanzpunkt
      c.drawOval(
        Rect.fromCenter(
          center: a.topLeft + Offset(a.width * .3, a.height * .3),
          width: a.width * .25,
          height: a.height * .12,
        ),
        Paint()..color = const Color(0x55FFFFFF),
      );
  }
}

const _counterInk = Color(0xFF372C32);
const _paper = Color(0xFFFFEDBE);

// Grundlack, Schattenfarbe und Zierleiste der sechs Tresen.
const _counterInks = [
  (Color(0xFFAE5840), Color(0xFF824735), Color(0xFFE0B385)),
  (Color(0xFFE89B58), Color(0xFFB96B4E), Color(0xFFF2D9A0)),
  (Color(0xFF79BAB0), Color(0xFF448888), Color(0xFFEEE8BF)),
  (Color(0xFFC48551), Color(0xFF905737), Color(0xFFF4BC70)),
  (Color(0xFF425665), Color(0xFF2E384C), Color(0xFFE49D63)),
  (Color(0xFF377667), Color(0xFF28524E), Color(0xFFF2C770)),
];

void _panel(
  Canvas c,
  Rect bounds,
  Color color, {
  double radius = 4,
  double weight = 2.5,
}) {
  final shape = RRect.fromRectAndRadius(bounds, Radius.circular(radius));
  c.drawRRect(shape, Paint()..color = color);
  c.drawRRect(
    shape,
    Paint()
      ..color = _counterInk
      ..style = PaintingStyle.stroke
      ..strokeWidth = weight,
  );
}

void _pen(Canvas c, Offset a, Offset b, Color color, double weight) {
  c.drawLine(
    a,
    b,
    Paint()
      ..color = color
      ..strokeCap = StrokeCap.round
      ..strokeWidth = weight,
  );
}

void _grillCase(Canvas c, ShopLayout g) {
  final box = g.skewerZone;
  final lip = math.min(8.0, box.width * .045);
  _panel(c, box.shift(const Offset(3, 4)), _counterInk, radius: 9);
  _panel(c, box, const Color(0xFF9EA7A2), radius: 8);
  _panel(c, box.deflate(lip), const Color(0xFF56494B), radius: 5, weight: 2);
  // Hard reflections, screw slots and seams in the folded steel.
  _pen(
    c,
    box.topLeft + Offset(lip, 3),
    box.topCenter + const Offset(-4, 3),
    _paper,
    2,
  );
  for (final x in [box.left + lip / 2, box.right - lip / 2]) {
    for (final y in [box.top + 13, box.center.dy, box.bottom - 14]) {
      c.drawCircle(Offset(x, y), 2.5, Paint()..color = _counterInk);
      _pen(c, Offset(x - 1, y + 1), Offset(x + 1, y - 1), _paper, .9);
    }
  }
}

/// Wandkonsole und Gehäuse des hinteren Grills, an dem der Gerät hängt.
void _backGrill(Canvas c, ShopLayout b) {
  final box = b.backCase;
  final u = b.cutterScale;
  final shelfTop = box.bottom + 2;
  final shelfH = math.max(7.0, 10 * u);
  final shelf = Rect.fromLTRB(
    b.cutterRailX - 20 * u,
    shelfTop,
    box.right + 8,
    shelfTop + shelfH,
  );
  for (final x in [shelf.left + 14 * u, shelf.right - 14 * u]) {
    final bracket = Path()
      ..moveTo(x - 6 * u, shelf.bottom)
      ..lineTo(x + 6 * u, shelf.bottom)
      ..lineTo(x, shelf.bottom + 18 * u)
      ..close();
    c.drawPath(bracket, Paint()..color = const Color(0xFF6E7A7B));
    c.drawPath(
      bracket,
      Paint()
        ..color = _counterInk
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }
  _panel(c, shelf, const Color(0xFF8E9A9B), radius: 2, weight: 2);
  final lip = math.min(8.0, box.width * .045);
  _panel(c, box.shift(const Offset(2, 3)), _counterInk, radius: 7);
  _panel(c, box, const Color(0xFF9EA7A2), radius: 6, weight: 2);
  _panel(c, box.deflate(lip), const Color(0xFF56494B), radius: 4, weight: 1.6);
  _pen(
    c,
    box.topLeft + Offset(lip, 2.5),
    box.topCenter + const Offset(-3, 2.5),
    _paper,
    1.5,
  );
  for (final x in [box.left + lip / 2, box.right - lip / 2]) {
    for (final y in [box.top + 10 * u, box.center.dy, box.bottom - 10 * u]) {
      c.drawCircle(Offset(x, y), 2 * u, Paint()..color = _counterInk);
    }
  }
  // Abtropfschale im Gehäuse.
  _panel(
    c,
    Rect.fromLTRB(
      b.cx - 1.1 * b.rt,
      b.trayY - 2,
      b.cx + 1.1 * b.rt,
      box.bottom - lip,
    ),
    const Color(0xFF8CA5A4),
    radius: 2,
    weight: 1.4,
  );
}

void _menuStrip(Canvas c, ShopLayout g, int level) {
  final w = math.min(g.size.width * .88, 640.0);
  final bottom = g.skewerZone.top - 10;
  final h = math.min(48.0, bottom - 80);
  if (w < 230 || h < 29) return;
  // An der Bildschirmmitte, auch wenn der Spieß für den Gerät zur Seite rückt.
  final strip = Rect.fromLTWH(g.size.width / 2 - w / 2, bottom - h, w, h);
  _panel(c, strip.shift(const Offset(2, 3)), _counterInk);
  _panel(c, strip, _counterInks[level].$3);
  const menu = ShopText.menu;
  final size = math.min(h * .28, w / 24);
  for (var i = 0; i < menu.length; i++) {
    final x = strip.left + (i + .5) * w / menu.length;
    if (i != 0) {
      final seam = strip.left + i * w / menu.length;
      _pen(
        c,
        Offset(seam + 1, strip.top + 5),
        Offset(seam - 1, bottom - 4),
        _counterInk,
        1,
      );
    }
    _counterLetter(
      c,
      menu[i].$1,
      Offset(x, strip.top + h * .31),
      size,
      _counterInk,
    );
    _counterLetter(
      c,
      menu[i].$2,
      Offset(x, strip.top + h * .69),
      size * .86,
      _counterInk,
    );
  }
}

void _counterLetter(
  Canvas c,
  String text,
  Offset center,
  double size,
  Color color,
) {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontSize: size,
        height: 1,
        fontWeight: FontWeight.w900,
        color: color,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(c, center - Offset(tp.width / 2, tp.height / 2));
  tp.dispose();
}

void _counterFront(Canvas c, ShopLayout g, int level) {
  final w = g.size.width, bottom = g.size.height, y = g.counter;
  final (base, shade, trim) = _counterInks[level];
  final area = Rect.fromLTRB(0, y, w, bottom);
  c.drawRect(area, Paint()..color = base);
  c.save();
  c.clipRect(area);
  // Each counter has its own joinery, not just a different coat of paint.
  final pitch = (w / 7).clamp(48.0, 112.0);
  for (var x = -pitch / 2; x < w; x += pitch) {
    switch (level) {
      case 0: // Buckled sheet metal and flaking enamel.
        _pen(c, Offset(x, y), Offset(x + 4, bottom), shade, 3);
        c.drawPath(
          Path()
            ..moveTo(x + 8, y + 36)
            ..lineTo(x + 23, y + 31)
            ..lineTo(x + 17, y + 37)
            ..lineTo(x + 26, y + 36)
            ..lineTo(x + 9, y + 42)
            ..close(),
          Paint()..color = shade,
        );
        c.drawCircle(Offset(x + 8, y + 21), 2, Paint()..color = _counterInk);
      case 1: // Painted sunburst rays on the restored street counter.
        c.drawPath(
          Path()
            ..moveTo(x, y)
            ..lineTo(x + pitch * .19, y)
            ..lineTo(x + pitch * .73, bottom)
            ..lineTo(x + pitch * .38, bottom)
            ..close(),
          Paint()..color = shade,
        );
      case 2: // Two-tone enamel tiles with hand-painted corner rosettes.
        for (var row = 0; y + row * pitch < bottom; row++) {
          final tile = Rect.fromLTWH(x, y + row * pitch, pitch, pitch);
          c.drawRect(tile.deflate(1.2), Paint()..color = base);
          c.drawRect(
            tile.deflate(1.2),
            Paint()
              ..style = PaintingStyle.stroke
              ..color = shade
              ..strokeWidth = 2,
          );
          for (var a = 0; a < 4; a++) {
            final tip =
                tile.center +
                Offset.fromDirection(a * math.pi / 2, pitch * .14);
            c.drawCircle(tip, pitch * .08, Paint()..color = shade);
          }
          c.drawCircle(tile.center, pitch * .047, Paint()..color = trim);
        }
      case 3: // Oak boards: alternating grain and an eye-shaped knot.
        _pen(c, Offset(x, y), Offset(x - 2, bottom), shade, 3);
        final knot = Offset(x + pitch * .55, y + area.height * .54);
        c.drawOval(
          Rect.fromCenter(center: knot, width: pitch * .13, height: pitch * .3),
          Paint()..color = shade,
        );
        c.drawPath(
          Path()
            ..moveTo(knot.dx - 4, bottom)
            ..quadraticBezierTo(knot.dx - 22, knot.dy, knot.dx - 7, y + 17),
          Paint()
            ..style = PaintingStyle.stroke
            ..color = shade
            ..strokeWidth = 1.8,
        );
      case 4: // Brass Art Deco fan etched into midnight-blue lacquer.
        final hub = Offset(x + pitch / 2, bottom);
        for (var i = 0; i < 7; i++) {
          final angle = math.pi * (1.12 + i * .76 / 6);
          _pen(
            c,
            hub,
            hub + Offset.fromDirection(angle, pitch * .8),
            trim,
            1.5,
          );
        }
        c.drawCircle(hub, pitch * .19, Paint()..color = shade);
      case 5: // Repeating pointed niches, inset with gold and jade.
        final arch = Path()
          ..moveTo(x + 5, bottom)
          ..lineTo(x + 5, y + 47)
          ..quadraticBezierTo(x + 12, y + 32, x + pitch / 2, y + 20)
          ..quadraticBezierTo(x + pitch - 12, y + 32, x + pitch - 5, y + 47)
          ..lineTo(x + pitch - 5, bottom)
          ..close();
        c.drawPath(arch, Paint()..color = shade);
        c.drawPath(
          arch,
          Paint()
            ..color = trim
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
    }
  }
  c.restore();
  final edge = Rect.fromLTRB(-3, y - 12, w + 3, y + 11);
  _panel(c, edge, trim, radius: 2);
  _pen(c, Offset(0, y + 6), Offset(w, y + 6), shade, 4);
  _pen(c, Offset(w * .08, y - 8), Offset(w * .43, y - 8), _paper, 2);
}

void _prepStation(Canvas c, ShopLayout g, int ingredients) {
  final y = g.counter - 14;
  // Park the bottles in the left margin, even on a portrait phone.
  final margin = g.skewerZone.left;
  if (margin >= 32) {
    c.save();
    c.translate(margin * .47, y);
    final scale = (margin / 78).clamp(.45, 1.0);
    c.scale(scale);
    _squeezeBottle(c, -13, -.10, const Color(0xFFF1D494));
    _squeezeBottle(c, 13, .065, const Color(0xFFCA5241));
    c.restore();
  }
  final tray = Rect.fromLTRB(
    g.cx - g.rt * 1.2,
    y - 16,
    g.cx + g.rt * 1.2,
    y + 4,
  );
  _panel(c, tray, const Color(0xFF8CA5A4));
  _panel(
    c,
    Rect.fromLTRB(tray.left + 6, tray.top + 3, tray.right - 6, tray.top + 10),
    const Color(0xFF625050),
    weight: 1.5,
  );
  _pen(
    c,
    tray.bottomLeft + const Offset(6, -3),
    tray.bottomCenter + const Offset(-7, -3),
    _paper,
    2,
  );
  if (ingredients == 0) return;
  // Bis zu sechs Schalen je Reihe; ab der siebten Zutat eine zweite Reihe.
  final perRow = math.min(ingredients, _pansPerRow);
  final rows = (ingredients / _pansPerRow).ceil();
  final side = math.min(
    55.0,
    math.min(
      (g.size.width - 22) / perRow,
      (g.size.height - y) * .42 / (1 + (rows - 1) * .72),
    ),
  );
  if (side <= 5) return;
  final rowHeight = side * .8;
  final station = Rect.fromLTWH(
    g.cx - side * perRow / 2,
    y + 37,
    side * perRow,
    rowHeight * rows,
  );
  _panel(c, station.inflate(3), const Color(0xFF819493));
  for (var i = 0; i < ingredients; i++) {
    final row = i ~/ _pansPerRow;
    final inRow = math.min(ingredients - row * _pansPerRow, _pansPerRow);
    // Eine unvollständige hintere Reihe steht mittig.
    final left = g.cx - side * inRow / 2;
    c.save();
    c.translate(left + side * (i % _pansPerRow), station.top + rowHeight * row);
    c.scale(side / 50);
    _foodPan(c, i);
    c.restore();
  }
}

const _pansPerRow = 6;

void _squeezeBottle(Canvas c, double x, double tilt, Color sauce) {
  c.save();
  c.translate(x, 0);
  c.rotate(tilt);
  final shape = Path()
    ..moveTo(-10, -2)
    ..quadraticBezierTo(-12, -23, -8, -39)
    ..lineTo(-4, -43)
    ..lineTo(-1, -54)
    ..lineTo(2, -55)
    ..lineTo(4, -43)
    ..lineTo(9, -40)
    ..quadraticBezierTo(13, -16, 10, -2)
    ..quadraticBezierTo(0, 1, -10, -2)
    ..close();
  c.drawPath(shape, Paint()..color = sauce);
  c.drawPath(
    shape,
    Paint()
      ..color = _counterInk
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2,
  );
  _panel(c, const Rect.fromLTWH(-8, -31, 16, 19), _paper, radius: 3, weight: 1);
  c.drawOval(const Rect.fromLTWH(-4, -26, 8, 9), Paint()..color = sauce);
  _pen(c, const Offset(-5, -42), const Offset(6, -42), _counterInk, 2);
  c.restore();
}

void _foodPan(Canvas c, int kind) {
  const bases = [
    Color(0xFF6A9346), // Salat
    Color(0xFFA54739), // Tomaten
    Color(0xFF53724C), // Gurken
    Color(0xFFEDDBB4), // Knoblauchsauce
    Color(0xFFC64F38), // Scharfe Sauce
    Color(0xFFD5D79D), // Kräutersauce
    Color(0xFFEBDDEB), // Zwiebeln
    Color(0xFF6A2D57), // Rotkohl
    Color(0xFF8FA83C), // Peperoni
    Color(0xFFF4F0E2), // Schafskäse
    Color(0xFF7A1F2E), // Granatapfelsirup
    Color(0xFF8A5A3A), // Grillgemüse
  ];
  kind %= bases.length;
  _panel(c, const Rect.fromLTWH(1, 1, 48, 38), bases[kind], weight: 2);
  c.save();
  c.clipRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(2, 2, 46, 36),
      const Radius.circular(3),
    ),
  );
  final r = math.Random(910 + kind);
  if (kind < 3) {
    for (var j = 0; j < 20; j++) {
      final o = Offset(r.nextDouble() * 50, r.nextDouble() * 40);
      c.save();
      c.translate(o.dx, o.dy);
      c.rotate(r.nextDouble() * math.pi);
      if (kind == 0) {
        c.drawPath(
          Path()
            ..moveTo(-7, 1)
            ..lineTo(-4, -3)
            ..lineTo(-2, -2)
            ..lineTo(1, -5)
            ..lineTo(3, -2)
            ..lineTo(7, -2)
            ..lineTo(5, 2)
            ..lineTo(1, 4)
            ..close(),
          Paint()
            ..color = j.isEven
                ? const Color(0xFFB6CF64)
                : const Color(0xFF85AD53),
        );
      } else {
        c.drawOval(
          const Rect.fromLTWH(-7, -5, 14, 10),
          Paint()
            ..color = kind == 1
                ? const Color(0xFF8C3A30)
                : const Color(0xFF375A44),
        );
        c.drawOval(
          const Rect.fromLTWH(-5.5, -4, 11, 8),
          Paint()
            ..color = kind == 1
                ? const Color(0xFFF27750)
                : const Color(0xFFB6CD76),
        );
        _pen(c, const Offset(-2, 1), const Offset(2, -1), _paper, 1.3);
      }
      c.restore();
    }
  } else if (kind >= 6) {
    _toppingPieces(c, kind, r);
  } else {
    c.drawPath(
      Path()
        ..moveTo(5, 27)
        ..cubicTo(29, 34, 49, 21, 38, 13)
        ..cubicTo(28, 5, 11, 13, 15, 19)
        ..quadraticBezierTo(19, 24, 30, 17),
      Paint()
        ..color = kind == 4 ? const Color(0xFFE89553) : const Color(0xFFBBA777)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.3
        ..strokeCap = StrokeCap.round,
    );
    for (var i = 0; i < 12; i++) {
      final o = Offset(r.nextDouble() * 46 + 2, r.nextDouble() * 34 + 2);
      const flecks = [Color(0xFFCBA976), Color(0xFF963E32), Color(0xFF627549)];
      _pen(c, o, o + const Offset(1.7, -.8), flecks[kind - 3], 1.4);
    }
  }
  c.restore();
}

/// Stücke der Zutaten ab der siebten: Ringe, Streifen, Würfel, Kerne.
void _toppingPieces(Canvas c, int kind, math.Random r) {
  for (var j = 0; j < 18; j++) {
    final o = Offset(r.nextDouble() * 50, r.nextDouble() * 40);
    c.save();
    c.translate(o.dx, o.dy);
    c.rotate(r.nextDouble() * math.pi);
    switch (kind) {
      case 6: // Zwiebelringe
        c.drawOval(
          const Rect.fromLTWH(-6, -4, 12, 8),
          Paint()
            ..color = j.isEven
                ? const Color(0xFFB07BA8)
                : const Color(0xFFF7EEF4)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8,
        );
      case 7: // Rotkohlstreifen
        _pen(
          c,
          const Offset(-7, 0),
          const Offset(7, 1.5),
          j.isEven ? const Color(0xFFA2488A) : const Color(0xFFE6B6D8),
          1.8,
        );
      case 8: // Peperoni
        c.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(-7, -2.5, 14, 5),
            const Radius.circular(2.5),
          ),
          Paint()..color = const Color(0xFFC3D45A),
        );
        _pen(c, const Offset(5, 0), const Offset(8, -1), _counterInk, 1.3);
      case 9: // Schafskäsewürfel
        c.drawRect(
          const Rect.fromLTWH(-3.5, -3.5, 7, 7),
          Paint()..color = const Color(0xFFFFFDF4),
        );
        c.drawRect(
          const Rect.fromLTWH(-3.5, -3.5, 7, 7),
          Paint()
            ..color = const Color(0xFFCFC6AE)
            ..style = PaintingStyle.stroke
            ..strokeWidth = .9,
        );
      case 10: // Granatapfelkerne im Sirup
        c.drawOval(
          const Rect.fromLTWH(-2.6, -3.2, 5.2, 6.4),
          Paint()..color = const Color(0xFFE2344A),
        );
        _pen(c, const Offset(-1, -1.5), const Offset(0, -2), _paper, 1);
      default: // Grillgemüse: Paprika und Zucchini mit Grillstreifen
        c.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(-6, -4, 12, 8),
            const Radius.circular(2),
          ),
          Paint()
            ..color = j % 3 == 0
                ? const Color(0xFFD9452F)
                : j % 3 == 1
                ? const Color(0xFFE9B23C)
                : const Color(0xFF6E9A44),
        );
        _pen(c, const Offset(-3, -4), const Offset(-1, 4), _counterInk, 1.2);
        _pen(c, const Offset(2, -4), const Offset(4, 4), _counterInk, 1.2);
    }
    c.restore();
  }
}
