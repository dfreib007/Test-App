#!/usr/bin/env python3
"""Fügt dem Fragenkatalog zu jeder Aufgabe fünf weitere Varianten hinzu (IDs mit -v1 … -v5).

Mehrfaches Ausführen schadet nicht: vorhandene Varianten werden ersetzt.
Danach scripts/sync-web.sh ausführen.
"""
import json
import pathlib

PATH = pathlib.Path(__file__).resolve().parent.parent / "PhysikCore/Sources/PhysikCore/Resources/questions.json"
NEW = []


def add(base, slot, topic, points, variants, bonus=False):
    for n, v in enumerate(variants, 1):
        q = {"id": f"{base}-v{n}", "topic": topic}
        if slot:
            q["slot"] = slot
        q["type"] = v.pop("type")
        q["points"] = v.pop("points", points)
        if bonus:
            q["bonus"] = True
        q.update(v)
        NEW.append(q)


# ---- Bausteine ----
def num(prompt, parts, units, explanation):
    return {"type": "numeric", "prompt": prompt, "parts": parts, "units": units, "explanation": explanation}


def part(value, unit, alts=None, label=None):
    p = {}
    if label:
        p["label"] = label
    p.update(value=value, unit=unit)
    if alts:
        p["alternatives"] = [{"value": v, "unit": u} for v, u in alts]
    return p


def single(prompt, options, correct, explanation):
    return {"type": "single_choice", "prompt": prompt, "options": options, "correctIndex": correct, "explanation": explanation}


def tf(statements, explanation, prompt="Richtig oder falsch?"):
    return {"type": "true_false", "prompt": prompt, "statements": [{"text": t, "correct": c} for t, c in statements], "explanation": explanation}


def cloze(text, blanks, bank, explanation, prompt="Setze die Wörter richtig ein."):
    return {"type": "cloze", "prompt": prompt, "text": text, "blanks": blanks, "wordBank": bank, "explanation": explanation}


def cloze_free(text, blanks, explanation):
    return {"type": "cloze_free", "prompt": "Ergänze die fehlenden Wörter.", "text": text, "blanks": blanks, "explanation": explanation}


def free(prompt, sample, keywords):
    return {"type": "free_text", "prompt": prompt, "sampleAnswer": sample, "keywords": keywords}


def assign(prompt, groups, explanation):
    return {"type": "assign", "prompt": prompt, "categories": list(groups), "items": [{"text": t, "category": c} for c, ts in groups.items() for t in ts], "explanation": explanation}


def match(prompt, pairs, explanation):
    return {"type": "match", "prompt": prompt, "pairs": [{"left": a, "right": b} for a, b in pairs], "explanation": explanation}


G = "geschwindigkeit"
A = "auge_lichtquellen"
L = "lichtausbreitung"
S = "schatten"
M = "mond_jahreszeiten"
P = "arbeitsweise"

# ================= 1 Tempo und Geschwindigkeit =================
U1 = ["km/h", "m/s", "km", "m", "h", "s"]
add("speed-1a", "1a", G, 2, [
    num("Ein Schiff fährt 60 km in 3 Stunden. Wie schnell fährt es?", [part(20, "km/h", [(5.56, "m/s")])], U1, "v = s : t = 60 km : 3 h = 20 km/h"),
    num("Ein Flugzeug fliegt 1600 km in 2 Stunden. Wie schnell fliegt es?", [part(800, "km/h", [(222.22, "m/s")])], U1, "v = s : t = 1600 km : 2 h = 800 km/h"),
    num("Ein Hund läuft 60 m in 10 Sekunden. Wie schnell läuft er?", [part(6, "m/s", [(21.6, "km/h")])], U1, "v = s : t = 60 m : 10 s = 6 m/s"),
    num("Ein Skifahrer fährt 300 m in 20 Sekunden. Wie schnell fährt er?", [part(15, "m/s", [(54, "km/h")])], U1, "v = s : t = 300 m : 20 s = 15 m/s"),
    num("Eine Wanderin geht 15 km in 3 Stunden. Wie schnell geht sie?", [part(5, "km/h", [(1.39, "m/s")])], U1, "v = s : t = 15 km : 3 h = 5 km/h"),
])
add("speed-1b", "1b", G, 2, [
    num("Eine Ameise läuft mit 4 cm/s. Welche Strecke schafft sie in 1 Minute?", [part(240, "cm", [(2.4, "m")])], ["cm", "m", "cm/s", "s", "min"], "1 min = 60 s. s = v · t = 4 cm/s · 60 s = 240 cm = 2,4 m"),
    num("Du läufst 2 Minuten lang mit 4 m/s. Wie weit kommst du?", [part(480, "m", [(0.48, "km")])], ["m", "km", "m/s", "s", "min"], "2 min = 120 s. s = v · t = 4 m/s · 120 s = 480 m"),
    num("Eine Schildkröte kriecht mit 5 cm/s. Welche Strecke schafft sie in 2 Minuten?", [part(600, "cm", [(6, "m")])], ["cm", "m", "cm/s", "s", "min"], "2 min = 120 s. s = v · t = 5 cm/s · 120 s = 600 cm = 6 m"),
    num("Ein Boot fährt 5 Minuten lang mit 2 m/s. Wie weit kommt es?", [part(600, "m", [(0.6, "km")])], ["m", "km", "m/s", "s", "min"], "5 min = 300 s. s = v · t = 2 m/s · 300 s = 600 m"),
    num("Eine Raupe kriecht mit 4 mm/s. Welche Strecke schafft sie in 1 Minute?", [part(240, "mm", [(24, "cm"), (0.24, "m")])], ["mm", "cm", "m", "mm/s", "s"], "1 min = 60 s. s = v · t = 4 mm/s · 60 s = 240 mm = 24 cm"),
])
U1C = ["h", "min", "s", "km", "km/h"]
add("speed-1c", "1c", G, 2, [
    num("Ein Radfahrer fährt mit 20 km/h. Wie lange braucht er für 60 km?", [part(3, "h", [(180, "min")])], U1C, "t = s : v = 60 km : 20 km/h = 3 h"),
    num("Ein Zug fährt mit 120 km/h. Wie lange braucht er für 360 km?", [part(3, "h", [(180, "min")])], U1C, "t = s : v = 360 km : 120 km/h = 3 h"),
    num("Ein Lastwagen fährt mit 80 km/h. Wie lange braucht er für 400 km?", [part(5, "h", [(300, "min")])], U1C, "t = s : v = 400 km : 80 km/h = 5 h"),
    num("Eine Läuferin läuft mit 10 km/h. Wie lange braucht sie für 5 km?", [part(0.5, "h", [(30, "min")])], U1C, "t = s : v = 5 km : 10 km/h = 0,5 h (eine halbe Stunde)"),
    num("Ein Schiff fährt mit 30 km/h. Wie lange braucht es für 45 km?", [part(1.5, "h", [(90, "min")])], U1C, "t = s : v = 45 km : 30 km/h = 1,5 h"),
])
UE = ["m", "km", "s", "m/s", "km/h"]
UL = ["km", "m", "s", "km/s", "km/h"]
add("speed-1d", "1d", G, 3, [
    num("Du rufst gegen eine Felswand, die 510 m entfernt ist. Nach 3 s hörst du das Echo. Welche Strecke legt der Schall insgesamt zurück? Wie schnell ist der Schall?",
        [part(1020, "m", [(1.02, "km")], "Gesamtstrecke"), part(340, "m/s", None, "Schallgeschwindigkeit")], UE, "Hin und zurück: 2 · 510 m = 1020 m. v = s : t = 1020 m : 3 s = 340 m/s"),
    num("Du rufst gegen eine Bergwand, die 1020 m entfernt ist. Nach 6 s hörst du das Echo. Welche Strecke legt der Schall insgesamt zurück? Wie schnell ist der Schall?",
        [part(2040, "m", [(2.04, "km")], "Gesamtstrecke"), part(340, "m/s", None, "Schallgeschwindigkeit")], UE, "Hin und zurück: 2 · 1020 m = 2040 m. v = s : t = 2040 m : 6 s = 340 m/s"),
    num("Du klatschst vor einer Hauswand, die 170 m entfernt ist. Nach 1 s hörst du das Echo. Welche Strecke legt der Schall insgesamt zurück? Wie schnell ist der Schall?",
        [part(340, "m", [(0.34, "km")], "Gesamtstrecke"), part(340, "m/s", None, "Schallgeschwindigkeit")], UE, "Hin und zurück: 2 · 170 m = 340 m. v = s : t = 340 m : 1 s = 340 m/s"),
    num("Ein Lichtblitz wird zu einem Spiegel im Weltall geschickt, der 150 000 km entfernt ist. Nach 1 s kommt er zurück. Welche Strecke legt das Licht insgesamt zurück? Wie schnell ist das Licht?",
        [part(300000, "km", None, "Gesamtstrecke"), part(300000, "km/s", None, "Lichtgeschwindigkeit")], UL, "Hin und zurück: 2 · 150 000 km = 300 000 km. v = s : t = 300 000 km : 1 s = 300 000 km/s"),
    num("Ein Funksignal wird zu einer Raumsonde geschickt, die 600 000 km entfernt ist. Nach 4 s kommt es zurück. Welche Strecke legt das Signal insgesamt zurück? Wie schnell ist das Signal?",
        [part(1200000, "km", None, "Gesamtstrecke"), part(300000, "km/s", None, "Geschwindigkeit")], UL, "Hin und zurück: 2 · 600 000 km = 1 200 000 km. v = s : t = 1 200 000 km : 4 s = 300 000 km/s"),
])


