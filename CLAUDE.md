# Test-App

Übungs-App für Schularbeiten und Tests. Die Web-App in `docs/` ist live auf GitHub Pages und in Verwendung.

- Jeder Push auf den Branch stellt `docs/` sofort öffentlich. Nur pushen, wenn der Nutzer es ausdrücklich sagt.
- Die Datenbank (Supabase) ist ebenfalls in Verwendung. `supabase/schema.sql` und die Funktion `grade` nur nach Rückfrage einspielen.

## Neuen Test anlegen

Der Nutzer lädt Unterlagen hoch (Stoffübersicht, Heft, Buchseiten, alter Test). Daraus entsteht ein Fragenkatalog:

1. Katalog schreiben: `docs/tests/<id>.json`, Aufbau wie in `README.md` unter „Fragenkatalog“. Nur Stoff aus den Unterlagen, Sprache für das Alter der Kinder, je Aufgabe (`slot`) mehrere Varianten.
2. In `docs/tests.json` eintragen: `id`, `subject`, `title`, `source`, `level`, `calculator`, `file`.
3. `node scripts/check_tests.js` muss für alle Tests „OK“ melden.
4. Lokal ansehen (`python3 -m http.server --directory docs`), dem Nutzer zeigen, erst auf sein Wort pushen.

Die `id` eines Tests nie mehr ändern: Unter ihr liegt der Lernstand der Kinder. `physik-test-1` ist der erste Test und liegt aus diesem Grund ohne Zusatz im Speicher.
