# Dönerklicker

Ein Klicker-Spiel rund um einen Dönerspieß, gebaut mit Flutter (Android, iOS, Web).

## Prototyp

- Beim ersten Start wählst du einen Namen mit maximal 12 Zeichen. Er wird lokal gespeichert und ersetzt „Babo“ im Ladenschild; der Slogan lautet „Beste Döner“. Ein Spielneustart behält den Namen.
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
- Upgrades rechts (auf dem Handy als Schublade): Schnellere Drehung (+20 % je Stufe), Besseres Heating (+30 % Hitze je Stufe; ab Stufe 20 erscheint direkt dahinter das eigene Upgrade „Zweiseitig“, das den Spieß von allen Seiten heizt und genauso steigt: +30 % Hitze je Stufe, ×1,2 im Preis, Startpreis wie Heating-Stufe 21, noch ohne eigene Grafik, zählt nicht für die Freischaltung der nächsten Reihe), Besseres Messer (+1 Dürüm pro Schnitt je Stufe, Stufe 6 ist golden und lässt das Messer stattdessen in beide Richtungen schneiden). Die Stufen sind offen, jede kostet mehr (×2,2 bzw. ×2,3). Sind alle drei auf Stufe 5, wird „Bessere Zutaten“ freigeschaltet: 12 Stufen (Salat, Tomaten, Gurken, Knoblauch-, Scharfe und Kräutersauce, Zwiebeln, Rotkohl, Peperoni, Schafskäse, Granatapfelsirup, Grillgemüse), jede steht danach vorn in der Zutatenbar (ab der siebten in zweiter Reihe), gibt fest +10 Zufriedenheit und macht jeden Schnitt um 10 % zufriedenstellender. Preis 400 €, ×1,8 je Stufe. Ebenfalls dann frei: „Farmland“ (1.500 €). Danach öffnet der Farms-Knopf links oben eine Wiese, die von links hereinfährt (der Spieß bleibt am Rand sichtbar). Es gibt genau eine Farm im Comic-Look (einheitliche Konturen auf ganzen Pixeln, kräftige Farben) ohne Himmel und Hügel: vorn als Hauptmotiv ein großes Farmhaus, darunter ein eigener Stall mit einer Box je Behausung und das Gehege, in dem die Tiere herumwuseln. Ausgewachsene Tiere ohne Liebespause ziehen sich gegenseitig an (bis 0,9 Gehegehöhen Entfernung, solange Platz ist), dadurch stoßen sie oft zusammen. Bei einem Zusammenstoß verlieben sie sich mit 60 % Chance: Herzen steigen auf und 2–3 Jungtiere kommen zur Welt, solange die Behausungen Platz haben (Werte in `lib/game/config/herd_config.dart`). Das Döner-Tor hängt links direkt am Gehege. Jedes ausgewachsene Tier läuft nach 40 s auf der Farm selbst durch die Tür ins Tor; die letzten 2 Tiere bleiben als Zuchttiere. Nach 4 s im Tor fällt unten aus der Rutsche ein Dönerspieß auf die Ablage, den man antippt (bis zu 6 warten dort, ist sie voll, warten die Tiere). Spieße auf Lager ersetzen einen leeren Spieß gratis (bei dichterem Fleisch braucht eine Füllung mehrere, siehe unten). Auf der Wiese zeigt die Upgrade-Leiste „Größere Behausungen“ (500 €, ×1,6, je Stufe eine Stallbox mehr (gezeichnet bis 12), +5 Tiere Kapazität und gleich 3 neue Tiere; die Farm startet mit 6 Plätzen und 4 Tieren, sind es weniger als 2, kommt alle 20 s ein Tier dazu; sichtbar laufen höchstens 24 Tiere, größere Herden werden gerechnet) und „Bessere Farm“ (300 €, ×2, je Stufe sind die Tiere 25 % schneller reif fürs Tor) und „Bessere Tierart“. Die Fleischqualität lässt sich nur noch über die Tierart der Farm verbessern: Huhn (Start), Rind, Kobe-Rind, Wagyu A5, Goldwagyu, Mondkalb (2.000 €, ×2,2). Jede Stufe gibt +15 Zufriedenheit, ×1,15 Zufriedenheit pro Schnitt und +20 % Preis, die Farm braucht dafür 25 % länger. Stufe 5 schaltet den genetischen Tech-Tree (Gen-Labor) frei. Alte Premium-Stufen werden beim Laden zur Tierart. Je produktiver die Farm (Behausungs- plus Tempo-Stufen), desto industrieller sieht sie aus: Bauernhof (ab 0), Hof mit Stallungen (3), Großstall (6), Mastbetrieb (10), Fleischfabrik (15). Alte Spielstände mit mehreren Farms bekommen je zusätzlicher Farm eine Behausungsstufe. Das Messer macht den Schnitt je Stufe 4 % breiter und nutzt den Spieß um die Hälfte des Zusatzertrags stärker ab. Wechselt das Messer die Richtung (ab 6 px), endet der Schnitt und ein neuer beginnt. Ein Klick in die Bude neben der Wiese schließt sie. Mit Farmland kommen die Profi-Upgrades: der automatische Dönerschneider („Der Gerät“, 1 Dürüm alle 4 s, mit Würfel für zu roh, zu wenig, normal und viel Fleisch und eigenen Upgrades für Qualität, Tempo und Messer), Dichteres Dönerfleisch (36 Stufen von „Normal“ bis „Der Eine Döner“, 1.500 €, ×2; je Stufe hält der Spieß 25 % länger, ein neuer Spieß kostet doppelt so viel und eine Füllung braucht mehr Farm-Spieße: `densityFarmSpits`, Standard linear 1 + 0,5 je Stufe abgerundet, also 18 auf Stufe 35, steigt damit bewusst langsamer als der Preis; Kurve und Werte in `upgrades_profi.dart` austauschbar), Bude renovieren (5 Stufen mit eigenem Hintergrund) und der Einkäufer. Sobald der Gerät gekauft ist, steht hinten links an der Wand ein zweiter, kleinerer Spieß auf einer Konsole (im Dunst der Wandfarbe); nur der Gerät schneidet dort, der Spieler weiter am Hauptspieß. Der hintere Spieß nutzt sich ab (`cutterWearFactor`), ist er leer, blinkt die Lampe am Motor orange und ein Knopf „Neuer Spieß“ nimmt einen Lagerspieß oder kauft einen. Der Einkäufer füllt beide Spieße nach, unten zeigt ein zweiter Füllstand „Gerät“ den Stand. Auf schmalen Bildschirmen rückt der Hauptspieß dafür etwas nach rechts. Stufen können Namen haben (`levelNames`). Alle Werte stehen in `lib/game/config/`.
- Gen-Labor: unten in den Farm-Upgrades öffnet eine Karte das Labor. Freigeschaltet ab Tierart-Upgrade (`tierart`) Stufe 5, davor nur als Vorschau mit gesperrten Knöpfen. Im Tech-Tree lassen sich 13 Traits nach ihren Voraussetzungen erforschen (25.000 € bis 1,5 Mio. €); sie verbessern Fleisch, Farm, Herde und Verkauf. Beim Kreuzen lassen sich zwei freigeschaltete Tierarten und bis zu drei bereits erforschte Traits für eine aktive Zuchtlinie wählen (50.000 € + 20.000 € je Trait). Ausgewählte Traits wirken zusätzlich, die Döner-Chimäre verdoppelt die übrigen Effekte. Forschung und Zuchtlinie bleiben im Spielstand erhalten. Werte in `lib/game/config/genetics.dart`.
- Ist die Bude zum Döner-Palast renoviert (letzte Stufe), erscheint die Spalte „Restaurant-Kette“: Franchise-Lizenz (100.000 €) öffnet unter dem Farm-Schild ein zweites Schild „Restaurantkarte“, einen Stadtplan mit 7 Standorten: günstige (wenig Gewinn), teure (viel Gewinn) und umkämpfte, die anfangs Verlust machen und erst nach einer Anlaufzeit den höchsten Gewinn bringen. Filialen zahlen jede Sekunde in die Kasse, Verluste leeren sie höchstens bis 0. Filialleiter (+25 % Gewinn je Stufe) und Marketing (kürzere Anlaufzeit) gehören zur Spalte. Werte und Standorte stehen in `lib/game/config/upgrades_chain.dart`.
- Der Spielstand wird lokal gespeichert (SharedPreferences, im Web localStorage).
- Mit Farmland werden die Profi-Upgrades freigeschaltet: Der Gerät schneidet automatisch, seine Unter-Upgrades lassen sich aufklappen. Premium, Fleischdichte, Renovierungen und Einkäufer bleiben mit der fotografischen Oberfläche nutzbar. Renovierungen verändern Wände und Theke, ohne die Fotoszene oder das persönliche Ladenschild zu ersetzen. Der Farm-Aushang markiert neues Farmland bis zum ersten Besuch; auch dieser Zustand wird gespeichert.
- Die Oberfläche nutzt fotografische Ausschnitte des bereitgestellten Mockups, einzeln zusammengesetzt mit funktionierenden Schildern, Zählern und Knöpfen. Das Fleisch bleibt ein dynamisches Raster mit Fototextur; Garen, Schneiden und Verschleiß funktionieren weiter. Maus, Touch und Stift nutzen im Grillbereich dasselbe Messersprite aus `example art/knife.png`.

