import 'dart:math' as math;
import 'dart:ui';

import 'package:doenerklicker/game/config.dart';
import 'package:doenerklicker/game/game_state.dart';
import 'package:doenerklicker/game/save_store.dart';
import 'package:flutter_test/flutter_test.dart';

GameState newGame() {
  final g = GameState(random: math.Random(1));
  g.layout = ShopLayout.fromSize(const Size(400, 850));
  return g;
}

/// Zieht eine senkrechte Linie über den Spieß, wie ein Finger.
CutResult swipe(GameState g, double fromFrac, double toFrac, {double x = 0}) {
  final l = g.layout!;
  final h = l.bot - l.top;
  final cx = l.cx + x;
  g.startCut(Offset(cx, l.top + h * fromFrac));
  for (var f = fromFrac; f <= toFrac; f += 0.02) {
    g.moveCut(Offset(cx, l.top + h * f));
  }
  return g.endCut();
}

void main() {
  test('langer Schnitt über gares Fleisch gibt einen Dürüm', () {
    final g = newGame();
    var scored = 0;
    g.onScored = () => scored++;
    expect(swipe(g, 0.05, 0.95), CutResult.scored);
    expect(g.doener, 1);
    expect(g.total, 1);
    expect(scored, 1);
  });

  test('kurzer Schnitt: Länger ziehen', () {
    final g = newGame();
    expect(swipe(g, 0.3, 0.4), CutResult.tooShort);
    expect(g.doener, 0);
    expect(g.floats.last.text, 'Länger ziehen!');
  });

  test('gleiche Stelle direkt nochmal: Zu roh, senkt die Zufriedenheit', () {
    final g = newGame();
    expect(swipe(g, 0.05, 0.95), CutResult.scored);
    final before = g.satisfaction;
    expect(swipe(g, 0.05, 0.95), CutResult.tooRaw);
    // Auch ein roher Schnitt ist ein Dürüm, aber der Kunde ist sauer.
    expect(g.doener, 2);
    expect(g.satisfaction, lessThan(before));
    expect(g.floats.any((f) => f.text == 'Zu roh!'), isTrue);
  });

  test('Schnitt neben dem Spieß zählt nicht', () {
    final g = newGame();
    expect(swipe(g, 0.05, 0.95, x: 190), CutResult.missed);
  });

  test('Aufwärtsbewegung schneidet nicht', () {
    final g = newGame();
    final l = g.layout!;
    g.startCut(Offset(l.cx, l.bot));
    g.moveCut(Offset(l.cx, l.top));
    expect(g.endCut(), CutResult.missed);
  });

  test('roher Bereich ist nach 1 bis 2 Umdrehungen wieder gar', () {
    final g = newGame();
    swipe(g, 0.05, 0.95);
    final turn = tau / g.config.rotSpeed;
    // Nach einer halben Umdrehung ist er noch zu roh.
    for (var t = 0.0; t < turn * 0.5; t += 1 / 60) {
      g.update(1 / 60);
    }
    expect(g.done.reduce(math.min), lessThan(g.config.minDone));
    // Spätestens nach zwei Umdrehungen ist alles wieder durch.
    for (var t = 0.0; t < turn * 1.5; t += 1 / 60) {
      g.update(1 / 60);
    }
    expect(g.done.reduce(math.min), greaterThan(0.99));
  });

  test('Upgrades verändern die Konfiguration', () {
    upgrades.add(
      Upgrade(
        id: 'test',
        name: 'Test',
        cost: 1,
        apply: (c) => c.copyWith(yieldPerCut: c.yieldPerCut + 2),
      ),
    );
    addTearDown(upgrades.clear);
    expect(buildConfig({}).yieldPerCut, 1);
    expect(buildConfig({'test'}).yieldPerCut, 3);
  });

  test('Spielstand übersteht JSON', () {
    final d = SaveData.fromJson(
      const SaveData(
        doener: 5,
        total: 9,
        owned: {'a'},
        money: 12.5,
        satisfaction: 40,
        meatLeft: 0.3,
      ).toJson(),
    );
    expect(d.money, 12.5);
    expect(d.satisfaction, 40);
    expect(d.meatLeft, 0.3);
    expect(d.doener, 5);
    expect(d.total, 9);
    expect(d.owned, {'a'});
  });

  test('Späne sammeln sich in der Schale und werden zum Dürüm', () {
    final g = newGame();
    var arrived = 0;
    g.onFlyerArrived = () => arrived++;
    expect(swipe(g, 0.05, 0.95), CutResult.scored);
    expect(g.shavings, isNotEmpty);
    // Zähler springt noch nicht sofort hoch.
    expect(g.shownDoener, 0);
    // Nach der Wartezeit liegen die Späne in der Schale.
    final collectAt = g.shavings.first.collectAt!;
    while (g.time < collectAt - 0.05) {
      g.update(1 / 60);
    }
    expect(g.shavings.every((s) => s.landed), isTrue);
    expect(g.pile.reduce(math.max), greaterThan(0));
    // Dann werden sie eingesammelt und der Dürüm fliegt zum Zähler.
    for (var t = 0.0; t < 1.2; t += 1 / 60) {
      g.update(1 / 60);
    }
    expect(g.shavings, isEmpty);
    expect(arrived, 1);
    expect(g.shownDoener, 1);
  });

  test(
    'Späne von zu kurzen Schnitten bleiben kurz liegen und verschwinden',
    () {
      final g = newGame();
      swipe(g, 0.3, 0.4);
      expect(g.shavings, isNotEmpty);
      for (var t = 0.0; t < 2.0; t += 1 / 60) {
        g.update(1 / 60);
      }
      expect(g.shavings, isNotEmpty);
      for (var t = 0.0; t < GameState.restDuration + 1; t += 1 / 60) {
        g.update(1 / 60);
      }
      expect(g.shavings, isEmpty);
    },
  );

  test('längere Schnitte machen zufriedener als kurze', () {
    final g = newGame();
    expect(g.satisfactionChange(1, 1), greaterThan(0));
    expect(g.satisfactionChange(0.4, 1), lessThan(g.satisfactionChange(1, 1)));
    expect(g.satisfactionChange(1, 0.1), lessThan(0));
  });

  test('Preis: 3 € bei 0, 7,50 € bei 20, danach weiter steigend', () {
    final g = newGame();
    expect(g.satisfaction, 0);
    expect(g.salePrice(), 3);
    g.satisfaction = 20;
    expect(g.salePrice(), 7.5);
    g.satisfaction = 40;
    expect(g.salePrice(), 12);
  });

  test('Schnitte treiben die Zufriedenheit nur bis zur Anfangsgrenze 20', () {
    final g = newGame();
    for (var i = 0; i < 60; i++) {
      swipe(g, 0.02, 0.98);
      // Spieß nachgaren lassen, damit nicht roh geschnitten wird.
      for (var t = 0.0; t < 15; t += 0.1) {
        g.update(0.1);
      }
    }
    expect(g.satisfaction, closeTo(20, 0.001));
    expect(g.salePrice(), 7.5);
  });

  test('Upgrades heben Grenze und Bonus, der Preis steigt mit', () {
    final g = newGame();
    g.satisfaction = 20;
    g.applyConfig(g.config.copyWith(maxSatisfaction: 30, satisfactionBonus: 3));
    expect(g.effectiveSatisfaction, 23);
    expect(g.salePrice(), 8.18);
  });

  test('Preis kommt nur aus der Zufriedenheit nach dem Schnitt', () {
    final g = newGame();
    g.satisfaction = 50;
    swipe(g, 0.05, 0.95);
    expect(g.flyers.single.price, g.salePrice());
  });

  test('Dürüm wird beim Ankommen verkauft', () {
    final g = newGame();
    expect(swipe(g, 0.05, 0.95), CutResult.scored);
    expect(g.money, 0);
    for (var t = 0.0; t < 4; t += 1 / 60) {
      g.update(1 / 60);
    }
    expect(g.money, greaterThan(0));
  });

  test('Spieß nutzt sich ab, längere Schnitte stärker', () {
    final a = newGame(), b = newGame();
    swipe(a, 0.05, 0.95);
    swipe(b, 0.3, 0.7);
    expect(a.meatLeft, lessThan(1));
    expect(a.meatLeft, lessThan(b.meatLeft));
  });

  test('leerer Spieß schneidet nicht mehr, neuer kostet Geld', () {
    final g = newGame();
    g.meatLeft = 0;
    g.money = 200;
    expect(swipe(g, 0.05, 0.95), CutResult.missed);
    g.buyNewSpit();
    expect(g.meatLeft, 1);
    expect(g.money, 200 - g.config.newSpitCost);
    // Reicht das Geld nicht, geht die Kasse auf 0.
    g.meatLeft = 0;
    g.money = 10;
    g.buyNewSpit();
    expect(g.money, 0);
    expect(g.meatLeft, 1);
  });

  test('Euro-Format', () {
    expect(formatEuro(1234.5), '1.234,50 €');
    expect(formatEuro(0), '0,00 €');
  });
}
