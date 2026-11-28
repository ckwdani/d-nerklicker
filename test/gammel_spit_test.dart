import 'dart:math' as math;
import 'dart:ui';

import 'package:doenerklicker/game/config.dart';
import 'package:doenerklicker/game/game_state.dart';
import 'package:doenerklicker/game/save_store.dart';
import 'package:doenerklicker/strings/feedback.dart';
import 'package:flutter_test/flutter_test.dart';

GameState _game() {
  final g = GameState(random: math.Random(1));
  g.layout = ShopLayout.fromSize(const Size(400, 850));
  return g;
}

CutResult _swipe(GameState g) {
  final l = g.layout!;
  final h = l.bot - l.top;
  g.startCut(Offset(l.cx, l.top + h * 0.05));
  for (var f = 0.05; f <= 0.95; f += 0.02) {
    g.moveCut(Offset(l.cx, l.top + h * f));
  }
  return g.endCut();
}

void main() {
  test('Gammelgrad hängt am bezahlten Anteil', () {
    expect(GameState.rotForPayment(120, 120), 0);
    expect(GameState.rotForPayment(500, 120), 0);
    expect(GameState.rotForPayment(90, 120), closeTo(0.25, 1e-9));
    expect(GameState.rotForPayment(30, 120), closeTo(0.75, 1e-9));
    expect(GameState.rotForPayment(0, 120), 1);
    expect(GameState.rotForPayment(-5, 120), 1);
  });

  test('Zu wenig Geld gibt einen Gammelspieß, genug Geld einen frischen', () {
    final g = _game();
    final cost = g.config.newSpitCost;
    g.meatLeft = 0;
    g.money = cost / 4;
    expect(g.nextSpitRot, closeTo(0.75, 1e-9));
    g.buyNewSpit();
    expect(g.money, 0);
    expect(g.meatLeft, 1);
    expect(g.spitRot, closeTo(0.75, 1e-9));
    expect(g.spitGammel, isTrue);

    g.meatLeft = 0;
    g.money = cost;
    g.buyNewSpit();
    expect(g.spitRot, 0);
    expect(g.spitGammel, isFalse);
  });

  test('Spieß vom Farm-Lager ist immer frisch', () {
    final g = _game()
      ..spitRot = 1
      ..meatLeft = 0
      ..spits = 1;
    expect(g.useStoredSpit(), isTrue);
    expect(g.spitRot, 0);
  });

  test('Schnitte vom Gammelspieß kosten Zufriedenheit', () {
    final fresh = _game()..satisfaction = 50;
    final rotten = _game()
      ..satisfaction = 50
      ..spitRot = 1;
    final half = _game()
      ..satisfaction = 50
      ..spitRot = 0.5;
    expect(_swipe(fresh), CutResult.scored);
    expect(_swipe(rotten), CutResult.scored);
    expect(_swipe(half), CutResult.scored);
    final gain = fresh.satisfaction - 50;
    expect(rotten.satisfaction, closeTo(50 + gain - 3, 1e-9));
    expect(half.satisfaction, closeTo(50 + gain - 1.5, 1e-9));
    expect(rotten.satisfaction, lessThan(50));
    expect(
      rotten.floats.map((f) => f.text),
      contains(isIn(FeedbackText.gammelLines[3])),
    );
  });

  test('Auch das Gerät verkauft Gammelfleisch mit Abzug', () {
    GameState cutter(double rot) => _game()
      ..applyConfig(baseConfig.copyWith(cutterOwned: true))
      ..satisfaction = 50
      ..spitRot = rot;
    final fresh = cutter(0), rotten = cutter(1);
    expect(fresh.autoCut(rawRoll: 0.99, sizeRoll: 0.5), CutResult.scored);
    expect(rotten.autoCut(rawRoll: 0.99, sizeRoll: 0.5), CutResult.scored);
    expect(rotten.satisfaction, closeTo(fresh.satisfaction - 3, 1e-9));
  });

  test('Der sichtbare Gammelgrad wechselt erst mit dem neuen Spieß', () {
    final g = _game()..money = 0;
    expect(g.shownRot, 0);
    g.meatLeft = 0;
    g.update(0.1); // Abnutz-Animation läuft noch.
    g.buyNewSpit();
    expect(g.spitRot, 1);
    expect(g.shownRot, 0);
    g.update(0.6);
    expect(g.shownRot, 1);
    g.reset();
    expect(g.spitRot, 0);
    expect(g.shownRot, 0);
  });

  test('Gammelstufen', () {
    expect(GameState.gammelStage(0), 0);
    expect(GameState.gammelStage(0.3), 1);
    expect(GameState.gammelStage(0.6), 2);
    expect(GameState.gammelStage(0.95), 3);
  });

  test('Gammelfleisch färbt sich grau-oliv', () {
    final fresh = meatArgb(1, 0, 1), rotten = meatArgb(1, 0, 1, 1, 1);
    int g(int argb) => (argb >> 8) & 0xFF;
    int r(int argb) => (argb >> 16) & 0xFF;
    expect(r(rotten), lessThan(r(fresh)));
    expect(g(rotten) / r(rotten), greaterThan(g(fresh) / r(fresh)));
    expect(meatArgb(0.5, 0.2, 1, 0, 1), meatArgb(0.5, 0.2, 1));
  });

  test('Gammelgrad wird gespeichert', () {
    final save = SaveData.fromJson(const SaveData(spitRot: 0.4).toJson());
    expect(save.spitRot, closeTo(0.4, 1e-9));
    expect(SaveData.fromJson({}).spitRot, 0);
    expect(SaveData.fromJson({'spitRot': 7}).spitRot, 1);
  });
}