## Aufbau

| Datei | Inhalt |
| --- | --- |
| `lib/game/config.dart` + `lib/game/config/` | Spielwerte und Upgrades, aufgeteilt nach Basis-, Start-, Stufe-2-, Farm- und Profi-Bereichen |
| `lib/game/game_state.dart` | Spiellogik ohne Widgets: Garen, Treffer, Schneiden, Effekte |
| `lib/game/game_painter.dart` | Zeichnet Spieß, Fleischspäne, Messerspur, Dürüm-Animation, Fliege |
| `lib/game/shop_background.dart` | Schmuddelige Dönerbude als einmal gezeichnetes Bild |
| `lib/game/game_screen.dart` | Spielschleife, Gesten, Zähler, Hinweis, Neustart |
| `lib/game/shop_ui.dart` | Wiederverwendbare Ladenschilder, Rahmen, Kaufknöpfe und dynamisches Upgrade-Brett |
| `lib/game/shop_art.dart` | Laden und Freigeben der fotografischen Szenenteile |
| `lib/game/player_name_prompt.dart` | Namenseingabe mit Unicode-sicherer Längenbegrenzung |
| `lib/game/game_audio.dart` | Begrenzte Audiokanäle, Lautstärke, Browser-Freigabe und Pausen |
| `lib/game/save_store.dart` | Lokaler Spielstand |