def conv(ms, kmh2, ms2):
    f = lambda x: str(x).replace(".", ",")
    return num(f"Rechne um: {f(ms)} m/s in km/h und {f(kmh2)} km/h in m/s.",
               [part(round(ms * 3.6, 1) if (ms * 3.6) % 1 else int(ms * 3.6), "km/h", None, f"{f(ms)} m/s ="), part(ms2, "m/s", None, f"{f(kmh2)} km/h =")],
               ["km/h", "m/s", "m/h", "km/s"],
               f"m/s in km/h: mal 3,6. {f(ms)} · 3,6 = {f(round(ms * 3.6, 1) if (ms * 3.6) % 1 else int(ms * 3.6))} km/h. km/h in m/s: durch 3,6. {f(kmh2)} : 3,6 = {f(ms2)} m/s")


add("speed-1e", "1e", G, 2, [conv(15, 36, 10), conv(25, 108, 30), conv(40, 18, 5), conv(2, 144, 40), conv(50, 126, 35)])
UF = ["s", "min", "h", "km", "km/s"]
add("speed-1f", "1f", G, 1, [
    num("Licht ist 300 000 km/s schnell. Wie lange braucht es für 600 000 km?", [part(2, "s")], UF, "t = s : v = 600 000 km : 300 000 km/s = 2 s"),
    num("Eine Raumsonde ist 1 500 000 km von der Erde entfernt. Licht ist 300 000 km/s schnell. Wie lange braucht ein Lichtsignal von der Sonde bis zur Erde?", [part(5, "s")], UF, "t = s : v = 1 500 000 km : 300 000 km/s = 5 s"),
    num("Licht ist 300 000 km/s schnell. Wie lange braucht es für 3 000 000 km?", [part(10, "s")], UF, "t = s : v = 3 000 000 km : 300 000 km/s = 10 s"),
    num("Ein Raumschiff ist 6 000 000 km von der Erde entfernt. Licht ist 300 000 km/s schnell. Wie lange braucht ein Lichtsignal vom Raumschiff bis zur Erde?", [part(20, "s")], UF, "t = s : v = 6 000 000 km : 300 000 km/s = 20 s"),
    num("Ein Satellit ist 150 000 km von der Erde entfernt. Licht ist 300 000 km/s schnell. Wie lange braucht das Licht vom Satelliten bis zur Erde?", [part(0.5, "s")], UF, "t = s : v = 150 000 km : 300 000 km/s = 0,5 s"),
])

# ================= 2 Auge =================
EYE = "Hornhaut → Pupille → Linse → Netzhaut → Sehnerv: Das ist der Weg des Lichts durch das Auge."
T1 = "Das Licht trifft zuerst auf die {}. Dann geht es durch die {}, das Sehloch. Die {} bündelt das Licht. Das Bild entsteht auf der {}. Der {} leitet die Information zum Gehirn."
T2 = "Auf der {} entsteht das Bild. Die {} bündelt das Licht. Der {} leitet die Information zum Gehirn. Die {} schützt das Auge von außen. Die {} ist das Sehloch."
T3 = "Der Weg des Lichts durch das Auge: zuerst die {}, dann die {}, dann die {} und zuletzt die {}. Von dort geht die Information über den {} zum Gehirn."
O1 = [["Hornhaut"], ["Pupille"], ["Linse", "Augenlinse"], ["Netzhaut"], ["Sehnerv"]]
O2 = [["Netzhaut"], ["Linse", "Augenlinse"], ["Sehnerv"], ["Hornhaut"], ["Pupille"]]
O3 = [["Hornhaut"], ["Pupille"], ["Linse", "Augenlinse"], ["Netzhaut"], ["Sehnerv", "Sehnerven"]]
add("eye-2a", "2a", A, 5, [
    cloze(T1, O1, ["Linse", "Sehnerv", "Hornhaut", "Netzhaut", "Pupille"], EYE),
    cloze(T2, O2, ["Pupille", "Netzhaut", "Hornhaut", "Sehnerv", "Linse"], EYE),
    cloze_free(T1, O1, EYE),
    cloze_free(T2, O2, EYE),
    cloze(T3, O3, ["Sehnerv", "Linse", "Netzhaut", "Hornhaut", "Pupille"], EYE),
])
NAUT = "Der Nautilus hat keine Linse, sondern nur ein Loch, wie eine Lochkamera. Deshalb sieht er unscharf und kann nicht scharfstellen."
add("eye-2b", "2b", A, 2, [
    single("Warum sieht der Nautilus unscharf?", ["Sein Auge ist zu klein.", "Sein Auge hat keine Linse, sondern nur ein Loch.", "Sein Auge hat keine Netzhaut.", "Im Wasser kann man nicht scharf sehen."], 1, NAUT),
    tf([("Das Auge des Nautilus hat eine Linse.", False), ("Das Auge des Nautilus funktioniert wie eine Lochkamera.", True), ("Der Nautilus kann nicht scharfstellen.", True), ("Der Mensch sieht schärfer als der Nautilus, weil sein Auge eine Linse hat.", True)], NAUT),
    free("Warum sieht ein Nautilus unscharf, ein Mensch aber scharf?", "Das Auge des Nautilus hat keine Linse, sondern nur ein Loch wie eine Lochkamera. Er kann deshalb nicht scharfstellen. Das Auge des Menschen hat eine Linse, die das Licht bündelt und scharfstellt.", ["Nautilus: keine Linse, nur ein Loch", "kann nicht scharfstellen", "Mensch: Linse stellt scharf"]),
    cloze("Das Auge des Nautilus hat keine {}, sondern nur ein {}. Es funktioniert wie eine {}. Deshalb sieht der Nautilus {}.", [["Linse"], ["Loch"], ["Lochkamera"], ["unscharf"]], ["unscharf", "Loch", "scharf", "Linse", "Lochkamera", "Netzhaut"], NAUT),
    assign("Nautilus oder Mensch? Ordne zu.", {"Nautilus": ["Auge ohne Linse", "sieht unscharf", "Auge wie eine Lochkamera"], "Mensch": ["Auge mit Linse", "sieht scharf", "kann scharfstellen"]}, NAUT),
])
AKK = "Bei der Akkommodation ändern Ringmuskeln (Ziliarmuskeln) die Krümmung der Linse. So stellt das Auge scharf."
add("eye-2c", "2c", A, 1, [
    single("Wie stellt das Auge ein Bild scharf?", ["Die Pupille wird größer.", "Ringmuskeln ändern die Krümmung der Linse.", "Die Netzhaut bewegt sich nach vorne.", "Der Sehnerv dreht das Bild um."], 1, AKK),
    cloze("Akkommodation ist das {} des Auges. Dabei ändern {} die Krümmung der {}.", [["Scharfstellen"], ["Ringmuskeln"], ["Linse"]], ["Linse", "Pupille", "Scharfstellen", "Ringmuskeln", "Sehnerv"], AKK),
    tf([("Bei der Akkommodation ändert sich die Krümmung der Linse.", True), ("Akkommodation heißt, dass die Pupille kleiner wird.", False), ("Ringmuskeln (Ziliarmuskeln) sorgen für das Scharfstellen.", True)], AKK),
    free("Wie stellt dein Auge ein Bild scharf? Wie heißt dieser Vorgang?", "Ringmuskeln (Ziliarmuskeln) ändern die Krümmung der Linse. So wird das Bild scharf. Der Vorgang heißt Akkommodation.", ["Ringmuskeln ändern die Krümmung der Linse", "Akkommodation"]),
    single("Wie heißt das Scharfstellen des Auges?", ["Akkommodation", "Reflexion", "Hypothese", "Astronomie"], 0, AKK),
])

