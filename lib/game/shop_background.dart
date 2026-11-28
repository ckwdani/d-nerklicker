import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import 'game_state.dart';
import 'shop_art.dart';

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
}) {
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
  if (ingredients > 0) _ingredientBar(canvas, g, ingredients, _Lcg(7));
  return recorder.endRecording();
}

/// Kühltheke vorn im Tresen: Edelstahlwanne mit Gastro-Behältern, von oben.
void _ingredientBar(Canvas c, ShopLayout g, int count, _Lcg r) {
  final stage = g.stageBounds;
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
    _fillIngredient(c, i, inner, r);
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
