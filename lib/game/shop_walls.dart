part of 'shop_background.dart';

void _drawShopWall(Canvas c, ShopLayout g, int level, {Rect? bounds}) {
  final wall = bounds ?? Rect.fromLTWH(0, 0, g.size.width, g.counter);
  if (wall.width <= 0 || wall.height <= 0) return;
  // Architecture uses wall-height units. Objects have a separate, uniform
  // scale so a plate stays round even in the narrow strip beside a phone grill.
  final unit = wall.height / 300;
  final w = wall.width / unit;
  final wing = (g.skewerZone.left - wall.left) / unit;
  final stage = level.clamp(0, 5);
  c.save();
  c.translate(wall.left, wall.top);
  c.scale(unit);
  c.clipRect(Rect.fromLTWH(0, 0, w, 300));
  final a = _WallInk(c);
  a.room(w, stage);
  final scale = math.min(wing / 104, 1.23);
  // Hinter dem Grill des Geräts entfällt die linke Wandnische.
  for (final right in [if (!g.withCutter) false, true]) {
    final center = right ? w - wing / 2 : wing / 2;
    c.save();
    c.translate(center - 50 * scale, 175 - 64 * scale);
    c.scale(scale);
    switch (stage) {
      case 0:
        a.repairBay(right);
      case 1:
        a.washBay(right);
      case 2:
        a.potteryBay(right);
      case 3:
        a.bistroBay(right);
      case 4:
        a.listeningBay(right);
      case 5:
        a.palaceBay(right);
    }
    c.restore();
  }
  c.restore();
}

class _WallInk {
  _WallInk(this.c);
  final Canvas c;
  final Paint ink = Paint()..strokeCap = StrokeCap.round;
  Paint dye(int rgb) => ink..color = Color(0xff000000 | rgb);

  void box(
    double x,
    double y,
    double w,
    double h,
    int color, [
    double radius = 0,
  ]) {
    final r = Rect.fromLTWH(x, y, w, h);
    if (radius == 0) {
      c.drawRect(r, dye(color));
    } else {
      c.drawRRect(
        RRect.fromRectAndRadius(r, Radius.circular(radius)),
        dye(color),
      );
    }
  }

