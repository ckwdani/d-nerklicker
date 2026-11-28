import 'package:doenerklicker/game/config.dart';
import 'package:doenerklicker/game/genetics_lab.dart';
import 'package:doenerklicker/strings/genetics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Map<String, int> levels) => MaterialApp(
  home: Builder(
    builder: (context) => Scaffold(
      body: Center(
        child: TextButton(
          onPressed: () =>
              openGeneticsLab(context, levels: levels, money: 123456),
          child: const Text('öffnen'),
        ),
      ),
    ),
  ),
);

Future<void> _open(WidgetTester tester, Map<String, int> levels) async {
  tester.view.physicalSize = const Size(1280, 860);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_app(levels));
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
    await _open(tester, {});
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

  testWidgets('Freigeschaltet: Kreuzen mit Traits zeigt Name und Preis', (
    tester,
  ) async {
    await _open(tester, {GeneticsConfig.animalUpgradeId: 5});
    expect(find.byKey(const ValueKey('genetics-locked')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('genetics-tab-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('species-a-huhn')));
    await tester.tap(find.byKey(const ValueKey('species-b-rind')));
    await tester.pump();
    final name = tester.widget<Text>(find.byKey(const ValueKey('cross-name')));
    expect(name.data, 'Rinderhuhn');
    for (final id in ['marmorierung', 'kuschelgen', 'zwillinge', 'goldfett']) {
      await tester.ensureVisible(find.byKey(ValueKey('cross-trait-$id')));
      await tester.tap(find.byKey(ValueKey('cross-trait-$id')));
      await tester.pump();
    }
    // Nur drei Plätze: der vierte Trait wird nicht übernommen.
    expect(find.text('Vererbte Traits (3/3)'), findsOneWidget);
    expect(
      find.text(GeneticsText.cross(GeneticsConfig.crossCost(3))),
      findsOneWidget,
    );
    await tester.ensureVisible(find.byKey(const ValueKey('cross-buy')));
    await tester.tap(find.byKey(const ValueKey('cross-buy')));
    await tester.pump();
    expect(find.text(GeneticsText.comingSoon), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('genetics-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('genetics-lab')), findsNothing);
  });
}