# ================= 3 Lichtquellen =================
SE = "Sender schicken Licht aus. Empfänger nehmen Licht auf."
SEP = "Sender oder Empfänger von Licht? Ordne zu."
add("light-3a", "3a", A, 2, [
    assign(SEP, {"Sender": ["Sonne", "Blitz", "Straßenlaterne"], "Empfänger": ["Auge", "Filmkamera", "Hundeauge"]}, SE),
    assign(SEP, {"Sender": ["Glühwürmchen", "Laser", "Fernseher"], "Empfänger": ["Adlerauge", "Fotoapparat", "Webcam"]}, SE),
    assign(SEP, {"Sender": ["Stern", "Kerze", "Autoscheinwerfer"], "Empfänger": ["Auge des Nautilus", "Handykamera", "Katzenauge"]}, SE),
    assign(SEP, {"Sender": ["Galaxie", "Taschenlampe", "Handy-Bildschirm"], "Empfänger": ["Menschenauge", "Kamera", "Fischauge"]}, SE),
    assign(SEP, {"Sender": ["Lampion", "Sonne", "LED-Lampe"], "Empfänger": ["Schlangenauge", "Videokamera", "Auge"]}, SE),
])
LQ = "Aktive Lichtquellen erzeugen selbst Licht, natürliche ganz ohne Menschen. Passive Lichtquellen werfen nur fremdes Licht zurück."
LQP = "Welche Art von Lichtquelle ist das? Ordne zu."
NA, KA, PA = "natürliche aktive Lichtquelle", "künstliche aktive Lichtquelle", "passive Lichtquelle"
add("light-3b", "3b", A, 3, [
    assign(LQP, {NA: ["Sonne", "Polarlicht", "Glühwürmchen"], KA: ["Laser", "Straßenlaterne", "Fernseher"], PA: ["Mond", "Wand", "Heft"]}, LQ),
    assign(LQP, {NA: ["Stern", "Blitz"], KA: ["Kerze", "LED-Lampe", "Autoscheinwerfer"], PA: ["Spiegel", "Schnee", "Wolke", "Leinwand"]}, LQ),
    assign(LQP, {NA: ["Galaxie", "Sonne", "Blitz"], KA: ["Taschenlampe", "Feuerwerk"], PA: ["Mond", "weißes Blatt Papier", "Wasseroberfläche", "Tisch"]}, LQ),
    assign(LQP, {NA: ["Glühwürmchen", "Stern", "Polarlicht"], KA: ["Glühbirne", "Handy-Bildschirm", "Lampion"], PA: ["Reflektor am Fahrrad", "Buch", "Mond"]}, LQ),
    assign(LQP, {NA: ["Sonne", "Blitz"], KA: ["Kerze", "Laser", "Fernseher", "Straßenlaterne"], PA: ["Spiegel", "Schnee", "Wand"]}, LQ),
])
SEE = "Wir sehen einen Gegenstand, wenn Licht von ihm in unser Auge gelangt. Die Augen müssen offen sein und es darf kein Hindernis dazwischen sein."
add("light-3c", "3c", A, 2, [
    single("Wann können wir einen Gegenstand sehen?", ["Wenn unser Auge Sehstrahlen zum Gegenstand schickt.", "Immer, auch wenn es ganz dunkel ist.", "Wenn Licht vom Gegenstand in unser Auge gelangt.", "Nur wenn der Gegenstand selbst leuchtet."], 2, SEE),
    tf([("Wir sehen einen Gegenstand, wenn Licht von ihm in unser Auge kommt.", True), ("Unsere Augen senden Sehstrahlen aus.", False), ("Ist ein Hindernis zwischen Gegenstand und Auge, sehen wir den Gegenstand nicht.", True), ("Wir können nur Gegenstände sehen, die selbst leuchten.", False)], SEE),
    cloze("Wir sehen einen Gegenstand, wenn {} von ihm in unser {} gelangt. Die Augen müssen {} sein und es darf kein {} dazwischen sein.", [["Licht"], ["Auge"], ["offen"], ["Hindernis"]], ["Hindernis", "offen", "Licht", "Schatten", "Auge", "geschlossen"], SEE),
    free("Du sitzt in einem ganz dunklen Raum ohne Licht. Warum siehst du das Buch vor dir nicht?", "Wir sehen einen Gegenstand nur, wenn Licht von ihm in unser Auge gelangt. Ohne Licht kann das Buch kein Licht zurückwerfen, also kommt nichts im Auge an.", ["wir sehen nur, wenn Licht vom Gegenstand ins Auge kommt", "ohne Licht wirft das Buch nichts zurück"]),
    free("Ein Freund steht hinter einer Mauer. Warum kannst du ihn nicht sehen?", "Die Mauer ist ein Hindernis. Das Licht, das vom Freund kommt, gelangt nicht in mein Auge. Wir sehen nur, wenn Licht vom Gegenstand ins Auge kommt.", ["die Mauer ist ein Hindernis", "Licht vom Freund kommt nicht ins Auge"]),
])
DI = "Direkte Beleuchtung: Das Licht kommt von einer aktiven Lichtquelle. Indirekte Beleuchtung: Es kommt über eine passive Lichtquelle, die das Licht nur zurückwirft."
add("light-3d", "3d", A, 1, [
    single("Die Sonne scheint auf einen Sportplatz. Welche Beleuchtung ist das?", ["indirekte Beleuchtung, weil die Sonne weit weg ist", "direkte Beleuchtung, weil die Sonne eine aktive Lichtquelle ist", "gar keine Beleuchtung", "indirekte Beleuchtung, weil die Sonne eine passive Lichtquelle ist"], 1, DI),
    single("Eine Lampe strahlt an die weiße Decke. Die Decke macht das Zimmer hell. Welche Beleuchtung ist das für das Zimmer?", ["direkte Beleuchtung, weil die Decke eine aktive Lichtquelle ist", "gar keine Beleuchtung", "indirekte Beleuchtung, weil die Decke das Licht nur zurückwirft", "direkte Beleuchtung, weil die Decke weiß ist"], 2, DI),
    assign("Direkte oder indirekte Beleuchtung? Ordne zu.", {"direkte Beleuchtung": ["Die Sonne scheint auf die Wiese.", "Die Schreibtischlampe leuchtet auf das Heft."], "indirekte Beleuchtung": ["Der Mond beleuchtet den Weg.", "Licht fällt über einen Spiegel ins Zimmer."]}, DI),
    cloze("Bei {} Beleuchtung kommt das Licht von einer aktiven Lichtquelle. Bei {} Beleuchtung kommt es über eine {} Lichtquelle.", [["direkter"], ["indirekter"], ["passive"]], ["indirekter", "passive", "direkter", "natürliche"], DI),
    tf([("Mondlicht ist indirekte Beleuchtung.", True), ("Bei direkter Beleuchtung kommt das Licht von einer aktiven Lichtquelle.", True), ("Eine passive Lichtquelle erzeugt selbst Licht.", False)], DI),
])

