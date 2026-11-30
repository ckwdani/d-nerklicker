import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:doenerklicker/game/config.dart';
import 'package:doenerklicker/game/config/herd_config.dart';
import 'package:doenerklicker/game/game_state.dart';
import 'package:doenerklicker/game/save_store.dart';
import 'package:flutter_test/flutter_test.dart';

/// Herde ohne Liebe: keine zufälligen Geburten in Tests, die Spieße zählen.
const noLove = HerdConfig(loveChance: 0);

class CountingRandom implements math.Random {
  int calls = 0;

  @override
  bool nextBool() {
    calls++;
    return false;
  }

  @override
  double nextDouble() {
    calls++;
    return 0;
  }

  @override
  int nextInt(int max) {
    calls++;
    return 0;
  }
}

GameState newGame({int gateSpits = 0, HerdConfig herd = herdConfig}) {
  final g = GameState(
    random: math.Random(1),
    gateSpits: gateSpits,
    herdConfig: herd,
  );
  g.layout = ShopLayout.fromSize(const Size(400, 850));
  return g;
}

/// Zieht eine senkrechte Linie über den Spieß, wie ein Finger.
CutResult swipe(
  GameState g,
  double fromFrac,
  double toFrac, {
  double x = 0,
  double step = 0.02,
}) {
  final l = g.layout!;
  final h = l.bot - l.top;
  final cx = l.cx + x;
  g.startCut(Offset(cx, l.top + h * fromFrac));
  for (var f = fromFrac; step > 0 ? f <= toFrac : f >= toFrac; f += step) {
    g.moveCut(Offset(cx, l.top + h * f));
  }
  return g.endCut();
}

