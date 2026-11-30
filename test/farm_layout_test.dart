import 'package:doenerklicker/game/farm/farm_layout.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final size in const [
    Size(470, 330),
    Size(318, 400),
    Size(777.7, 512.3),
  ]) {
    test('Farm-Teile schließen bündig aneinander an bei $size', () {
      final l = FarmLayout(size);
      // Tor, Stall und Gehege teilen sich Kanten.
      expect(l.stable.left, l.gate.right);
      expect(l.pen.left, l.gate.right);
      expect(l.stable.bottom, l.pen.top);
      expect(l.stable.top, l.gate.top);
      expect(l.pen.bottom, l.gate.bottom);
      expect(l.stable.right, l.pen.right);
      expect(l.chute.top, l.gate.bottom);
      expect(l.chute.center.dx, closeTo(l.gate.center.dx, 1));
      // Das Farmhaus ist das größte Motiv.
      final houseArea = l.house.width * l.house.height;
      for (final r in [l.stable, l.pen, l.gate]) {
        expect(houseArea, greaterThan(r.width * r.height));
      }
      // Alle Kanten auf ganzen Pixeln, damit die Konturen scharf sind.
      for (final r in [l.house, l.stable, l.pen, l.gate, l.chute, l.tray]) {
        for (final v in [r.left, r.top, r.right, r.bottom]) {
          expect(v, v.roundToDouble(), reason: '$r');
        }
      }
      // Spieße passen zwischen Zaun und Ablage.
      expect(l.trayTop - l.spitHeight, greaterThanOrEqualTo(l.pen.bottom));
    });
  }
}