# ================= 4 Lichtausbreitung =================
PR = "Licht braucht Zeit und breitet sich geradlinig aus. Ein Lichtjahr ist eine Strecke, keine Zeit."
add("prop-4a", "4a", L, 3, [
    tf([("Licht braucht Zeit, um sich auszubreiten.", True), ("Licht breitet sich in Kurven aus.", False), ("Ein Lichtjahr ist eine Zeitangabe.", False), ("Leuchten zwei Lampen auf denselben Punkt, ist er heller.", True), ("Einen Lichtstrahl sieht man von der Seite nur, wenn Staub oder Rauch in der Luft ist.", True), ("Licht ist ungefähr 300 000 km/s schnell.", True)], PR),
    tf([("Licht ist sofort überall da.", False), ("Licht breitet sich geradlinig aus.", True), ("Ein Lichtjahr ist eine Strecke.", True), ("Zwei Lampen machen einen Punkt nicht heller als eine Lampe.", False), ("Das Licht der Sonne braucht etwa 8 Minuten bis zur Erde.", True), ("In ganz sauberer Luft sieht man einen Lichtstrahl von der Seite besonders gut.", False)], PR),
    tf([("Das Licht der Sonne ist sofort bei uns auf der Erde.", False), ("Den Lichtstrom kann man sich wie viele kleine Lichtblitze vorstellen.", True), ("Ein Lichtjahr ist eine Geschwindigkeit.", False), ("Licht breitet sich geradlinig aus.", True), ("Leuchten zwei Lampen auf denselben Punkt, ist er heller.", True), ("Staub oder Rauch in der Luft machen einen Lichtstrahl von der Seite sichtbar.", True)], PR),
    tf([("Licht braucht Zeit für seinen Weg.", True), ("Ein Lichtjahr ist so lang wie der Weg, den das Licht in einem Jahr schafft.", True), ("Licht breitet sich in Kurven aus.", False), ("Einen Lichtstrahl sieht man von der Seite immer, auch in ganz sauberer Luft.", False), ("Zwei Lampen machen einen Punkt heller als eine Lampe.", True), ("Ein Lichtjahr ist eine Zeitangabe.", False)], PR),
    tf([("Schaltest du eine Lampe aus, ist das Licht, das schon unterwegs ist, noch ganz kurz unterwegs.", True), ("Licht ist sofort überall da.", False), ("Licht breitet sich geradlinig aus.", True), ("Ein Lichtjahr ist eine Strecke.", True), ("Den Lichtstrom kann man sich wie einen einzigen langen Blitz vorstellen, der nie aufhört.", False), ("Licht ist langsamer als ein Auto.", False)], PR),
])
LJ = "Ein Lichtjahr ist eine Strecke: so weit kommt das Licht in einem Jahr."
add("prop-4b", "4b", L, 1, [
    single("Welche Aussage über das Lichtjahr stimmt?", ["Es ist eine Zeit.", "Es ist eine Geschwindigkeit.", "Es ist eine Strecke.", "Es ist eine Helligkeit."], 2, LJ),
    cloze("Ein Lichtjahr ist die {}, die das {} in einem {} zurücklegt.", [["Strecke"], ["Licht"], ["Jahr"]], ["Jahr", "Zeit", "Licht", "Strecke", "Tag"], LJ),
    tf([("Ein Lichtjahr ist eine Strecke.", True), ("Ein Lichtjahr ist eine Zeitangabe.", False), ("Ein Lichtjahr sagt, wie weit das Licht in einem Jahr kommt.", True)], LJ),
    free("Ist ein Lichtjahr eine Zeit oder eine Strecke? Erkläre.", "Ein Lichtjahr ist eine Strecke. Es ist der Weg, den das Licht in einem Jahr zurücklegt.", ["eine Strecke, keine Zeit", "Weg des Lichts in einem Jahr"]),
    single("Ein Stern ist 4 Lichtjahre entfernt. Was bedeutet das?", ["Er ist 4 Jahre alt.", "Sein Licht braucht 4 Jahre bis zu uns.", "Er leuchtet nur 4 Jahre lang.", "Er ist 4 km entfernt."], 1, "Ein Lichtjahr ist die Strecke, die das Licht in einem Jahr schafft. Für 4 Lichtjahre braucht das Licht 4 Jahre."),
])
LZ = "Licht braucht Zeit. Das Licht, das schon unterwegs ist, fliegt noch weiter, bis es ankommt."
add("prop-4c", "4c", L, 1, [
    single("Du schaltest eine Taschenlampe aus. Warum ist das Licht nicht sofort überall weg?", ["Weil Licht sofort überall ist.", "Weil Licht Zeit braucht und das Licht, das schon unterwegs ist, noch weiterfliegt.", "Weil Licht in Kurven fliegt.", "Weil unser Auge so langsam ist."], 1, LZ),
    free("Stell dir vor, die Sonne geht plötzlich aus. Warum würden wir das auf der Erde erst nach etwa 8 Minuten merken?", "Weil Licht Zeit braucht. Das Licht, das schon unterwegs ist, kommt noch etwa 8 Minuten lang bei uns an.", ["Licht braucht Zeit", "Licht ist noch unterwegs"]),
    tf([("Licht braucht Zeit für seinen Weg.", True), ("Schaltest du eine Lampe aus, ist das Licht, das schon unterwegs ist, noch kurz unterwegs.", True), ("Licht ist sofort überall da.", False)], LZ),
    cloze("Licht braucht {}. Schaltest du die Lampe aus, fliegt das Licht, das schon {} ist, noch weiter, bis es {}.", [["Zeit"], ["unterwegs"], ["ankommt"]], ["ankommt", "Zeit", "verschwindet", "unterwegs", "Strom"], LZ),
    free("Das Licht eines Sterns war sehr lange zu uns unterwegs. Was sagt das über das Licht aus?", "Licht braucht Zeit, um sich auszubreiten. Es ist nicht sofort überall da.", ["Licht braucht Zeit", "nicht sofort überall"]),
])

# ================= 5 Schatten =================
KH = "Kernschatten: von keiner Lichtquelle kommt Licht an. Halbschatten: nur von einer Lichtquelle kommt Licht an."
add("shadow-5a", "5a", S, 2, [
    single("Zwei Lampen beleuchten ein Hindernis. Wo ist der Kernschatten?", ["Dort, wo von beiden Lampen Licht ankommt.", "Dort, wo nur von einer Lampe Licht ankommt.", "Dort, wo von keiner der beiden Lampen Licht ankommt.", "Direkt vor dem Hindernis."], 2, KH),
    single("Zwei Lampen beleuchten ein Hindernis. Wo ist der Halbschatten?", ["Dort, wo nur von einer der beiden Lampen Licht ankommt.", "Dort, wo von keiner Lampe Licht ankommt.", "Dort, wo von beiden Lampen Licht ankommt.", "Überall hinter dem Hindernis."], 0, KH),
    assign("Zwei Lampen beleuchten ein Hindernis. Was passt wohin? Ordne zu.", {"Kernschatten": ["von keiner Lampe kommt Licht an", "der dunkelste Bereich"], "Halbschatten": ["nur von einer Lampe kommt Licht an"], "kein Schatten": ["von beiden Lampen kommt Licht an"]}, KH),
    tf([("Im Kernschatten kommt von keiner Lichtquelle Licht an.", True), ("Im Halbschatten kommt von beiden Lichtquellen Licht an.", False), ("Der Halbschatten ist heller als der Kernschatten.", True), ("Im Kernschatten ist es heller als im Halbschatten.", False)], KH),
    free("Zwei Lampen beleuchten einen Ball vor einer Wand. Wo an der Wand ist Kernschatten, wo Halbschatten?", "Kernschatten ist dort, wo von keiner der beiden Lampen Licht ankommt. Halbschatten ist dort, wo nur von einer Lampe Licht ankommt.", ["Kernschatten: von keiner Lampe Licht", "Halbschatten: nur von einer Lampe Licht"]),
])


# Schattenbild: Punkte müssen klar in einem Bereich liegen, nie knapp an einer Grenze.
def lit(lamp, p, obstacle):
    (lx, ly), (px, py) = lamp, p
    ox, y1, y2 = obstacle
    if not (min(lx, px) < ox < max(lx, px)):
        return True, 1.0
    y = ly + (py - ly) * (ox - lx) / (px - lx)
    return not (y1 <= y <= y2), min(abs(y - y1), abs(y - y2))


def shadow(lamps, obstacle, points):
    for name, (x, y) in zip("ABCDE", points):
        for lamp in lamps:
            _, margin = lit(lamp, (x, y), obstacle)
            assert margin > 0.03, ("Punkt zu nah an einer Schattengrenze", lamps, obstacle, name, margin)
    kinds = {tuple(lit(l, p, obstacle)[0] for l in lamps) for p in points}
    assert len(kinds) >= 3, ("zu wenig Abwechslung", points)
    ox, y1, y2 = obstacle
    return {"type": "diagram", "prompt": "Zwei Lampen L1 und L2 beleuchten ein Hindernis vor einem Schirm. Von welchen Lampen kommt Licht zu den Punkten A bis E?",
            "diagram": {"kind": "shadow", "subtype": "assign", "scene": {
                "lamps": [{"name": f"L{i + 1}", "position": {"x": l[0], "y": l[1]}} for i, l in enumerate(lamps)],
                "obstacles": [{"from": {"x": ox, "y": y1}, "to": {"x": ox, "y": y2}}],
                "screen": {"from": {"x": 0.9, "y": 0.02}, "to": {"x": 0.9, "y": 0.98}},
                "points": [{"name": n, "position": {"x": p[0], "y": p[1]}} for n, p in zip("ABCDE", points)]}},
            "explanation": "Zeichne in Gedanken eine gerade Linie von jeder Lampe zum Punkt. Ist das Hindernis im Weg, kommt von dieser Lampe kein Licht an."}


STD = ([(0.1, 0.35), (0.1, 0.65)], (0.55, 0.38, 0.62))
add("shadow-5b", "5b", S, 5, [
    shadow(*STD, [(0.9, 0.76), (0.9, 0.5), (0.3, 0.2), (0.9, 0.24), (0.9, 0.93)]),
    shadow(*STD, [(0.9, 0.07), (0.72, 0.5), (0.9, 0.71), (0.3, 0.8), (0.9, 0.29)]),
    shadow(*STD, [(0.9, 0.5), (0.9, 0.93), (0.9, 0.26), (0.9, 0.74), (0.4, 0.5)]),
    shadow([(0.1, 0.3), (0.1, 0.7)], (0.6, 0.38, 0.62), [(0.9, 0.5), (0.9, 0.3), (0.9, 0.7), (0.9, 0.08), (0.3, 0.5)]),
    shadow([(0.1, 0.3), (0.1, 0.7)], (0.6, 0.38, 0.62), [(0.9, 0.92), (0.9, 0.7), (0.75, 0.5), (0.9, 0.3), (0.3, 0.15)]),
])
SG = "Je näher der Gegenstand an der Lichtquelle ist, desto größer ist sein Schatten. Je weiter der Schirm weg ist, desto größer ist der Schatten."
GR, KL = ["größer", "groesser"], ["kleiner"]
ZW = "Setze ein. Du kannst ein Wort auch zweimal verwenden."
add("shadow-5c", "5c", S, 2, [
    cloze("Rückt die Lichtquelle näher an den Gegenstand, wird sein Schatten {}. Rückt die Lichtquelle weiter weg, wird der Schatten {}.", [GR, KL], ["größer", "kleiner"], SG, ZW),
    cloze("Rückt der Schirm weiter weg vom Gegenstand, wird der Schatten {}. Rückt der Gegenstand weiter weg von der Lichtquelle, wird der Schatten {}.", [GR, KL], ["größer", "kleiner"], SG, ZW),
    cloze("Rückt der Gegenstand näher an den Schirm, wird sein Schatten {}. Rückt der Gegenstand näher an die Lichtquelle, wird sein Schatten {}.", [KL, GR], ["größer", "kleiner"], SG, ZW),
    single("Du hältst deine Hand zwischen eine Taschenlampe und die Wand. Wie wird der Schatten an der Wand größer?", ["Wenn du die Hand näher an die Wand hältst.", "Wenn du die Hand näher an die Taschenlampe hältst.", "Wenn du die Taschenlampe weiter weg hältst.", "Der Schatten ist immer gleich groß."], 1, SG),
    tf([("Je näher der Gegenstand an der Lichtquelle ist, desto größer ist sein Schatten.", True), ("Je weiter der Schirm weg ist, desto kleiner ist der Schatten.", False), ("Rückt der Gegenstand von der Lichtquelle weg, wird sein Schatten kleiner.", True), ("Der Schatten ist immer gleich groß, egal wo der Gegenstand steht.", False)], SG),
])

