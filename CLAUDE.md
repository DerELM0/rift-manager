# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

# Rift Manager

Esport-General-Manager / Career-Mode-Spiel. Fanprojekt, nicht kommerziell.
Godot 4.7, GDScript, Renderer: Compatibility (`gl_compatibility` für Desktop und Mobile).

Das Godot-Projekt liegt im Unterordner `rift-manager/` (dort ist `project.godot`), nicht im Repo-Root.
Alle Ordnerangaben unten und alle `res://`-Pfade beziehen sich auf `rift-manager/`.

Stand: Projekt ist frisch angelegt, noch ohne Code, Szenen, Tests oder Build-Skripte.

## Zusammenarbeit

Der User ist Game Designer mit begrenzter Programmiererfahrung:
Änderungen kurz erklären, keine großen Umbauten ohne Rückfrage.

## Kernprinzipien

- Simulationstiefe ist wichtiger als Grafik: viele Regionen, Tier-1- bis Tier-3-Ligen,
  SoloQ-Ladder, lebendige Welt (alle Teams entwickeln sich, nicht nur das eigene).
- Fiktive Spielernamen. Teams/Spieler/Stats kommen per CSV-Import aus `data/default/`.
- Zwei Modi: GM-Modus und Career-Modus.

- Eigenes Universum (02.01.2027): keine Inhalte und Namen von Riot Games. Alle Eigennamen
  (Ligen, Turniere, Spielbegriffe) stehen in `data/default/begriffe.csv`; im Code nur
  Kennungen, Namen über `Terms` (Platzhalter `{worlds}` mit `Terms.fill`). Alte Namen stehen nur
  in `scripts/sim/legacy_names.gd` (Umstellung alter Spielstände), die schnelle Prüfung sucht
  sie überall sonst. `World.SEED_KEYS` nicht ändern (sonst andere Welten bei gleichem Seed).

## Design-Dokument

- `docs/GDD.md` (Repo-Root) ist die verbindliche Design-Grundlage. Vor größeren Features
  das passende Kapitel lesen. Aufbau: Kapitel 1–15 Design (15 Oberfläche), 16 Ausblick (was noch kommt),
  17 Prototyp-Stand (was im Code steckt, bewusste Vereinfachungen), 18 Backlog
  (Checkliste der offenen Punkte). Kapitel und Abschnitte sind nummeriert, oben steht ein
  Inhaltsverzeichnis; beim Ergänzen von Abschnitten Nummern und Inhaltsverzeichnis anpassen.
- Wird eine Design-Entscheidung getroffen oder geändert, wird sie im selben Schritt mit Datum
  im passenden Design-Kapitel eingetragen (es gibt keine Entscheidungstabelle mehr) und
  „Stand“ oben im GDD aktualisiert.
- Weicht Code vom GDD ab: nicht stillschweigend anpassen, sondern den User darauf hinweisen.
- Wird ein Punkt gebaut: im Backlog (Kapitel 18) abhaken und das Kapitel Prototyp-Stand
  (17) anpassen. Eine eigene `docs/BACKLOG.md` gibt es nicht mehr.
- PDF-Fassung: `docs/GDD.pdf` mit Inhaltsverzeichnis und Seitenzahlen. Nach jeder Änderung
  am GDD neu erzeugen mit `python tools/gdd_pdf/build_pdf.py` (Anleitung in
  `tools/gdd_pdf/README.md`; braucht Microsoft Edge, KaTeX für die Formeln wird beim Drucken
  aus dem Netz geladen).

## Daten und Web-Simulator

- Die Standarddaten werden ab jetzt in `data/default/*.csv` gepflegt (Quelle der Wahrheit).
- `web-sim/` (Repo-Root) ist nur noch Referenz für Formeln und wird nur gelesen.
  `web-sim/data.js` wird nicht mehr angepasst; Abweichungen zu den CSVs sind gewollt.
