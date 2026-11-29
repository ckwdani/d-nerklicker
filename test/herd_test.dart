import 'dart:math' as math;

import 'package:doenerklicker/game/config.dart';
import 'package:doenerklicker/game/config/herd_config.dart';
import 'package:doenerklicker/game/farm/herd.dart';
import 'package:doenerklicker/game/game_state.dart';
import 'package:doenerklicker/game/save_store.dart';
import 'package:flutter_test/flutter_test.dart';

/// Zwei Tiere, die direkt aufeinander zulaufen.
Herd collidingPair(HerdConfig c, {int capacity = 10}) {
  final h = Herd(config: c, random: math.Random(3))..capacity = capacity;
  h.spawn(x: 0.5, y: 0.5).heading = 0;
  h.spawn(x: 0.5 + c.bodyRadius * 1.5, y: 0.5).heading = math.pi;
  return h;
}

void main() {
  const sure = HerdConfig(loveChance: 1, idleChance: 0);

  test('Liebeskollision: Herzen, dann mehrere Jungtiere', () {
    final h = collidingPair(sure);
    h.update(0.01);
    expect(h.hearts, isNotEmpty);
    expect(h.animals.every((a) => a.inLove > 0), isTrue);
    for (var i = 0; i < 200; i++) {
      h.update(0.01);
    }
    expect(h.births, inInclusiveRange(sure.minBirths, sure.maxBirths));
    expect(h.count, 2 + h.births);
    expect(h.animals.where((a) => !a.grown(sure)).length, h.births);
  });

  test('Genmerkmale erhöhen Liebeschance und Geburten ohne Überbelegung', () {
    final h = collidingPair(sure.copyWith(loveChance: 0.5), capacity: 5)
      ..loveChanceMultiplier = 2
      ..extraBirths = 2;
    h.update(0.01);
    expect(h.hearts, isNotEmpty);
    for (var i = 0; i < 200; i++) {
      h.update(0.01);
    }
    expect(h.births, 3);
    expect(h.count, 5);
  });

  test('Nie mehr Tiere als Platz in den Behausungen', () {
    final h = collidingPair(sure, capacity: 3);
    for (var i = 0; i < 300; i++) {
      h.update(0.01);
    }
    expect(h.count, 3);
    final full = collidingPair(sure, capacity: 2);
    full.update(0.01);
    expect(full.hearts, isEmpty, reason: 'volle Farm: nur Abprallen');
  });

  test('Ohne Liebe prallen Tiere voneinander ab', () {
    final h = collidingPair(sure.copyWith(loveChance: 0));
    h.update(0.01);
    expect(h.hearts, isEmpty);
    final a = h.animals[0], b = h.animals[1];
    expect(math.cos(a.heading), lessThan(0));
    expect(math.cos(b.heading), greaterThan(0));
  });

  test('Jungtiere verlieben sich erst ausgewachsen', () {
    final h = Herd(config: sure, random: math.Random(1))..capacity = 10;
    h.spawn(x: 0.5, y: 0.5, baby: true);
    h.spawn(x: 0.52, y: 0.5, baby: true);
    h.update(0.01);
    expect(h.hearts, isEmpty);
  });

  test('Tiere bleiben auf der Weide', () {
    final h = Herd(random: math.Random(7))..capacity = 30;
    h.setCount(20);
    for (var i = 0; i < 3000; i++) {
      h.update(0.02);
    }
    for (final a in h.animals) {
      expect(a.x, inInclusiveRange(0, h.aspect));
      expect(a.y, inInclusiveRange(0, 1));
    }
    expect(h.count, lessThanOrEqualTo(30));
  });

  test('takeAnimal nimmt ein ausgewachsenes Tier fürs Tor', () {
    final h = Herd(random: math.Random(1));
    h.spawn(baby: true);
    expect(h.takeAnimal(), isNull);
    h.spawn();
    expect(h.takeAnimal(), isNotNull);
    expect(h.count, 1);
  });

  test('Farmland bringt Starttiere, Spielstand merkt sich die Herde', () {
    final g = GameState(random: math.Random(1));
    expect(g.herd.count, 0);
    g.levels['farmland'] = 1;
    g.applyConfig(buildConfig(g.levels));
    expect(g.herd.count, g.config.farmStartAnimals);
    expect(g.herd.capacity, g.config.farmAnimalCapacity);

    final json = SaveData(levels: g.levels, farmAnimals: 3).toJson();
    final loaded = SaveData.fromJson(json);
    final g2 = GameState(
      config: buildConfig(loaded.levels),
      levels: loaded.levels,
      farmAnimals: loaded.farmAnimals,
    );
    expect(g2.herd.count, 3);
    expect(g2.farmAnimals, 3);
  });

  test('Anziehung sorgt für mehr Zusammenstöße und Geburten', () {
    int births(HerdConfig cfg) {
      var total = 0;
      for (var seed = 1; seed <= 5; seed++) {
        final h = Herd(config: cfg, random: math.Random(seed))
          ..resize(2.6)
          ..capacity = 200;
        for (var i = 0; i < 6; i++) {
          h.spawn();
        }
        for (var t = 0; t < 1200; t++) {
          h.update(0.05);
        }
        total += h.births;
      }
      return total;
    }

    final withPull = births(const HerdConfig());
    final without = births(const HerdConfig(attractionRange: 0));
    expect(withPull, greaterThan(without));
  });

  test('Ein Tier auf dem Weg ins Tor läuft zur Tür und kommt dort an', () {
    final h = Herd(random: math.Random(3))
      ..resize(2.6)
      ..capacity = 10;
    h.spawn(x: 2, y: 0.8);
    final a = h.animals.single;
    h.sendToGate(a);
    expect(h.leavingCount, 1);
    for (var t = 0; t < 400 && h.count > 0; t++) {
      h.update(0.05);
    }
    expect(h.count, 0);
    expect(h.takeArrived(), 1);
    expect(h.takeArrived(), 0);
  });
}
