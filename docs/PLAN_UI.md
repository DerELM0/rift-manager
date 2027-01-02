# Plan: Oberfläche (UI1–UI4)

Stand: 06.12.2026 · eingeschoben vor V7 · Entscheidungen in Abschnitt 5 · UI1, UI2, UI2b und UI2c gebaut

Grundlage: GDD Kapitel 15 „Oberfläche“ (Backlog 18.2). Vorbilder (Bilder im Ordner `docs/referenz UI`, nicht im Repo): Football Manager (Oberleiste mit Bereichen und Unterseiten, Spielerprofil mit Kacheln, „Letzte 5 Spiele“ als Kurve), Teamfight Manager 2 (Spielerprofil mit Werte-Balken und grauem Band für die Liga-Mitte, Taktik-Bildschirm), Crusader Kings 3 (Charakterseite, Tooltips mit Links, die man festhalten kann).

---

## 1. Ausgangslage im Code

| Was | Heute |
| --- | --- |
| Hauptszene | `scenes/main.tscn`: Navigationsleiste mit drei Bildschirmen (Match, Saison, Welt), umgeschaltet über Sichtbarkeit |
| Welt | lebt im Welt-Bildschirm (`WorldScreen._world`); dort Neue Welt, Weiterspielen (Woche, Phasenende, Jahresende), Speichern, Laden, Autosave |
| Hintergrund | `BackgroundJob` (Thread) mit `ProgressOverlay` (Fortschritt, Abbrechen); solange ein Vorgang läuft, gehört die Welt dem Thread |
| Theme | `themes/rift_dark.tres`: dunkel, Akzent Blau (#5B93FF), Knöpfe mit Hover- und Pressed-Stil |
| Komponenten | Tabellenzeilen (`table/`), Wertezeile (`stat_bar_row`), Trait-Chip, Mini-Kurve (`spark_chart`), Turnierbaum (`bracket_view`), Liga- und Turnierkarten |
| Autoloads | nur `Database`. `GameState` und `SimClock` aus CLAUDE.md gibt es noch nicht |
| Einstellungen | `GameSettings` (Tier-1-Modell, Formate, CEL 16, Burnout, Draft, Spielerinnen, Autosave); wirksam sind bisher nur Autosave und Spielerinnen |
| Fenster | 1920 × 1080, Stretch `canvas_items`/`expand` |

Die Debug-Szenen (`debug_database.tscn`, `debug_database_full.tscn`) bleiben, wie sie sind, und werden weiter im Editor mit F6 gestartet.

---

## 2. Aufbau

### 2.1 Zustand und Datenfluss

- **Neuer Autoload `GameState`** (aus CLAUDE.md vorgesehen): hält die aktuelle `World`, „dein Team“ (Kürzel), den Spielstand-Namen und ob gerade ein Vorgang läuft. Signale `world_changed`, `busy_changed`, `team_changed`.
- **Die UI liest nur.** Seiten holen ihre Daten aus `GameState.world` und ändern nichts an der Simulation. Ändern dürfen nur die Aktionen Weiter, Neues Spiel, Laden und Speichern, und die laufen wie heute über `BackgroundJob`.
- **Solange ein Vorgang läuft**, sind Seiten gesperrt (Overlay); danach bauen sie sich neu auf (`world_changed`).
- **Ergebnisse und Sollwerte bleiben gleich**: Kein UI-Schritt verändert Simulation, Zufall oder Reihenfolge. Die Debug-Prüfung muss nach jedem Schritt unverändert [OK] sein.
- **Lese-Hilfen** in `scripts/util/world_query.gd` (ohne Nodes): Spieler über Gamertag finden (Team oder Pool, Region), Team über Kürzel, Liga-Mitte je Wert, letzte Spiele eines Spielers, Karriere aus der Chronik. So bleibt die Logik testbar und die Seiten bleiben schlank.

### 2.2 Navigation

- **Router** (`scenes/ui/router.gd`): Seiten haben eine Adresse wie `kader/aufstellung`, `spieler/<Gamertag>`, `team/<Kürzel>`, `lexikon/<id>`. Zurück und Vor wie im Browser (zwei Stapel), Maus-Tasten 4/5 und Alt+Pfeile.
- **Seiten** sind Szenen unter `scenes/pages/`, die der Router bei Bedarf lädt und für kurze Zeit im Speicher hält. Jede Seite bekommt ihre Parameter (`open(params)`) und baut sich aus `GameState` auf.
- **Spätere Seiten** stehen als ausgegraute Einträge im Menü, mit Tooltip „kommt später“.

### 2.3 Komponenten (wiederverwendbar)

| Komponente | Aufgabe |
| --- | --- |
| `RiftButton` (bzw. gemeinsames Verhalten für alle Knöpfe) | Hover: Aufleuchten (Farbe/Rand per Tween, ca. 0,12 s); Klick: kurzes Eindrücken (Skalierung 0,97, ca. 0,08 s); deaktiviert: gedimmt |
| `SortTable` | Tabelle mit Kopfzeile, Klick auf Spalte sortiert auf/ab, Spielernamen und Teams als Links; baut auf `table/` auf |
| `StatBar` | Wert als Zahl, Balken mit Punkt, graues Band für die mittleren 50 % der Liga (wie TFM2), Farbe nach Stufe |
| `PlayerLink`, `TeamLink` | Name als Link: Klick öffnet die Akte, Hover zeigt eine Kurzinfo als Tooltip |
| `Stars` | Potential/Bewertung als halbe Sterne |
| `FormCurve` | letzte 5 Spiele als Kurve mit farbigen Punkten (wie FM), darunter Ø-Note |
| `Tile` | Kachel mit Titel und Inhalt für Übersichten (wie FM-Profil unten) |
| `Tooltip` | siehe 2.5 |

### 2.4 Theme

- Dunkel wie heute (`rift_dark.tres`), **eine Akzentfarbe** (Vorschlag: das bestehende Blau), dazu nur Signalfarben für Werte und Ergebnisse (grün/gelb/rot).
- Schriftgrößen-Stufen: Titel, Untertitel, Text, Klein. Zahlen mit gleich breiten Ziffern.
- Hover und Klick-Feedback für alle Knöpfe einheitlich (2.3).
- **Skalierung:** Basis 1920 × 1080 mit `canvas_items`; 1440p skaliert automatisch mit (× 1,33). Zusätzlich in den Einstellungen eine UI-Skalierung (90–125 %) über `content_scale_factor`, gespeichert in `user://ui.cfg` (nicht im Spielstand).

### 2.5 Tooltips wie in Crusader Kings 3

Ein eigener Tooltip-Dienst (`Tooltips` mit eigener CanvasLayer; gebaut ohne Autoload, siehe Stand UI3), nicht die eingebauten Godot-Tooltips, weil die keine Links und kein Festhalten können.

1. **Öffnen:** Maus bleibt ca. 0,4 s auf einem Element mit Tooltip.
2. **Festhalten:** Bleibt die Maus länger (ca. 1,5 s), läuft unten rechts im Tooltip ein kleiner Ladebalken; danach ist der Tooltip fixiert und die Maus darf hineinfahren.
3. **Links im fixierten Tooltip:** Begriffe sind Links (RichTextLabel mit `[url]`). Hover auf einen Link öffnet einen verschachtelten Tooltip mit demselben Verhalten, beliebig tief. Klick öffnet den Eintrag im Lexikon.
4. **Schließen:** Verlässt die Maus den Tooltip, schließt er nach einer Gnadenzeit (ca. 0,3 s). Verschachtelte schließen von innen nach außen. Escape schließt alle.
5. **Position:** neben dem Element, nie über den Bildschirmrand; verschachtelte versetzt daneben.
6. **Inhalt** kommt aus einem Text mit Markup (siehe 2.6), aus Daten generiert oder aus dem Lexikon.
7. Zeiten als Einstellung (Verzögerung, Festhalten), Standard 0,4 s und 1,5 s.

### 2.6 Lexikon

- **Daten:** `data/default/lexikon.csv` mit `id, kategorie, titel, text` (UTF-8, Import „Keep File“). Links im Text: `[[id]]` oder `[[id|angezeigter Text]]`, z. B. „Wirkt auf [[wert:tea|Teamwork]] und [[chemistry]].“
- **Automatische Einträge:**
  - je Trait aus `traits.csv` (Tooltip-Text, Art, Effekte in Klartext): `trait:<Name>`
  - je Spielerwert (MEC, LAN, MAC, TEA, MEN, REP, PRO, CHA, POT): Kurztext aus `lexikon.csv`, ergänzt um Formeln, wo sinnvoll: `wert:<kürzel>`
  - je Vorstandsprofil aus `boards.csv`: `vorstand:<id>`
  - je Liga aus `leagues.csv`: `liga:<id>`
- **Handgeschriebene Einträge** für Begriffe wie Saisonform, Team-Moral, Chemistry, Gehaltsrahmen, Buyout, Pokern, Importregel, Residenz, Nutzen U. Ein erster Satz wird aus dem GDD abgeleitet.
- **Lexikon-Seite** unter Welt: Suche, Kategorien, Eintrag mit Links (dieselben Links wie im Tooltip).

---

## 3. Seiten

### 3.1 Hauptmenü

- **Neues Spiel:** Modus wählen (GM; Career ausgegraut „kommt später“) → Team wählen (Tier-1-Teams nach Liga, mit OVR, Budget, Vorstand, Teamsprache; Klick zeigt die Teamseite als Vorschau) → optional Seed (sonst Zufall) → Welt anlegen im Hintergrund mit Overlay.
- **Laden:** Liste der Spielstände (vorhandene `save_slot_row`), Laden im Hintergrund.
- **Einstellungen:** `GameSettings` (wirksame Werte bedienbar, noch wirkungslose mit Hinweis „noch ohne Wirkung“ ausgegraut), dazu UI-Einstellungen (Skalierung, Tooltip-Zeiten).
- **Beenden.**
- Im Debug-Build zusätzlich ein unauffälliger Eintrag „Entwicklung“ mit den bisherigen Bildschirmen (Match, Saison, Welt) für Tests; die Debug-Szenen selbst bleiben unverändert.

### 3.2 Spielrahmen (GM)

**Oberleiste** (wie FM): links Zurück/Vor und Teamwappen bzw. Kürzel von „dein Team“; Bereiche als Reiter mit Unterseiten darunter; rechts Datum, Woche und Phase (z. B. „KW 14 · Split 2 · Woche 3 von 11“), Suche (später) und der große **Weiter**-Knopf mit Auswahl „1 Woche“ / „bis Phasenende“. Weiter läuft über `BackgroundJob` mit Overlay; danach baut sich die aktuelle Seite neu auf. Leertaste = Weiter.

| Bereich | Unterseiten (jetzt) | Später (ausgegraut) |
| --- | --- | --- |
| Portal | Übersicht (nächste Spiele, Tabellenplatz, Form des Teams, Nachrichten aus der Chronik), Kalender (Phasen des Jahres, Spiele des Teams) | Nachrichten/Mails |
| Kader | Kader (Tabelle: Rolle, OVR, Alter, Form, Saisonform, Vertrag, Status), Aufstellung (Starter je Rolle, Importplätze) | Training, Taktik |
| Markt | Vereinslose (Pool je Region, filterbar), Transfers (Chronik des Jahres: Verpflichtungen, Ablösen, kleine Fenster), Verträge (Kader mit Gehalt, Ende, Buyout, Gehaltsrahmen) | Angebote machen, Scouting |
| Wettbewerbe | Tabellen je Liga, Playoffs (Turnierbaum), Season Opener / Mid-Year Masters / World Championship (Turnieransicht) | Tier 2/3 |
| Verein | Finanzen (Bilanz je Jahr, Gehaltsrahmen), Vorstand (Profil, Werte aus boards.csv), Coach (Werte) | Staff, Ziele |
| Welt | Ligen (Karten wie heute), Statistiken (Spielerranglisten je Liga), Historie (Meister, Weltmeister, Rücktritte, Rookies je Jahr), Lexikon | Hall of Fame |

„Dein Team“ ist nur der Blickwinkel: Startseite, Hervorhebung in Tabellen, Filter „mein Team“. Entscheidungen trifft vorerst weiter die KI.

### 3.3 Spielerakte

Aus jedem Spielernamen aufrufbar (`spieler/<Gamertag>`), Aufbau angelehnt an FM-Profil und TFM2:

- **Kopf:** Name und Gamertag, Alter, Herkunft (Region) und Sprachen mit Englischwert, Team (Link), Rolle, Status (Starter / Ersatz / vereinslos seit …), **OVR groß**, Potential als Sterne, Reputation.
- **Werte:** MEC, LAN, MAC, TEA, MEN als `StatBar` mit grauem Band für die mittleren 50 % der Liga-Starter derselben Rolle (bei Vereinslosen: Liga der Region).
- **Traits** als Chips mit Tooltip (Lexikon-Link).
- **Saisonform:** Spielerform, Team-Moral, aktueller Zuschlag in OVR, Spanne der Phase.
- **Form der letzten 5 Spiele:** Kurve mit Noten, darunter Gegner, Ergebnis, Note (wie FM).
- **Saisonstatistik:** Spiele, K/D/A, Ø-Note, MVPs, je Split und Turnier.
- **Vertrag:** Gehalt, Ende, Buyout, Marktwert, Forderung; bei Vereinslosen „vereinslos seit“ und aktuelle Forderung.
- **Karriere:** je Jahr Team, OVR, Werte (aus dem Schnappschuss der Chronik), Titel und Auszeichnungen.
- **Verdeckte Werte** (PRO, CHA, Potential als Zahl) vorerst sichtbar mit Hinweis „Debug“.

**Teamseite** (`team/<Kürzel>`) analog: Kopf (Name, Liga, Teamsprache, Vorstand, Team-REP, Budget, Team-OVR, Chemistry, Moral), Aufstellung und Kader, letzte Serien, Saisonform, Finanzen, Titel.

---

## 4. Schritte

Jeder Schritt endet mit einer Prüfung durch dich im Godot-Editor. Nach jedem Schritt läuft zusätzlich die schnelle Debug-Prüfung und muss unverändert [OK] sein (die UI ändert keine Ergebnisse).

| Schritt | Inhalt | Wie du prüfst |
| --- | --- | --- |
| **UI1** Theme, Hauptmenü, Rahmen | Autoload `GameState` (du registrierst ihn im Editor), Theme überarbeitet (eine Akzentfarbe, Schriftstufen), Knopf-Verhalten (Hover, Klick), Hauptmenü mit Neues Spiel (Modus, Team, Seed), Laden, Einstellungen, Beenden; Spielrahmen mit Oberleiste, Bereichen und Unterseiten (Platzhalter bzw. ausgegraut), Zurück/Vor, Datum/Woche/Phase, Weiter (Woche, Phasenende) mit Overlay; „dein Team“ im Spielstand (Speicherformat erhöhen). Die bisherigen Bildschirme bleiben über „Entwicklung“ erreichbar | Spiel starten → Hauptmenü; Neues Spiel mit Team und Seed; Weiter 1 Woche und bis Phasenende (Overlay, Abbrechen); Zurück/Vor über mehrere Seiten; Speichern, Beenden, Laden → gleiche Woche und gleiches Team; Fenster auf 1440p (oder UI-Skalierung) → alles lesbar; Debug-Prüfung [OK] |
| **UI2** Spielerakte, Teamseite, Links (mit Feinschliff UI2b) | `world_query.gd`, Komponenten `StatBar`, `Stars`, `FormCurve`, `PlayerLink`/`TeamLink`, `SortTable`; Spielerakte und Teamseite vollständig; Kader-Seite und Tabellen je Liga mit Links; UI2b: Rollen-Badges, Flaggen, Geldformat, Liga-Seiten mit Statistiken, Match-Links | Aus Kader, Tabelle, Turnierbaum und Vereinslosen-Liste je einen Spieler öffnen; Werte und Band plausibel (Band = mittlere 50 % der Liga); Form-Kurve stimmt mit den letzten 5 Noten im Match-Bildschirm überein; Vertrag und Karriere stimmen mit der Debug-Ausgabe; Tabellen sortieren |
| **UI3** Tooltips und Lexikon | Tooltip-Dienst (Verzögerung, Festhalten mit Ladebalken, verschachtelt, Gnadenzeit, Schließen von innen nach außen), `lexikon.csv` mit ersten Einträgen, automatische Einträge aus traits.csv, Werten, boards.csv, leagues.csv; Lexikon-Seite mit Suche | Über einem Trait warten → Tooltip nach ~0,4 s, Ladebalken, fixiert nach ~1,5 s; in den Tooltip fahren, über einen Link → zweiter Tooltip; drei Ebenen tief; Maus raus → schließen von innen nach außen; Klick auf Link → Lexikon-Eintrag; jeder Trait und Wert hat einen Eintrag |
| **UI4** Seiten befüllen | Portal (Übersicht, Kalender), Kader (Aufstellung mit Importplätzen), Markt (Vereinslose, Transfers, Verträge), Wettbewerbe (Tabellen, Playoffs, Turniere mit vorhandenem Turnierbaum), Verein (Finanzen, Vorstand, Coach), Welt (Ligen, Statistiken, Historie) | Ein Jahr durchspielen und jede Seite einmal öffnen: keine leeren Seiten außer den ausgegrauten; Zahlen stimmen mit Debug-Ausgaben (Bilanz, Transfers, Meister); nach Laden eines Spielstands gleiche Inhalte |

**Stand UI1 (05.12.2026, gebaut und geprüft):**

- Hauptszene `scenes/main.tscn` mit Hauptmenü (`scenes/menu/main_menu.gd`), Spielrahmen (`scenes/game/game_frame.gd`) und „Entwicklung“ (`scenes/dev/dev_screens.tscn`, die bisherige Hauptszene).
- `autoload/game_state.gd` (Welt, dein Team, Vorgänge im Hintergrund); Zugriff aus der Oberfläche über `App.state()` (`scripts/ui/app.gd`), funktioniert auch vor dem Eintragen als Autoload.
- `scripts/ui/`: `ui_palette.gd` (Akzent, Teamfarbe, Initialen), `ui_theme.gd` (Inter, Akzent ableiten, neue Stile, UI-Skalierung), `button_fx.gd` (Hover und Klick), `router.gd` (Zurück/Vor), `ui_build.gd` (Bauhilfen).
- Komponenten: `team_crest.gd` (Initialen auf Teamfarbe), `team_picker.gd` (Teamwahl nach Liga).
- Speicherformat 16 (`user_team`), teams.csv Spalte `farbe`, Schrift `assets/fonts/Inter-Variable.ttf` mit `OFL.txt`.
- Hauptmenü und Spielrahmen sind im Code aufgebaut, nicht als .tscn-Layout; die Seiten sind Platzhalter.

**Stand UI2 (06.12.2026, gebaut; Rauchtest und Debug-Prüfung headless mit Godot 4.7):**

- `scripts/util/world_query.gd`: aktueller Stand eines Teams (laufender Split oder laufendes Turnier haben eigene Kopien), Spieler über den Gamertag, Liga-Mitte (Quartile der Starter derselben Rolle), Saisonstatistik je Wettbewerb des Jahres, letzte Spiele, Karriere aus der Chronik, Titel.
- Seiten unter `scenes/pages/`: `player_page.gd` (`spieler/<Gamertag>`), `team_page.gd` (`team/<Kürzel>`), `list_pages.gd` (Kader › Kader, Markt › Vereinslose mit Regionen-Reitern, Wettbewerbe › Tabellen, Wettbewerbe › Season Opener · Mid-Year Masters · World Championship als Platzierungsliste).
- Komponenten: `game_link.gd` (Spieler- und Team-Links, einfacher Tooltip), `stat_bar.gd` (Balken mit grauem Band), `stars.gd`, `form_curve.gd`, `sort_table.gd` (Klick auf Spalte sortiert).
- Links öffnen Seiten über `App.open(route)` → Signal `GameState.open_requested` → Router des Spielrahmens; Zurück/Vor gilt auch für Akten.
- Vereinfachungen: Bei Turnierspielen zeigt „Form der letzten 5“ nur die Note (ohne Gegner und Ergebnis). Die Saisonbilanz der Teamseite ist die laufende bzw. letzte Liga-Saison. Turnierbäume folgen mit UI4. Tooltips sind noch die eingebauten von Godot (UI3).
- Karriere: je Jahr aus dem Chronik-Schnappschuss (vor der Alterung) plus aktueller Stand; Titel und Auszeichnungen der Spieler aus `honors`.

**Stand UI2b (06.12.2026, Feinschliff vor UI3; Rauchtest und Debug-Prüfung headless mit Godot 4.7):**

- Tabellen (`sort_table.gd`): Kopf und Zeilen mit denselben festen Breiten, Kopf ohne Innenabstand, Sortierpfeil auf der Außenseite; Zahlen rechts, Text links, Bausteine zentriert. Zellarten `role`, `stars`, `money`, `lang`; `_sort_<key>` sortiert nach einem anderen Wert (Form „–“, Rolle nach TOP–SUP). Interne Nummern entfernt.
- `scripts/ui/ui_format.gd`: Geld kurz („116k €“, „1,29 Mio. €“) und lang („116.000 €“), Form „–“. `UiBuild.money`/`euro` entfallen.
- `UiPalette.ROLE_COLORS` und `role_badge.gd`; `UiPalette.TRAIT_COLORS`/`TRAIT_SYMBOLS`, `TraitChip` mit Symbol und `TraitChip.legend()`.
- Flaggen: `assets/flags/*.svg` (flag-icons, MIT, `LICENSE.txt`), Zuordnung in `data/default/flags.csv` (sprache, region, flagge, land), `scripts/ui/ui_flags.gd`, `flag_icon.gd` mit grauem Platzhalter.
- `stars.gd` mit geglätteten Kanten und wählbarer Größe; `stat_bar.gd` mit OVR-Gewicht und Hervorhebung.
- Spielerakte: Rollen-Badge, Flagge, Trait-Legende, Gewichte, letzte Spiele nach Serie (`WorldQuery.recent_series`, Liga und Turnier) mit Links aufs Match.
- Wettbewerbe: Unterseiten jetzt Übersicht (`competition_pages.gd`, Kacheln je Liga und Turnier) und Season Opener · Mid-Year Masters · World Championship; Liga-Seite `wettbewerbe/liga/<id>/<reiter>/<split>` (`league_page.gd`). Die bisherige Unterseite Playoffs ist ein Reiter der Liga-Seite.
- Match: Adresse `match/<nr>/<spiel>`, `GameState.match_route` merkt sich die Serie; der Spielrahmen bettet `match_screen.tscn` ein („Zurück“ = Verlauf zurück). `MatchScreen.show_series` hat den neuen Parameter `expand_game`.
- Nicht erfasst und deshalb nicht gezeigt (Backlog im GDD): CS, Vision/Wards, Schaden, Türme/Inhibitoren/Wächter/Titanen als Zahl, Blue/Red-Side, Champions mit Picks und Bans, First Blood als Wert.

**Stand UI2c (06.12.2026, Prüfung mit geladenem Theme wie die Hauptszene, Bildschirmfotos; Debug-Prüfung headless):**

- Hervorhebung: `UiBuild.accent_border(panel)` ergänzt einen Akzent-Rand am Theme-Stil (bei `ready`), statt den Stil zu ersetzen; die Kachel deiner Liga behält Farbe und Innenabstand. Weitere Stil-Ersetzungen gab es nur bei Bausteinen mit eigenem Stil (Wappen, Rollen-Badge, Tabellenkopf).
- Turnierbaum: `scenes/components/playoff_bracket.gd` für Liga-Playoffs (BracketMatch, BracketLines); Turniere über `BracketView`, Swiss je Runde nach Bilanz gruppiert. Umschalter „Baum / Liste“ (`CompetitionPages.switchable`), Wahl in `user://ui.cfg` über `scripts/ui/ui_settings.gd`. Turnierseite `wettbewerbe/international/<id>` mit Reitern Season Opener, Mid-Year Masters, World Championship.
- Tabellen: feste Namensspalte (`SortTable.NAME_WIDTH` 220), Tabelle nur so breit wie ihre Spalten; Link-Zellen werden abgeschnitten statt die Zeile zu verbreitern. Zellart `team_badge` (Wappen und Kürzel als Link).
- Liga-Statistiken: Bestenlisten (Top 5) und volle Tabelle mit Filter „mindestens X Spiele“.
- Match-Seite `scenes/pages/match_page.gd` statt eingebettetem Match-Bildschirm: echter Wettbewerb im Kopf, Teams und Spieler als Links, Goldverlauf `gold_graph.gd`, Zurück über den Rahmen. `match_screen.gd` ist wieder unverändert.
- Spielerakte: Overall-Balken bündig (`StatBar.reserve_weight`), Liste der letzten Spiele in der Reihenfolge der Kurve; Liga-Wettbewerbe heißen jetzt z. B. „KEL Split 3“.

**Stand UI3 (06.12.2026, Tooltips und Lexikon; Prüfung mit geladenem Theme, Bildschirmfotos, Debug-Prüfung headless):**

- Erfolge-Fehler: Die Spielerakte zeigt Erfolge des laufenden Jahres sofort (`WorldQuery.current_achievements`: Split-Titel, Finale, MVP/All-Pro, Turnierplatzierungen aus den gespeicherten Ergebnissen; gezählt für Spieler mit Einsatz im Wettbewerb). Bisher kamen sie erst mit der Chronik in der Offseason.
- Tooltip-Dienst `scripts/ui/tooltips.gd` (`Tooltips`, eigene CanvasLayer): Verzögerung, Ladebalken unten rechts, Fixieren, Links mit verschachtelten Tooltips (beliebig tief), Klick → Lexikon, Gnadenzeit (0,1 s lose, 0,35 s fixiert), Schließen von innen nach außen, Esc und Klick daneben schließen alle, Rand-Kollision. **Abweichung vom Plan:** kein Autoload; der Dienst hängt sich selbst an die Wurzel, GameState legt ihn beim Start an (nichts zu registrieren, ein Autoload mit dem Namen `Tooltips` würde mit dem Klassennamen kollidieren). Vorhandene `tooltip_text` übernimmt er beim ersten Hover (ohne Links), Godots Tooltip erscheint nicht mehr.
- Zeiten als Einstellung im Hauptmenü (Tooltip-Verzögerung, Fixieren nach), gespeichert in `user://ui.cfg` (`UiSettings.TOOLTIP_DELAY`, `TOOLTIP_FIX`).
- Lexikon `scripts/ui/lexikon.gd` mit `data/default/lexikon.csv` (`id, kategorie, titel, text`, Links `[[id]]`/`[[id|Text]]`); automatische Einträge `wert:*` (mit OVR-Gewichten je Rolle), `rolle:*`, `trait:*` (traits.csv), `vorstand:*` (boards.csv inkl. Beschreibung), `liga:*` (leagues.csv). Steht eine automatische id in der CSV, ersetzt ihr Text die Beschreibung, die Zusätze aus den Daten bleiben. Kategorien: Werte, Traits, Teamwerte, Match, Markt, Wettbewerbe.
- Seite Welt › Lexikon (`scenes/pages/lexikon_page.gd`, Adresse `welt/lexikon/<id>`): Suche, Kategorien, Liste, Eintrag mit Links und „Verweise hierher“; Zurück/Vor über den Rahmen.
- Angeschlossen: Werte und Gewichte, OVR (mit Rechnung), Traits, Spielerform/Moral/Zuschlag (mit Rechnung), Potential-Sterne, Reputation, Vertrag (Gehalt, Buyout, Marktwert, Forderung), Rollen-Badges überall, Tabellenköpfe (`SortTable.HEADER_ENTRIES`), Teamseite (Vorstand, Budget, Reputation, Chemistry mit Teamwork-Faktor, Moral, Team-OVR, Coach-Werte mit Faktor), Formate der Turnierstufen.
- Turnierbaum: Teamnamen sind Links auf die Teamseite (Klick aufs Kästchen öffnet weiter das Match). Neu gesetzte Liga-Playoffs: Hinweis „?“ an den offenen Linien Viertelfinale → Halbfinale mit Erklärung des Setzplatzes.

**Stand UI3, Richtungsentscheidung (06.12.2026):**

- Wertebalken (12.12.2026): Schlüsselwerte der Rolle fett mit kleinem Punkt (wie FM), keine Gewichte „×0,25“ mehr an den Balken; Gewichte nur unter „So wird gerechnet“.
- Tooltips in Worten: Titel, 2–3 Sätze, was der Wert hier bedeutet, am Ende „Mehr im Lexikon ›“. Keine Formeln, keine Gewichte im Tooltip. Rechenwege mit den aktuellen Zahlen stehen im aufklappbaren Teil „▸ So wird gerechnet“ (Klick im fixierten Tooltip). Inhalt als Dictionary `{"title", "text", "details", "entry", "note"}`; `Tooltips.attach_entry(control, id, hier, rechenweg, hinweis)`; Formulierungen in `scripts/ui/tip_text.gd` (Liga-Mitte, Bedeutung je Rolle, Form, Moral, Chemistry, Zuschlag), ohne Pronomen.
- Lexikon zweistufig: `lexikon.csv` mit Spalten `kurz` und `details`, alle Texte aufgeteilt; Lexikon-Seite zeigt den Kurztext und darunter aufklappbar „So wird gerechnet“.
- Titel: Akte und Chronik zählen den ganzen Kader zum Zeitpunkt des Titels, Spieler ohne Einsatz mit „(ohne Einsatz)“; Reputations-Bonus (Titel, Finale, Turnierplatzierungen) nur mit Einsatz.
- `Tooltips` ist kein Autoload (in CLAUDE.md festgehalten).

**Stand UI4 Teil A (12.12.2026, Seiten für den GM-Modus; nur Anzeige, Prüfung mit Theme, Bildschirmfotos, Debug-Prüfung headless):**

- Verein › Finanzen (`scenes/pages/club_pages.gd`): Budget, Gehaltssumme, Gehaltsrahmen mit belegt/frei und Balken; Bilanz des letzten gebuchten Jahres (vorher, Sponsoren, Preisgeld, Gehälter, Staff, Zuschuss, Entnahme, nachher, Ablösen ein/aus) mit Tooltips; Verlauf über die Jahre als Liniendiagramm (`scenes/components/line_chart.gd`: Budget, Einnahmen, Ausgaben); Gehaltsliste des Kaders mit Anteil und Buyout.
- Verein › Vorstand: Profil mit Sätzen in Worten aus `boards.csv` (Wertung, Preisgewicht, Spielraum über dem Rahmen, Verkauf unter Buyout, Rücklage, Gebot); Platzhalter „Ziele und Zufriedenheit“ (GM-Modus).
- Verein › Coach: fünf Werte als Balken mit Liga-Schnitt und Tooltip in Worten, Kosten pro Jahr; Platzhalter „Vertrag“ (Mitarbeitermarkt V9).
- Markt › Verträge (`scenes/pages/market_pages.gd`): Verträge des eigenen Teams nach Ende sortiert, Gehalt, aktuelle Forderung, Verhältnis Gehalt/Forderung, Buyout; auslaufende gelb, wechselwillige rot mit Grund im Tooltip (dieselbe Unzufriedenheit wie in der Simulation).
- Markt › Transfers: alle Wechsel je Transferjahr (kleine Fenster Season Opener und Mid-Year Masters, Hauptfenster, Notfall-Verpflichtungen) mit Spieler, OVR beim Wechsel, von, nach, Liga, Ablöse, Gehalt, Fenster; Filter Jahr, Liga, „nur mein Team“; Vorauswahl ist das neueste Jahr mit Wechseln.
  - Dafür neu: Wechselliste in der Chronik (`World._log_transfer`, Schlüssel `wechsel_liste` in `YearRecord.transfers` bzw. `window_stats`; Lesen über `scripts/util/transfer_log.gd`). Nur Aufzeichnung, keine Wirkung auf die Simulation; kein neues Speicherformat (Textlisten werden schon gespeichert). Ältere Spielstände haben keine Liste.
- Kader › Aufstellung (`scenes/pages/squad_pages.gd`): Starter je Rolle mit Ersatz, OVR, Form, Import-Kennzeichen; Team-OVR, Chemistry (mit Wirkung im Match), Importplätze belegt/erlaubt. Aufstellen selbst kommt mit dem GM-Modus.
- Portal › Kalender: Jahresleiste mit Phasen nach Wochen (aktuelle Phase umrandet), Wochenkästchen mit nächster Woche, gespielten Wochen und Transferfenstern (Season Opener, letzte Mid-Year-Masters-Woche, Offseason-Wochen 2–5); kommende Liga-Spiele des eigenen Teams mit Tabellenplatz des Gegners. Playoff- und Turniergegner stehen erst nach Spieltag bzw. Auslosung fest.
- Teamlogos: `TeamCrest` zeigt `res://assets/logos/<KÜRZEL>.png`, sonst die Initialen; das Bild bekommt Mipmaps und den Filter „Linear mit Mipmaps“, damit es klein scharf bleibt (Anleitung `assets/logos/LIESMICH.txt`). Teamfarbe DTS `#1E6FFF` in teams.csv.
- Chemistry-Tooltip der Teamseite rechnet jetzt mit dem Knie aus V8b (`TipText.chemistry_factor`).
- Hilfen in `SortTable`: Zellen `_team_<key>` (eigenes Team je Spalte, z. B. von/nach), `_color_<key>` und `_tip_<key>`.

**Nachbesserungen Teil A (12.12.2026, nach Durchsicht):**

- Finanzen: „davon belegt“ heißt jetzt „für nächste Saison gebunden“ (Tooltip in Worten). Der Verlauf erscheint erst ab zwei Bilanzen als Diagramm, vorher als drei Balken mit Hinweis.
- Transfers: Vorauswahl ist das letzte Fenster mit Wechseln (Jahr und Fenster); neuer Filter Fenster (Season Opener, Mid-Year Masters, Hauptfenster inkl. Notfall). Standardsortierung chronologisch, neueste oben; neue Spalten Woche und Alter (beim Wechsel). Die Wechselliste speichert dafür zusätzlich Woche und Alter (ältere Einträge zeigen „–“).
- Kalender: restlicher Spielplan des Splits und alle Ergebnisse des Jahres je Wettbewerb mit Bilanz, Score aus Sicht des Teams und Match-Link.

**Stand UI4 Teil B (12.12.2026; Prüfung mit Theme, Bildschirmfotos nach drei Jahren, Debug-Prüfung headless):**

- Welt › Historie (`scenes/pages/world_pages.gd`): Jahr wählbar; Sieger vom Season Opener, Mid-Year Masters, World Championship; Meister aller Ligen je Split; Auszeichnungen je Liga und Split (MVP, Rookie, All-Pro); Rücktritte bekannter Spieler (OVR ab 75, ein großer Titel oder Reputation ab 60) mit Erfolgen und Grund; die zehn größten Transfers.
- Welt › Statistiken: ewige Bestenlisten Meiste Titel (Spieler), Meiste MVPs, Meiste Ligaspiele (Maps), Meiste Titel (Teams, Liga und international).
- Welt › Hall of Fame (jetzt eigener Reiter): Kriterien-Entwurf aus dem Legendenstatus und Kandidaten (aktiv und zurückgetreten); offene Fragen für die Entscheidung.
- Portal › Übersicht: Kachel „Neuigkeiten der Woche“ mit Ergebnissen der letzten Serie(n) und Match-Link, Tabellenplatz, nächsten Gegnern und wichtigen Wechseln (eigenes Team und die größten der Woche).
- Dafür neu in der Chronik (nur Aufzeichnung, ohne Wirkung auf die Simulation, Speicherformat bleibt 17, alte Spielstände laden weiter): Schnappschuss-Spalte 12 = Ligaspiele (Maps) des Jahres; Rücktritte mit `titel` (Erfolge) und `rep`.

- Feinschliff (12.12.2026): Kalender kürzt lange Stufen- und Phasennamen mit „…“ und zeigt sie im Tooltip; Statistiken „vereinslos“ statt leerer Team-Spalte; Hall of Fame mit allen Erfolgen (auch ohne Einsatz) im Tooltip; Test-Logo DTS entfernt (nur `assets/logos/LIESMICH.txt` bleibt).

**Reihenfolge danach:** V9 (Mitarbeitermarkt) bzw. GM-Modus nach Absprache.

---

## 5. Entscheidungen (05.12.2026)

Antworten auf die offenen Fragen; wo du „nach Empfehlung“ gesagt hast, steht meine Empfehlung.

1. **GameState registrieren:** Du trägst den Autoload im Editor ein (Projekt → Projekteinstellungen → Globals → Autoload, Pfad `res://autoload/game_state.gd`, Name `GameState`). Der Code legt den Knoten notfalls selbst an, damit das Spiel auch vorher startet. `Tooltips` folgt in UI3 genauso.
2. **„Dein Team“ im Spielstand:** ja, Speicherformat 15 → 16 (Feld `user_team`). Ältere Stände laden ohne Team; dann fragt das Spiel nach dem Team.
3. **Akzentfarbe:** vorerst Blau (#5B93FF), als ein zentraler Wert in `scripts/ui/ui_palette.gd`; alle Theme-Farben werden daraus abgeleitet. **Schrift:** Inter (OFL 1.1) als variable Schrift unter `assets/fonts/` mit `OFL.txt`; Quelle: google/fonts auf GitHub (`ofl/inter`).
4. **Wappen und Porträts:** Platzhalter = Initialen auf Teamfarbe. Neue Spalte `farbe` in `teams.csv` (Hex, z. B. `#C8102E`); ohne Wert wird die Farbe aus dem Teamnamen erzeugt (immer dieselbe Farbe für denselben Namen).
5. **Potential:** für alle als Sterne mit dem Hinweis „Schätzung, Scouting kommt später“; die genaue Zahl nur als Debug-Info wie PRO und CHA.
6. **Bestehende Bildschirme:** Match- und Saison-Bildschirm werden in Wettbewerbe weiterverwendet und ans Theme angepasst (UI4). Bis dahin sind alle drei über „Entwicklung“ im Hauptmenü erreichbar.
7. **Lexikon-Texte:** Ich formuliere die handgeschriebenen Einträge aus dem GDD vor (kurz, spielerfreundlich), du liest sie danach (UI3).
8. **Tastatur (Empfehlung):** Leertaste = Weiter (eine Woche), Alt+Pfeile und Maustasten 4/5 = Zurück/Vor, Escape schließt Overlays. F-Tasten für Bereiche kommen später, wenn die Seiten feststehen.
9. **Kalender (Empfehlung):** Liste, eine Zeile je Woche mit Phase und den Spielen deines Teams; die aktuelle Woche hervorgehoben. Ein Raster lohnt erst mit Training (später).
10. **Referenzbilder:** `docs/referenz UI/` steht in der `.gitignore` im Repo-Ordner.
11. **UI-Einstellungen (Empfehlung):** Skalierung (90–125 %) und später Tooltip-Zeiten in `user://ui.cfg`, nicht im Spielstand.
