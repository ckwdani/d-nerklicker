import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../strings/shop.dart';
import 'config.dart';
import 'game_state.dart';

part 'shop_walls.dart';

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

/// Static artwork; the screen only records it again on resize or upgrade.
ui.Picture buildShopBackground(
  ShopLayout g, {
  int ingredients = 0,
  int renovation = 0,
}) {
  final recorder = ui.PictureRecorder();
  final c = Canvas(recorder)..clipRect(Offset.zero & g.size);
  final level = renovation.clamp(0, _counterInks.length - 1);
  _drawShopWall(c, g, level);
  if (g.withCutter) _backGrill(c, g.backSpit);
  _grillCase(c, g);
  _menuStrip(c, g, level);
  _counterFront(c, g, level);
  _prepStation(c, g, ingredients.clamp(0, ingredientNames.length));
  return recorder.endRecording();
}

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