Spätere Upgrades verändern nur Werte in `GameConfig`, siehe Beispiel in `config.dart`.
Wie der Preis von Stufe zu Stufe steigt, legt das Enum `CostGrowth` in
`lib/game/config/upgrade.dart` fest: `exponential` (Standard, g^l), `linear`
(1 + (g − 1)·l), `quadratic` (1 + (g − 1)·l²) und `logarithmic`
(1 + (g − 1)·log₂(1 + l)), jeweils mal Grundpreis. Ein Upgrade wählt seine
Kurve mit `costFunction`, `nextCost(level, [CostGrowth])` nimmt optional eine
andere entgegen. Dieselben Kurven treiben auch Spießpreis und Farmbedarf der
Fleischdichte.
Ein neuer Eintrag in `upgrades` erzeugt automatisch eine weitere Karte mit Preis,
Stufe, Wirkung und Kaufaktion. Unbekannte IDs erhalten ein neutrales Vorschaubild.
Die Bilder in `assets/images/shop/` lassen sich bei Bedarf mit
`python3 tool/extract_shop_art.py` aus dem Original-Mockup im Verzeichnis
`example art` neu extrahieren (Pillow erforderlich). Das Original wird nicht
als starres Bildschirmfoto über die Spielfläche gelegt.
Das Cutter-Sprite und seine Upgrade-Vorschau erzeugt
`python3 tool/generate_cutter_art.py` im gleichen abgenutzten Metallstil.

## Sounds

### Playback and Mix

`GameAudio` has fixed ambience, mechanical, customer and UI buses, using the
existing audioplayers backend. `AudioMix` holds all gains, fades, probabilities
and cooldowns. Defaults: grill -24 dB, manual cutting -12 dB, customers -8 dB,
cutting pitch variation +/-3.5% per gesture, reaction pitch variation +/-5%,
cutting activation 40 ms, deactivation 80 ms, movement hold 120 ms, global cooldown
2.5 s. Browser pitch correction is disabled so speed changes really change pitch.

The cursor uses the original `example art/knife.png`, with the blade edge aligned
to the pointer. The original manual-knife upgrade artwork is restored too.
There is **no idle motor**: hover, a held stationary knife and invalid/raw contact
are silent. Valid cooked-meat cutting movement renews a short hold on one natural
sawing loop; its gain fades in/out smoothly. Release, cancel, leaving the grill
and opening panels fade it out. Pitch changes only at a new cutting gesture;
repeated contact never seeks or restarts the loop per slice.

