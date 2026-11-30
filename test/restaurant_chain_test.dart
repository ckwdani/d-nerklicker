import 'package:doenerklicker/game/config.dart';
import 'package:doenerklicker/game/game_state.dart';
import 'package:doenerklicker/game/save_store.dart';
import 'package:doenerklicker/main.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'preloaded_shop_art.dart';

const _palast = {
  'drehung': 5,
  'heizung': 5,
  'messer': 5,
  'farmland': 1,
  'renovierung': 5,
};

GameState _game(Map<String, int> levels, {double money = 0}) =>
    GameState(config: buildConfig(levels), levels: {...levels}, money: money);

void main() {
  setUpAll(preloadedShopArt);
  tearDownAll(disposePreloadedShopArt);
  test('Restaurant-Kette erscheint erst mit dem Döner-Palast', () {
    final franchise = upgradeById('franchise')!;
    final almost = {..._palast, 'renovierung': 4};
    expect(upgradeAvailable(franchise, almost), isFalse);
    expect(upgradeAvailable(franchise, _palast), isTrue);
    // Filialleiter und Marketing erst mit der Lizenz.
    expect(upgradeAvailable(upgradeById('filialleiter')!, _palast), isFalse);
    expect(
      upgradeAvailable(upgradeById('marketing')!, {..._palast, 'franchise': 1}),
      isTrue,
    );
  });

  test('Filiale kaufen braucht Lizenz und Geld', () {
    final site = siteById('vorstadt')!;
    final noLicense = _game(_palast, money: 1e9);
    expect(noLicense.buySite(site.id), isFalse);
    final g = _game({..._palast, 'franchise': 1}, money: site.cost - 1);
    expect(g.buySite(site.id), isFalse);
    g.money = site.cost;
    expect(g.buySite(site.id), isTrue);
    expect(g.money, 0);
    expect(g.ownsSite(site.id), isTrue);
    expect(g.buySite(site.id), isFalse);
  });

  test('Günstige Filiale zahlt jede Sekunde ihren Ertrag', () {
    final site = siteById('vorstadt')!;
    final g = _game({..._palast, 'franchise': 1}, money: site.cost);
    g.buySite(site.id);
    for (var i = 0; i < 100; i++) {
      g.update(0.05);
    }
    expect(g.money, closeTo(site.income * 5, 0.01));
  });

  test('Umkämpfter Standort startet im Minus und wird positiv', () {
    final site = restaurantSites.firstWhere(
      (s) => s.kind == SiteKind.contested,
    );
    expect(site.incomeAt(0), lessThan(0));
    expect(site.incomeAt(site.rampTime), site.income);
    expect(site.incomeAt(site.rampTime * 10), site.income);
    // Marketing verkürzt die Anlaufzeit.
    expect(site.incomeAt(site.rampTime / 2, rampFactor: 0.5), site.income);
    // Filialleiter verstärkt nur Gewinn, nie Verlust.
    expect(site.incomeAt(0, incomeFactor: 2), site.startIncome);
    expect(site.incomeAt(site.rampTime, incomeFactor: 2), site.income * 2);
  });

  test('Verluste leeren die Kasse, aber nie ins Minus', () {
    final site = restaurantSites.firstWhere(
      (s) => s.kind == SiteKind.contested,
    );
    final g = _game({..._palast, 'franchise': 1}, money: site.cost + 1);
    g.buySite(site.id);
    for (var i = 0; i < 100; i++) {
      g.update(0.05);
    }
    expect(g.money, 0);
    expect(g.branchIncome, lessThan(0));
  });

  test('Filialen werden gespeichert und geladen', () {
    const data = SaveData(restaurants: {'campus': 42.5}, mapVisited: true);
    final back = SaveData.fromJson(Map<String, dynamic>.from(data.toJson()));
    expect(back.restaurants, {'campus': 42.5});
    expect(back.mapVisited, isTrue);
    // Unbekannte Standorte fallen beim Laden ins Spiel raus.
    final g = GameState(restaurants: {'gibtsnicht': 3, 'campus': 1});
    expect(g.restaurants.keys, ['campus']);
  });

  testWidgets('Restaurantkarte öffnet sich und kauft eine Filiale', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1440, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({});
    final store = await SaveStore.open();
    await store.save(
      const SaveData(
        playerName: 'Ali',
        levels: {..._palast, 'franchise': 1},
        farmVisited: true,
        money: 50000,
      ),
    );
    await tester.pumpWidget(
      DoenerklickerApp(store: store, preloadedArt: await preloadedShopArt()),
    );
    await tester.pump(const Duration(milliseconds: 100));
    final panel = find.byKey(const ValueKey('map-panel'));
    expect(tester.getRect(panel).right, lessThanOrEqualTo(0));
    await tester.tap(find.byKey(const ValueKey('map-button')));
    for (var i = 0; i < 25; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(tester.getRect(panel).left, 0);
    // Die Leiste zeigt nur die Kette, das Farm-Schild weicht.
    expect(find.byKey(const ValueKey('upgrade-filialleiter')), findsOneWidget);
    expect(find.byKey(const ValueKey('upgrade-messer')), findsNothing);
    expect(find.byKey(const ValueKey('farm-button')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('site-vorstadt')));
    await tester.pump(const Duration(milliseconds: 20));
    expect(find.byKey(const ValueKey('site-info')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('site-buy')));
    await tester.pump(const Duration(milliseconds: 20));
    expect(store.load().restaurants.keys, contains('vorstadt'));
    expect(store.load().mapVisited, isTrue);
  });

  testWidgets('Ohne Lizenz gibt es kein Kartenschild', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = await SaveStore.open();
    await store.save(
      const SaveData(playerName: 'Ali', levels: _palast, farmVisited: true),
    );
    await tester.binding.setSurfaceSize(const Size(1100, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      DoenerklickerApp(store: store, preloadedArt: await preloadedShopArt()),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const ValueKey('map-button')), findsNothing);
    // Die Lizenz bleibt auf dem fotografischen Upgrade-Board erreichbar.
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('upgrade-franchise')),
      300,
      scrollable: find.descendant(
        of: find.byKey(const ValueKey('upgrade-list')),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      find.byKey(const ValueKey('upgrade-franchise')).hitTestable(),
      findsOneWidget,
    );
  });
}