- Prüfwerte: Seit dem Trait-Abgleich mit dem GDD (27.11.2026) ist der Godot-Stand die
  Referenz, nicht mehr der Web-Simulator. Die Sollwerte in der Debug-Szene
  (`scenes/screens/debug_database.gd`) gelten ab diesem Stand. Ändert sich das Verhalten
  bewusst, werden sie neu erzeugt und die Änderung im GDD vermerkt.

## Datenmodell

- Spielerwerte 0–100: Mechanics, Macro, Mental, Teamwork, Laning, Reputation + Overall.
- Traits à la Football Manager (Shotcaller, Clutch Player, Mentor …) als Daten in
  `data/default/traits.csv`: pro Trait Name, Art, Effekte und Tooltip. Effekte sind
  Bausteine (`typ|parameter=wert`, mehrere mit `;`), jeder Baustein-Typ ist genau einmal in
  `scripts/sim/trait_rules.gd` programmiert. Liste der Bausteine und Anleitung „Neuen Trait
  anlegen“: GDD, Abschnitt „Traits als Daten: Bausteine“. MatchSim und Season fragen nur
  TraitRules ab und enthalten keine Trait-Namen. Die Zeilenreihenfolge in traits.csv ist die
  Anwendungsreihenfolge; Umsortieren ändert Ergebnisse bei gleichem Seed.
- Teamwerte: Form, Chemistry, Coach (Coach hat eigene Stats).
- Match-Ereignisse (`MatchEvent`, GDD 17.28): nur Kennungen speichern, nie Namen. `OBJECTIVES` und
  `AREAS` dort nur hinten erweitern (Spielstände speichern die Position). Orte: `map_areas.csv`.
- Übertragung (`MatchShow`, `Commentary`, GDD 17.29): spielt nur ab, ändert nie das Spiel; Zufall nur über `MatchEvent.derive`. Neue Kommentarzeilen in `commentary.csv`, neue Anlässe, Bedingungen und Platzhalter zusätzlich in `commentary.gd` eintragen. Zeilen nur über Vergangenheit und Gegenwart (`FORBIDDEN`), ohne Pronomen für Spieler. Sprecher: `casters.csv`.
- SVGs in `assets/` ohne `<text>` (Godot zeichnet es nicht), Schrift als Pfade über `tools/crests/textpath.py`.
- Geld: Alle Geldwerte in den CSVs sind Grundwerte; `Database` multipliziert sie beim Laden mit `geld_faktor` (market.csv, 3,3). Neue Geldwerte in `Database.MONEY_*` und neue Geldfelder im Spielstand in `WorldSave.MONEY_*` eintragen, sonst schlägt die Prüfung „Welt gleich bis auf Geld × Faktor“ an.
- GM-Modus (Plan `docs/PLAN_GM.md`): Entscheidungen des Spielers sind Aufträge in `World.orders`, Einstellungen in `World.gm_settings` (Liste `gm_settings.csv`, Logik `GmRules`), Nachrichten in `World.inbox`. Mit Autopilot entscheidet für „dein Team“ die KI wie für alle anderen. `World.advance_week(true)` hält vor jeder eigenen Serie (`World.open_match`) und wird durch erneuten Aufruf fortgesetzt; Anhalten darf keine Ergebnisse ändern, neue Spielstellen fragen deshalb `Season.pause_before`.
- Kader 6–8 Spieler pro Team (in der Welt; die Standarddatenbank hat 5), je Rolle ein Starter auf Top/Jungle/Mid/ADC/Support. `Team.lineup` hält die Aufstellung, `Team.get_player(role)` liefert den Starter; die KI setzt sie vor jeder Serie (`Season._pick_lineup`).

## Architektur

Strikte Trennung von Daten, Simulation und Darstellung, damit Modelle und Simulation ohne Szenen (headless) laufen und testbar bleiben:

