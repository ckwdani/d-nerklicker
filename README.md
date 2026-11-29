# Dönerklicker

Ein Klicker-Spiel rund um einen Dönerspieß, gebaut mit Flutter (Android, iOS, Web).

## Prototyp

- Der Spieß dreht sich vor dem Grill. Zieh mit dem Finger von oben nach unten über das Fleisch, um zu schneiden.
- Ein Schnitt mit genug braunem Fleisch ergibt einen Dürüm, der zur Theke fliegt.
  Die Kasse zeigt den tatsächlichen Verkaufserlös in Euro.
- Geschnittene Stellen sind roh und braten mit einem Zehntel der bisherigen Geschwindigkeit.
  Nur ausreichend gebräunte Stücke zählen zur Portion und werden eingesammelt.
  Rohes Fleisch zählt auch in gemischten Schnitten nicht mit.
  Bei zu wenig braunem Fleisch gibt es „Zu roh!“, bei zu kurzen Schnitten „Länger ziehen!“.
- Fertige Dürüm warten auf der Theke, Kunden kaufen sie nacheinander: bei 0 Zufriedenheit alle 2 s, bei 200 vier pro Sekunde. Der Erlös hängt nur an der aktuellen Kundenzufriedenheit und steigt mit ihr immer weiter: 3 € bei 0 (Start), 7,50 € bei 200.
- Kundenzufriedenheit beginnt bei 0 und hat keine Obergrenze. Lange Schnitte und gut durchgebratenes Fleisch heben sie, rohes Fleisch und zu kurze Schnitte senken sie. Später sollen Upgrades sie steigern (`satisfactionBonus`, `satisfactionGain` in `GameConfig`).
- Der Spieß nutzt sich ab und wird dünner, lange Schnitte verbrauchen mehr. Ist er leer, kostet ein neuer Spieß Geld (reicht die Kasse nicht, geht sie ganz drauf).
- Upgrades rechts (auf dem Handy als Schublade): Schnellere Drehung (+20 % je Stufe), Besseres Heating (+30 % Hitze je Stufe), Besseres Messer (+1 Dürüm pro Schnitt je Stufe, Stufe 6 ist golden und lässt das Messer stattdessen in beide Richtungen schneiden). Die Stufen sind offen, jede kostet mehr (×2,2 bzw. ×2,3). Sind alle drei auf Stufe 5, wird „Bessere Zutaten“ freigeschaltet: 12 Stufen (Salat, Tomaten, Gurken, Knoblauch-, Scharfe und Kräutersauce, Zwiebeln, Rotkohl, Peperoni, Schafskäse, Granatapfelsirup, Grillgemüse), jede steht danach vorn in der Zutatenbar (ab der siebten in zweiter Reihe), gibt fest +10 Zufriedenheit und macht jeden Schnitt um 10 % zufriedenstellender. Preis 400 €, ×1,8 je Stufe. Ebenfalls dann frei: „Farmland“ (1.500 €). Danach öffnet der Farms-Knopf links oben eine Wiese, die von links hereinfährt (der Spieß bleibt am Rand sichtbar). Es gibt genau eine Farm im Comic-Look (einheitliche Konturen auf ganzen Pixeln, kräftige Farben) ohne Himmel und Hügel: vorn als Hauptmotiv ein großes Farmhaus, darunter ein eigener Stall mit einer Box je Behausung und das Gehege, in dem die Tiere herumwuseln. Ausgewachsene Tiere ohne Liebespause ziehen sich gegenseitig an (bis 0,9 Gehegehöhen Entfernung, solange Platz ist), dadurch stoßen sie oft zusammen. Bei einem Zusammenstoß verlieben sie sich mit 60 % Chance: Herzen steigen auf und 2–3 Jungtiere kommen zur Welt, solange die Behausungen Platz haben (Werte in `lib/game/config/herd_config.dart`). Das Döner-Tor hängt links direkt am Gehege. Jedes ausgewachsene Tier läuft nach 40 s auf der Farm selbst durch die Tür ins Tor; die letzten 2 Tiere bleiben als Zuchttiere. Nach 4 s im Tor fällt unten aus der Rutsche ein Dönerspieß auf die Ablage, den man antippt (bis zu 6 warten dort, ist sie voll, warten die Tiere). Spieße auf Lager ersetzen einen leeren Spieß gratis. Auf der Wiese zeigt die Upgrade-Leiste „Größere Behausungen“ (500 €, ×1,6, je Stufe eine Stallbox mehr (gezeichnet bis 12), +5 Tiere Kapazität und gleich 3 neue Tiere; die Farm startet mit 6 Plätzen und 4 Tieren, sind es weniger als 2, kommt alle 20 s ein Tier dazu; sichtbar laufen höchstens 24 Tiere, größere Herden werden gerechnet) und „Bessere Farm“ (300 €, ×2, je Stufe sind die Tiere 25 % schneller reif fürs Tor) und „Bessere Tierart“. Die Fleischqualität lässt sich nur noch über die Tierart der Farm verbessern: Huhn (Start), Rind, Kobe-Rind, Wagyu A5, Goldwagyu, Mondkalb (2.000 €, ×2,2). Jede Stufe gibt +15 Zufriedenheit, ×1,15 Zufriedenheit pro Schnitt und +20 % Preis, die Farm braucht dafür 25 % länger. Stufe 5 schaltet den genetischen Tech-Tree (Gen-Labor) frei. Alte Premium-Stufen werden beim Laden zur Tierart. Je produktiver die Farm (Behausungs- plus Tempo-Stufen), desto industrieller sieht sie aus: Bauernhof (ab 0), Hof mit Stallungen (3), Großstall (6), Mastbetrieb (10), Fleischfabrik (15). Alte Spielstände mit mehreren Farms bekommen je zusätzlicher Farm eine Behausungsstufe. Das Messer macht den Schnitt je Stufe 4 % breiter und nutzt den Spieß um die Hälfte des Zusatzertrags stärker ab. Wechselt das Messer die Richtung (ab 6 px), endet der Schnitt und ein neuer beginnt. Ein Klick in die Bude neben der Wiese schließt sie. Mit Farmland kommen die Profi-Upgrades: der automatische Dönerschneider („Der Gerät“, 1 Dürüm alle 4 s, mit Würfel für zu roh, zu wenig, normal und viel Fleisch und eigenen Upgrades für Qualität, Tempo und Messer), Dichteres Dönerfleisch, Bude renovieren (5 Stufen mit eigenem Hintergrund) und der Einkäufer. Sobald der Gerät gekauft ist, steht hinten links an der Wand ein zweiter, kleinerer Spieß auf einer Konsole (im Dunst der Wandfarbe); nur der Gerät schneidet dort, der Spieler weiter am Hauptspieß. Der hintere Spieß nutzt sich ab (`cutterWearFactor`), ist er leer, blinkt die Lampe am Motor orange und ein Knopf „Neuer Spieß“ nimmt einen Lagerspieß oder kauft einen. Der Einkäufer füllt beide Spieße nach, unten zeigt ein zweiter Füllstand „Gerät“ den Stand. Auf schmalen Bildschirmen rückt der Hauptspieß dafür etwas nach rechts. Stufen können Namen haben (`levelNames`). Alle Werte stehen in `lib/game/config/`.
- Gen-Labor: unten in den Farm-Upgrades öffnet eine Karte das Labor. Freigeschaltet ab Tierart-Upgrade (`tierart`) Stufe 5, davor nur als Vorschau mit gesperrten Knöpfen. Im Tech-Tree lassen sich 13 Traits nach ihren Voraussetzungen erforschen (25.000 € bis 1,5 Mio. €); sie verbessern Fleisch, Farm, Herde und Verkauf. Beim Kreuzen lassen sich zwei freigeschaltete Tierarten und bis zu drei bereits erforschte Traits für eine aktive Zuchtlinie wählen (50.000 € + 20.000 € je Trait). Ausgewählte Traits wirken zusätzlich, die Döner-Chimäre verdoppelt die übrigen Effekte. Forschung und Zuchtlinie bleiben im Spielstand erhalten. Werte in `lib/game/config/genetics.dart`.
- Ist die Bude zum Döner-Palast renoviert (letzte Stufe), erscheint die Spalte „Restaurant-Kette“: Franchise-Lizenz (100.000 €) öffnet unter dem Farm-Schild ein zweites Schild „Restaurantkarte“, einen Stadtplan mit 7 Standorten: günstige (wenig Gewinn), teure (viel Gewinn) und umkämpfte, die anfangs Verlust machen und erst nach einer Anlaufzeit den höchsten Gewinn bringen. Filialen zahlen jede Sekunde in die Kasse, Verluste leeren sie höchstens bis 0. Filialleiter (+25 % Gewinn je Stufe) und Marketing (kürzere Anlaufzeit) gehören zur Spalte. Werte und Standorte stehen in `lib/game/config/upgrades_chain.dart`.
- Der Spielstand wird lokal gespeichert (SharedPreferences, im Web localStorage).
- Die Szene ist im Code gezeichnet; Maus, Touch und Stift nutzen im grauen Grillbereich dasselbe Messersprite aus `example art/knife.png`.

## Aufbau

| Datei | Inhalt |
| --- | --- |
| `lib/game/config.dart` + `lib/game/config/` | Alle Spielwerte und Upgrades, aufgeteilt nach Bereich (Basiswerte, Start-, Stufe-2-, Farm- und Profi-Upgrades) |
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

Der erste Klick auf die Spielfläche gibt Audio im Browser frei. Unten lässt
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
