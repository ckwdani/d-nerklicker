import 'package:doenerklicker/game/config.dart';
import 'package:doenerklicker/game/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Kostenfunktionen', () {
    test('Standard bleibt exponentiell', () {
      final u = upgradeById('heizung')!;
      expect(u.costFunction, CostGrowth.exponential);
      expect(u.nextCost(0), 140);
      expect(u.nextCost(2), closeTo(140 * 1.2 * 1.2, 0.01));
      expect(u.nextCost(2, CostGrowth.exponential), u.nextCost(2));
    });

    test('Kurven lassen sich übergeben', () {
      final u = upgradeById('heizung')!;
      // Stufe 1 kostet bei exponentiell, linear und quadratisch gleich viel.
      for (final f in [
        CostGrowth.exponential,
        CostGrowth.linear,
        CostGrowth.quadratic,
      ]) {
        expect(u.nextCost(1, f), closeTo(168, 0.01));
      }
      expect(u.nextCost(10, CostGrowth.linear), closeTo(140 * 3, 0.01));
      expect(u.nextCost(10, CostGrowth.quadratic), closeTo(140 * 21, 0.01));
      expect(u.nextCost(3, CostGrowth.logarithmic), closeTo(140 * 1.4, 0.01));
      for (final f in CostGrowth.values) {
        expect(f.factor(2, 0), 1);
        expect(f.factor(2, 5), lessThan(f.factor(2, 6)));
      }
    });
  });

  group('Zweiseitig', () {
    test('erst ab Heating-Stufe 20 kaufbar und angeboten', () {
      final u = upgradeById(twoSidedHeatingId)!;
      expect(upgradeAvailable(u, const {'heizung': 19}), isFalse);
      expect(upgradeAvailable(u, const {'heizung': 20}), isTrue);
      expect(
        offeredStartUpgrades(const {'heizung': 19}).map((u) => u.id),
        ['drehung', 'heizung', 'messer'],
      );
      expect(
        offeredStartUpgrades(const {'heizung': 20}).map((u) => u.id),
        ['drehung', 'heizung', twoSidedHeatingId, 'messer'],
      );
    });

    test('steigt wie das Heating und zählt nicht für die nächste Reihe', () {
      final heating = upgradeById('heizung')!;
      final u = upgradeById(twoSidedHeatingId)!;
      expect(u.nextCost(0), heating.nextCost(twoSidedUnlockLevel));
      expect(u.nextCost(3), closeTo(heating.nextCost(23), 0.05));
      final a = buildConfig(const {'heizung': 20});
      final b = buildConfig(const {'heizung': 20, twoSidedHeatingId: 2});
      expect(b.cookRate / a.cookRate, closeTo(1 + 0.3 * 2, 1e-12));
      expect(
        nextTierUnlocked(const {'drehung': 5, 'heizung': 5, 'messer': 5}),
        isTrue,
      );
    });

    test('im Spiel kaufbar', () {
      final g = GameState()..money = 1e9;
      expect(g.buyUpgrade(twoSidedHeatingId), isFalse);
      g.levels['heizung'] = 20;
      expect(g.buyUpgrade(twoSidedHeatingId), isTrue);
      expect(g.levelOf(twoSidedHeatingId), 1);
    });
  });

  group('Dichteres Dönerfleisch', () {
    test('36 Stufen mit Namen (Normal plus 35)', () {
      final u = upgradeById('dichte')!;
      expect(u.maxLevel, 35);
      for (var l = 0; l <= 35; l++) {
        expect(u.levelName(l), isNotNull);
      }
      expect(densityNames.toSet().length, densityNames.length);
    });

    test('Spießpreis verdoppelt sich, Farmbedarf steigt langsamer', () {
      for (var l = 1; l <= 35; l++) {
        final c = buildConfig({'dichte': l});
        final prev = buildConfig({'dichte': l - 1});
        expect(c.newSpitCost, closeTo(prev.newSpitCost * 2, 1e-6));
        expect(c.farmSpitsPerRefill, densityFarmSpits(l));
        expect(
          c.farmSpitsPerRefill,
          greaterThanOrEqualTo(prev.farmSpitsPerRefill),
        );
        expect(
          c.farmSpitsPerRefill / baseConfig.farmSpitsPerRefill,
          lessThan(c.newSpitCost / baseConfig.newSpitCost),
        );
      }
      expect(densityFarmSpits(0), 1);
      expect(densityFarmSpits(1), 1);
      expect(densityFarmSpits(2), 2);
      expect(densityFarmSpits(35), 18);
    });

    test('Lager braucht genug Farm-Spieße', () {
      final g = GameState();
      g.levels['dichte'] = 4;
      g.applyConfig(buildConfig(g.levels));
      expect(g.config.farmSpitsPerRefill, 3);
      g.meatLeft = 0;
      g.spits = 2;
      expect(g.canUseStoredSpit, isFalse);
      expect(g.useStoredSpit(), isFalse);
      g.spits = 4;
      expect(g.useStoredSpit(), isTrue);
      expect(g.spits, 1);
      expect(g.meatLeft, 1);
    });
  });
}
