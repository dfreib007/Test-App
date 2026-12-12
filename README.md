# Physik-Probetest

iPhone-App zum Üben für Physik-Tests (2. Klasse Gymnasium). Stand: Core-Logik und Fragenkatalog, die App-Oberfläche folgt.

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

`Catalog.validate()` prüft den Katalog (Punktesumme, IDs, Einheiten, Wortbox). Der Test `testBundledCatalogIsValid` schlägt an, wenn etwas nicht passt.

## Web-App

`docs/` ist die App als Seite fürs Handy: `index.html` plus `questions.json`. Sie wertet nach denselben Regeln aus wie PhysikCore.

- Katalog geändert? `sh scripts/sync-web.sh` kopiert ihn nach `docs/`.
- Lokal starten: `python3 -m http.server --directory docs`
- GitHub Pages: Settings → Pages → „Deploy from a branch“, Ordner `/docs`.
