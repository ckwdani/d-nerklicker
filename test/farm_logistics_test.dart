import 'dart:math' as math;

import 'package:doenerklicker/game/config.dart';
import 'package:doenerklicker/game/config/herd_config.dart';
import 'package:doenerklicker/game/game_state.dart';
import 'package:doenerklicker/game/save_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Startherde bekommt Nachwuchs und produziert über zwei Tiere hinaus', () {
    final g = GameState(
      config: baseConfig.copyWith(farmOwned: true),
      random: math.Random(3),
    );
    for (var t = 0; t < 12000; t++) {
      g.update(0.05);
      g.collectAllGateSpits();
    }
    expect(g.herd.births, greaterThan(0));
    expect(g.spits, greaterThan(2));
    expect(g.farmAnimals, greaterThanOrEqualTo(g.config.farmBreedingAnimals));
  });

  test('Farmstufen sind unbeschränkt und die Zeichnung bleibt klein', () {
    final levels = {
      'farmland': 1,
      'behausung': 250,
      'farmbesser': 50,
      'farm_trucks': 9,
    };
    expect(upgradeById('behausung')!.isMaxed(250), isFalse);
    expect(upgradeById('farmbesser')!.isMaxed(50), isFalse);
    expect(upgradeById('farm_trucks')!.isMaxed(9), isFalse);
    final c = buildConfig(levels);
    expect(c.farmAnimalCapacity, greaterThan(1000));
    expect(c.truckSpitsPerSecond, 256);
    final g = GameState(
      config: c,
      levels: levels,
      farmAnimals: 1000,
      money: 50000,
    );
    for (var i = 0; i < 100; i++) {
      g.update(0.05);
    }
    expect(g.herd.count, lessThanOrEqualTo(24));
    expect(g.farmAnimals, greaterThanOrEqualTo(1000));
    expect(g.spits, greaterThanOrEqualTo(1000));
    expect(g.money, closeTo(50000 - c.truckCostPerSecond * 5, 0.01));
    final saved = SaveData(
      levels: levels,
      farmAnimals: g.farmAnimals,
      farmWarehouse: g.farmWarehouse,
      truckProgress: g.truckProgress,
    );
    final restored = SaveData.fromJson(saved.toJson());
    final copy = GameState(
      config: buildConfig(restored.levels),
      levels: restored.levels,
      farmAnimals: restored.farmAnimals,
      farmWarehouse: restored.farmWarehouse,
      truckProgress: restored.truckProgress,
    );
    expect(copy.farmAnimals, g.farmAnimals);
    expect(copy.farmWarehouse, g.farmWarehouse);
  });

  test('Farmkauf, Behausung, Türweg und Speichern erhalten alle Tiere', () {
    final g = GameState(herdConfig: const HerdConfig(loveChance: 0))
      ..money = 1e9;
    for (final upgrade in upgrades) {
      g.levels[upgrade.id] = nextTierUnlockLevel;
    }
    expect(g.buyUpgrade('farmland'), isTrue);
    final before = g.farmAnimals;
    expect(before, baseConfig.farmStartAnimals);
    expect(g.buyUpgrade(housingUpgradeId), isTrue);
    expect(g.farmAnimals, before + g.config.farmAnimalsPerHousingPurchase);

    for (var t = 0; t < 1000 && g.herd.leavingCount == 0; t++) {
      g.update(0.05);
    }
    expect(g.herd.leavingCount, greaterThan(0));
    expect(g.gate.reserved, g.herd.leavingCount);
    final saved = SaveData(
      levels: g.levels,
      farmAnimals: g.farmAnimalsToSave,
      gateSpits: g.gate.pending(g.config),
    );
    final loaded = SaveData.fromJson(saved.toJson());
    final copy = GameState(
      config: buildConfig(loaded.levels),
      levels: loaded.levels,
      farmAnimals: loaded.farmAnimals,
      gateSpits: loaded.gateSpits,
      herdConfig: const HerdConfig(loveChance: 0),
    );
    expect(copy.farmAnimals + copy.gate.output.length, g.farmAnimals);
    expect(copy.collectAllGateSpits(), loaded.gateSpits);
    expect(copy.spits, loaded.gateSpits);

    for (var t = 0; t < 1200 && g.gate.output.isEmpty; t++) {
      g.update(0.05);
    }
    expect(g.gate.output, isNotEmpty);
    expect(g.collectGateSpit(g.gate.output.first.id), 1);
    expect(g.spits, 1);
  });

  test(
    'Trucks kosten ausschließlich Spielgeld pro Sekunde und stoppen ohne Geld',
    () {
      final levels = {'farmland': 1, 'behausung': 30, 'farm_trucks': 1};
      final c = buildConfig(levels);
      final g = GameState(
        config: c,
        levels: levels,
        farmAnimals: 100,
        money: 0.5,
        farmWarehouse: 10,
      );
      g.update(1);
      expect(g.money, 0);
      expect(g.spits, 1);
      final delivered = g.spits;
      g.update(1);
      expect(g.spits, delivered);
      expect(g.farmWarehouse, greaterThan(0));
      g.money = 10;
      g.update(1);
      expect(g.spits, delivered + 1);
      expect(g.money, closeTo(9.5, 0.001));
    },
  );

  test(
    'Kleine Farm behält Tier- und Torprozess, Trucks holen dessen Spieße',
    () {
      final c = baseConfig.copyWith(
        farmOwned: true,
        truckLevel: 1,
        farmInterval: 1,
        gateProcessSeconds: 0.1,
      );
      final g = GameState(
        config: c,
        farmAnimals: 4,
        money: 10,
        herdConfig: const HerdConfig(loveChance: 0),
      );
      // Das Tier läuft wirklich zur Tür, danach holt der Truck den Spieß.
      for (var t = 0; t < 1200 && g.spits == 0; t++) {
        g.update(0.05);
      }
      expect(g.farmAnimals, inInclusiveRange(2, 3));
      expect(g.gate.output, isEmpty);
      expect(g.spits, greaterThanOrEqualTo(1));
      expect(g.money, lessThan(10));
    },
  );

  test(
    'Qualitätsbuff fällt bei Versorgungsengpass weg und kommt mit Abzug zurück',
    () {
      final levels = {'farmland': 1, 'tierart': 1};
      final c = buildConfig(levels);
      final g = GameState(
        config: c,
        levels: levels,
        spits: 1,
        satisfaction: 100,
      );
      final boosted = g.salePrice();
      expect(g.effectiveSatisfaction, 115);
      g.meatLeft = 0;
      expect(g.useStoredSpit(), isTrue);
      g.meatLeft = 0;
      g.update(0.01);
      expect(g.farmSupplyLost, isTrue);
      expect(g.effectiveSatisfaction, 100);
      expect(g.salePrice(), lessThan(boosted));
      g.gate.restore(1);
      expect(g.collectAllGateSpits(), 1);
      expect(g.effectiveSatisfaction, closeTo(115 * 0.9, 1e-9));
      expect(g.farmQualityPenalty, closeTo(11.5, 1e-9));
      final save = SaveData(
        levels: levels,
        spits: g.spits,
        satisfaction: g.satisfaction,
        farmSupplyLost: g.farmSupplyLost,
        farmQualityPenalty: g.farmQualityPenalty,
        farmMeatActive: g.farmMeatActive,
      );
      final restored = SaveData.fromJson(save.toJson());
      final copy = GameState(
        config: c,
        levels: restored.levels,
        spits: restored.spits,
        satisfaction: restored.satisfaction,
        farmQualityPenalty: restored.farmQualityPenalty,
        farmMeatActive: restored.farmMeatActive,
      );
      expect(
        copy.effectiveSatisfaction,
        closeTo(g.effectiveSatisfaction, 1e-9),
      );
    },
  );
}
