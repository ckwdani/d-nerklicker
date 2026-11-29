import 'package:doenerklicker/game/classic_ui.dart';
import 'package:doenerklicker/game/config.dart';
import 'package:doenerklicker/game/game_state.dart';
import 'package:doenerklicker/game/genetics_lab.dart';
import 'package:doenerklicker/game/shop_ui.dart';
import 'package:doenerklicker/game/upgrade_board.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _board(
  GameState game,
  ValueChanged<String> onBuy, {
  bool farm = false,
  bool chain = false,
}) => MaterialApp(
  home: Scaffold(
    body: Align(
      alignment: Alignment.centerRight,
      child: SizedBox(
        width: 280,
        child: ClassicUpgradeBoard(
          game: game,
          onBuy: onBuy,
          farmMode: farm,
          chainMode: chain,
        ),
      ),
    ),
  ),
);

Future<Set<String>> _upgradeKeys(WidgetTester tester, Widget board) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Center(child: SizedBox(width: 400, height: 580, child: board)),
      ),
    ),
  );
  final keys = <String>{};
  final scrollable = find.descendant(
    of: find.byKey(const ValueKey('upgrade-list')),
    matching: find.byType(Scrollable),
  );
  // Collect through the whole lazy viewport, not just initially mounted rows.
  for (var i = 0; i < 100; i++) {
    keys.addAll(
      find
          .byWidgetPredicate((widget) {
            final key = widget.key;
            return key is ValueKey<String> &&
                key.value.startsWith('upgrade-') &&
                key.value != 'upgrade-list';
          })
          .evaluate()
          .map((element) => (element.widget.key! as ValueKey<String>).value),
    );
    final position = tester.state<ScrollableState>(scrollable).position;
    if (position.pixels >= position.maxScrollExtent) return keys;
    await tester.drag(scrollable, const Offset(0, -400));
    await tester.pumpAndSettle();
  }
  fail('Upgrade list did not reach its end');
}

