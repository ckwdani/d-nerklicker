import 'package:doenerklicker/game/config.dart';
import 'package:doenerklicker/game/genetics_lab.dart';
import 'package:doenerklicker/game/game_state.dart';
import 'package:doenerklicker/strings/genetics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(GameState game) => MaterialApp(
  home: Builder(
    builder: (context) => Scaffold(
      body: Center(
        child: TextButton(
          onPressed: () => openGeneticsLab(context, game: game),
          child: const Text('öffnen'),
        ),
      ),
    ),
  ),
);

Future<void> _open(WidgetTester tester, GameState game) async {
  tester.view.physicalSize = const Size(1280, 860);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_app(game));
  await tester.tap(find.text('öffnen'));
  await tester.pumpAndSettle();
}

void main() {
  group('Gen-Labor Config', () {
    test('Freischaltung ab Tierart Stufe 5', () {
      expect(geneticsUnlocked({}), isFalse);
      expect(geneticsUnlocked({GeneticsConfig.animalUpgradeId: 4}), isFalse);
      expect(geneticsUnlocked({GeneticsConfig.animalUpgradeId: 5}), isTrue);
    });

    test('Jeder Trait hat gültige Voraussetzungen auf tieferen Stufen', () {
      final ids = geneTraits.map((t) => t.id).toSet();
      expect(ids.length, geneTraits.length);
      for (final t in geneTraits) {
        expect(
          t.tier,
          inInclusiveRange(1, GeneticsConfig.traitCostPerTier.length),
        );
        for (final r in t.requires) {
          expect(ids, contains(r));
          expect(geneTrait(r).tier, lessThan(t.tier));
        }
      }
    });

    test('Kreuzungsnamen', () {
      final huhn = geneSpecies.firstWhere((s) => s.id == 'huhn');
      final rind = geneSpecies.firstWhere((s) => s.id == 'rind');
      final kobe = geneSpecies.firstWhere((s) => s.id == 'kobe');
      expect(crossName(rind, huhn), 'Rinderhuhn');
      expect(crossName(huhn, huhn), 'Reinrassiges Huhn');
      expect(crossName(kobe, rind), 'Korind');
      expect(GeneticsConfig.crossCost(2), 90000);
    });
  });

  testWidgets('Gesperrtes Labor zeigt Vorschau, Knöpfe sind aus', (
    tester,
  ) async {
    await _open(tester, GameState());
    expect(find.byKey(const ValueKey('genetics-lab')), findsOneWidget);
    expect(find.byKey(const ValueKey('genetics-locked')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('trait-goldfett')));
    await tester.pump();
    expect(find.byKey(const ValueKey('trait-detail-goldfett')), findsOneWidget);
    final buy = tester.widget<FilledButton>(
      find.byKey(const ValueKey('trait-buy')),
    );
    expect(buy.onPressed, isNull);
  });

  testWidgets(
    'Erforschte Traits lassen sich in der aktiven Zuchtlinie kreuzen',
    (tester) async {
      final levels = {'farmland': 1, GeneticsConfig.animalUpgradeId: 5};
      final game = GameState(
        config: buildConfig(levels),
        levels: levels,
        money: 500000,
      );
      await _open(tester, game);
      expect(find.byKey(const ValueKey('genetics-locked')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('trait-marmorierung')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('trait-buy')));
      await tester.pump();
      expect(game.researchedTraits, contains('marmorierung'));
      await tester.tap(find.byKey(const ValueKey('genetics-tab-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('species-a-huhn')));
      await tester.tap(find.byKey(const ValueKey('species-b-rind')));
      await tester.pump();
      final name = tester.widget<Text>(
        find.byKey(const ValueKey('cross-name')),
      );
      expect(name.data, 'Rinderhuhn');
      await tester.ensureVisible(
        find.byKey(const ValueKey('cross-trait-marmorierung')),
      );
      await tester.tap(find.byKey(const ValueKey('cross-trait-marmorierung')));
      await tester.pump();
      expect(find.text('Vererbte Traits (1/3)'), findsOneWidget);
      expect(
        find.text(GeneticsText.cross(GeneticsConfig.crossCost(1))),
        findsOneWidget,
      );
      final before = game.money;
      await tester.ensureVisible(find.byKey(const ValueKey('cross-buy')));
      await tester.tap(find.byKey(const ValueKey('cross-buy')));
      await tester.pump();
      expect(game.activeCross?.traits, ['marmorierung']);
      expect(game.money, before - GeneticsConfig.crossCost(1));
      expect(find.text(GeneticsText.activeCross('Rinderhuhn')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('genetics-close')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('genetics-lab')), findsNothing);
    },
  );
}
