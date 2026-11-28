# Dönerklicker

Ein Klicker-Spiel rund um einen Dönerspieß, gebaut mit Flutter (Android, iOS, Web).

## Prototyp

- Der Spieß dreht sich vor dem Grill. Zieh mit dem Finger von oben nach unten über das Fleisch, um zu schneiden.
- Ein Schnitt mit genug braunem Fleisch ergibt einen Döner und bringt 3 €.
  Der Zähler zeigt den Erlös in Euro; bisherige Spielstände behalten ihren Wert.
- Geschnittene Stellen sind roh und braten mit einem Zehntel der bisherigen Geschwindigkeit.
  Nur ausreichend gebräunte Stücke zählen zur Portion und werden eingesammelt.
  Rohes Fleisch zählt auch in gemischten Schnitten nicht mit.
  Bei zu wenig braunem Fleisch gibt es „Zu roh!“, bei zu kurzen Schnitten „Länger ziehen!“.
- Der Spielstand wird lokal gespeichert (SharedPreferences, im Web localStorage).
- Die Szene ist im Code gezeichnet; der Mauszeiger im grauen Grillbereich nutzt `example art/knife.png`.

## Aufbau

| Datei | Inhalt |
| --- | --- |
| `lib/game/config.dart` | Alle Spielwerte an einer Stelle plus die (noch leere) Upgrade-Liste |
| `lib/game/game_state.dart` | Spiellogik ohne Widgets: Garen, Treffer, Schneiden, Effekte |
| `lib/game/game_painter.dart` | Zeichnet Spieß, Fleischspäne, Messerspur, Dürüm-Animation, Fliege |
| `lib/game/shop_background.dart` | Schmuddelige Dönerbude als einmal gezeichnetes Bild |
| `lib/game/game_screen.dart` | Spielschleife, Gesten, Zähler, Hinweis, Neustart |
| `lib/game/game_audio.dart` | Begrenzte Audiokanäle, Lautstärke, Browser-Freigabe und Pausen |
| `lib/game/save_store.dart` | Lokaler Spielstand |

Spätere Upgrades verändern nur Werte in `GameConfig`, siehe Beispiel in `config.dart`.

## Sounds

Die Sounds sind eigens synthetisierte WAV-Dateien, keine lizenzierten Fremdaufnahmen.

| Datei | Verwendung |
| --- | --- |
| `assets/audio/grill.wav` | 12 s, leise Dauerschleife: unregelmäßiges Fettzischen und tiefes Heizungsbrummen in einem Mix |
| `assets/audio/fly.wav` | 1,35 s, kurzer Fliegenvorbeiflug; erstmals nach 10 s, danach 14 bis 32 s Abstand |
| `assets/audio/sale.wav` | 0,58 s, mechanischer Kassenanschlag mit hellem „Ca-ching“ bei einem Verkauf |

Der erste Klick auf die Spielfläche gibt Audio im Browser frei. Oben links lässt
sich der Ton ausschalten. Im Hintergrund pausiert das Audio. Es gibt nur einen
Kanal pro Datei: wiederholte Verkäufe überlagern weder die Kasse noch eine
unbegrenzte Warteschlange; Fliegen summen nie mehrfach gleichzeitig.

Das Zischen nutzt Rauschen und kurze Blasen-/Spritzerimpulse; darunter liegen
leise 50/100/150-Hz-Töne. Die Fliege nutzt modulierte Flügelschlag-Obertöne,
die Kasse einen Anschlag und zwei kurz ausklingende metallische Töne.
Die WAV-Dateien sind generierte, ignorierte Build-Artefakte und werden nicht
committet. `tool/flutter.dart` erzeugt sie vor jedem Build, Start und Test neu;
der CI-Workflow verwendet denselben Einstiegspunkt. Der Generator lässt sich
auch direkt mit `dart run tool/generate_audio.dart` aufrufen.

Recherchegrundlagen:

- [AIP: Blasen und Geräusche in heißem Öl](https://www.eurekalert.org/news-releases/955037)
- [University of Hawaiʻi: Sizzling oil and aerosols](https://www.hawaii.edu/news/2022/06/27/sizzling-oil-aerosols/)
- [MDN: Browser-Autoplay und Nutzerinteraktion](https://developer.mozilla.org/en-US/docs/Web/Media/Guides/Autoplay)

## Starten

```sh
flutter pub get
dart run tool/flutter.dart run             # Gerät oder Emulator
dart run tool/flutter.dart run -d chrome   # im Browser
dart run tool/flutter.dart test
dart run tool/flutter.dart build web       # generiert Audio vor dem Build
# Weitere Ziele: build apk, build appbundle, build ipa (nur unter macOS)
```

Flutter und Dart müssen im `PATH` liegen. Der Wrapper reicht alle weiteren
Argumente an Flutter durch. Direkte `flutter build`-/IDE-Builds umgehen die
Generierung; davor einmal `dart run tool/generate_audio.dart` ausführen.
