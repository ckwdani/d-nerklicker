import 'dart:math';
import 'dart:ui';

import 'package:doenerklicker/game/config.dart';
import 'package:doenerklicker/game/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

GameState _game() => GameState(
  random: Random(13),
  config: baseConfig.copyWith(cookRate: 0, rotSpeed: 0, minDone: .5),
)..layout = ShopLayout.fromSize(const Size(800, 600));

Offset _point(GameState game, double height) {
  final layout = game.layout!;
  return Offset(layout.cx, layout.top + (layout.bot - layout.top) * height);
}

void main() {
  test('crisp contact tracks actual meat removal, not portion completion', () {
    final game = _game();
    game.startCut(_point(game, .1));
    expect(game.shavingContact, ShavingContact.none);
    game.moveCut(_point(game, .2));
    expect(game.shavingContact, ShavingContact.crisp);
    expect(game.doener, 0);
    game.moveCut(_point(game, .4));
    expect(game.shavingContact, ShavingContact.crisp);
    game.endCut();
    expect(game.shavingContact, ShavingContact.none);
  });

  test('raw meat never produces crisp contact', () {
    final game = _game();
    game.done.fillRange(0, game.done.length, .49);
    game.startCut(_point(game, .1));
    game.moveCut(_point(game, .8));
    expect(game.shavingContact, ShavingContact.raw);
    game.endCut();
    expect(game.shavingContact, ShavingContact.none);
    expect(game.doener, 0);
  });

  test('contact uses the same per-cell threshold as cooked-meat scoring', () {
    final game = _game();
    game.done.fillRange(0, game.done.length, .5);
    game.startCut(_point(game, .1));
    game.moveCut(_point(game, .7));
    expect(game.shavingContact, ShavingContact.crisp);
  });

  test(
    'one movement ending in raw meat does not retain earlier crisp contact',
    () {
      final game = _game();
      for (var i = 0; i < game.done.length; i++) {
        game.done[i] = i % game.rows < game.rows / 2 ? 1 : 0;
      }
      game.startCut(_point(game, .1));
      game.moveCut(_point(game, .35));
      expect(game.shavingContact, ShavingContact.crisp);
      game.moveCut(_point(game, .9));
      expect(game.shavingContact, ShavingContact.raw);
    },
  );

  test('the rasp can restart when crossing back into a browned patch', () {
    final game = _game();
    for (var i = 0; i < game.done.length; i++) {
      final row = i % game.rows;
      game.done[i] = row < game.rows * .45 || row > game.rows * .7 ? 1 : 0;
    }
    game.startCut(_point(game, .1));
    game.moveCut(_point(game, .35));
    expect(game.shavingContact, ShavingContact.crisp);
    game.moveCut(_point(game, .65));
    expect(game.shavingContact, ShavingContact.raw);
    game.moveCut(_point(game, .95));
    expect(game.shavingContact, ShavingContact.crisp);
  });

  test('mesh-row duplicates do not masquerade as fresh raw cuts', () {
    final game = _game();
    game.startCut(_point(game, .1));
    final position = _point(game, .3);
    game.moveCut(position);
    expect(game.shavingContact, ShavingContact.crisp);
    var duplicate = false;
    for (var i = 1; i <= 20; i++) {
      game.moveCut(position + Offset(0, i * .01));
      expect(game.shavingContact, isNot(ShavingContact.raw));
      duplicate |= game.shavingContact == ShavingContact.unchanged;
    }
    expect(duplicate, isTrue);
  });

  test('outside, stationary and forbidden upwards movement are silent', () {
    final game = _game();
    game.startCut(_point(game, .1));
    game.moveCut(_point(game, .4));
    expect(game.shavingContact, ShavingContact.crisp);
    game.moveCut(
      Offset(game.layout!.cx + game.layout!.rt * 3, _point(game, .6).dy),
    );
    expect(game.shavingContact, ShavingContact.none);
    game.endCut();
    game.startCut(_point(game, .9));
    game.moveCut(_point(game, .5));
    expect(game.shavingContact, ShavingContact.none);
    game.moveCut(_point(game, .5));
    expect(game.shavingContact, ShavingContact.none);
  });

  test('golden-knife upwards cuts use the same crisp contact gate', () {
    final game = _game();
    game.applyConfig(game.config.copyWith(cutBothWays: true));
    game.startCut(_point(game, .9));
    game.moveCut(_point(game, .5));
    expect(game.shavingContact, ShavingContact.crisp);
    game.done.fillRange(0, game.done.length, 0);
    game.moveCut(_point(game, .8));
    expect(game.shavingContact, ShavingContact.raw);
  });

  test(
    'reset, missing layout and an empty spit cannot leave stale contact',
    () {
      final game = _game();
      game.startCut(_point(game, .1));
      game.moveCut(_point(game, .4));
      expect(game.shavingContact, ShavingContact.crisp);
      game.reset();
      expect(game.shavingContact, ShavingContact.none);
      game.meatLeft = 0;
      game.startCut(_point(game, .1));
      game.moveCut(_point(game, .7));
      expect(game.shavingContact, ShavingContact.none);
      game.layout = null;
      game.moveCut(const Offset(200, 500));
      expect(game.shavingContact, ShavingContact.none);
    },
  );
}
