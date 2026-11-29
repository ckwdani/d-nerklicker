import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Lage der Farm-Teile in der Szene, von oben nach unten:
///
/// * [house]: das Farmhaus, das größte Motiv, mittig im Vordergrund.
/// * [stable]: der Stall mit einer Box je Behausung. Er steht direkt auf
///   dem Gehege, seine Türen öffnen sich hinein.
/// * [pen]: das Gehege mit den Tieren.
/// * [gate]: das Döner-Tor links neben Stall und Gehege, so hoch wie beide
///   zusammen. Seine rechte Wand ist die linke Gehegewand.
/// * [chute] und [tray]: die Rutsche unter dem Tor und die Ablage für die
///   fertigen Spieße.
///
/// Alle Kanten liegen auf ganzen Pixeln, damit die Konturen scharf sind.
class FarmLayout {
  FarmLayout(this.size) {
    final w = size.width.floorToDouble(), h = size.height.floorToDouble();
    double px(double v) => v.roundToDouble();
    gateWidth = px((w * 0.22).clamp(64.0, 118.0));
    const side = 6.0;
    final houseBottom = px(h * 0.53);
    final stableTop = px(h * 0.555);
    final penTop = px(h * 0.665);
    final penBottom = px(h * 0.87);
    house = Rect.fromLTRB(side, 0, w - side, houseBottom);
    gate = Rect.fromLTRB(side, stableTop, side + gateWidth, penBottom);
    stable = Rect.fromLTRB(gate.right, stableTop, w - side, penTop);
    pen = Rect.fromLTRB(gate.right, penTop, w - side, penBottom);
    trayTop = px(h - 10);
    // Spieße passen genau zwischen Zaun und Ablage.
    spitHeight = px((trayTop - penBottom - 10).clamp(22.0, 44.0));
    final chuteW = px(gateWidth * 0.28);
    final chuteLeft = px(gate.center.dx - chuteW / 2);
    chute = Rect.fromLTRB(chuteLeft, penBottom, chuteLeft + chuteW, trayTop);
    tray = Rect.fromLTRB(
      chute.left - 6,
      trayTop,
      px(math.min(w - side, slot(6).dx + spitSpacing * 0.6)),
      trayTop + 8,
    );
  }

  final Size size;
  late final double gateWidth;
  late final Rect house, stable, pen, gate, chute, tray;
  late final double spitHeight, trayTop;

  /// Innenfläche des Geheges, in der die Tiere laufen.
  Rect get penInner =>
      Rect.fromLTRB(pen.left + 4, pen.top + 4, pen.right - 8, pen.bottom - 8);

  /// Die Tür des Tors: in der rechten Torwand, auf halber Gehegehöhe.
  Offset get door => Offset(gate.right, pen.center.dy.roundToDouble());

  /// Abstand der Spieße auf der Ablage.
  double get spitSpacing => (spitHeight * 0.8).clamp(24.0, 40.0);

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