# ================= 6 Mond =================
MP = "Steht der Mond zwischen Sonne und Erde, ist Neumond. Steht er hinter der Erde, ist Vollmond. Nach dem Neumond nimmt er zu, nach dem Vollmond nimmt er ab."


def moon(angles):
    return {"type": "diagram", "prompt": "Das Sonnenlicht kommt von links. Der Mond umkreist die Erde gegen den Uhrzeigersinn. Welche Mondphase sehen wir an den Positionen 1 bis 4?",
            "diagram": {"kind": "moon", "subtype": "assign", "positions": [{"label": str(i + 1), "angle": a} for i, a in enumerate(angles)]}, "explanation": MP}


add("moon-6a", "6a", M, 2, [moon([270, 0, 90, 180]), moon([180, 90, 0, 270]), moon([0, 270, 180, 90]), moon([90, 0, 270, 180]), moon([270, 180, 90, 0])])
PH = "Der Mond hat immer eine beleuchtete Tagseite und eine dunkle Nachtseite. Je nach Stellung sehen wir mehr von der Tagseite oder mehr von der Nachtseite."
add("moon-6b", "6b", M, 2, [
    single("Warum sehen wir den Mond in verschiedenen Phasen?", ["Weil der Schatten der Erde den Mond verschieden stark verdeckt.", "Weil der Mond einmal mehr und einmal weniger leuchtet.", "Weil wir je nach Stellung des Mondes mehr von seiner Tagseite oder mehr von seiner Nachtseite sehen.", "Weil Wolken einen Teil des Mondes verdecken."], 2, PH),
    tf([("Der Mond hat immer eine beleuchtete Tagseite und eine dunkle Nachtseite.", True), ("Die Mondphasen entstehen durch den Schatten der Erde.", False), ("Bei Neumond sehen wir nur die Nachtseite des Mondes.", True), ("Bei Vollmond sehen wir die ganze beleuchtete Tagseite des Mondes.", True)], PH),
    cloze("Der Mond hat immer eine beleuchtete {} und eine dunkle {}. Bei {} sehen wir nur die Nachtseite, bei {} die ganze Tagseite.", [["Tagseite"], ["Nachtseite"], ["Neumond"], ["Vollmond"]], ["Vollmond", "Nachtseite", "Neumond", "Tagseite"], PH),
    free("Was sehen wir bei Neumond vom Mond, und was bei Vollmond? Erkläre.", "Bei Neumond schauen wir nur auf die dunkle Nachtseite des Mondes. Bei Vollmond sehen wir seine ganze beleuchtete Tagseite. Der Mond hat immer eine Tagseite und eine Nachtseite, wir sehen nur verschieden viel davon.", ["Neumond: nur die Nachtseite", "Vollmond: die ganze Tagseite", "Mond hat immer Tag- und Nachtseite"]),
    match("Was sehen wir vom Mond? Verbinde.", [("Neumond", "nur die dunkle Nachtseite"), ("Vollmond", "die ganze beleuchtete Tagseite"), ("zunehmender Mond", "jeden Tag etwas mehr von der Tagseite"), ("abnehmender Mond", "jeden Tag etwas weniger von der Tagseite")], PH),
])
MF = "Sonne – Erde – Mond stehen auf einer Linie, die Erde ist in der Mitte. Das geht nur bei Vollmond."
add("moon-6c", "6c", M, 2, [
    single("Wie stehen Sonne, Erde und Mond bei einer Mondfinsternis?", ["Auf einer Linie, der Mond ist in der Mitte.", "Auf einer Linie, die Erde ist in der Mitte.", "Auf einer Linie, die Sonne ist in der Mitte.", "In einem Dreieck."], 1, MF),
    single("Bei welcher Mondphase kann es eine Mondfinsternis geben?", ["nur bei Neumond", "bei zunehmendem Mond", "nur bei Vollmond", "bei jeder Mondphase"], 2, MF),
    tf([("Bei einer Mondfinsternis steht die Erde zwischen Sonne und Mond.", True), ("Eine Mondfinsternis gibt es nur bei Neumond.", False), ("Bei einer Mondfinsternis stehen Sonne, Erde und Mond auf einer Linie.", True), ("Bei einer Mondfinsternis steht der Mond zwischen Sonne und Erde.", False)], MF),
    cloze_free("Bei einer Mondfinsternis steht die {} genau zwischen Sonne und Mond. Eine Mondfinsternis gibt es nur bei {}.", [["Erde"], ["Vollmond"]], MF),
    free("Warum kann es eine Mondfinsternis nur bei Vollmond geben?", "Bei einer Mondfinsternis muss die Erde zwischen Sonne und Mond stehen, alle drei auf einer Linie. So steht der Mond nur bei Vollmond.", ["Erde zwischen Sonne und Mond, auf einer Linie", "so steht der Mond nur bei Vollmond"]),
])
NM = "Bei der Mondfinsternis fällt der Schatten der Erde auf den Mond. Bei Neumond schauen wir nur auf seine dunkle Nachtseite."
add("moon-6d", "6d", M, 1, [
    single("Bei Neumond ist der Mond dunkel, bei einer Mondfinsternis auch. Was ist der Unterschied?", ["Es gibt keinen Unterschied.", "Bei Neumond fällt der Schatten der Erde auf den Mond, bei der Mondfinsternis sehen wir die Nachtseite.", "Bei der Mondfinsternis fällt der Schatten der Erde auf den Mond, bei Neumond sehen wir nur seine Nachtseite.", "Bei Neumond ist der Mond hinter der Sonne versteckt."], 2, NM),
    tf([("Bei einer Mondfinsternis fällt der Schatten der Erde auf den Mond.", True), ("Bei Neumond liegt der Mond im Schatten der Erde.", False), ("Bei Neumond schauen wir auf die dunkle Nachtseite des Mondes.", True)], NM),
    assign("Neumond oder Mondfinsternis? Ordne zu.", {"Neumond": ["Wir sehen nur die Nachtseite des Mondes.", "Der Mond steht zwischen Sonne und Erde."], "Mondfinsternis": ["Der Schatten der Erde fällt auf den Mond.", "Die Erde steht zwischen Sonne und Mond."]}, NM),
    cloze("Bei einer Mondfinsternis fällt der {} der {} auf den Mond. Bei Neumond sehen wir nur die dunkle {} des Mondes.", [["Schatten"], ["Erde"], ["Nachtseite"]], ["Nachtseite", "Sonne", "Schatten", "Tagseite", "Erde"], NM),
    free("Warum ist der Mond bei Neumond dunkel, obwohl kein Erdschatten auf ihn fällt?", "Bei Neumond steht der Mond zwischen Sonne und Erde. Wir schauen dann nur auf seine dunkle Nachtseite. Die beleuchtete Tagseite zeigt von uns weg.", ["wir sehen nur die Nachtseite", "Mond steht zwischen Sonne und Erde"]),
])
PM = "Partiell heißt teilweise: Nur ein Teil des Mondes wandert durch den Kernschatten der Erde."
add("moon-6e", "6e", M, 1, [
    single("Wie nennt man es, wenn nur ein Teil des Mondes durch den Kernschatten der Erde wandert?", ["totale Mondfinsternis", "partielle Mondfinsternis", "ringförmige Sonnenfinsternis", "Neumond"], 1, PM),
    tf([("Bei einer partiellen Mondfinsternis ist nur ein Teil des Mondes im Kernschatten der Erde.", True), ("Partiell bedeutet vollständig.", False), ("Bei einer totalen Mondfinsternis ist der ganze Mond im Kernschatten der Erde.", True)], PM),
    cloze("Bei einer partiellen Mondfinsternis wandert nur ein {} des Mondes durch den {} der {}.", [["Teil"], ["Kernschatten"], ["Erde"]], ["Erde", "Teil", "Sonne", "Kernschatten", "Lichtstrom"], PM),
    free("Was ist der Unterschied zwischen einer totalen und einer partiellen Mondfinsternis?", "Bei einer totalen Mondfinsternis ist der ganze Mond im Kernschatten der Erde. Bei einer partiellen Mondfinsternis ist nur ein Teil des Mondes im Kernschatten.", ["total: der ganze Mond im Kernschatten", "partiell: nur ein Teil des Mondes"]),
    single("Was bedeutet das Wort „partiell“ bei einer Finsternis?", ["vollständig", "teilweise", "ringförmig", "unsichtbar"], 1, PM),
])

