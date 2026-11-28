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
    expect(g.euros, 3);
    expect(g.shownEuros, 0);
    expect(g.floats.last.text, '+3 €');
  });

  test('kurzer Schnitt: Länger ziehen', () {
    final g = newGame();
    expect(swipe(g, 0.3, 0.4), CutResult.tooShort);
    expect(g.doener, 0);
    expect(g.floats.last.text, 'Länger ziehen!');
  });

  test('gleiche Stelle direkt nochmal: Zu roh', () {
    final g = newGame();
    expect(swipe(g, 0.05, 0.95), CutResult.scored);
    expect(swipe(g, 0.05, 0.95), CutResult.tooRaw);
    expect(g.doener, 1);
    expect(g.floats.last.text, 'Zu roh!');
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

  test('browning is exactly one tenth of the previous rate', () {
    final slow = newGame();
    final previous = GameState(config: baseConfig.copyWith(cookRate: 0.2));
    slow.done.fillRange(0, slow.done.length, 0);
    previous.done.fillRange(0, previous.done.length, 0);
    slow.cook(1);
    previous.cook(1);
    expect(baseConfig.cookRate, 0.02);
    for (var i = 0; i < slow.done.length; i++) {
      expect(slow.done[i], closeTo(previous.done[i] / 10, 1e-8));
    }
  });

  test('raw meat stays raw after two turns and eventually browns', () {
    final g = newGame();
    swipe(g, 0.05, 0.95);
    final turn = tau / g.config.rotSpeed;
    for (var t = 0.0; t < turn * 2; t += 1 / 60) {
      g.update(1 / 60);
    }
    expect(g.done.reduce(math.min), lessThan(g.config.minDone));
    for (var t = 0.0; t < turn * 9; t += 1 / 60) {
      g.update(1 / 60);
    }
    expect(g.done.reduce(math.min), greaterThan(0.99));
  });

  test('raw meat cannot qualify through an average with browned meat', () {
    final g = newGame();
    for (var i = 0; i < g.done.length; i++) {
      g.done[i] = i % g.rows < 10 ? 1 : g.config.minDone - 0.01;
    }
    expect(swipe(g, 0.05, 0.95), CutResult.tooRaw);
    expect(g.doener, 0);
    expect(g.euros, 0);
    expect(g.flyers, isEmpty);
    expect(g.shavings.every((sh) => sh.collectAt == null), isTrue);
  });

  test('only brown shavings are collected from a mixed cut', () {
    final g = newGame();
    for (var i = 0; i < g.done.length; i++) {
      // Alternate columns so each knife-width sample contains both kinds.
      g.done[i] = (i ~/ g.rows).isEven ? 1 : 0;
    }
    expect(swipe(g, 0.05, 0.95), CutResult.scored);
    final brown = g.shavings.where((sh) => sh.cooked);
    final raw = g.shavings.where((sh) => !sh.cooked);
    expect(brown, isNotEmpty);
    expect(raw, isNotEmpty);
    expect(brown.every((sh) => sh.collectAt != null), isTrue);
    expect(raw.every((sh) => sh.collectAt == null), isTrue);
    expect(g.euros, 3);
  });

  test(
    'stored kebab totals retain their value in euros and reset clears it',
    () {
      final g = GameState(doener: 5, total: 9);
      expect(g.euros, 15);
      expect(g.shownEuros, 15);
      g.reset();
      expect(g.euros, 0);
      expect(g.shownEuros, 0);
    },
  );

  test('each kebab in an upgraded yield earns three euros', () {
    final g = newGame()..applyConfig(baseConfig.copyWith(yieldPerCut: 3));
    expect(swipe(g, 0.05, 0.95), CutResult.scored);
    expect(g.doener, 3);
    expect(g.euros, 9);
    expect(g.floats.last.text, '+9 €');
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
      const SaveData(doener: 5, total: 9, owned: {'a'}).toJson(),
    );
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
    expect(g.shownEuros, 3);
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
}
