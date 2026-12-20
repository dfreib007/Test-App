# Probetest-App

Übungs-App für Tests in der Schule, gestartet mit Physik (2. Klasse Gymnasium). Die Web-App in `docs/` ist die App in Verwendung, PhysikCore ist die Auswertung als Swift Package.

## PhysikCore

Swift Package ohne UI: Fragenmodell, Auswertung, Notenschlüssel, Testgenerator und die Geometrie für die Zeichnungen.

```
cd PhysikCore
swift test
```

## Fragenkatalog

`PhysikCore/Sources/PhysikCore/Resources/questions.json`. Neue Fragen brauchen keine Code-Änderung.

- `slot` (z. B. `"1a"`): Platz im Probetest. Fragen mit gleichem Slot sind Varianten, der Test zieht je Slot eine. Ohne `slot` kommt die Frage nur im Übungsmodus.
- `type`: `numeric`, `cloze`, `cloze_free`, `true_false`, `assign`, `match`, `single_choice`, `free_text`, `order`, `diagram`
- `numeric`: `parts` (Wert, Einheit, optional `alternatives` in anderer Einheit, `tolerance`) und `units` für die Auswahl
- `cloze`: Lücken im `text` sind `{}`, `blanks` enthält je Lücke die akzeptierten Wörter
- `diagram`: Bei `shadow` und `moon` steht nur die Zeichnung im JSON. Die Lösung rechnet der Core aus.
- `bonus: true`: zählt zusätzlich zu den 72 Punkten
- `viz`: Bild zur Lösung, erscheint erst mit der Lösung. Werte: `eye`, `nautilus`, `accommodation`, `see`, `lighting`, `lightyear`, `lightdelay`, `shadows`, `shadowsize`, `moonphases`, `lunar`, `solar`, `newmoon`, `eclipses`, `partial`, `seasons`, `paper`. Rechenaufgaben brauchen kein `viz`: Strecke, Zeit und Tempo, Hin-und-zurück, Umrechnen und Mittelwert erkennt die Web-App an der `explanation` (Form `v = s : t = 36 km : 2 h = 18 km/h`). Die Szenen stehen in `docs/index.html` unter „Bilder zur Lösung“.

`Catalog.validate()` prüft den Katalog (Punktesumme, IDs, Einheiten, Wortbox). Der Test `testBundledCatalogIsValid` schlägt an, wenn etwas nicht passt.

## Mehrere Tests

`docs/tests.json` listet alle Tests. Mit einem Eintrag sieht die App aus wie immer. Ab zwei Einträgen zeigt sie auf der Startseite und in der Admin-Sicht eine Auswahl.

```json
{ "id": "englisch-unit-3", "subject": "Englisch", "title": "Unit 3", "source": "More 2",
  "level": "12 Jahre, 2. Klasse Gymnasium", "calculator": false, "file": "tests/englisch-unit-3.json" }
```

- `file`: der Fragenkatalog, gleicher Aufbau wie `questions.json`. Neue Tests liegen in `docs/tests/`.
- `subject` und `level` gehen auch an die automatische Korrektur von Freitext.
- `calculator: false` blendet den Rechner aus.
- Lernstand, Probetests und ein laufender Test werden je Test getrennt gespeichert, am Gerät und in der Datenbank. Newton und die Einstellungen gelten für alle Tests.
- Der Probetest ist abgestuft: bis zur Hälfte Fragen, die zuletzt falsch waren (die frischesten Fehler zuerst), dazu neue Fragen und rund jede siebte Aufgabe als Wiederholung von Gekonntem, und zwar das, was am längsten nicht dran war. Fehlt eine Sorte, füllen die anderen auf. Die Auswahl macht `planTest` in `docs/index.html`.
- Die Dauer des Probetests kommt aus den Einstellungen (20 bis 75 Minuten). Sie bestimmt die Zahl der Aufgaben: 50 Sekunden je Aufgabe, im Katalog mit `secondsPerQuestion` änderbar. 20 Minuten sind 24 Aufgaben, 30 Minuten einmal alle 36. Längere Tests gehen in weitere Durchgänge mit anderen Varianten.
- Die Aufgaben kommen in jedem Test und in jedem Durchgang quer durch alle Themen gemischt. Zusatzaufgaben stehen am Schluss des ersten Durchgangs. Die Aufgaben sind durchnummeriert.
- `node scripts/check_tests.js` prüft alle Tests: Musterlösung bringt volle Punkte, leere Antwort null, Punktesumme stimmt, jede Frage lässt sich anzeigen.

Der erste Test `physik-test-1` liegt weiter in PhysikCore und wird mit `scripts/sync-web.sh` kopiert. Die Zeichen-Aufgaben (`diagram`) sind auf Schatten, Mond und Bestrahlung zugeschnitten, alle anderen Fragetypen passen für jedes Fach.

## Web-App

`docs/` ist die App als Seite fürs Handy: `index.html` plus `questions.json`. Sie wertet nach denselben Regeln aus wie PhysikCore.

- Katalog geändert? `sh scripts/sync-web.sh` kopiert ihn nach `docs/`.
- Lokal starten: `python3 -m http.server --directory docs`
- GitHub Pages: Settings → Pages → „Deploy from a branch“, Ordner `/docs`.

### Installierbar (PWA)

Die Web-App lässt sich am Handy und am Rechner installieren und läuft dann ohne Internet weiter.

- `manifest.webmanifest`: Name, Farben und Icons (`docs/icons/`, Newton auf Gelb).
- `sw.js`: holt mit Netz immer die aktuelle Fassung und greift nur ohne Netz auf den Speicher zu. Neue Aufgaben sind sofort da. Alle Kataloge aus `tests.json` landen beim ersten Besuch im Speicher.
- Die Karte „Als App installieren“ steht auf Start und Anmeldung, bis sie installiert oder mit „Später“ weggetippt ist. In den Einstellungen bleibt sie immer. Am iPhone erklärt sie den Weg über „Teilen“.
- Ohne Netz gehen Üben und Probetest. Anmeldung, Klassen-Sync und die Korrektur von Freitext brauchen Internet.