void main() {
  group('no light flicker', () {
    test('idle updates never sample cosmetic RNG at any renovation', () {
      for (
        var renovation = 0;
        renovation < renovationNames.length;
        renovation++
      ) {
        for (final reduced in [false, true]) {
          final random = CountingRandom();
          final g = GameState(
            config: baseConfig.copyWith(renovation: renovation),
            random: random,
          )..layout = ShopLayout.fromSize(const Size(400, 850));
          random.calls = 0;
          for (var frame = 0; frame < 600; frame++) {
            g.update(1 / 60, reduceMotion: reduced);
          }
          expect(random.calls, 0);
          expect(g.time, closeTo(10, 1e-9));
          expect(g.doener, 0);
          expect(g.meatLeft, 1);
        }
      }
    });

    test('robot updates sample only one gameplay roll per stroke', () {
      for (final reduced in [false, true]) {
        final random = CountingRandom();
        final g = GameState(
          config: baseConfig.copyWith(
            cutterOwned: true,
            rotSpeed: 0,
            cookRate: 0,
            wearPerFullCut: 0,
          ),
          random: random,
        )..layout = ShopLayout.fromSize(const Size(400, 850));
        final outcomes = <PortionOutcome>[];
        g.onPortionOutcome = outcomes.add;
        random.calls = 0;
        for (var frame = 0; frame < 480; frame++) {
          g.update(1 / 60, reduceMotion: reduced);
        }
        expect(random.calls, 2);
        expect(g.doener, 2);
        expect(outcomes, [PortionOutcome.extra, PortionOutcome.raw]);
      }
    });

    test('state and shared painter contain no flicker logic', () {
      for (final path in [
        'lib/game/game_state.dart',
        'lib/game/game_painter.dart',
      ]) {
        expect(
          File(path).readAsStringSync().toLowerCase(),
          isNot(contains('flicker')),
          reason: path,
        );
      }
    });
  });

  group('portion outcomes', () {
    test(
      'automatic cutter reports every produced portion but not empty misses',
      () {
        final g = newGame();
        final outcomes = <PortionOutcome>[];
        g.onPortionOutcome = outcomes.add;
        expect(g.autoCut(rawRoll: 1), CutResult.scored);
        g.done.fillRange(0, g.done.length, 1);
        expect(g.autoCut(rawRoll: 1), CutResult.scored);
        g.done.fillRange(0, g.done.length, 1);
        expect(g.autoCut(rawRoll: 1), CutResult.scored);
        g.done.fillRange(0, g.done.length, 0);
        expect(g.autoCut(rawRoll: 0), CutResult.tooRaw);
        g.meatLeft = 0;
        expect(g.autoCut(rawRoll: 1), CutResult.missed);
        expect(outcomes, [
          PortionOutcome.extra,
          PortionOutcome.extra,
          PortionOutcome.extra,
          PortionOutcome.raw,
        ]);
      },
    );

    test('fresh is emitted once on finalization, not crisp contact', () {
      final g = newGame();
      final outcomes = <PortionOutcome>[];
      g.onPortionOutcome = outcomes.add;
      final l = g.layout!;
      final h = l.bot - l.top;
      g.startCut(Offset(l.cx, l.top + h * 0.1));
      g.moveCut(Offset(l.cx, l.top + h * 0.7));
      expect(g.shavingContact, ShavingContact.crisp);
      expect(outcomes, isEmpty);
      expect(g.endCut(), CutResult.scored);
      expect(outcomes, [PortionOutcome.fresh]);
      expect(g.doener, 1);
      expect(g.floats.any((f) => f.text == 'Viel Fleisch!'), isFalse);
      expect(g.endCut(), CutResult.missed);
      g.update(8);
      expect(outcomes, [PortionOutcome.fresh]);
    });

    test(
      'extra follows the large-portion rule, once even with extra yield',
      () {
        final g = newGame()..applyConfig(baseConfig.copyWith(yieldPerCut: 3));
        final outcomes = <PortionOutcome>[];
        g.onPortionOutcome = outcomes.add;
        expect(swipe(g, 0.05, 0.95), CutResult.scored);
        expect(g.doener, 3);
        expect(g.floats.any((f) => f.text == 'Viel Fleisch!'), isTrue);
        expect(outcomes, [PortionOutcome.extra]);
      },
    );

    test('raw is emitted only when the raw penalty is finalized', () {
      final g = newGame()..satisfaction = 10;
      g.done.fillRange(0, g.done.length, 0);
      final outcomes = <PortionOutcome>[];
      g.onPortionOutcome = outcomes.add;
      final l = g.layout!;
      g.startCut(Offset(l.cx, l.top));
      g.moveCut(Offset(l.cx, l.bot));
      expect(g.shavingContact, ShavingContact.raw);
      expect(outcomes, isEmpty);
      expect(g.endCut(), CutResult.tooRaw);
      expect(g.satisfaction, lessThan(10));
      expect(g.doener, 0);
      expect(outcomes, [PortionOutcome.raw]);
      expect(g.endCut(), CutResult.missed);
      expect(outcomes, [PortionOutcome.raw]);
    });

    test('raw penalty still emits when satisfaction is clamped at zero', () {
      final g = newGame();
      g.done.fillRange(0, g.done.length, 0);
      final outcomes = <PortionOutcome>[];
      g.onPortionOutcome = outcomes.add;
      expect(swipe(g, 0.05, 0.95), CutResult.tooRaw);
      expect(g.satisfaction, 0);
      expect(outcomes, [PortionOutcome.raw]);
    });

    test('mixed meat uses scored portion rather than raw contact', () {
      final g = newGame();
      for (var i = 0; i < g.done.length; i++) {
        g.done[i] = (i ~/ g.rows).isEven ? 1 : 0;
      }
      final outcomes = <PortionOutcome>[];
      g.onPortionOutcome = outcomes.add;
      expect(swipe(g, 0.05, 0.95), CutResult.scored);
      expect(g.shavings.any((s) => !s.cooked), isTrue);
      expect(outcomes, [PortionOutcome.fresh]);
    });

    test('misses and too-short cuts, including raw ones, emit nothing', () {
      final g = newGame();
      final outcomes = <PortionOutcome>[];
      g.onPortionOutcome = outcomes.add;
      expect(g.endCut(), CutResult.missed);
      expect(swipe(g, 0.05, 0.95, x: 190), CutResult.missed);
      expect(swipe(g, 0.95, 0.05, step: -0.02), CutResult.missed);
      expect(swipe(g, 0.3, 0.4), CutResult.tooShort);
      g.done.fillRange(0, g.done.length, 0);
      expect(swipe(g, 0.3, 0.4), CutResult.tooShort);
      g.meatLeft = 0;
      expect(swipe(g, 0.05, 0.95), CutResult.missed);
      expect(outcomes, isEmpty);
    });

    test('reset cancels pending outcome and retains callback for new cuts', () {
      final g = newGame();
      final outcomes = <PortionOutcome>[];
      g.onPortionOutcome = outcomes.add;
      final l = g.layout!;
      g.startCut(Offset(l.cx, l.top));
      g.moveCut(Offset(l.cx, l.bot));
      g.reset();
      expect(g.endCut(), CutResult.missed);
      g.update(8);
      expect(outcomes, isEmpty);
      expect(swipe(g, 0.05, 0.95), CutResult.scored);
      expect(outcomes, [PortionOutcome.extra]);
    });

    test('direction reversal emits the finalized stroke outcome once', () {
      final g = newGame();
      final outcomes = <PortionOutcome>[];
      g.onPortionOutcome = outcomes.add;
      final l = g.layout!;
      g.startCut(Offset(l.cx, l.top));
      g.moveCut(Offset(l.cx, l.bot));
      expect(outcomes, isEmpty);
      g.moveCut(Offset(l.cx, l.top));
      expect(outcomes, [PortionOutcome.extra]);
      expect(g.endCut(), CutResult.missed);
      expect(outcomes, [PortionOutcome.extra]);
    });
  });

  test('Spieß bleibt bei sofortigem Verbrauch mindestens 500 ms sichtbar', () {
    final g = newGame()..applyConfig(baseConfig.copyWith(wearPerFullCut: 10));
    expect(swipe(g, 0.05, 0.95), CutResult.scored);
    expect(g.spitEmpty, isTrue);
    expect(g.shownMeatScale, 1);
    g.update(0.499);
    expect(g.shownMeatScale, greaterThan(0));
    expect(g.shownMeatScale, lessThan(1));
    expect(swipe(g, 0.05, 0.95), CutResult.missed);
    g.update(0.002);
    expect(g.shownMeatScale, 0);
  });

  test('Schneller Nachkauf startet keine Warteschlange sichtbarer Spieße', () {
    final g = newGame()..spits = 8;
    for (var i = 0; i < 8; i++) {
      g.meatLeft = 0;
      expect(g.useStoredSpit(), isTrue);
      expect(g.meatLeft, 1);
      g.update(0.05);
    }
    expect(g.spits, 0);
    expect(g.shownMeatScale, closeTo(0.44, 1e-9));
    g.update(0.101);
    expect(g.shownMeatScale, 1);
    g.update(0.25);
    expect(g.shownMeatScale, 1);
  });

  test('Laden und Neustart setzen den sichtbaren Füllstand korrekt', () {
    final g = GameState(meatLeft: 0.25);
    expect(g.shownMeatScale, g.meatScale);
    g.meatLeft = 0;
    g.update(0.25);
    expect(g.shownMeatScale, greaterThan(0));
    g.buyNewSpit();
    expect(g.meatLeft, 1);
    expect(g.shownMeatScale, lessThan(1));
    g.reset();
    g.update(0.25);
    expect(g.shownMeatScale, 1);
    expect(GameState(meatLeft: 0).shownMeatScale, 0);
  });

  test('langer Schnitt über gares Fleisch gibt einen Dürüm', () {
    final g = newGame();
    var scored = 0;
    g.onScored = () => scored++;
    expect(swipe(g, 0.05, 0.95), CutResult.scored);
    expect(g.doener, 1);
    expect(g.total, 1);
    expect(scored, 1);
    expect(g.money, 0);
    expect(g.stock, 0);
    expect(g.shownDoener, 0);
    expect(g.satisfaction, greaterThan(0));
    expect(g.floats.last.text, '+1 Dürüm');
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
    expect(g.doener, 1);
    expect(g.total, 1);
    expect(g.flyers, hasLength(1));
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

  test('browning scales linearly with the configured cook rate', () {
    final slow = newGame();
    final previous = GameState(config: baseConfig.copyWith(cookRate: 0.2));
    slow.done.fillRange(0, slow.done.length, 0);
    previous.done.fillRange(0, previous.done.length, 0);
    slow.cook(1);
    previous.cook(1);
    expect(baseConfig.cookRate, 0.08);
    for (var i = 0; i < slow.done.length; i++) {
      expect(slow.done[i], closeTo(previous.done[i] * 0.08 / 0.2, 1e-8));
    }
  });

  test('raw meat stays raw after one turn and eventually browns', () {
    final g = newGame();
    swipe(g, 0.05, 0.95);
    final turn = tau / g.config.rotSpeed;
    for (var t = 0.0; t < turn; t += 1 / 60) {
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
    expect(g.money, 0);
    expect(g.flyers, isEmpty);
    expect(g.shavings.every((sh) => sh.collectAt == null), isTrue);
  });

  test(
    'raw-only cuts wear meat and penalize satisfaction without production',
    () {
      final g = newGame();
      g.done.fillRange(0, g.done.length, 0);
      g.satisfaction = 10;
      var changed = 0, scored = 0, sold = 0;
      g.onChanged = () => changed++;
      g.onScored = () => scored++;
      g.onSold = () => sold++;
      expect(swipe(g, 0.05, 0.95), CutResult.tooRaw);
      expect(g.satisfaction, lessThan(10));
      expect(g.meatLeft, lessThan(1));
      expect(g.doener, 0);
      expect(g.total, 0);
      expect(g.flyers, isEmpty);
      expect(g.shavings, isNotEmpty);
      expect(g.shavings.every((s) => !s.cooked && s.collectAt == null), isTrue);
      for (var t = 0.0; t < 8; t += 1 / 60) {
        g.update(1 / 60);
      }
      expect(g.stock, 0);
      expect(g.money, 0);
      expect(scored, 0);
      expect(sold, 0);
      expect(changed, 1);
    },
  );

  test('tooRaw penalty applies even when average meat is browned', () {
    final g = newGame()..applyConfig(baseConfig.copyWith(satisfactionGain: 10));
    g.satisfaction = 10;
    for (var i = 0; i < g.done.length; i++) {
      g.done[i] = i % g.rows < 10 ? 1 : g.config.minDone - 0.01;
    }
    expect(swipe(g, 0.05, 0.95), CutResult.tooRaw);
    expect(g.satisfaction, lessThan(10));
  });

  test('reset cancels an active cut and pending production', () {
    final g = newGame();
    expect(swipe(g, 0.05, 0.95), CutResult.scored);
    final l = g.layout!;
    g.startCut(Offset(l.cx, l.top));
    g.moveCut(Offset(l.cx, l.bot));
    g.reset();
    expect(g.endCut(), CutResult.missed);
    expect(g.trail, isEmpty);
    for (var t = 0.0; t < 8; t += 1 / 60) {
      g.update(1 / 60);
    }
    expect(g.doener, 0);
    expect(g.stock, 0);
    expect(g.money, 0);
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
    expect(g.doener, 1);
    expect(g.money, 0);
  });

  test(
    'reset clears money and unsold stock without valuing production totals',
    () {
      final g = GameState(doener: 5, total: 9, money: 12.5, stock: 2);
      g.saleProgress = 1;
      expect(g.money, 12.5);
      expect(g.shownDoener, 5);
      g.reset();
      expect(g.money, 0);
      expect(g.stock, 0);
      expect(g.saleProgress, 0);
      expect(g.shownDoener, 0);
    },
  );

  test('upgraded yield produces stock before customers pay for each kebab', () {
    final g = newGame()..applyConfig(baseConfig.copyWith(yieldPerCut: 3));
    expect(swipe(g, 0.05, 0.95), CutResult.scored);
    expect(g.doener, 3);
    expect(g.money, 0);
    expect(g.floats.last.text, '+3 Dürüm');
    while (g.flyers.isNotEmpty) {
      g.update(1 / 60);
    }
    expect(g.stock, 3);
    expect(g.money, 0);
    final price = g.salePrice();
    var sold = 0;
    g.onSold = () => sold++;
    while (g.stock > 0) {
      g.update(1 / 60);
    }
    expect(sold, 3);
    expect(g.money, closeTo(price * 3, 1e-9));
  });

  test('rapid sales share float slots without skipping payments', () {
    final g = newGame()
      ..applyConfig(baseConfig.copyWith(saleInterval: 0.05))
      ..stock = 4;
    final saleFloats = g.floats.where((f) => f.isSale);
    var sold = 0;
    g.onSold = () => sold++;

    expect(swipe(g, 0.3, 0.4), CutResult.tooShort);
    for (var i = 0; i < 4; i++) {
      g.update(0.1);
      expect(saleFloats, hasLength(math.min(i + 1, 2)));
      expect(g.floats.length, lessThanOrEqualTo(3));
    }
    expect(g.floats.where((f) => !f.isSale), hasLength(1));
    expect(g.stock, 0);
    expect(g.money, closeTo(g.salePrice() * 4, 1e-9));
    expect(sold, 4);

    g.update(1.1);
    expect(g.floats, isEmpty);
    g.update(0.1);
    expect(g.floats, isEmpty);
    g.stock = 1;
    g.update(0.1);
    expect(saleFloats, hasLength(1));
  });

  test('full float slots still show new cut and buyer feedback', () {
    final g = newGame()
      ..applyConfig(baseConfig.copyWith(saleInterval: 0.05, autoRestock: true))
      ..stock = 3;
    for (var i = 0; i < 3; i++) {
      g.update(0.1);
    }
    expect(g.floats.where((f) => f.isSale), hasLength(3));

    expect(swipe(g, 0.05, 0.95), CutResult.scored);
    expect(g.floats, hasLength(3));
    expect(g.floats.last.text, '+1 Dürüm');
    expect(g.autoCut(rawRoll: 1), CutResult.scored);
    expect(g.floats, hasLength(3));
    expect(g.floats.last.text, 'Gerät: Viel Fleisch! +1');
    expect(g.total, 2);

    g.meatLeft = 0;
    g.money = g.config.newSpitCost;
    g.update(0.01);
    expect(g.floats, hasLength(3));
    expect(g.floats.last.text, 'Einkäufer: neuer Spieß');
    expect(g.spitEmpty, isFalse);
    expect(g.money, 0);
  });

  test('drei Start-Upgrades, Preise steigen mit jeder Stufe', () {
    expect(upgrades.map((u) => u.id), ['drehung', 'heizung', 'messer']);
    for (final u in upgrades) {
      expect(u.nextCost(1), greaterThan(u.nextCost(0)));
    }
    expect(upgradeById('drehung')!.nextCost(0), greaterThan(0));
  });

  test('Upgrade-Stufen verändern die Konfiguration, auch über 5', () {
    final c = buildConfig({'drehung': 5, 'heizung': 2, 'messer': 3});
    expect(c.rotSpeed, closeTo(baseConfig.rotSpeed * 2, 1e-12));
    expect(c.cookRate, closeTo(baseConfig.cookRate * 1.6, 1e-12));
    expect(c.yieldPerCut, 4);
    // Stufe 6 gibt statt +1 das Schneiden in beide Richtungen.
    expect(buildConfig({'messer': 5}).yieldPerCut, 6);
    expect(buildConfig({'messer': 5}).cutBothWays, isFalse);
    expect(buildConfig({'messer': 6}).yieldPerCut, 6);
    expect(buildConfig({'messer': 6}).cutBothWays, isTrue);
    expect(buildConfig({'messer': 9}).yieldPerCut, 9);
  });

  test('Besseres Messer: breiterer Schnitt und halbe Zusatz-Abnutzung', () {
    final c = buildConfig({'messer': 1});
    // 2 statt 1 Dürüm (+100 %) → +50 % Abnutzung.
    expect(c.wearPerFullCut, closeTo(baseConfig.wearPerFullCut * 1.5, 1e-12));
    expect(c.cutHalfWidth, closeTo(baseConfig.cutHalfWidth * 1.04, 1e-12));
    final c5 = buildConfig({'messer': 5});
    expect(c5.wearPerFullCut, closeTo(baseConfig.wearPerFullCut * 3.5, 1e-12));
    expect(c5.cutHalfWidth, closeTo(baseConfig.cutHalfWidth * 1.2, 1e-12));
    expect(baseConfig.knifeWearShare, 0.5);
    expect(baseConfig.knifeWidthPerLevel, 0.04);
  });

  /// Spielt [g] in kleinen Schritten, bis [done] stimmt (höchstens [max] s).
  void runUntil(GameState g, bool Function() done, {double max = 600}) {
    for (var t = 0.0; t < max && !done(); t += 0.05) {
      g.update(0.05);
    }
  }

  test(
    'Farmland gibt eine Farm, jedes Tier läuft nach einer Weile ins Tor',
    () {
      final g = newGame(herd: noLove);
      g.money = 1e9;
      expect(g.buyUpgrade('farmland'), isFalse);
      expect(g.buyUpgrade(housingUpgradeId), isFalse);
      for (final u in upgrades) {
        g.levels[u.id] = nextTierUnlockLevel;
      }
      expect(g.buyUpgrade('farmland'), isTrue);
      expect(g.buyUpgrade('farmland'), isFalse);
      expect(g.config.farmOwned, isTrue);
      expect(g.farmAnimals, baseConfig.farmStartAnimals);
      expect(g.herd.capacity, g.config.farmAnimalCapacity);
      expect(baseConfig.farmInterval, 40);
      // Für den Test feste Grundherde, ohne zulaufende Tiere.
      g.applyConfig(g.config.copyWith(farmAnimalArrivalInterval: 0));
      // Spätestens nach farmInterval ist ein Tier reif und läuft los.
      runUntil(
        g,
        () => g.herd.leavingCount > 0,
        max: g.config.farmInterval + 1,
      );
      expect(g.herd.leavingCount, 1);
      expect(g.gate.reserved, 1);
      final walker = g.herd.animals.firstWhere((a) => a.leaving);
      final d0 = math.sqrt(
        walker.x * walker.x + math.pow(walker.y - g.herd.doorY, 2),
      );
      g.update(0.5);
      if (g.herd.animals.contains(walker)) {
        final d1 = math.sqrt(
          walker.x * walker.x + math.pow(walker.y - g.herd.doorY, 2),
        );
        expect(d1, lessThan(d0), reason: 'läuft zur Tür');
      }
      // An der Tür verschwindet es im Tor, kurz danach fällt der Spieß raus.
      runUntil(g, () => g.gate.output.isNotEmpty, max: 60);
      expect(g.gate.output, hasLength(g.config.gateSpitsPerAnimal));
      // Das Tier ist weg; inzwischen kann schon das nächste unterwegs sein.
      expect(
        g.farmAnimals,
        inInclusiveRange(
          baseConfig.farmBreedingAnimals,
          baseConfig.farmStartAnimals - 1,
        ),
      );
      expect(g.gateHasSpits, isTrue);
      expect(g.spits, 0);
      final id = g.gate.output.first.id;
      expect(g.collectGateSpit(id), 1);
      expect(g.collectGateSpit(id), 0);
      expect(g.spits, 1);
      expect(g.buyUpgrade('farmbesser'), isTrue);
      expect(g.config.farmInterval, closeTo(40 / 1.25, 1e-9));
      expect(g.config.farmSpeedLevel, 1);
    },
  );

  test('Die Zuchttiere bleiben auf der Farm', () {
    final g = newGame(herd: noLove)..money = 1e9;
    for (final u in upgrades) {
      g.levels[u.id] = nextTierUnlockLevel;
    }
    g.buyUpgrade('farmland');
    g.applyConfig(g.config.copyWith(farmAnimalArrivalInterval: 0));
    for (var t = 0; t < 3000; t++) {
      g.update(0.1);
      g.collectAllGateSpits();
    }
    expect(g.farmAnimals, g.config.farmBreedingAnimals);
    expect(g.herd.leavingCount, 0);
    expect(g.farmNextAnimalIn, isNull);
    expect(g.spits, g.config.farmStartAnimals - g.config.farmBreedingAnimals);
  });

  test('Ist der Ausgang am Tor voll, warten die Tiere', () {
    final g = newGame(herd: noLove)..money = 1e9;
    for (final u in upgrades) {
      g.levels[u.id] = nextTierUnlockLevel;
    }
    g.buyUpgrade('farmland');
    g.applyConfig(
      g.config.copyWith(
        housingLevel: 5,
        farmInterval: 1,
        farmAnimalArrivalInterval: 0,
        gateProcessSeconds: 1,
        gateOutputCapacity: 3,
      ),
    );
    g.addFarmAnimals(20);
    for (var t = 0; t < 1200; t++) {
      g.update(0.05);
    }
    expect(g.gate.output, hasLength(3));
    expect(g.herd.leavingCount, 0);
    expect(g.farmWaiting, isTrue);
    expect(g.collectAllGateSpits(), 3);
    expect(g.spits, 3);
    g.update(0.05);
    expect(g.herd.leavingCount, 3);
    expect(g.farmWaiting, isFalse);
  });

  test('Spieße am Tor überstehen Speichern und Laden', () {
    final g = GameState(
      config: baseConfig.copyWith(farmOwned: true),
      gateSpits: 2,
    );
    expect(g.gate.output, hasLength(2));
    expect(g.gate.pending(g.config), 2);
    g.gate.reserve();
    expect(g.gate.pending(g.config), 2 + g.config.gateSpitsPerAnimal);
    g.gate.enter(g.config);
    expect(g.gate.pending(g.config), 2 + g.config.gateSpitsPerAnimal);
    g.reset();
    expect(g.gate.pending(g.config), 0);
  });

  test('Tiere auf dem Weg ins Tor werden nicht mitgespeichert', () {
    final g = GameState(
      config: baseConfig.copyWith(farmOwned: true, farmInterval: 0),
      farmAnimals: 4,
    );
    g.update(0.05);
    expect(g.herd.leavingCount, 2);
    expect(g.farmAnimalsToSave, 2);
  });

  test('Geburten füllen die Farm, nie über die Kapazität', () {
    final g = newGame(herd: const HerdConfig(loveChance: 1))..money = 1e9;
    for (final u in upgrades) {
      g.levels[u.id] = nextTierUnlockLevel;
    }
    g.buyUpgrade('farmland');
    // Keine Tiere ins Tor, damit nur Geburten zählen.
    g.applyConfig(
      g.config.copyWith(farmAnimalArrivalInterval: 0, farmInterval: 1e9),
    );
    for (var t = 0; t < 6000 && g.herd.births == 0; t++) {
      g.update(0.05);
    }
    expect(g.herd.births, greaterThan(0));
    expect(g.farmAnimals, greaterThan(g.config.farmStartAnimals));
    expect(g.farmAnimals, lessThanOrEqualTo(g.config.farmAnimalCapacity));
  });

  test('Behausungen erhöhen die Tierkapazität', () {
    final g = newGame()..money = 1e9;
    for (final u in upgrades) {
      g.levels[u.id] = nextTierUnlockLevel;
    }
    g.buyUpgrade('farmland');
    final c0 = g.config;
    expect(c0.housingCount, 1);
    expect(c0.farmAnimalCapacity, c0.farmBaseAnimals);
    expect(g.addFarmAnimals(100), c0.farmBaseAnimals - c0.farmStartAnimals);
    expect(g.farmFreeSlots, 0);
    expect(g.buyUpgrade(housingUpgradeId), isTrue);
    expect(g.config.housingLevel, 1);
    expect(g.config.housingCount, 2);
    expect(
      g.config.farmAnimalCapacity,
      c0.farmBaseAnimals + c0.farmAnimalsPerHousing,
    );
    // Jeder Kauf bringt gleich ein paar neue Tiere mit.
    expect(
      g.farmAnimals,
      c0.farmBaseAnimals + c0.farmAnimalsPerHousingPurchase,
    );
    expect(
      g.farmFreeSlots,
      c0.farmAnimalsPerHousing - c0.farmAnimalsPerHousingPurchase,
    );
    final had = g.farmAnimals;
    expect(g.removeFarmAnimals(3), 3);
    expect(g.removeFarmAnimals(1000), had - 3);
    expect(g.farmAnimals, 0);
    // Ohne Tiere läuft keins ins Tor.
    g.applyConfig(g.config.copyWith(farmAnimalArrivalInterval: 0));
    g.update(1000);
    expect(g.herd.leavingCount, 0);
    expect(g.gate.output, isEmpty);
  });

  test('Zu wenige Tiere zum Vermehren: es laufen welche zu', () {
    final g = newGame(herd: noLove)..money = 1e9;
    for (final u in upgrades) {
      g.levels[u.id] = nextTierUnlockLevel;
    }
    g.buyUpgrade('farmland');
    g.removeFarmAnimals(100);
    expect(g.farmAnimals, 0);
    final every = g.config.farmAnimalArrivalInterval;
    g.update(every + 0.01);
    expect(g.farmAnimals, 1);
    for (var t = 0; t < 100; t++) {
      g.update(every);
    }
    // Danach sorgen Geburten für Nachschub.
    expect(g.farmAnimals, g.config.farmBreedingAnimals);
  });

  test('Optikstufe der Farm folgt der Produktivität', () {
    const c = GameConfig(farmIndustryThresholds: [0, 3, 6, 10, 15]);
    expect(c.farmIndustryStage, 0);
    expect(c.copyWith(housingLevel: 2).farmIndustryStage, 0);
    expect(c.copyWith(housingLevel: 2, farmSpeedLevel: 1).farmIndustryStage, 1);
    expect(c.copyWith(housingLevel: 6).farmIndustryStage, 2);
    expect(c.copyWith(housingLevel: 5, farmSpeedLevel: 5).farmIndustryStage, 3);
    expect(
      c.copyWith(housingLevel: 11, farmSpeedLevel: 9).farmIndustryStage,
      4,
    );
  });

  test('Spieß vom Lager ersetzt einen leeren Spieß gratis', () {
    final g = newGame()..spits = 1;
    expect(g.useStoredSpit(), isFalse);
    g.meatLeft = 0;
    g.money = 10;
    expect(g.useStoredSpit(), isTrue);
    expect(g.spits, 0);
    expect(g.meatLeft, 1);
    expect(g.money, 10);
  });

  test('Messer Stufe 6 ist die goldene Stufe', () {
    final m = upgradeById('messer')!;
    expect(m.goldenLevel, 6);
    expect(m.nextHint!(6), contains('beide Richtungen'));
    expect(m.nextHint!(7), isNull);
  });

  test('Schnitt nach oben zählt erst mit dem goldenen Messer', () {
    final up = newGame();
    expect(swipe(up, 0.95, 0.05, step: -0.02), CutResult.missed);
    final golden = newGame()..applyConfig(buildConfig(const {'messer': 6}));
    expect(swipe(golden, 0.95, 0.05, step: -0.02), CutResult.scored);
    expect(golden.doener, 6);
  });

  test('Richtungswechsel beendet den Schnitt und startet einen neuen', () {
    final g = newGame()..applyConfig(buildConfig(const {'messer': 6}));
    final l = g.layout!;
    final h = l.bot - l.top;
    var scored = 0;
    g.onScored = () => scored++;
    g.startCut(Offset(l.cx, l.top + h * 0.05));
    for (var f = 0.05; f <= 0.95; f += 0.02) {
      g.moveCut(Offset(l.cx + 30, l.top + h * f));
    }
    // Zurück nach oben, etwas versetzt: ein zweiter Schnitt.
    for (var f = 0.95; f >= 0.05; f -= 0.02) {
      g.moveCut(Offset(l.cx - 30, l.top + h * f));
    }
    expect(scored, 1);
    g.endCut();
    expect(scored, 2);
  });

  test('kleines Zittern zurück bricht den Schnitt nicht ab', () {
    final g = newGame();
    final l = g.layout!;
    final h = l.bot - l.top;
    g.startCut(Offset(l.cx, l.top + h * 0.05));
    for (var f = 0.05; f <= 0.95; f += 0.02) {
      g.moveCut(Offset(l.cx, l.top + h * f));
      g.moveCut(Offset(l.cx, l.top + h * f - 2));
    }
    expect(g.endCut(), CutResult.scored);
    expect(g.doener, 1);
  });

  test('Bessere Zutaten erst nach Stufe 5 überall, je Stufe +10', () {
    final g = newGame();
    g.money = 1e9;
    expect(g.buyUpgrade('zutaten'), isFalse);
    for (final u in upgrades) {
      g.levels[u.id] = nextTierUnlockLevel;
    }
    final before = g.effectiveSatisfaction;
    expect(g.buyUpgrade('zutaten'), isTrue);
    expect(g.config.ingredients, 1);
    expect(g.effectiveSatisfaction, before + ingredientSatisfaction);
    expect(
      g.config.satisfactionGain,
      closeTo(1 + ingredientGainPerLevel, 1e-12),
    );
    for (var i = 1; i < ingredientNames.length; i++) {
      expect(g.buyUpgrade('zutaten'), isTrue);
    }
    expect(g.config.ingredients, ingredientNames.length);
    expect(ingredientNames.length, 12);
    expect(g.config.satisfactionGain, closeTo(2.2, 1e-12));
    expect(g.buyUpgrade('zutaten'), isFalse);
    expect(ingredientNames.take(3), ['Salat', 'Tomaten', 'Gurken']);
    expect(upgradeById('zutaten')!.nextHint!(2), 'Nächste Zutat: Tomaten');
  });

  test('Upgrade kaufen kostet Geld und hebt die Stufe', () {
    final g = newGame();
    expect(g.buyUpgrade('messer'), isFalse);
    g.money = upgradeById('messer')!.nextCost(0) + 75;
    expect(g.buyUpgrade('messer'), isTrue);
    expect(g.levelOf('messer'), 1);
    expect(g.money, 75);
    expect(g.config.yieldPerCut, 2);
    // Besseres Messer: ein Schnitt gibt jetzt 2 Dürüm auf die Theke.
    var sold = 0;
    g.onSold = () => sold++;
    expect(swipe(g, 0.05, 0.95), CutResult.scored);
    while (g.flyers.isNotEmpty) {
      g.update(1 / 60);
    }
    expect(g.stock + sold, 2);
  });

  test('Stufen sind offen, nur das Geld begrenzt', () {
    final g = newGame();
    g.money = 1e9;
    for (var i = 0; i < 8; i++) {
      expect(g.buyUpgrade('drehung'), isTrue);
    }
    expect(g.levelOf('drehung'), 8);
  });

  test('nächste Upgrades erst, wenn alle auf Stufe 5 sind', () {
    expect(nextTierUnlocked(const {'drehung': 5, 'heizung': 5}), isFalse);
    expect(
      nextTierUnlocked(const {'drehung': 7, 'heizung': 5, 'messer': 5}),
      isTrue,
    );
  });

  test('Spielstand übersteht JSON', () {
    final d = SaveData.fromJson(
      const SaveData(
        doener: 5,
        total: 9,
        levels: {'messer': 2},
        farmAnimals: 7,
        gateSpits: 2,
        spits: 3,
        money: 12.5,
        satisfaction: 40,
        meatLeft: 0.3,
        stock: 2,
      ).toJson(),
    );
    expect(d.money, 12.5);
    expect(d.satisfaction, 40);
    expect(d.meatLeft, 0.3);
    expect(d.doener, 5);
    expect(d.total, 9);
    expect(d.levels, {'messer': 2});
    expect(d.farmAnimals, 7);
    expect(d.gateSpits, 2);
    expect(d.spits, 3);
    expect(d.stock, 2);
  });

  test('legacy saves convert produced kebabs to their former euro balance', () {
    final d = SaveData.fromJson({'doener': 5, 'total': 9});
    expect(d.money, 15);
    expect(SaveData.fromJson(d.toJson()).money, 15);
    expect(SaveData.fromJson({}).money, 0);
  });

  test('economy saves never convert crafted unsold kebabs to cash', () {
    final d = SaveData.fromJson(
      const SaveData(doener: 5, total: 9, stock: 5).toJson(),
    );
    expect(d.money, 0);
    expect(d.stock, 5);
    expect(SaveData.fromJson({'doener': 5, 'money': null}).money, 0);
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
    expect(g.stock, 1);
    expect(g.money, 0);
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

  test('Preis steigt mit Zufriedenheit ohne Obergrenze', () {
    final g = newGame();
    expect(g.satisfaction, 0);
    final base = g.salePrice();
    expect(base, g.config.basePrice);
    g.satisfaction = 200;
    final priceAt200 = g.salePrice();
    expect(priceAt200, greaterThan(base));
    g.satisfaction = 400;
    expect(g.salePrice(), closeTo(2 * priceAt200 - base, 0.01));
  });

  test('Zufriedenheit steigt langsam und auch über 200 hinaus', () {
    final g = newGame();
    for (var i = 0; i < 14; i++) {
      g.done.fillRange(0, g.done.length, 1);
      swipe(g, 0.02, 0.98);
      for (var t = 0.0; t < 15; t += 0.1) {
        g.update(0.1);
      }
      g.meatLeft = 1;
    }
    // 14 gute Schnitte reichen bei Weitem nicht.
    expect(g.satisfaction, greaterThan(10));
    expect(g.satisfaction, lessThan(30));
    g.satisfaction = 199.5;
    g.done.fillRange(0, g.done.length, 1);
    expect(swipe(g, 0.02, 0.98), CutResult.scored);
    expect(g.satisfaction, greaterThan(200));
  });

  test('zu kurzer Schnitt senkt die Zufriedenheit nicht unter 0', () {
    final g = newGame();
    g.satisfaction = 10;
    expect(swipe(g, 0.3, 0.4), CutResult.tooShort);
    expect(g.satisfaction, lessThan(10));
    g.satisfaction = 0;
    expect(swipe(g, 0.3, 0.4), CutResult.tooShort);
    expect(g.satisfaction, 0);
  });

  test('Verkauf ist schneller, je zufriedener die Kunden sind', () {
    final g = newGame();
    expect(g.saleIntervalNow(), g.config.saleInterval);
    g.satisfaction = 200;
    expect(
      g.saleIntervalNow(),
      closeTo(
        g.config.saleInterval / (1 + 200 * g.config.saleSpeedPerSatisfaction),
        1e-9,
      ),
    );
  });

  test('Dürüm wartet auf der Theke und wird nach Wartezeit verkauft', () {
    final g = newGame();
    var sold = 0;
    g.onSold = () => sold++;
    expect(swipe(g, 0.05, 0.95), CutResult.scored);
    while (g.flyers.isNotEmpty) {
      g.update(1 / 60);
    }
    expect(g.stock, 1);
    expect(g.money, 0);
    final wait = g.saleIntervalNow();
    for (var t = 0.0; t < wait - 0.1; t += 1 / 60) {
      g.update(1 / 60);
    }
    expect(sold, 0);
    for (var t = 0.0; t < 0.2; t += 1 / 60) {
      g.update(1 / 60);
    }
    expect(sold, 1);
    expect(g.stock, 0);
    expect(g.money, g.salePrice());
  });

  test('Zufriedenheitsbonus durch Upgrades erhöht den Preis', () {
    final g = newGame();
    g.satisfaction = 20;
    g.applyConfig(g.config.copyWith(satisfactionBonus: 3));
    expect(g.effectiveSatisfaction, 23);
    expect(
      g.salePrice(),
      closeTo(
        g.config.basePrice +
            g.effectiveSatisfaction * g.config.pricePerSatisfaction,
        0.01,
      ),
    );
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
    expect(formatEuro(-1234.5, withSymbol: false), '-1.234,50');
  });

  group('Profi-Upgrades', () {
    GameState profi() {
      final g = newGame();
      g.money = 1e9;
      for (final u in upgrades) {
        g.levels[u.id] = nextTierUnlockLevel;
      }
      g.levels['farmland'] = 1;
      g.applyConfig(buildConfig(g.levels));
      return g;
    }

    test('erst mit Farmland kaufbar, Unter-Upgrades erst mit dem Gerät', () {
      final g = newGame()..money = 1e9;
      expect(g.buyUpgrade('schneider'), isFalse);
      final p = profi();
      expect(p.buyUpgrade('schneider_tempo'), isFalse);
      expect(p.buyUpgrade('schneider'), isTrue);
      expect(p.buyUpgrade('schneider'), isFalse);
      expect(p.buyUpgrade('schneider_tempo'), isTrue);
    });

    test('Gerät schneidet alle 4 s automatisch', () {
      final g = profi()..buyUpgrade('schneider');
      expect(baseConfig.cutterInterval, 4);
      var cuts = 0;
      g.onCutterCut = (_) => cuts++;
      for (var t = 0; t < 4 * 60 - 1; t++) {
        g.update(1 / 60);
      }
      expect(cuts, 0);
      for (var t = 0; t < 4 * 60 + 2; t++) {
        g.update(1 / 60);
      }
      expect(cuts, 2);
    });

    test('Batches fire exactly at both turnarounds, never mid-stroke', () {
      final g = newGame()
        ..applyConfig(
          baseConfig.copyWith(
            cutterOwned: true,
            cutterInterval: 4,
            rotSpeed: 0,
            cookRate: 0,
            wearPerFullCut: 0,
          ),
        );
      final outcomes = <PortionOutcome>[];
      final phases = <double>[];
      g.onPortionOutcome = outcomes.add;
      g.onCutterCut = (_) => phases.add(g.cutterMotionPhase);
      g.update(3.999);
      expect(g.doener, 0);
      expect(g.cutterMotionPhase, closeTo(3.999 / 8, 1e-12));
      g.update(.001);
      expect(g.doener, 1);
      expect(g.cutterMotionPhase, .5);
      expect(outcomes, [PortionOutcome.extra]);
      g.update(3.999);
      expect(g.doener, 1);
      g.update(.001);
      expect(g.doener, 2);
      expect(g.cutterMotionPhase, 0);
      expect(phases, [.5, 0]);
      expect(outcomes, [PortionOutcome.extra, PortionOutcome.raw]);
    });

    test('Mid-stroke speed upgrade preserves logical position and quality', () {
      final g = newGame()
        ..applyConfig(
          baseConfig.copyWith(
            cutterOwned: true,
            cutterInterval: 4,
            rotSpeed: 0,
            cookRate: 0,
            wearPerFullCut: 0,
          ),
        );
      g.update(2);
      expect(g.cutterMotionPhase, .25);
      final pose = g.cutterPose();
      g.applyConfig(g.config.copyWith(cutterInterval: 1));
      expect(g.cutterMotionPhase, .25);
      expect(g.cutterPose().contact, pose.contact);
      g.update(.499);
      expect(g.doener, 0);
      g.update(.001);
      expect(g.doener, 1);
      expect(g.cutterMotionPhase, .5);
      expect(g.lastCutterResult, CutResult.scored);
      g.update(1);
      expect(g.doener, 2);
      expect(g.cutterMotionPhase, 0);
    });

    test(
      'Large frames finalize each stroke with its own pre-shave quality',
      () {
        for (final reduced in [false, true]) {
          final g = newGame()
            ..applyConfig(
              baseConfig.copyWith(
                cutterOwned: true,
                cutterInterval: 4,
                rotSpeed: 0,
                cookRate: 0,
                wearPerFullCut: 0,
              ),
            );
          final outcomes = <PortionOutcome>[];
          g.onPortionOutcome = outcomes.add;
          g.update(10, reduceMotion: reduced);
          expect(g.doener, 2);
          expect(g.cutterMotionPhase, .25);
          expect(outcomes, [PortionOutcome.extra, PortionOutcome.raw]);
          expect(g.done, contains(0));
        }
      },
    );

    test(
      'Huge speed and dt stop at available shared meat, not a phase cap',
      () {
        final g = newGame()
          ..applyConfig(
            baseConfig.copyWith(
              cutterOwned: true,
              cutterInterval: 1e-8,
              rotSpeed: 0,
              cookRate: 0,
              wearPerFullCut: .25,
              cutterWearFactor: 1,
              cutterBigPortion: 1,
              cutterNormalPortion: 1,
            ),
          );
        final phases = <double>[];
        g.onCutterCut = (_) => phases.add(g.cutterMotionPhase);
        g.update(1000);
        expect(g.doener, 4);
        expect(g.spitEmpty, isTrue);
        expect(phases, [.5, 0, .5, 0]);
        expect(g.flyers, hasLength(1));
        expect(g.flyers.single.amount, 4);
      },
    );

    test('High-speed logical strokes do not depend on render frame size', () {
      final games = [newGame(), newGame()];
      final phases = [<double>[], <double>[]];
      for (var i = 0; i < games.length; i++) {
        final g = games[i]
          ..applyConfig(
            baseConfig.copyWith(
              cutterOwned: true,
              cutterInterval: .0025,
              cutterYield: 3,
              rotSpeed: 0,
              cookRate: 0,
              wearPerFullCut: 0,
            ),
          );
        g.onCutterCut = (_) => phases[i].add(g.cutterMotionPhase);
      }
      games[0].update(.103);
      for (var i = 0; i < 103; i++) {
        games[1].update(.001);
      }
      for (final g in games) {
        expect(g.doener, 41 * 3);
        expect(g.cutterMotionPhase, closeTo(.6, 1e-10));
      }
      expect(phases[0], phases[1]);
      expect(phases[0], hasLength(41));
      expect(games[0].done, games[1].done);
    });

    test('Robot cooks the shared rear surface while shaving the front', () {
      final g = newGame()
        ..applyConfig(baseConfig.copyWith(cutterOwned: true, rotSpeed: 0));
      g.done.fillRange(0, g.done.length, 0);
      final col = g.cols ~/ 2;
      final heat = -math.cos(col * tau / g.cols + tau / g.cols / 2);
      g.update(.5);
      expect(
        g.done[col * g.rows + g.rows ~/ 2],
        closeTo(g.config.cookRate * heat * heat * 1.6 * .5, 1e-7),
      );
      expect(g.doener, 0);
    });

    test('Quality modifier still lowers raw risk for mixed shared meat', () {
      final probe = newGame()..autoCut(rawRoll: 1);
      final cells = [
        for (var i = 0; i < probe.done.length; i++)
          if (probe.done[i] == 0) i,
      ];
      final rawCount = cells.length ~/ 2;
      final rawShare = rawCount / cells.length;
      final roll =
          rawShare + rawShare * (1 - rawShare) * baseConfig.cutterRawChance / 2;
      for (final quality in [false, true]) {
        final g = newGame();
        if (quality) g.applyConfig(g.config.copyWith(cutterRawChance: 0));
        for (final cell in cells.take(rawCount)) {
          g.done[cell] = 0;
        }
        expect(
          g.autoCut(rawRoll: roll),
          quality ? CutResult.scored : CutResult.tooRaw,
        );
      }
    });

    test('Refill and reset discard partial robot quality samples', () {
      for (final stored in [false, true]) {
        final g = newGame()
          ..applyConfig(
            baseConfig.copyWith(
              cutterOwned: true,
              cutterInterval: 4,
              rotSpeed: 0,
              cookRate: 0,
              wearPerFullCut: 0,
            ),
          );
        g.done.fillRange(0, g.done.length, 0);
        g.update(2);
        g.meatLeft = 0;
        if (stored) {
          g.spits = 1;
          expect(g.useStoredSpit(), isTrue);
        } else {
          g.buyNewSpit();
        }
        g.update(2);
        expect(g.lastCutterResult, CutResult.scored);
        g.reset();
        expect(g.cutterMotionPhase, 0);
        g.applyConfig(
          baseConfig.copyWith(
            cutterOwned: true,
            rotSpeed: 0,
            cookRate: 0,
            wearPerFullCut: 0,
          ),
        );
        g.update(4);
        expect(g.doener, 1);
        expect(g.lastCutterResult, CutResult.scored);
      }
    });

    test(
      'Every cooked robot cut is extra with big-portion wear and quality',
      () {
        final g = profi()..buyUpgrade('schneider');
        final outcomes = <PortionOutcome>[];
        g.onPortionOutcome = outcomes.add;
        for (var i = 0; i < 3; i++) {
          g.done.fillRange(0, g.done.length, 1);
          final before = g.meatLeft;
          final satisfaction = g.satisfaction;
          expect(g.autoCut(rawRoll: 1), CutResult.scored);
          expect(g.floats.last.text, startsWith('Gerät: Viel Fleisch!'));
          expect(
            g.meatLeft,
            closeTo(
              before -
                  g.config.wearPerFullCut *
                      g.config.cutterWearFactor *
                      g.config.cutterBigPortion,
              1e-12,
            ),
          );
          expect(
            g.satisfaction - satisfaction,
            closeTo(g.satisfactionChange(g.config.cutterBigPortion, 1), 1e-12),
          );
        }
        expect(outcomes, everyElement(PortionOutcome.extra));
        expect(g.doener, 3);
      },
    );

    test('Gleicher Wurf fällt je nach Zustand des Spießes anders aus', () {
      final g = profi()..buyUpgrade('schneider');
      expect(g.autoCut(rawRoll: 0.4), CutResult.scored);
      expect(g.done, contains(0));
      g.done.fillRange(0, g.done.length, 0);
      expect(g.autoCut(rawRoll: 0.4), CutResult.tooRaw);
      g.done.fillRange(0, g.done.length, 0);
      expect(g.autoCut(rawRoll: 1), CutResult.tooRaw);
      g.done.fillRange(0, g.done.length, 1);
      g.meatLeft = 0.1;
      expect(g.autoCut(rawRoll: 0.4), CutResult.scored);
    });

    test('robot shaves continuously on both strokes before portion delivery', () {
      final g = newGame()
        ..applyConfig(
          baseConfig.copyWith(
            cutterOwned: true,
            cutterInterval: 4,
            rotSpeed: 0,
            cookRate: 0,
            wearPerFullCut: 0,
          ),
        );
      void expectShavedBetween(double first, double last) {
        for (var row = (g.rows * first).ceil(); row < g.rows * last; row++) {
          expect(
            [for (var col = 0; col < g.cols; col++) g.done[col * g.rows + row]],
            contains(0),
            reason: 'The travelling disc must shave row $row',
          );
        }
      }

      // One long frame must cover the entire descent, not just its endpoint.
      g.update(4);
      expect(g.cutterMotionPhase, closeTo(.5, 1e-9));
      expectShavedBetween(.15, .85);
      expect(g.doener, 1);
      expect(g.lastCutterResult, CutResult.scored);
      g.done.fillRange(0, g.done.length, 1);
      // The return stroke also cuts, even when no portion timer fires yet.
      g.update(2);
      expectShavedBetween(.55, .85);
      expect(g.doener, 1);
      g.update(2);
      expectShavedBetween(.15, .85);
      expect(g.doener, 2);
      expect(
        g.lastCutterResult,
        CutResult.scored,
        reason:
            'Judge the quality before shaving, not the newly exposed raw cells',
      );
    });

    test('fast blade travel covers intermediate rows across cycle wraps', () {
      final g = newGame()
        ..applyConfig(
          baseConfig.copyWith(
            cutterOwned: true,
            cutterInterval: 1 / 200,
            rotSpeed: 0,
            cookRate: 0,
            wearPerFullCut: 0,
          ),
        );
      g.cutterMotionPhase = .8;
      g.update(.05);
      expect(g.doener, 10);
      for (var row = (g.rows * .15).ceil(); row < g.rows * .85; row++) {
        expect([
          for (var col = 0; col < g.cols; col++) g.done[col * g.rows + row],
        ], contains(0));
      }
    });

    test('raw and upgraded robot cuts all deliver yield from shared meat', () {
      for (final yield in [0, 1, 3]) {
        for (final raw in [false, true]) {
          final g = newGame()
            ..applyConfig(baseConfig.copyWith(cutterYield: yield));
          g.done.fillRange(0, g.done.length, raw ? 0 : 1);
          g.meatLeft = .001;
          g.satisfaction = 10;
          expect(
            g.autoCut(rawRoll: raw ? 0 : 1),
            raw ? CutResult.tooRaw : CutResult.scored,
          );
          final count = math.max(1, yield);
          expect(g.doener, count);
          expect(g.total, count);
          expect(g.stock + g.flyers.fold(0, (sum, f) => sum + f.amount), count);
          expect(g.floats.last.text, isNot(contains('Zu wenig')));
          if (raw) expect(g.satisfaction, 10 - g.config.rawPenalty);
          expect(g.autoCut(), CutResult.missed);
          expect(g.doener, count);
        }
      }
    });

    test(
      'robot only exposes cells inside the visible blade at every height',
      () {
        for (final size in const [
          Size(390, 844),
          Size(1448, 1086),
          Size(844, 390),
        ]) {
          for (final fill in [1.0, .15]) {
            for (final phase in [0.0, .25, .5, .75]) {
              final g = GameState(meatLeft: fill, random: math.Random(1))
                ..layout = ShopLayout.fromSize(size)
                ..cutterMotionPhase = phase;
              g.rot = .37;
              g.done.fillRange(0, g.done.length, 1);
              final pose = g.cutterPose();
              final scale = g.shownMeatScale;
              final layout = g.layout!;
              final rotation = g.rot;
              expect(
                pose.centre.dx + pose.radius,
                closeTo(pose.contact.dx, 1e-9),
              );
              g.autoCut(rawRoll: 1);
              var changed = 0;
              for (var c = 0; c < g.cols; c++) {
                for (var r = 0; r < g.rows; r++) {
                  if (g.done[c * g.rows + r] != 0) continue;
                  changed++;
                  final rowY = layout.rowY(r, g.rows);
                  final radius = layout.radiusAt(rowY) * scale;
                  final y =
                      rowY +
                      radius * layout.t * math.cos(rotation + c * tau / g.cols);
                  final x =
                      layout.cx +
                      radius * math.sin(rotation + c * tau / g.cols);
                  expect(
                    (Offset(x, y) - pose.centre).distance,
                    lessThanOrEqualTo(pose.radius + 1e-6),
                  );
                }
              }
              expect(changed, greaterThan(0));
              expect(g.floats.last.y, pose.contact.dy);
            }
          }
        }
      },
    );

    test('Robot and manual knife share wear and exposed cells', () {
      final g = profi()..buyUpgrade('schneider');
      final mainMeat = g.meatLeft;
      for (var i = 0; i < 5; i++) {
        g.done.fillRange(0, g.done.length, 1);
        expect(g.autoCut(rawRoll: 1), CutResult.scored);
      }
      expect(g.meatLeft, lessThan(mainMeat));
      expect(g.done, contains(0));
      final worn = g.meatLeft;
      swipe(g, .05, .95);
      expect(g.meatLeft, lessThan(worn));
      g.done.fillRange(0, g.done.length, 0);
      expect(g.autoCut(rawRoll: 1), CutResult.tooRaw);
    });

    test('Empty shared skewer stops robot and uses common restocking', () {
      final g = profi()..buyUpgrade('schneider');
      var cuts = 0;
      g.onCutterCut = (_) => cuts++;
      g.meatLeft = 0;
      expect(g.spitEmpty, isTrue);
      expect(g.autoCut(), CutResult.missed);
      for (var i = 0; i < 10 * 60; i++) {
        g.update(1 / 60);
      }
      expect(cuts, 0);
      expect(g.spitEmpty, isTrue);

      g.spits = 1;
      expect(g.useStoredSpit(), isTrue);
      expect(g.spits, 0);
      expect(g.meatLeft, 1);
      expect(g.useStoredSpit(), isFalse);

      g.meatLeft = 0;
      g.money = g.config.newSpitCost + 5;
      g.buyNewSpit();
      expect(g.money, closeTo(5, 1e-9));
      expect(g.spitEmpty, isFalse);
    });

    test('Buyer restocks the single shared skewer only once', () {
      final g = profi()
        ..buyUpgrade('schneider')
        ..applyConfig(
          buildConfig(const {'schneider': 1}).copyWith(autoRestock: true),
        )
        ..spits = 1;
      g.money = g.config.newSpitCost;
      g.meatLeft = 0;
      g.update(0.01);
      expect(g.spitEmpty, isFalse);
      expect(g.spits, 0);
      expect(g.money, g.config.newSpitCost);
    });

    test('Qualität und Messer verbessern die Grundwerte', () {
      final c = buildConfig(const {'schneider': 1, 'schneider_qualitaet': 3});
      expect(
        c.cutterRawChance,
        closeTo(baseConfig.cutterRawChance * 0.7, 1e-12),
      );
      expect(
        c.cutterShortChance,
        closeTo(baseConfig.cutterShortChance * 0.7, 1e-12),
      );
      final m = buildConfig(const {'schneider': 1, 'schneider_messer': 2});
      expect(m.cutterYield, 3);
    });

    test('Gerätetempo wächst je Stufe um cutterSpeedFactor', () {
      for (var level = 0; level <= 12; level++) {
        final c = buildConfig({'schneider': 1, 'schneider_tempo': level});
        expect(
          c.cutterCutsPerSecond,
          closeTo(math.pow(cutterSpeedFactor, level) / 4, 1e-9),
        );
      }
    });

    test('Exact high-speed strokes retain phase and bundle flights', () {
      final g = newGame()
        ..applyConfig(
          baseConfig.copyWith(
            cutterOwned: true,
            cutterInterval: 0.01,
            wearPerFullCut: 0,
            saleInterval: 100,
          ),
        );
      var cuts = 0;
      g.onCutterCut = (_) => cuts++;
      for (var i = 0; i < 20; i++) {
        g.update(0.05);
        expect(g.flyers.length, lessThanOrEqualTo(1));
        expect(g.floats.length, lessThanOrEqualTo(3));
      }
      expect(cuts, 100);
      expect(g.doener, greaterThan(0));
      expect(g.stock + g.flyers.fold(0, (sum, f) => sum + f.amount), g.doener);
      g.applyConfig(g.config.copyWith(cutterInterval: 1 / 200));
      final phase = g.cutterMotionPhase;
      g.update(0.01);
      expect(g.cutterMotionPhase, closeTo((phase + 1) % 1, 1e-9));
      expect(cuts, 102);
      g.applyConfig(g.config.copyWith(cutterInterval: 1 / 400));
      g.update(0.01);
      expect(cuts, 106);
    });

    test('Tierart: Namen, Zufriedenheit, Preis und Farm-Dauer', () {
      final u = upgradeById(animalUpgradeId)!;
      expect(farmUpgrades, contains(u));
      expect(upgradeById('premium'), isNull);
      expect(u.maxLevel, 5);
      expect(u.levelName(0), 'Huhn');
      expect(u.levelName(1), 'Rind');
      expect(u.levelName(2), 'Kobe-Rind');
      expect(u.hintFor(1), 'Nächstes Tier: Rind');
      expect(u.hintFor(5), contains('Gen-Labor'));
      final c = buildConfig(const {'tierart': 2});
      expect(c.animalTier, 2);
      expect(c.satisfactionBonus, animalSatisfaction * 2);
      expect(c.priceFactor, closeTo(1 + animalPricePerLevel * 2, 1e-12));
      expect(
        c.farmInterval,
        closeTo(
          baseConfig.farmInterval * (1 + animalFarmTimePerLevel * 2),
          1e-9,
        ),
      );
      final g = profi()..satisfaction = 0;
      final before = g.salePrice();
      g.buyUpgrade(animalUpgradeId);
      expect(
        g.salePrice(),
        before,
        reason: 'ohne Farmfleisch kein Qualitätsbonus',
      );
      g.spits = 1;
      g.update(0.01);
      expect(g.salePrice(), greaterThan(before * 1.2));
    });

    test('Tierart Stufe 5 schaltet das Gen-Labor frei', () {
      expect(baseConfig.geneLabUnlocked, isFalse);
      expect(geneLabUnlocked(const {'tierart': 4}), isFalse);
      expect(buildConfig(const {'tierart': 4}).geneLabUnlocked, isFalse);
      expect(geneLabUnlocked(const {'tierart': 5}), isTrue);
      expect(buildConfig(const {'tierart': 5}).geneLabUnlocked, isTrue);
      final g = profi();
      for (var i = 0; i < 5; i++) {
        g.buyUpgrade(animalUpgradeId);
      }
      expect(g.config.geneLabUnlocked, isTrue);
      expect(upgradeById(animalUpgradeId)!.isMaxed(g.levels['tierart']!), true);
    });

    test('Tierart braucht Farmland', () {
      final u = upgradeById(animalUpgradeId)!;
      expect(upgradeAvailable(u, const {}), isFalse);
      expect(upgradeAvailable(u, const {'farmland': 1}), isTrue);
    });

    test('Dichteres Fleisch: Spieß hält länger, Stufen haben Namen', () {
      final u = upgradeById('dichte')!;
      expect(u.levelName(1), 'Separatoren');
      expect(u.levelName(2), 'Trainierte Kühe');
      final c = buildConfig(const {'dichte': 2});
      expect(c.wearPerFullCut, closeTo(baseConfig.wearPerFullCut / 1.5, 1e-12));
    });

    test('Einkäufer steckt zuerst Lager-Spieße auf, sonst kauft er', () {
      final g = profi()..buyUpgrade('einkaeufer');
      g.spits = 1;
      g.meatLeft = 0;
      final money = g.money;
      g.update(1 / 60);
      expect(g.meatLeft, 1);
      expect(g.spits, 0);
      expect(g.money, money);
      g.meatLeft = 0;
      g.update(1 / 60);
      expect(g.meatLeft, 1);
      expect(g.money, money - baseConfig.newSpitCost);
      g
        ..money = 10
        ..meatLeft = 0
        ..update(1 / 60);
      expect(g.meatLeft, 0);
      expect(g.money, 10);
    });

    test('Bude renovieren: Namen, hoher Bonus und Faktor', () {
      final u = upgradeById('renovierung')!;
      expect(u.levelName(0), 'Schmuddelbude');
      expect(u.maxLevel, renovationNames.length - 1);
      final c = buildConfig(const {'renovierung': 2});
      expect(c.renovation, 2);
      expect(c.satisfactionBonus, renovationSatisfaction * 2);
      expect(
        c.satisfactionGain,
        closeTo(1 + renovationGainPerLevel * 2, 1e-12),
      );
    });
  });
}
