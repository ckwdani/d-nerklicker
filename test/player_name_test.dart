import 'dart:convert';

import 'package:doenerklicker/game/player_name_prompt.dart';
import 'package:doenerklicker/game/save_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('Names trim whitespace, allow Unicode and cap whole graphemes', () {
    expect(const SaveData().playerName, '');
    expect(SaveData.normalizePlayerName(' \t\n '), '');
    expect(
      SaveData.normalizePlayerName('  Özlem 李 👨‍👩‍👧‍👦  '),
      'Özlem 李 👨‍👩‍👧‍👦',
    );
    final twelve = List.filled(
      12,
      'e\u0301👨‍👩‍👧‍👦',
    ).join().characters.take(12).toString();
    expect(SaveData.normalizePlayerName('  ${twelve}X  '), twelve);
    expect(SaveData.normalizePlayerName('12345678901 X'), '12345678901');
  });

  test(
    'Save roundtrip preserves names and every existing save field',
    () async {
      SharedPreferences.setMockInitialValues({});
      final store = await SaveStore.open();
      const data = SaveData(
        playerName: 'Özlem 👩🏽‍🍳',
        doener: 4,
        total: 17,
        levels: {'messer': 3},
        money: 12.5,
        satisfaction: 8.5,
        meatLeft: .4,
        stock: 2,
        farmTimer: 12.5,
        gateSpits: 1,
        spits: 3,
      );
      await store.save(data);
      expect(store.load().toJson(), data.toJson());
    },
  );

  test('Legacy saves keep their migration and start without a name', () {
    final data = SaveData.fromJson({'doener': 7, 'total': 9});
    expect(data.playerName, '');
    expect(data.money, 21);
    expect(data.doener, 7);
    expect(data.total, 9);
    expect(SaveData.fromJson({'doener': 7, 'money': 0}).money, 0);
    expect(SaveData.fromJson({'doener': 7, 'money': null}).money, 0);
    expect(SaveData.fromJson({'playerName': 42}).playerName, '');
  });

  test('Names are normalized when loading persisted saves', () async {
    final twelve = List.filled(12, '👩🏽‍🍳').join();
    SharedPreferences.setMockInitialValues({
      'duerum-proto': jsonEncode({
        'playerName': '  ${twelve}extra  ',
        'money': 0,
      }),
    });
    final store = await SaveStore.open();
    expect(store.load().playerName, twelve);
    expect(store.load().playerName.characters.length, 12);
  });

  testWidgets('Blank names cannot start through button or keyboard', (
    tester,
  ) async {
    final names = <String>[];
    await tester.pumpWidget(
      MaterialApp(home: PlayerNamePrompt(onSubmitted: names.add)),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
      isNull,
    );
    await tester.enterText(find.byType(TextField), '   ');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(names, isEmpty);
    expect(find.text('Bitte gib deinen Namen ein.'), findsOneWidget);
    expect(
      tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
      isNull,
    );
  });

  testWidgets('Keyboard submits a trimmed Unicode name', (tester) async {
    final names = <String>[];
    await tester.pumpWidget(
      MaterialApp(home: PlayerNamePrompt(onSubmitted: names.add)),
    );
    await tester.enterText(find.byType(TextField), '  Özlem 👩🏽‍🍳  ');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(names, ['Özlem 👩🏽‍🍳']);
  });

  testWidgets(
    'Input limits graphemes without splitting emoji and button submits',
    (tester) async {
      final names = <String>[];
      await tester.pumpWidget(
        MaterialApp(home: PlayerNamePrompt(onSubmitted: names.add)),
      );
      final twelve = List.filled(12, '👨‍👩‍👧‍👦').join();
      await tester.enterText(find.byType(TextField), '${twelve}X');
      await tester.pump();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        twelve,
      );
      await tester.tap(find.text('Laden eröffnen'));
      expect(names, [twelve]);
    },
  );

  testWidgets('Small keyboard viewport remains scrollable with large text', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 480));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.view.viewInsets = const FakeViewPadding(bottom: 220);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(1.5)),
          child: child!,
        ),
        home: PlayerNamePrompt(onSubmitted: (_) {}),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Chef');
    await tester.ensureVisible(find.byType(ElevatedButton));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(ElevatedButton).hitTestable(), findsOneWidget);
  });
}