void main() {
  final starterLevels = {
    for (final upgrade in upgrades) upgrade.id: nextTierUnlockLevel,
  };
  final paritySaves = <String, Map<String, int>>{
    'new game': {},
    'partial starter': {'drehung': 1},
    'legacy farmland only': {'farmland': 1},
    'legacy renovation only': {'renovierung': 5},
    'legacy farm and chain without starter tier': {
      'farmland': 1,
      'renovierung': 5,
      'schneider': 1,
    },
    'second tier': starterLevels,
    'professional tier': {...starterLevels, 'farmland': 1},
    'chain tier': {...starterLevels, 'farmland': 1, 'renovierung': 5},
    'licensed chain and robot': {
      ...starterLevels,
      'farmland': 1,
      'renovierung': 5,
      'franchise': 1,
      'schneider': 1,
    },
  };
  for (final save in paritySaves.entries) {
    testWidgets('Classic/photo upgrade key parity: ${save.key}', (
      tester,
    ) async {
      final game = GameState(
        levels: save.value,
        config: buildConfig(save.value),
        money: 1e12,
      );
      final classic = await _upgradeKeys(
        tester,
        ClassicUpgradeBoard(game: game, onBuy: (_) {}),
      );
      final photo = await _upgradeKeys(
        tester,
        ShopUpgradeBoard(game: game, onBuy: (_) {}),
      );
      final expected = {
        for (final upgrade in [
          ...upgrades,
          if (nextTierUnlocked(save.value)) ...tierTwoUpgrades,
          if (hasFarmland(save.value)) ...profiUpgrades,
          if (chainUnlocked(save.value)) ...chainUpgrades,
        ])
          'upgrade-${upgrade.id}',
      };
      expect(classic, photo);
      expect(classic, expected);
      expect(tester.takeException(), isNull);
    });
  }

  for (final size in [const Size(320, 568), const Size(844, 390)]) {
    testWidgets('Classic chrome fits fixed slots at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var toggled = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                const SizedBox(
                  height: 108,
                  child: ClassicHeader(
                    satisfaction: ClassicCounter(
                      icon: Icons.sentiment_satisfied,
                      value: '100 %',
                      label: 'Zufriedenheit',
                      green: true,
                    ),
                    money: ClassicCounter(
                      icon: Icons.euro,
                      value: '123.456.789',
                      label: 'Kasse',
                    ),
                    stock: ClassicCounter(
                      icon: Icons.storefront,
                      value: '1000',
                      label: 'Dueruem',
                    ),
                  ),
                ),
                const Spacer(),
                SizedBox(
                  height: 100,
                  child: ClassicFooter(
                    skin: ClassicButton(
                      label: 'Foto',
                      onPressed: () => toggled++,
                    ),
                    meat: const ClassicMeatCounter(meatLeft: .7, spits: 100),
                    sound: IconButton(
                      onPressed: () {},
                      icon: const Icon(Icons.volume_up),
                    ),
                    reset: ClassicButton(
                      label: 'Wirklich neu starten?',
                      onPressed: () {},
                    ),
                    upgrades: ClassicButton(
                      label: 'Upgrades',
                      onPressed: () {},
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Foto'));
      expect(toggled, 1);
      expect(
        tester.getBottomLeft(find.text('Foto')).dx,
        lessThan(size.width / 3),
      );
    });
  }

  testWidgets('Purchases delegate once without mutating the shared game', (
    tester,
  ) async {
    final game = GameState(money: 1e9);
    final bought = <String>[];
    await tester.pumpWidget(_board(game, bought.add));
    await tester.tap(find.byKey(const ValueKey('buy-drehung')));
    await tester.pump();
    expect(bought, ['drehung']);
    expect(game.levelOf('drehung'), 0);
    expect(game.money, 1e9);
    expect(find.byType(AluFrame), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Unavailable purchases do not invoke callbacks', (tester) async {
    final bought = <String>[];
    await tester.pumpWidget(_board(GameState(), bought.add));
    final price = tester.widget<PriceTag>(
      find.byKey(const ValueKey('buy-drehung')),
    );
    expect(price.enabled, isFalse);
    await tester.tap(find.byKey(const ValueKey('buy-drehung')));
    expect(bought, isEmpty);
  });

  testWidgets('Farm and chain modes retain their entries and callbacks', (
    tester,
  ) async {
    final levels = <String, int>{'farmland': 1, 'franchise': 1};
    final game = GameState(
      levels: levels,
      config: buildConfig(levels),
      money: 1e12,
    );
    final bought = <String>[];
    await tester.pumpWidget(_board(game, bought.add, farm: true));
    expect(
      find.byKey(ValueKey('buy-${farmUpgrades.first.id}')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(ValueKey('buy-${farmUpgrades.first.id}')));
    expect(bought, [farmUpgrades.first.id]);
    await tester.scrollUntilVisible(
      find.byType(GeneticsEntryCard),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.byType(GeneticsEntryCard), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_board(game, bought.add, chain: true));
    expect(find.byKey(const ValueKey('chain-tier')), findsOneWidget);
    expect(
      find.byKey(ValueKey('upgrade-${chainUpgrades.first.id}')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Owned robot expands nested upgrades and routes their purchases',
    (tester) async {
      final levels = <String, int>{
        for (final upgrade in upgrades) upgrade.id: nextTierUnlockLevel,
        'farmland': 1,
        'schneider': 1,
      };
      final game = GameState(
        levels: levels,
        config: buildConfig(levels),
        money: 1e12,
      );
      final bought = <String>[];
      await tester.pumpWidget(_board(game, bought.add));
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('subs-schneider')),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('subs-schneider')));
      await tester.pump();
      final key = ValueKey('buy-${cutterUpgrades.first.id}');
      await tester.scrollUntilVisible(
        find.byKey(key),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(key));
      expect(bought, [cutterUpgrades.first.id]);
      expect(tester.takeException(), isNull);
    },
  );
}