Customer reactions use finalized gameplay outcomes: raw penalties produce
"Ughh" (100%), fresh portions "Mmm" (25%), and extra portions above the game's
existing 0.85 threshold a slightly brighter/louder "Mmm!" (75%). Ordinary sales
only play the quiet register cue. One customer voice and one global cooldown
discard redundant events, never queue them. Competing buses duck to 65% during
reactions and recover smoothly. The maximum default summed gains stay below 1.
The automatic cutter uses the same outcome reactions and global cooldown, without
starting the manual knife's sawing loop. Renovation level 2 removes both the
visible fly and its occasional buzz.
Mute and backgrounding silence every bus; restart invalidates pending effects.
Audio fades/cooldowns use elapsed time independently of the capped physics step,
so a slow render frame does not stretch fades or drop newly received cut feedback.
The first user gesture unlocks browser playback. Missing assets fail independently
and never block gameplay or the remaining audio.

### Bundled Recordings

All production audio is included in `assets/audio/`; normal Flutter/IDE runs
do not require generating or downloading sounds. Recordings are mono 44.1 kHz
PCM16 WAV. `assets/audio/SOURCES.json` records source paths/URLs, licenses,
processing and checksums. The original user-supplied files are not modified.

| File | Duration | Recording |
| --- | --- | --- |
| `knife_cutting.wav` | 2.68 s loop | User-supplied `example art/08_sawing_loop_natural.wav`; source 0.08-2.94 s, gently filtered/softened with a 180 ms wrap crossfade |
| `grill_ambient.wav` | 11.5 s loop | Real steaks sizzling on a gas grill by [Urkki69](https://freesound.org/people/Urkki69/sounds/587177/), low-pass filtered and loop edited |
| `customer_positive.wav` | 0.90 s | User-supplied `example art/mrstokes302-mmm-male-voice-sfx-mrstokes302-424185.mp3`; one natural "mmm", source 0.44-1.34 s, with 12 ms edge fades |
| `customer_negative.wav` | 1.01 s | Human "ugh" by [brookmorgan](https://freesound.org/people/brookmorgan/sounds/189565/) |

Grill and negative sources retain their verified [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)
licenses. The new local recordings are user-provided with unverified distribution
licenses, explicitly **not** relabeled CC0. Confirm their redistribution terms
before publishing. The positive vocal also serves extra portions with a small
gain/pitch lift, keeping the voice count and assets minimal.

`tool/prepare_manual_assets.py` reproduces the two processed audio files offline
using Python, numpy, scipy and soundfile (and Pillow for its optional knife crop).
These are asset-preparation tools, not game/runtime dependencies; the processed
WAVs are already bundled. Replacing assets requires a full Flutter restart/rebuild
so the asset manifest and browser cache include them.

`sale.wav` and `fly.wav` remain the original generated UI/occasional fly cues at
much lower levels. `tool/flutter.dart` can still regenerate legacy WAV artifacts;
`grill.wav`, `shave.wav` and `cutter_idle.wav` are not played. The generator never overwrites
the new recording filenames.

### Listening Checklist

Run `flutter test`, then play with the bundled recordings:
rapid repeated cutting must keep one uninterrupted natural scraping loop;
hover/hold must be silent, cutting through brown meat must be audible immediately,
and raw/invalid contact, release or stopped movement must fade to silence.
Finalize raw/fresh/extra portions to check vocal probabilities,
the 2.5 s cooldown, intelligibility and duck recovery. Check mouse enter/exit,
touch/stylus release and cancel, panels, background/foreground, mute during each
voice, quick mute toggles and a confirmed restart. Listen through several grill
loop boundaries and leave the game idle for five minutes. Automated fake-player
tests cover state/mix/lifecycle behavior and ensure all production WAVs exist in
the Flutter asset manifest, decode as PCM and contain nonzero, nonclipped samples.
`tool/verify_audio.mjs` additionally drives the real compiled game in Chrome and
measures Web Audio output after bus gains: ambience, manual cutting, reactions
and sale output, silent hover/release, loop continuity during slices, fades and mute.
It also fails on browser runtime errors. Run with Node 22+ against a locally served
web build on port 8765 and Chrome's remote debugger on port 9222 (normal autoplay
policy, no autoplay bypass). `GAME_URL` and `CHROME_DEBUG_URL` can override ports.
These signal-level checks are not a claim of subjective human listening approval.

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
Argumente an Flutter durch. Direkte `flutter build`-/IDE-Builds verwenden die
bereits mitgelieferten Audio-Dateien; eine Generierung ist nicht erforderlich.