  void oval(double x, double y, double rx, double ry, int color) => c.drawOval(
    Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2),
    dye(color),
  );
  void line(double x, double y, double u, double v, int color, double thick) =>
      c.drawLine(Offset(x, y), Offset(u, v), dye(color)..strokeWidth = thick);
  void fill(Path p, int color) => c.drawPath(p, dye(color));
  void shape(List<double> xy, int color) {
    final p = Path()..moveTo(xy[0], xy[1]);
    for (var i = 2; i < xy.length; i += 2) {
      p.lineTo(xy[i], xy[i + 1]);
    }
    fill(p..close(), color);
  }

  void room(double w, int stage) {
    final base = const [
      0xb29c76,
      0xe4edda,
      0xf0e5c9,
      0xf0c996,
      0x38314b,
      0xffdfac,
    ][stage];
    box(0, 0, w, 300, base);
    switch (stage) {
      case 0: // Uneven sheets of hardboard; damp at the foot of each seam.
        for (var x = 7.0; x < w; x += 65) {
          line(x, 0, x + 2, 300, 0x998665, 1.5);
          shape([x, 232, x + 6, 232, x + 4, 253, x + 2, 247, x, 269], 0xa28a63);
          for (final y in [22.0, 91.0, 222.0]) {
            oval(x + 4, y, 1.2, 1.2, 0x766952);
          }
        }
        box(0, 232, w, 5, 0x88765a);
        box(0, 232, w, 1.5, 0xccb58d);
        box(0, 9, w, 11, 0x695c48);
        box(0, 11, w, 3, 0xb19d75);
      case 1: // Cream enamel above mint tongue-and-groove panelling.
        box(0, 202, w, 98, 0x8ab9aa);
        for (var x = 3.0; x < w; x += 17) {
          box(x, 202, 1.2, 98, 0x72a99b);
          box(x + 1.2, 202, 1, 98, 0xb6d5be);
        }
        box(0, 197, w, 7, 0x559182);
        box(0, 196, w, 3, 0xcde4cc);
        box(0, 10, w, 5, 0xa3cbb9);
      case 2: // Staggered hand-set ivory tiles with a cobalt lozenge border.
        for (var row = 0; row < 13; row++) {
          final y = row * 25.0;
          box(0, y, w, 1.2, 0xcabfa9);
          for (var x = row.isOdd ? -21.0 : 0.0; x < w; x += 42) {
            box(x, y, 1.3, 25, 0xcabfa9);
            line(x + 3, y + 3, x + 17, y + 3, 0xfff6df, 1.4);
          }
        }
        box(0, 224, w, 19, 0x365f81);
        box(0, 227, w, 13, 0x94c7bf);
        for (var x = 0.0; x < w; x += 21) {
          shape([x, 233.5, x + 10, 228, x + 20, 233.5, x + 10, 239], 0x427e8c);
        }
      case 3: // Canvas valance over walnut wainscot.
        box(0, 203, w, 97, 0x905637);
        for (var x = 0.0; x < w; x += 45) {
          box(x + 3, 211, 39, 80, 0x79472f, 2);
          box(x + 5, 214, 35, 74, 0xa56540, 2);
        }
        box(0, 201, w, 6, 0x593e30);
        box(0, 200, w, 2, 0xd59660);
        for (var x = 0.0, i = 0; x < w; x += 22, i++) {
          final fabric = i.isEven ? 0xaf4937 : 0xffe1ad;
          box(x, 0, 22, 25, fabric);
          oval(x + 11, 25, 11, 6, fabric);
        }
      case 4: // Acoustic fluting and a stitched oxblood banquette.
        for (var x = 4.0; x < w; x += 12) {
          box(x, 0, 3, 232, 0x44394e);
          box(x + 3, 0, 1, 232, 0x2e293e);
        }
        box(0, 229, w, 71, 0x6f4053);
        box(0, 229, w, 3, 0xca996c);
        for (var x = -34.0; x < w + 34; x += 34) {
          line(x, 236, x + 34, 290, 0x593649, 1.6);
          line(x + 34, 236, x, 290, 0x593649, 1.6);
          oval(x + 17, 263, 2.1, 1.8, 0xb17e75);
        }
      case 5: // Gilded cornice, scalloped plaster and malachite dado.
        box(0, 0, w, 25, 0x215a54);
        for (var x = -12.0; x < w; x += 24) {
          oval(x + 12, 25, 12, 9, 0xca9956);
          oval(x + 12, 24, 10, 7, 0x357065);
        }
        box(0, 19, w, 3, 0xf6cf80);
        box(0, 231, w, 69, 0x35766b);
        for (var x = 0.0; x < w; x += 45) {
          shape([
            x,
            300,
            x + 14,
            274,
            x + 23,
            271,
            x + 37,
            242,
            x + 25,
            274,
            x + 16,
            278,
          ], 0x488677);
        }
        box(0, 228, w, 7, 0xac804b);
        box(0, 228, w, 2, 0xffdf90);
    }
  }

  void repairBay(bool right) {
    if (right) {
      // A split in the plaster exposes three courses of brick.
      shape([
        3,
        78,
        16,
        69,
        20,
        54,
        40,
        57,
        49,
        43,
        64,
        48,
        72,
        40,
        92,
        46,
        88,
        59,
        97,
        67,
        81,
        76,
        78,
        85,
        47,
        84,
        35,
        93,
        24,
        86,
      ], 0x816f58);
      box(25, 62, 26, 8, 0xb37656, 2);
      box(54, 62, 32, 8, 0xb7825f, 2);
      box(40, 51, 28, 8, 0xbb8462, 2);
      box(15, 73, 23, 7, 0xb0795d, 2);
      box(41, 73, 27, 8, 0xa66b50, 2);
      line(64, 48, 73, 31, 0x84745e, 2);
      line(73, 31, 68, 21, 0x84745e, 1.4);
      return;
    }
    box(40, -95, 19, 136, 0x6d6757);
    box(43, -95, 11, 136, 0x99917a);
    for (final y in [-15.0, 17.0]) {
      box(38, y, 23, 5, 0x655e50);
    }
    box(8, 35, 84, 73, 0x82745b, 6);
    box(5, 31, 84, 73, 0x514f45, 6);
    box(8, 34, 78, 67, 0x969480, 4);
    oval(46, 66, 29, 29, 0x57594f);
    for (var i = 0; i < 4; i++) {
      c.save();
      c.translate(46, 66);
      c.rotate(i * math.pi / 2);
      fill(
        Path()
          ..moveTo(0, 0)
          ..quadraticBezierTo(-18, -8, -10, -21)
          ..quadraticBezierTo(7, -27, 10, -18)
          ..quadraticBezierTo(3, -14, 0, 0),
        0xa3a18a,
      );
      c.restore();
    }
    oval(46, 66, 6, 6, 0x625e50);
    for (final x in [13.0, 81.0]) {
      for (final y in [39.0, 95.0]) {
        line(x - 1, y + 1, x + 1, y - 1, 0x534f42, 2);
      }
    }
    shape([9, 86, 17, 87, 14, 114, 12, 101, 10, 102], 0x9c815b);
  }

  void washBay(bool right) {
    if (right) {
      // Fresh towel folded over a chromed rail.
      oval(10, 48, 6, 6, 0x619587);
      oval(90, 48, 6, 6, 0x619587);
      line(10, 48, 90, 48, 0x44776e, 4);
      line(10, 47, 90, 47, 0xe9fff1, 1.6);
      shape([
        24,
        45,
        73,
        45,
        78,
        102,
        65,
        99,
        55,
        103,
        42,
        99,
        30,
        101,
      ], 0x6aa79b);
      shape([24, 45, 69, 45, 66, 96, 55, 99, 42, 95, 22, 98], 0xfff8df);
      for (final y in [83.0, 88.0]) {
        line(24, y, 65, y - 1, 0xe18a61, 2);
      }
      line(37, 49, 34, 78, 0xe2dbc1, 1.5);
    } else {
      // A newly polished kitchen clock, complete with winding knob.
      box(43, 24, 14, 9, 0x577d70, 2);
      oval(51, 66, 38, 39, 0x92b9a6);
      oval(49, 63, 38, 38, 0x427f72);
      oval(49, 63, 33, 33, 0xfffae5);
      for (var i = 0; i < 12; i++) {
        final a = i * math.pi / 6, dx = math.sin(a), dy = math.cos(a);
        line(
          49 + dx * 27,
          63 + dy * 27,
          49 + dx * 30,
          63 + dy * 30,
          0x54897c,
          2,
        );
      }
      line(49, 63, 37, 54, 0x355f57, 4);
      line(49, 63, 62, 45, 0x355f57, 3);
      oval(49, 63, 3, 3, 0xe77e57);
    }
  }

  void potteryBay(bool right) {
    if (!right) {
      // A slip-painted ceramic platter on two brass pegs.
      oval(51, 67, 42, 42, 0xc0b69d);
      oval(49, 64, 42, 42, 0x2c5674);
      oval(49, 64, 38, 38, 0xfbf2d6);
      oval(49, 64, 31, 31, 0x6caaa4);
      oval(49, 64, 28, 28, 0xfff2ce);
      for (var i = 0; i < 8; i++) {
        c.save();
        c.translate(49, 64);
        c.rotate(i * math.pi / 4);
        fill(
          Path()
            ..moveTo(0, -5)
            ..quadraticBezierTo(-11, -14, 0, -24)
            ..quadraticBezierTo(9, -12, 0, -5),
          0x38778b,
        );
        oval(0, -35, 1.6, 1.6, 0xb76a47);
        c.restore();
      }
      oval(49, 64, 5, 5, 0xd38b4e);
      oval(25, 97, 3, 4, 0xb68854);
      oval(72, 97, 3, 4, 0xb68854);
    } else {
      // Glazed water jug with a loop handle and pinched pouring lip.
      oval(73, 67, 19, 23, 0x305875);
      oval(73, 67, 12, 15, 0xefe5cd);
      fill(
        Path()
          ..moveTo(26, 37)
          ..lineTo(20, 29)
          ..lineTo(61, 34)
          ..quadraticBezierTo(54, 48, 65, 56)
          ..cubicTo(88, 76, 72, 103, 59, 107)
          ..lineTo(32, 107)
          ..cubicTo(12, 99, 11, 72, 27, 57)
          ..quadraticBezierTo(35, 47, 26, 37),
        0x35758a,
      );
      shape([19, 28, 62, 32, 60, 38, 24, 34], 0x8bc8bb);
      for (var x = 24.0; x <= 56; x += 11) {
        shape([x, 77, x + 5, 69, x + 10, 77, x + 5, 85], 0xffe5a8);
      }
      line(24, 89, 65, 89, 0x90c6b6, 3);
      box(8, 108, 85, 6, 0x98694c, 2);
    }
  }

  void bistroBay(bool right) {
    if (right) {
      // Three peppers on a knotted drying string.
      line(17, 23, 77, 41, 0x70523a, 2.5);
      for (var i = 0; i < 3; i++) {
        c.save();
        c.translate(24 + i * 23.0, 26 + i * 6.5);
        c.rotate((i - 1) * .17);
        line(0, 0, -2, 12, 0x57673d, 3);
        fill(
          Path()
            ..moveTo(-3, 9)
            ..cubicTo(14, 5, 16, 41, -7, 53)
            ..quadraticBezierTo(0, 37, -6, 27)
            ..quadraticBezierTo(-12, 15, -3, 9),
          i == 1 ? 0xc85c33 : 0xa83e2d,
        );
        shape([-8, 14, -4, 7, 4, 8, 9, 14, 2, 12, -1, 16, -3, 12], 0x566a39);
        line(6, 19, 7, 28, 0xf89e61, 2);
        c.restore();
      }
    } else {
      // Basil in a striped terracotta pot on a bracket shelf.
      for (var i = 0; i < 5; i++) {
        final x = 27 + i * 10.0, y = 26 + (i - 2).abs() * 8.0;
        line(49, 80, x, y, 0x50613a, 2);
        fill(
          Path()
            ..moveTo(x, y + 9)
            ..quadraticBezierTo(x - 15, y + 4, x - 13, y - 9)
            ..quadraticBezierTo(x + 1, y - 8, x, y + 9),
          0x517946,
        );
        fill(
          Path()
            ..moveTo(x, y + 14)
            ..quadraticBezierTo(x + 1, y - 2, x + 14, y - 2)
            ..quadraticBezierTo(x + 14, y + 13, x, y + 14),
          0x769448,
        );
      }
      shape([22, 76, 75, 76, 68, 106, 31, 106], 0xbb6540);
      box(19, 72, 59, 8, 0x984d34, 2);
      line(30, 87, 68, 87, 0xf0be80, 3);
      shape([20, 114, 37, 114, 20, 128], 0x70462f);
      box(7, 106, 84, 8, 0x734b35, 2);
      line(10, 108, 87, 108, 0xba8050, 2);
    }
  }

  void listeningBay(bool right) {
    if (!right) {
      // A framed pressing, with a copper label and etched grooves.
      box(5, 23, 90, 87, 0x221f32, 3);
      box(7, 22, 86, 84, 0xb89270, 2);
      box(10, 25, 80, 78, 0x87586c);
      oval(50, 62, 31, 31, 0x262637);
      for (final r in [21.0, 25.0, 28.0]) {
        c.drawArc(
          Rect.fromCircle(center: const Offset(50, 62), radius: r),
          3.42,
          .97,
          false,
          dye(0x676077)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1,
        );
        ink.style = PaintingStyle.fill;
      }
      oval(50, 62, 10, 10, 0xe4ad77);
      oval(50, 62, 2, 2, 0x33283b);
      box(37, 96, 26, 3, 0xd2a384);
    } else {
      // Stepped brass backplate and a ribbed shell of opaline glass.
      shape([50, 17, 75, 42, 75, 84, 50, 109, 25, 84, 25, 42], 0xbf916e);
      shape([50, 22, 70, 44, 70, 82, 50, 102, 30, 82, 30, 44], 0x514153);
      fill(
        Path()
          ..moveTo(42, 84)
          ..lineTo(13, 49)
          ..quadraticBezierTo(12, 37, 24, 41)
          ..quadraticBezierTo(21, 27, 36, 34)
          ..quadraticBezierTo(40, 17, 50, 30)
          ..quadraticBezierTo(62, 18, 64, 34)
          ..quadraticBezierTo(80, 27, 77, 42)
          ..quadraticBezierTo(93, 37, 87, 51)
          ..lineTo(57, 84)
          ..close(),
        0xffdbad,
      );
      for (final x in [24.0, 36.0, 50.0, 64.0, 77.0]) {
        line(50, 82, x, x == 50 ? 31 : 40, 0xdfb690, 1.8);
      }
      box(40, 80, 20, 6, 0xd5a16e, 2);
      box(44, 86, 12, 7, 0xba835c, 2);
    }
  }

  Path niche(double inset) {
    return Path()
      ..moveTo(4 + inset, 124)
      ..lineTo(4 + inset, 57)
      ..cubicTo(4 + inset, 33, 36, 30, 50, 5 + inset)
      ..cubicTo(65, 30, 96 - inset, 33, 96 - inset, 57)
      ..lineTo(96 - inset, 124)
      ..close();
  }

  void palaceBay(bool right) {
    fill(niche(0), 0x9e7146);
    fill(niche(2), 0xf6c876);
    fill(niche(6), 0x2d655f);
    // A pierced eight-point star high in each pointed recess.
    c.save();
    c.translate(50, 35);
    box(-5, -5, 10, 10, 0xf1ce89);
    c.rotate(math.pi / 4);
    box(-5, -5, 10, 10, 0xf1ce89);
    c.restore();
    if (right) {
      // A lidded copper ewer with a swan-neck spout.
      oval(69, 83, 13, 17, 0xebbc73);
      oval(69, 83, 9, 12, 0x2d655f);
      fill(
        Path()
          ..moveTo(39, 99)
          ..quadraticBezierTo(25, 97, 23, 78)
          ..quadraticBezierTo(21, 68, 15, 65)
          ..lineTo(22, 65)
          ..quadraticBezierTo(27, 66, 30, 77)
          ..quadraticBezierTo(32, 85, 44, 86),
        0xe4ad67,
      );
      fill(
        Path()
          ..moveTo(42, 64)
          ..lineTo(59, 64)
          ..quadraticBezierTo(55, 75, 64, 84)
          ..quadraticBezierTo(78, 103, 54, 110)
          ..lineTo(46, 110)
          ..quadraticBezierTo(26, 104, 35, 87)
          ..quadraticBezierTo(46, 73, 42, 64),
        0xd69a59,
      );
      oval(50, 64, 12, 3, 0xfbd48a);
      oval(50, 61, 8, 4, 0xd9a667);
      oval(50, 56, 2, 3, 0xffda85);
      line(39, 93, 64, 93, 0xffdc98, 2);
      box(39, 109, 22, 4, 0xf0be75, 2);
    } else {
      // Suspended ruby glass lantern with pierced brass caps.
      line(50, 41, 50, 55, 0xe8c782, 1.6);
      oval(50, 57, 3, 4, 0xd8ac65);
      shape([30, 70, 50, 57, 70, 70, 67, 74, 33, 74], 0xeac07d);
      shape([32, 73, 68, 73, 60, 98, 50, 107, 40, 98], 0xb35350);
      shape([41, 74, 59, 74, 55, 97, 50, 103, 45, 97], 0xffb76f);
      shape([47, 74, 53, 74, 52, 94, 49, 97], 0xffe9ad);
      line(32, 73, 68, 73, 0xf8d794, 3);
      line(40, 98, 60, 98, 0xe3b572, 3);
      oval(50, 108, 2.5, 4, 0xf0c176);
    }
    box(2, 118, 96, 7, 0xeab979, 2);
    box(7, 125, 86, 3, 0xb58651);
  }
}