# ================= 7 Sonnenfinsternis =================
SF = "Der Mond steht zwischen Sonne und Erde. Sein Kernschatten ist nur etwa 100 km breit. Ist der Mond weit weg, wirkt er kleiner als die Sonne und ein heller Ring bleibt sichtbar."
T7 = "Bei einer Sonnenfinsternis steht der {} zwischen {} und Erde. Der Kernschatten des Mondes ist nur etwa 100 km breit. Deshalb ist die Finsternis nur von einem {} Teil der Erde aus zu sehen. Wirkt der Mond kleiner als die Sonne, bleibt ein heller Ring sichtbar: Das ist eine {} Sonnenfinsternis."
add("eclipse-7a", "7a", M, 4, [
    cloze(T7, [["Mond"], ["Sonne"], ["kleinen"], ["ringförmige"]], ["kleinen", "Sonne", "totale", "Mond", "ringförmige", "großen"], SF),
    cloze_free(T7, [["Mond"], ["Sonne"], ["kleinen", "sehr kleinen", "winzigen"], ["ringförmige", "ringfoermige"]], SF),
    tf([("Bei einer Sonnenfinsternis steht der Mond zwischen Sonne und Erde.", True), ("Bei einer Sonnenfinsternis fällt der Schatten der Erde auf den Mond.", False), ("Der Kernschatten des Mondes ist nur etwa 100 km breit.", True), ("Eine Sonnenfinsternis sieht man von der ganzen Erde aus.", False),
        ("Ist der Mond weit von der Erde entfernt, entsteht eine ringförmige Sonnenfinsternis.", True), ("Bei einer Sonnenfinsternis fällt der Schatten des Mondes auf die Erde.", True), ("Bei einer Sonnenfinsternis steht die Erde zwischen Sonne und Mond.", False), ("Bei einer ringförmigen Sonnenfinsternis bleibt ein heller Ring der Sonne sichtbar.", True)], SF),
    match("Was gehört zusammen? Verbinde.", [("Sonnenfinsternis", "Mond steht zwischen Sonne und Erde"), ("Mondfinsternis", "Erde steht zwischen Sonne und Mond"), ("ringförmige Sonnenfinsternis", "Mond ist weit von der Erde entfernt"), ("Kernschatten des Mondes", "nur etwa 100 km breit")], SF),
    cloze("Bei einer Sonnenfinsternis fällt der Schatten des {} auf die {}. Sein Kernschatten ist nur etwa {} km breit. Ist der Mond weit von der Erde entfernt, sieht man eine {} Sonnenfinsternis.", [["Mondes"], ["Erde"], ["100"], ["ringförmige"]], ["Erde", "10 000", "ringförmige", "Mondes", "totale", "100", "Sonne"], SF),
])
OF = "Die Erde ist größer als der Mond. Ihr Schatten bedeckt den ganzen Mond, das sieht man von der ganzen Nachtseite der Erde. Der Schatten des Mondes trifft nur einen kleinen Teil der Erde."
add("eclipse-7b", "7b", M, 1, [
    single("Warum sieht man Mondfinsternisse öfter als Sonnenfinsternisse?", ["Weil der Mond näher ist als die Sonne.", "Weil man eine Mondfinsternis von der ganzen Nachtseite der Erde sieht, eine Sonnenfinsternis aber nur von einem kleinen Teil der Erde.", "Weil die Sonne öfter scheint als der Mond.", "Weil Mondfinsternisse länger dauern."], 1, OF),
    tf([("Eine Mondfinsternis kann man von der ganzen Nachtseite der Erde aus sehen.", True), ("Eine Sonnenfinsternis sieht man nur von einem kleinen Teil der Erde aus.", True), ("Der Schatten des Mondes bedeckt bei einer Sonnenfinsternis die ganze Erde.", False)], OF),
    cloze("Die Erde ist {} als der Mond. Ihr Schatten bedeckt den {} Mond. Der Schatten des Mondes trifft nur einen {} Teil der Erde.", [["größer", "groesser"], ["ganzen"], ["kleinen"]], ["kleinen", "größer", "großen", "ganzen", "kleiner"], OF),
    free("Von wo aus kann man eine Mondfinsternis sehen? Von wo aus eine Sonnenfinsternis?", "Eine Mondfinsternis sieht man von der ganzen Nachtseite der Erde aus. Eine Sonnenfinsternis sieht man nur von einem kleinen Teil der Erde aus, weil der Kernschatten des Mondes nur etwa 100 km breit ist.", ["Mondfinsternis: ganze Nachtseite der Erde", "Sonnenfinsternis: nur ein kleiner Teil der Erde"]),
    assign("Mondfinsternis oder Sonnenfinsternis? Ordne zu.", {"Mondfinsternis": ["von der ganzen Nachtseite der Erde sichtbar", "Der Erdschatten bedeckt den ganzen Mond."], "Sonnenfinsternis": ["nur von einem kleinen Teil der Erde sichtbar", "Der Kernschatten ist nur etwa 100 km breit."]}, OF),
])

# ================= 8 Jahreszeiten =================
JZ = "Frühling 21. März, Sommer 21. Juni, Herbst 23. September, Winter 21. Dezember."
add("season-8a", "8a", M, 2, [
    match("Welche Jahreszeit beginnt an diesem Tag? Verbinde.", [("21. März", "Frühling"), ("21. Juni", "Sommer"), ("23. September", "Herbst"), ("21. Dezember", "Winter")], JZ),
    single("Wann beginnt der Sommer?", ["21. März", "21. Juni", "23. September", "21. Dezember"], 1, JZ),
    single("Welche Jahreszeit beginnt am 23. September?", ["Frühling", "Sommer", "Herbst", "Winter"], 2, JZ),
    cloze("Der Frühling beginnt am 21. {}, der Sommer am 21. {}, der Herbst am 23. {} und der Winter am 21. {}.", [["März"], ["Juni"], ["September"], ["Dezember"]], ["September", "Dezember", "März", "Juni"], JZ),
    tf([("Der Frühling beginnt am 21. März.", True), ("Der Sommer beginnt am 21. Juli.", False), ("Der Herbst beginnt am 23. September.", True), ("Der Winter beginnt am 21. November.", False)], JZ),
])
JG = "Der Grund ist die geneigte Erdachse. Wo die Strahlen steiler auftreffen, ist es wärmer. Der Abstand zur Sonne spielt keine Rolle."
add("season-8b", "8b", M, 2, [
    tf([("Die Erdachse ist geneigt.", True), ("Im Sommer ist die Erde näher bei der Sonne, deshalb ist es wärmer.", False), ("Wo die Sonnenstrahlen steiler auftreffen, ist es wärmer.", True), ("Einmal ist die Nordhalbkugel und einmal die Südhalbkugel stärker der Sonne zugewandt.", True)], JG),
    cloze("Die {} ist geneigt. Deshalb ist einmal die Nordhalbkugel und einmal die {} stärker der Sonne zugewandt. Dort treffen die Sonnenstrahlen {} auf und es ist {}.", [["Erdachse"], ["Südhalbkugel"], ["steiler"], ["wärmer"]], ["wärmer", "flacher", "Erdachse", "kälter", "Südhalbkugel", "steiler"], JG),
    single("Was ist NICHT der Grund für die Jahreszeiten?", ["die geneigte Erdachse", "der Abstand der Erde zur Sonne", "dass die Sonnenstrahlen einmal steiler und einmal flacher auftreffen", "dass einmal die Nordhalbkugel und einmal die Südhalbkugel stärker zur Sonne zeigt"], 1, JG),
    free("Im Sommer ist es bei uns wärmer als im Winter. Liegt das am Abstand zur Sonne? Erkläre.", "Nein. Der Grund ist die geneigte Erdachse. Im Sommer ist die Nordhalbkugel stärker der Sonne zugewandt. Die Sonnenstrahlen treffen dann steiler auf und es ist wärmer.", ["nicht der Abstand zur Sonne", "geneigte Erdachse", "steilere Strahlen = wärmer"]),
    single("Bei uns ist Sommer. Wie treffen die Sonnenstrahlen dann bei uns auf?", ["flacher als im Winter, deshalb ist es wärmer", "steiler als im Winter, deshalb ist es wärmer", "genauso wie im Winter", "gar nicht"], 1, JG),
])
IR = "Fallen die Strahlen senkrecht ein, trifft viel Licht auf eine kleine Fläche. Fallen sie schräg ein, verteilt sich das gleiche Licht auf eine größere Fläche."


