import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Pixel-aligned shared geometry for the comic farm and its tap targets.
class FarmLayout {
  FarmLayout(this.size) {
    final w = size.width.floorToDouble();
    final h = size.height.floorToDouble();
    double px(double v) => v.roundToDouble();
    const side = 6.0;
    final gateWidth = px((w * 0.22).clamp(64.0, 118.0));
    final stableTop = px(h * 0.555);
    final penTop = px(h * 0.665);
    final penBottom = px(h * 0.87);
    house = Rect.fromLTRB(side, 0, w - side, px(h * 0.53));
    gate = Rect.fromLTRB(side, stableTop, side + gateWidth, penBottom);
    stable = Rect.fromLTRB(gate.right, stableTop, w - side, penTop);
    pen = Rect.fromLTRB(gate.right, penTop, w - side, penBottom);
    trayTop = px(h - 10);
    spitHeight = px((trayTop - penBottom - 10).clamp(22.0, 44.0));
    final chuteWidth = px(gateWidth * 0.28);
    final chuteLeft = px(gate.center.dx - chuteWidth / 2);
    chute = Rect.fromLTRB(
      chuteLeft,
      penBottom,
      chuteLeft + chuteWidth,
      trayTop,
    );
    tray = Rect.fromLTRB(
      chute.left - 6,
      trayTop,
      px(math.min(w - side, slot(6).dx + spitSpacing * 0.6)),
      trayTop + 8,
    );
  }

  final Size size;
  late final Rect house, stable, pen, gate, chute, tray;
  late final double spitHeight, trayTop;

  Rect get penInner =>
      Rect.fromLTRB(pen.left + 4, pen.top + 4, pen.right - 8, pen.bottom - 8);

  Offset get door => Offset(gate.right, pen.center.dy.roundToDouble());

  double get spitSpacing => (spitHeight * 0.8).clamp(24.0, 40.0);

  Offset slot(int index) =>
      Offset(chute.right + spitSpacing * 0.75 + index * spitSpacing, trayTop);

  Offset spitPosition(int index, double age) {
    final start = Offset(chute.center.dx, chute.top + spitHeight * 0.4);
    final bottom = Offset(chute.center.dx, trayTop);
    if (age < 0.35) {
      return Offset.lerp(
        start,
        bottom,
        Curves.easeIn.transform((age / 0.35).clamp(0.0, 1.0)),
      )!;
    }
    final target = slot(index);
    final k = ((age - 0.35) / 0.35).clamp(0.0, 1.0);
    final eased = Curves.easeOutCubic.transform(k);
    return Offset(
      bottom.dx + (target.dx - bottom.dx) * eased,
      target.dy - math.sin(k * math.pi) * spitHeight * 0.3,
    );
  }
}