- `scripts/models/` – reine Datenklassen (`extends RefCounted` oder `Resource`), keine UI-Logik.
- `scripts/sim/` – Simulationslogik (Matches, Saison, Entwicklung); darf nichts von Szenen/Nodes wissen.
- `scripts/util/` – allgemeine Hilfsklassen ohne Nodes, z. B. `BackgroundJob` (Vorgänge im Hintergrund-Thread, mit der Komponente `ProgressOverlay`). Im Hintergrund nie Nodes anfassen; der Hauptthread fasst die Daten des Vorgangs solange nicht an.
- `scenes/` – nur Darstellung, holt Daten über Autoloads. `scenes/main.tscn` ist das Hauptmenü mit Spielrahmen (`scenes/menu/`, `scenes/game/`), `scenes/dev/` die bisherigen Bildschirme Match/Saison/Welt („Entwicklung“), `scenes/screens/` für Vollbild-Screens und Debug-Szenen, `scenes/components/` für wiederverwendbare UI-Bausteine.
- `scripts/ui/` – Oberflächen-Hilfen ohne Szenen: Farben (`UiPalette`, Akzentfarbe nur dort), Theme-Aufbau (`UiTheme`), Knopf-Effekte, Router, `App.state()` als Zugriff auf GameState (funktioniert auch, solange der Autoload nicht registriert ist). Die Oberfläche liest die Welt nur; ändern dürfen nur die Vorgänge in GameState (Neues Spiel, Weiter, Laden, Speichern) im Hintergrund-Thread.
- `autoload/` – globale Singletons: `GameState`, `Database` (CSV-Laden), `SimClock` (Zeitfortschritt). Im Editor als Autoload registrieren.
- Tooltip-Dienst `Tooltips` (`scripts/ui/tooltips.gd`) **nicht** als Autoload eintragen: Er hat eine `class_name` (ein Autoload gleichen Namens kollidiert damit) und hängt sich selbst an die Wurzel des Szenenbaums; `GameState._ready` startet ihn über `Tooltips.service()`.
- Tooltips erklären in Worten (2–3 Sätze, was der Wert hier bedeutet, dann „Mehr im Lexikon“); Formeln und Rechenwege nur im aufklappbaren Teil „So wird gerechnet“ bzw. in der Spalte `details` von `data/default/lexikon.csv` (GDD 15.5).
- `data/default/` – Standard-Spieldaten als CSV.
- `themes/` – Godot-Themes für die UI; `assets/` – Grafiken, Fonts, Sounds.

## Befehle

Godot ist nicht im PATH. Die Steam-Version (4.7) liegt unter
`C:\Program Files (x86)\Steam\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe`
(in Git Bash: `"/c/Program Files (x86)/Steam/steamapps/common/Godot Engine/godot.windows.opt.tools.64.exe"`);
damit vor jeder Meldung `--headless`-Prüfungen und die Debug-Prüfung laufen lassen.
Es gibt noch kein Test-Framework (z. B. GUT/gdUnit4) und keine Export-Presets.
Mit einer Godot-4.7-Binary sind diese Befehle möglich:

```bash
godot --path rift-manager                                # Spiel starten
godot --path rift-manager --editor                       # Editor öffnen
godot --path rift-manager --headless --import            # Projekt importieren / Ressourcen prüfen
godot --path rift-manager --headless --script res://<pfad>.gd   # einzelnes Skript ausführen (Skript muss SceneTree/MainLoop erweitern)
```

**Prüfungen (Debug-Szene):** Die Sollwerte stehen in `scenes/screens/debug_database.gd` und erscheinen in der Ausgabe als `[OK]` oder `[ABWEICHUNG]`, verfehlte GDD-Ziele als `[ZIEL VERFEHLT]` (kein Fehler), am Ende Laufzeit je Abschnitt und Gesamtlaufzeit. Headless beenden sich die Szenen nach „fertig“ selbst (Exit-Code 0 = alles OK, 1 = Abweichung oder Skriptfehler); im Editor (F6) bleiben sie offen.

