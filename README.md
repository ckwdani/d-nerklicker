# Dönerklicker

Ein Klicker-Spiel rund um einen Dönerspieß, gebaut mit Flutter (Android, iOS, Web).

## Prototyp

- Der Spieß dreht sich vor dem Grill. Zieh mit dem Finger von oben nach unten über das Fleisch, um zu schneiden.
- Ein gültiger Schnitt ergibt einen Dürüm, der zum Zähler fliegt.
- Geschnittene Stellen sind roh und braten erst nach etwa 1 bis 2 Umdrehungen wieder durch.
  Schneidest du zu rohes Fleisch, gibt es „Zu roh!“, bei zu kurzen Schnitten „Länger ziehen!“.
- Jeder Schnitt ist ein Dürüm. Fertige Dürüm warten auf der Theke, Kunden kaufen sie nacheinander: bei 0 Zufriedenheit alle 2 s, bei 200 vier pro Sekunde. Der Erlös hängt nur an der aktuellen Kundenzufriedenheit und steigt mit ihr immer weiter: 3 € bei 0 (Start), 7,50 € bei 200.
- Kundenzufriedenheit ist eine offene Zahl ab 0. Am Anfang treiben Schnitte sie bis 200, Upgrades heben die Grenze. Lange Schnitte und gut durchgebratenes Fleisch heben sie, rohes Fleisch und zu kurze Schnitte senken sie. Später sollen Upgrades sie steigern (`maxSatisfaction`, `satisfactionBonus`, `satisfactionGain` in `GameConfig`).
- Der Spieß nutzt sich ab und wird dünner, lange Schnitte verbrauchen mehr. Ist er leer, kostet ein neuer Spieß Geld (reicht die Kasse nicht, geht sie ganz drauf).
- Der Spielstand wird lokal gespeichert (SharedPreferences, im Web localStorage).
- Alle Grafiken sind im Code gezeichnet, es gibt keine Bild-Assets.

## Aufbau

| Datei | Inhalt |
| --- | --- |
| `lib/game/config.dart` | Alle Spielwerte an einer Stelle plus die (noch leere) Upgrade-Liste |
| `lib/game/game_state.dart` | Spiellogik ohne Widgets: Garen, Treffer, Schneiden, Effekte |
| `lib/game/game_painter.dart` | Zeichnet Spieß, Fleischspäne, Messerspur, Dürüm-Animation, Fliege |
| `lib/game/shop_background.dart` | Schmuddelige Dönerbude als einmal gezeichnetes Bild |
| `lib/game/game_screen.dart` | Spielschleife, Gesten, Zähler, Hinweis, Neustart |
| `lib/game/save_store.dart` | Lokaler Spielstand |

Spätere Upgrades verändern nur Werte in `GameConfig`, siehe Beispiel in `config.dart`.

## Starten

```sh
flutter pub get
flutter run            # Gerät oder Emulator
flutter run -d chrome  # im Browser
flutter test
```
