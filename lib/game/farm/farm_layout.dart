import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Lage der Farm-Teile in der Szene: oben die Behausungen, darunter das
/// Gehege, links direkt daran das Döner-Tor, aus dessen Boden eine Rutsche
/// nach unten auf die Ablage mit den fertigen Spießen führt.
class FarmLayout {
  FarmLayout(this.size) {
    final w = size.width, h = size.height;
    gateWidth = (w * 0.24).clamp(64.0, 124.0);
    housings = Rect.fromLTWH(0, 0, w, h * 0.32);
    final penTop = h * 0.37, penBottom = h * 0.72;
    gate = Rect.fromLTRB(2, penTop - h * 0.09, 2 + gateWidth, penBottom);
    pen = Rect.fromLTRB(gate.right - 3, penTop, w - 3, penBottom);
    spitHeight = (h * 0.15).clamp(30.0, 56.0);
    trayTop = h - 12;
    chute = Rect.fromLTRB(
      gate.center.dx - gateWidth * 0.14,
      gate.bottom - 4,
      gate.center.dx + gateWidth * 0.14,
      trayTop,
    );
    tray = Rect.fromLTRB(
      chute.left - 6,
      trayTop,
      math.min(w - 3, chute.right + 16 + 7 * spitSpacing),
      trayTop + 9,
    );
    yard = Rect.fromLTRB(
      -6,
      housings.top + housings.height * 0.55,
      w + 6,
      h + 4,
    );
  }

  final Size size;
  late final double gateWidth;
  late final Rect housings, gate, pen, chute, tray, yard;
  late final double spitHeight, trayTop;

  /// Innenfläche des Geheges, in der die Tiere laufen.
  Rect get penInner => pen.deflate(math.min(10, pen.height * 0.08));

  /// Die Tür des Tors: in der rechten Torwand, auf halber Gehegehöhe.
  Offset get door => Offset(gate.right, pen.center.dy);

  /// Abstand der Spieße auf der Ablage.
  double get spitSpacing => (spitHeight * 0.78).clamp(24.0, 42.0);

  /// Fußpunkt des Spießes auf Platz [slot] der Ablage.
  Offset slot(int slot) =>
      Offset(chute.right + spitSpacing * 0.75 + slot * spitSpacing, trayTop);

  /// Fußpunkt eines Spießes [age] Sekunden nach dem Herausfallen: erst die
  /// Rutsche hinunter, dann mit einem Hüpfer auf seinen Platz.
  Offset spitPosition(int i, double age) {
    final start = Offset(chute.center.dx, chute.top + spitHeight * 0.4);
    final bottom = Offset(chute.center.dx, trayTop);
    const fall = 0.35, slide = 0.35;
    if (age < fall) {
      final t = Curves.easeIn.transform(age / fall);
      return Offset.lerp(start, bottom, t)!;
    }
    final target = slot(i);
    final k = ((age - fall) / slide).clamp(0.0, 1.0);
    final e = Curves.easeOutCubic.transform(k);
    final hop = math.sin(k * math.pi) * spitHeight * 0.3;
    return Offset(bottom.dx + (target.dx - bottom.dx) * e, target.dy - hop);
  }
}