- Schnelle Prüfung (Standard, ca. 50 s): Szene `scenes/screens/debug_database.tscn` starten (im Editor F6). Alle Sollwerte, ein Welt-Jahr, Speichern/Laden an mehreren Stellen des Jahres (im Speicher) und nach dem Jahreswechsel (über eine Datei), Fehlerfälle der Spielstände, Moral.
- Volle Prüfung (ca. 160 s): Szene `scenes/screens/debug_database_full.tscn` starten oder in `debug_database.tscn` im Inspector `Full Check` anhaken. Dazu: Plausibilität (2000 Spiele), wochenweise = am Stück, weitere Datei-Spielstände, Spielstandgröße, 10 Jahre Weltentwicklung mit den GDD-Zielen und Speichern/Laden über zwei Jahre.
- Mehr-Seed-Messung (nur Info, V8): Szene `scenes/screens/debug_world_seeds.tscn`, 10 Jahre je Welt-Seed (`-- seeds=1,2,3`, Standard 1–5), etwa 60 s je Seed allein.

**Ausführen aus Claude Code (verbindlich):** Godot-Prüfungen und Mess-Läufe nur über `tools/checks/run_godot.py` starten, nie direkt und nie ohne Timeout:

```bash
python tools/checks/run_godot.py import          # nach neuen/geänderten Ressourcen, Timeout 5 min
python tools/checks/run_godot.py quick           # schnelle Prüfung, Timeout 5 min
python tools/checks/run_godot.py full            # volle Prüfung, Timeout 10 min
python tools/checks/run_godot.py seeds 1-20      # Mehr-Seed-Messung, je Seed ein Prozess
python tools/checks/run_godot.py probe rift-manager/_tmp/<probe>.gd 1-20   # Mess-Skript je Seed (PSEED)
python tools/checks/run_godot.py probe rift-manager/_tmp/<shots>.gd 1 --window   # mit Fenster (Screenshots)
```

- Das Skript protokolliert Start, erste Godot-Ausgabe, „fertig“ und Prozessende mit Zeit, fasst `[OK]`/Abweichungen/Skriptfehler zusammen und liefert den Exit-Code (0 OK, 1 Abweichung/Fehler, 2 Timeout). Logs in `tools/checks/logs/` (nicht eingecheckt) oder `--out <ordner>`.
- Vor jedem Start beendet es alte headless-Godot-Prozesse (der Editor bleibt unberührt). Eine Sperrdatei verhindert, dass zwei Aufrufe gleichzeitig laufen: Prüfungen nie parallel zu Mess-Läufen (20 parallele Seeds verlangsamen eine Prüfung von 20 auf 70 s).
- Mess-Läufe mit vielen Seeds laufen begrenzt parallel (Standard: CPU-Kerne minus 2, `--jobs N`), Timeout je Seed 15 min.
- Lange Läufe (`full`, `seeds`, `probe`) im Hintergrund starten und auf die Meldung warten; nicht zusätzlich in einer Schleife warten. Sim-Dateien und `debug_database.gd` nicht ändern, solange ein Mess-Lauf mit diesem Projekt läuft (Mess-Läufe in einer Projektkopie sind davon frei).
- Neue Prüf- oder Mess-Szenen beenden sich headless selbst (`DisplayServer.get_name() == "headless"` → `get_tree().quit(exit_code)`), Mess-Skripte (`extends SceneTree`) rufen am Ende `quit()`. Prüfungen keine Warnungen mit Backtrace in Schleifen erzeugen lassen.

## Konventionen

- Statische Typisierung in GDScript (`var x: int`, `func f() -> void`).
- snake_case für Dateien/Variablen, PascalCase für `class_name`.
- CSVs im Godot-Import auf „Keep File“ stellen (sonst macht Godot daraus Übersetzungsdateien), Laden per `FileAccess`.
- `project.godot` nicht von Hand ändern; Einstellungen (Autoloads, Main Scene) über den Godot-Editor setzen.
- Fenster-Stretch `canvas_items`/`expand`; das Spiel ist UI-lastig (Control-Nodes).
- Zeilenenden LF (`.gitattributes`), Kodierung UTF-8 (`.editorconfig`).
- `.godot/` ist Cache und wird nicht eingecheckt; `*.import`-Dateien gehören ins Repo.