def irr(f1, f2):
    return {"type": "diagram", "prompt": "Auf die Fläche F1 fallen die Sonnenstrahlen senkrecht, auf die Fläche F2 schräg. Was passt zu F1, was zu F2?", "diagram": {"kind": "irradiation", "subtype": "assign"},
            "categories": ["F1", "F2"], "items": [{"text": t, "category": "F1"} for t in f1] + [{"text": t, "category": "F2"} for t in f2], "explanation": IR}


add("season-8c", "8c", M, 4, [
    irr(["senkrechter Einfall", "Sonne im Zenit", "starke Erwärmung", "viel Licht auf kleiner Fläche"], ["schräger Einfall", "geringere Erwärmung", "Licht verteilt sich auf eine größere Fläche", "Österreich"]),
    irr(["Äquator", "starke Beleuchtung", "starke Erwärmung", "senkrechter Einfall"], ["Österreich", "geringere Beleuchtung", "geringere Erwärmung", "schräger Einfall"]),
    irr(["Sonne im Zenit", "Äquator", "viel Licht auf kleiner Fläche", "starke Beleuchtung", "starke Erwärmung"], ["Licht verteilt sich auf eine größere Fläche", "geringere Beleuchtung", "geringere Erwärmung", "schräger Einfall"]),
    irr(["senkrechter Einfall", "es wird stärker warm", "Sonne im Zenit", "Äquator"], ["schräger Einfall", "es wird weniger warm", "Österreich", "geringere Beleuchtung", "Licht verteilt sich auf eine größere Fläche"]),
    irr(["starke Beleuchtung", "viel Licht auf kleiner Fläche", "Äquator", "senkrechter Einfall", "starke Erwärmung"], ["geringere Beleuchtung", "Licht verteilt sich auf eine größere Fläche", "Österreich", "schräger Einfall"]),
])

# ================= 9 Arbeitsweise =================
MO = "Ein Modell ist eine vereinfachte Vorstellung, die bestimmte Seiten der Wirklichkeit erklärt. Es gibt nie alle Eigenschaften der Wirklichkeit wieder."
add("method-9a", "9a", P, 2, [
    single("Was ist ein Modell in der Physik?", ["eine genaue Kopie der Wirklichkeit mit allen Eigenschaften", "eine vereinfachte Vorstellung, die bestimmte Seiten der Wirklichkeit erklärt", "ein Messgerät", "das Ergebnis eines Versuchs"], 1, MO),
    tf([("Ein Modell ist eine vereinfachte Vorstellung der Wirklichkeit.", True), ("Ein Modell zeigt immer alle Eigenschaften der Wirklichkeit.", False), ("Ein Globus ist ein Modell der Erde.", True), ("Jedes Modell hat Grenzen.", True)], MO),
    cloze("Ein Modell ist eine {} Vorstellung. Es erklärt bestimmte Seiten der {}. Seine Grenze: Es gibt nie {} Eigenschaften wieder.", [["vereinfachte"], ["Wirklichkeit"], ["alle"]], ["alle", "genaue", "Wirklichkeit", "vereinfachte", "keine"], MO),
    free("Ein Globus ist ein Modell der Erde. Was ist ein Modell, und warum zeigt der Globus nicht alles?", "Ein Modell ist eine vereinfachte Vorstellung, die bestimmte Seiten der Wirklichkeit erklärt. Der Globus zeigt zum Beispiel die Form der Erde, aber nie alle Eigenschaften der echten Erde.", ["vereinfachte Vorstellung der Wirklichkeit", "zeigt nie alle Eigenschaften"]),
    single("Wo hat ein Modell seine Grenzen?", ["Es ist immer zu klein.", "Es gibt nie alle Eigenschaften der Wirklichkeit wieder.", "Es ist immer falsch.", "Man kann es nicht angreifen."], 1, MO),
])
GT = "Ein gegenständliches Modell kannst du angreifen. Ein theoretisches Modell ist eine Vorstellung oder Darstellung."
GTP = "Gegenständliches oder theoretisches Modell? Ordne zu."
GM, TM = "gegenständliches Modell", "theoretisches Modell"
add("method-9b", "9b", P, 2, [
    assign(GTP, {GM: ["Globus", "Puppenhaus", "Modellflugzeug", "Schnittmuster"], TM: ["Atommodell", "Stadtplan auf Google Maps"]}, GT),
    assign(GTP, {GM: ["Modelleisenbahn", "Spielzeugauto", "Augenmodell aus Kunststoff"], TM: ["Atommodell", "Stadtplan auf Google Maps", "Vorstellung vom Lichtstrom als viele Lichtblitze"]}, GT),
    assign(GTP, {GM: ["Globus", "Spielzeugauto", "Modellschiff", "Schnittmuster"], TM: ["Stadtplan auf Google Maps", "Atommodell"]}, GT),
    assign(GTP, {GM: ["Modelleisenbahn", "Puppenhaus", "Globus"], TM: ["Atommodell", "Vorstellung vom Lichtstrahl als gerade Linie", "Stadtplan auf Google Maps"]}, GT),
    assign(GTP, {GM: ["Schnittmuster", "Modellflugzeug", "Modelleisenbahn", "Spielzeugauto"], TM: ["Atommodell", "Stadtplan auf Google Maps"]}, GT),
])


