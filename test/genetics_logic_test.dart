import 'package:doenerklicker/game/config.dart';
import 'package:doenerklicker/game/config/herd_config.dart';
import 'package:doenerklicker/game/game_state.dart';
import 'package:doenerklicker/game/save_store.dart';
import 'package:flutter_test/flutter_test.dart';

GameState lab({double money = 5000000}) {
  final levels = {'farmland': 1, 'tierart': 5};
  return GameState(config: buildConfig(levels), levels: levels, money: money);
}

void main() {
  test(
    'Forschung prüft Freischaltung, Geld, Voraussetzungen und Einmalkauf',
    () {
      final locked = GameState(money: 5000000);
      expect(locked.researchTrait('marmorierung'), isFalse);
      final game = lab(money: 25000);
      expect(game.researchTrait('unknown'), isFalse);
      expect(game.researchTrait('doppelmuskel'), isFalse);
      var saved = 0;
      game.onChanged = () => saved++;
      expect(game.researchTrait('marmorierung'), isTrue);
      expect(game.money, 0);
      expect(saved, 1);
      expect(game.researchTrait('marmorierung'), isFalse);
      expect(game.researchTrait('doppelmuskel'), isFalse);
      expect(game.researchedTraits, {'marmorierung'});
    },
  );

  test('Zucht braucht erforschte Traits und zieht Kosten nur einmal ab', () {
    final game = lab();
    expect(game.crossGenes('huhn', 'rind', ['marmorierung']), isFalse);
    expect(game.researchTrait('marmorierung'), isTrue);
    final cost = GeneticsConfig.crossCost(1);
    final money = game.money;
    expect(game.crossGenes('huhn', 'rind', ['marmorierung']), isTrue);
    expect(game.money, money - cost);
    expect(game.geneStrength('marmorierung'), 2);
    expect(
      game.config.satisfactionGain,
      greaterThan(buildConfig(game.levels).satisfactionGain),
    );
    expect(game.crossGenes('huhn', 'rind', ['marmorierung']), isFalse);
    expect(game.money, money - cost);
    expect(
      game.crossGenes('huhn', 'rind', List.filled(4, 'marmorierung')),
      isFalse,
    );
    expect(game.crossGenes('unknown', 'rind', const []), isFalse);
    expect(
      game.crossGenes('huhn', 'rind', ['marmorierung', 'marmorierung']),
      isFalse,
    );
  });

  test('Fleisch, Preis, Garung, Farm und Herde reagieren auf Traits', () {
    final game = lab();
    final before = game.config;
    final basePrice = game.salePrice();
    expect(game.researchTrait('marmorierung'), isTrue);
    expect(game.config.satisfactionGain, greaterThan(before.satisfactionGain));
    expect(game.researchTrait('doppelmuskel'), isTrue);
    expect(game.config.wearPerFullCut, lessThan(before.wearPerFullCut));
    expect(game.researchTrait('saftdruesen'), isTrue);
    expect(game.config.minDone, lessThan(before.minDone));
    expect(game.effectiveSatisfaction, 0);
    game.spits = 1;
    game.update(0.01);
    expect(game.effectiveSatisfaction, greaterThan(0));
    expect(game.researchTrait('goldfett'), isTrue);
    expect(game.salePrice(), greaterThan(basePrice));
    expect(game.researchTrait('schnellwuchs'), isTrue);
    expect(game.herd.config.growTime, lessThan(25));
    expect(
      game.herd.config.leaveSpeedFactor,
      greaterThan(herdConfig.leaveSpeedFactor),
    );
    expect(game.researchTrait('vielfrass'), isTrue);
    expect(game.config.wearPerFullCut, lessThan(before.wearPerFullCut / 1.2));
    expect(game.researchTrait('riesenwuchs'), isTrue);
    expect(game.config.gateSpitsPerAnimal, 2);
    game.gate
      ..reserve()
      ..enter(game.config);
    game.gate.update(30, game.config);
    expect(game.gate.output, hasLength(2));
    expect(game.collectAllGateSpits(), 2);
    expect(game.researchTrait('zeitraffer'), isTrue);
    expect(game.config.farmInterval, before.farmInterval / 2);
    expect(game.researchTrait('kuschelgen'), isTrue);
    expect(game.herd.loveChanceMultiplier, greaterThan(1));
    expect(game.researchTrait('zwillinge'), isTrue);
    expect(game.herd.extraBirths, 1);
    expect(game.researchTrait('herdentrieb'), isTrue);
    game.gate.restore(2);
    game.update(0.01);
    expect(game.spits, 5);
    expect(game.gate.output, isEmpty);
    expect(game.researchTrait('drillinge'), isTrue);
    expect(game.herd.extraBirths, 3);
    expect(game.researchTrait('chimaere'), isTrue);
    expect(game.geneStrength('marmorierung'), 2);
    expect(game.herd.extraBirths, 6);
    expect(game.buyUpgrade('dichte'), isTrue);
    expect(game.herd.extraBirths, 6);
    game.reset();
    expect(game.researchedTraits, isEmpty);
    expect(game.activeCross, isNull);
    expect(game.herd.extraBirths, 0);
  });

  test('Genetik übersteht Speichern und Laden auch bei alten Spielständen', () {
    final game = lab();
    game.researchTrait('marmorierung');
    game.crossGenes('huhn', 'rind', ['marmorierung']);
    final saved = SaveData(
      levels: game.levels,
      money: game.money,
      researchedTraits: game.researchedTraits.toList(),
      activeCross: game.activeCross,
    );
    final restored = SaveData.fromJson(saved.toJson());
    final copy = GameState(
      config: buildConfig(restored.levels),
      levels: restored.levels,
      money: restored.money,
      researchedTraits: restored.researchedTraits,
      activeCross: restored.activeCross,
    );
    expect(copy.activeCross?.parentB, 'rind');
    expect(copy.geneStrength('marmorierung'), 2);
    expect(SaveData.fromJson(const {}).researchedTraits, isEmpty);
    expect(SaveData.fromJson(const {}).activeCross, isNull);
    expect(
      GeneCross.fromJson({'parentA': 'oops', 'parentB': 'rind', 'traits': []}),
      isNull,
    );
  });
}