def mean(kind, values, unit, units):
    total = sum(values)
    return num(f"Du misst eine {kind} fünfmal: {', '.join(str(v) for v in values)} {unit}. Berechne den Mittelwert.", [part(total // len(values), unit)], units,
               f"Alle Werte zusammenzählen und durch die Anzahl teilen: {total} : {len(values)} = {total // len(values)} {unit}")


UC, US = ["cm", "m", "s", "cm/s"], ["s", "min", "m", "m/s"]
add("method-9c", "9c", P, 2, [mean("Länge", [20, 24, 22, 26, 23], "cm", UC), mean("Zeit", [41, 39, 40, 42, 38], "s", US), mean("Länge", [15, 17, 16, 18, 14], "cm", UC),
                              mean("Zeit", [60, 64, 62, 61, 63], "s", US), mean("Länge", [9, 11, 10, 12, 8], "cm", UC)])
VK = "Man ändert nur eine einzige Größe, alle anderen bleiben gleich. Nur so weißt du sicher, welche Größe für das Ergebnis verantwortlich ist."
add("method-9d", "9d", P, 1, [
    tf([("Bei der Variablenkontrollmethode ändert man nur eine Größe.", True), ("Alle anderen Größen bleiben dabei gleich.", True), ("Man ändert möglichst viele Größen gleichzeitig.", False)], VK),
    cloze("Bei der Variablenkontrollmethode ändert man nur {} Größe. Alle anderen Größen bleiben {}.", [["eine"], ["gleich"]], ["gleich", "jede", "eine", "verschieden"], VK),
    single("Du willst wissen, ob ein Papierflieger mit längeren Flügeln weiter fliegt. Was änderst du bei deinen Versuchen?", ["die Flügellänge, das Papier und den Wurf gleichzeitig", "nur die Flügellänge, alles andere bleibt gleich", "gar nichts", "nur den Ort, an dem du wirfst"], 1, VK),
    free("Warum ändert man bei einem Versuch immer nur eine Größe?", "Nur so weiß man sicher, welche Größe für das Ergebnis verantwortlich ist. Alle anderen Größen bleiben gleich.", ["nur so weiß man, welche Größe verantwortlich ist", "alles andere bleibt gleich"]),
    single("Wie heißt die Methode, bei der man nur eine Größe ändert und alle anderen gleich lässt?", ["Mittelwert", "Variablenkontrollmethode", "Fehlerbetrachtung", "Hypothese"], 1, VK),
])
TB = "Optik: Licht. Mechanik: Bewegung und Kräfte. Thermodynamik: Wärme. Astronomie: Himmelskörper."
add("method-9e", "9e", P, 2, [
    match("Welcher Teilbereich der Physik gehört dazu? Verbinde.", [("Licht", "Optik"), ("Bewegung und Kräfte", "Mechanik"), ("Wärme", "Thermodynamik"), ("Himmelskörper", "Astronomie")], TB),
    single("Welcher Teilbereich der Physik beschäftigt sich mit Licht?", ["Mechanik", "Thermodynamik", "Optik", "Astronomie"], 2, TB),
    single("Womit beschäftigt sich die Mechanik?", ["mit Licht", "mit Wärme", "mit Himmelskörpern", "mit Bewegung und Kräften"], 3, TB),
    assign("Zu welchem Teilbereich der Physik gehört das? Ordne zu.", {"Optik": ["Licht"], "Mechanik": ["Bewegung", "Kräfte"], "Thermodynamik": ["Wärme"], "Astronomie": ["Himmelskörper"]}, TB),
    cloze("Die {} beschäftigt sich mit Licht, die {} mit Bewegung und Kräften, die {} mit Wärme und die {} mit Himmelskörpern.", [["Optik"], ["Mechanik"], ["Thermodynamik"], ["Astronomie"]], ["Astronomie", "Mechanik", "Optik", "Thermodynamik"], TB),
])

# ---- nur zum Üben (kommen im Probetest nicht vor) ----
PK = "Reihenfolge: Kopf, Titel, Forschungsfrage, Hypothese, Material, Skizze, Durchführung, Beobachtung, Auswertung, Ergebnis und Fehlerbetrachtung."
add("method-protocol", None, P, 1, [
    single("Was steht in einem Versuchsprotokoll direkt nach der Forschungsfrage?", ["Ergebnis", "Hypothese", "Beobachtung", "Auswertung"], 1, PK),
    single("Was steht in einem Versuchsprotokoll ganz am Schluss?", ["Material", "Skizze", "Ergebnis und Fehlerbetrachtung", "Forschungsfrage"], 2, PK),
    {"type": "order", "points": 2, "prompt": "Bringe diese Teile eines Versuchsprotokolls in die richtige Reihenfolge.", "sequence": ["Forschungsfrage", "Hypothese", "Durchführung", "Beobachtung", "Auswertung"], "explanation": PK},
    single("Welche Reihenfolge stimmt für ein Versuchsprotokoll?", ["Beobachtung – Durchführung – Material", "Material – Skizze – Durchführung – Beobachtung", "Ergebnis – Hypothese – Forschungsfrage", "Auswertung – Beobachtung – Durchführung"], 1, PK),
    dict(tf([("Die Hypothese steht vor der Durchführung.", True), ("Die Auswertung kommt vor der Beobachtung.", False), ("Am Anfang stehen Kopf und Titel.", True), ("Das Material wird erst nach dem Ergebnis aufgeschrieben.", False)], PK), points=2),
])
FF = "Mit der Forschungsfrage beginnt jeder Versuch: Sie sagt, was du herausfinden willst."
add("method-question", None, P, 1, [
    single("Was kommt in einem Versuchsprotokoll gleich nach Kopf und Titel?", ["die Forschungsfrage", "das Ergebnis", "die Beobachtung", "die Auswertung"], 0, FF),
    single("Welcher Satz ist eine Forschungsfrage?", ["Das zerknüllte Blatt war schneller unten.", "Fällt ein zerknülltes Blatt schneller als ein glattes?", "Zwei Blätter Papier und eine Stoppuhr.", "Ich vermute, dass das zerknüllte Blatt schneller fällt."], 1, FF),
    tf([("Die Forschungsfrage sagt, was der Versuch herausfinden soll.", True), ("Die Forschungsfrage ist das Ergebnis des Versuchs.", False), ("Die Forschungsfrage steht im Protokoll vor der Hypothese.", True)], FF),
    single("Du willst wissen, ob ein Schatten größer wird, wenn die Lampe näher kommt. Was schreibst du als Forschungsfrage?", ["Der Schatten wurde größer.", "Lampe, Schirm und ein Ball.", "Wird der Schatten größer, wenn die Lampe näher am Gegenstand ist?", "Ich schiebe die Lampe näher heran."], 2, FF),
    free("Was ist eine Forschungsfrage?", "Die Forschungsfrage ist die Frage, die der Versuch beantworten soll. Sie sagt, was man herausfinden will.", ["die Frage, die der Versuch beantworten soll", "sagt, was man herausfinden will"]),
])

# ================= 10 Bonus =================
HY = "Eine Hypothese ist eine begründete Vermutung vor dem Versuch."
add("bonus-10a", "10a", P, 1, [
    single("Welcher Satz ist eine Hypothese?", ["Das zerknüllte Blatt war schneller unten.", "Fällt ein zerknülltes Blatt schneller als ein glattes?", "Ich vermute, dass das zerknüllte Blatt schneller fällt, weil es weniger Luftwiderstand hat.", "Zwei Blätter Papier und eine Stoppuhr."], 2, HY),
    tf([("Eine Hypothese ist eine begründete Vermutung.", True), ("Eine Hypothese stellt man erst nach dem Versuch auf.", False), ("Die Hypothese steht im Protokoll nach der Forschungsfrage.", True)], HY),
    cloze("Eine Hypothese ist eine begründete {}. Man stellt sie {} dem Versuch auf.", [["Vermutung"], ["vor"]], ["nach", "Vermutung", "Messung", "vor"], HY),
    single("Wann stellt man eine Hypothese auf?", ["vor dem Versuch", "während der Auswertung", "nach dem Ergebnis", "gar nicht"], 0, HY),
    free("Was ist der Unterschied zwischen einer Hypothese und einem Ergebnis?", "Die Hypothese ist eine begründete Vermutung vor dem Versuch. Das Ergebnis ist das, was beim Versuch wirklich herauskommt.", ["Hypothese: begründete Vermutung vor dem Versuch", "Ergebnis: was wirklich herauskommt"]),
], bonus=True)
PB = "Das zerknüllte Blatt fällt schneller. Das glatte Blatt hat mehr Luftwiderstand und wird stärker gebremst."
add("bonus-10b", "10b", P, 1, [
    single("Du lässt ein glattes und ein zerknülltes Blatt Papier gleichzeitig fallen. Welches ist schneller unten?", ["das glatte, weil es größer ist", "beide gleich schnell", "das zerknüllte, weil es weniger Luftwiderstand hat", "das zerknüllte, weil es schwerer ist"], 2, PB),
    tf([("Das zerknüllte Blatt fällt schneller als das glatte.", True), ("Das glatte Blatt hat mehr Luftwiderstand.", True), ("Das zerknüllte Blatt ist schwerer als das glatte.", False)], PB),
    cloze("Das {} Blatt fällt schneller. Das {} Blatt hat mehr {} und wird stärker gebremst.", [["zerknüllte"], ["glatte"], ["Luftwiderstand"]], ["glatte", "Gewicht", "zerknüllte", "Luftwiderstand"], PB),
    free("Zwei gleiche Blätter Papier sind gleich schwer. Eines ist zerknüllt. Warum fällt es trotzdem schneller?", "Das zerknüllte Blatt hat weniger Luftwiderstand. Das glatte Blatt hat mehr Luftwiderstand und wird stärker gebremst.", ["zerknülltes Blatt: weniger Luftwiderstand", "glattes Blatt wird stärker gebremst"]),
    single("Was bremst ein glattes Blatt Papier beim Fallen besonders stark?", ["sein Gewicht", "der Luftwiderstand", "das Licht", "die Farbe"], 1, PB),
], bonus=True)

# ================= Prüfen und Schreiben =================
catalog = json.loads(PATH.read_text())
old = [q for q in catalog["questions"] if "-v" not in q["id"].rsplit("-", 1)[-1]]
points = {}
for q in old:
    if q.get("slot"):
        points[q["slot"]] = q["points"]
ids = {q["id"] for q in old}
per_slot = {}
for q in NEW:
    assert q["id"] not in ids, q["id"]
    ids.add(q["id"])
    if q.get("slot"):
        assert points[q["slot"]] == q["points"], (q["id"], "Punkte passen nicht zur Aufgabe")
        per_slot[q["slot"]] = per_slot.get(q["slot"], 0) + 1
    if "text" in q:
        assert q["text"].count("{}") == len(q["blanks"]), q["id"]
        if "wordBank" in q:
            for b in q["blanks"]:
                assert b[0] in q["wordBank"], (q["id"], b[0])
    if q["type"] == "single_choice":
        assert 0 <= q["correctIndex"] < len(q["options"]) and len(set(q["options"])) == len(q["options"]), q["id"]
    for formula in ["s : t", "v · t", "s : v", "3,6"]:
        assert formula not in q["prompt"], q["id"]
assert set(per_slot) == set(points) and all(n == 5 for n in per_slot.values()), per_slot

# Varianten direkt hinter die letzte Frage derselben Aufgabe stellen, damit die Reihenfolge der Aufgaben bleibt.
out = []
for q in old:
    out.append(q)
    base = q["id"].rsplit("-", 1)[0]
    nxt = old[old.index(q) + 1]["id"].rsplit("-", 1)[0] if old.index(q) + 1 < len(old) else None
    if nxt != base:
        out.extend(n for n in NEW if n["id"].rsplit("-", 1)[0] == base)
assert len(out) == len(old) + len(NEW), (len(out), len(old), len(NEW))
catalog["questions"] = out
PATH.write_text(json.dumps(catalog, ensure_ascii=False, indent=2) + "\n")
print(f"{len(NEW)} Varianten, {len(out)} Fragen insgesamt")
