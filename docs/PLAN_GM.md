# Plan: GM-Modus (GM0–GM7)

Stand: 30.12.2026 · Entscheidungen zu F1–F13 in Abschnitt 7 · GM0, GM1 und GM2 gebaut (siehe GDD 17)

Grundlage: GDD Kapitel 2 (Spielmodi), 5 (Coach und Staff), 6.3 (Zufriedenheit), 9 (Training), 12 (Markt, Verträge und Transfers), 15 (Oberfläche) und Backlog 18.12. Vorbild für den Aufbau ist `docs/PLAN_UI.md`.

**Ziel:** ein spielbarer GM-Modus. Spielbar heißt: Ein Team wählen, eine Saison und eine Offseason lang selbst entscheiden (Aufstellung, Verträge, Transfers, Gespräche), vom Vorstand bewertet werden und entlassen werden können. Alles andere darf Platzhalter bleiben.

**Ausgangslage (Entscheidung 13.12.2026):** Die Simulationsphase ist vorerst abgeschlossen (V9d). Restliche Dynastie-Serien werden akzeptiert; nachjustiert wird erst nach Spieltests in diesem Modus.

---

## 1. Ausgangslage im Code

### 1.1 Was es schon gibt

| Bereich | Stand | Wo |
| --- | --- | --- |
| Welt | 6 Tier-1-Ligen, Season Opener, Mid-Year Masters, World Championship, 43-Wochen-Jahr, Offseason mit Alterung, Rücktritten, Rookies, Comebacks; 10 Jahre stabil | `scripts/sim/world.gd` |
| Markt | Forderung, Nutzen U, Vorstandsprofile, Hauptfenster (4 Runden) und kleine Fenster, Pokern, Star-Angebote, Notfallregel, Marktfaktor je Region | `world.gd`, `market_rules.gd`, `market.csv`, `boards.csv` |
| Verträge | Laufzeit 1–3 Jahre, fester Buyout, Verlängerung durch die KI, Vertragsende in der Offseason | `contract.gd`, `world.gd` |
| Ablösen | Gebot = Buyout, unter Buyout nur bei Geldnot, 1 Ablöse-Kauf je Team und Fenster | `world.gd` (V9d) |
| Moral | Stimmung (Anzeige), Zufriedenheit mit fünf Teilen, Wechselwunsch mit Hauptgrund | `morale_rules.gd`, `morale.csv` |
| Finanzen | Jahresbilanz (Sponsoren, Preisgeld, Gehälter, Staff, Ablösen, Steuer), Rücklage, Zuschuss des Vorstands | `_book_finances` |
| Gehaltsregeln | Mindestgehalt, Salary Cap mit Luxussteuer (Korea, China, EMEA), Star-Rabatt, Gehaltsanstieg nach Erfolgen | `salary_rules.gd` |
| Coach | ein Head Coach je Team mit Werten, fest beim Team, Kosten in der Bilanz | `coach.gd` |
| Spielstände | JSON + gzip, Format 20, Autosave, „dein Team“ im Spielstand | `world_save.gd` |
| Oberfläche | Hauptmenü (Neues Spiel mit Team und Seed, Laden, Einstellungen), Spielrahmen mit Weiter-Knopf, Akte, Teamseite, Kader, Aufstellung, Vereinslose, Transfers, Verträge, Finanzen, Vorstand, Coach, Kalender, Wettbewerbe, Historie, Statistiken, Lexikon, Tooltips, Neuigkeiten der Woche | `scenes/`, `scripts/ui/` |

### 1.2 Was für „spielbar“ fehlt

| Fehlt | Heute |
| --- | --- |
| Entscheidungen des Spielers erreichen die Simulation | Die Oberfläche liest nur; alle Teams, auch „dein Team“, entscheidet die KI |
| Aufstellung selbst setzen | Die KI setzt sie vor jeder Serie (`_pick_lineup`) |
| Verträge verlängern, entlassen | nur KI (`_expire_contracts`, `_release`) |
| Angebote machen, verhandeln, Ablöse bieten und annehmen | nur KI (`_market_round`) |
| Spielergespräche, Versprechen | gibt es nicht; Zufriedenheit hat keine Eingriffsmöglichkeit |
| Vorstandsziele, Bewertung, Entlassung | Seite Vorstand mit Platzhaltern |
| Posteingang mit Entscheidungen | nur „Neuigkeiten der Woche“ (lesen) |
| Weiter hält bei Entscheidungen an | Weiter läuft immer durch |
| Training, Taktik | Training läuft automatisch für alle; Taktik gibt es nicht |
| Staff-Markt | Coach fest beim Team |
| Wappen | Initialen auf Teamfarbe, optional `assets/logos/<Kürzel>.png` |

---

## 2. Leitlinien

1. **Eine Simulation für alle.** Der Spieler entscheidet mit denselben Regeln wie die KI: gleiche Forderungen, gleicher Nutzen U, gleiche Ablöse-Regeln. Er bekommt nur mehr Möglichkeiten (verhandeln, Gespräche), keine anderen Zahlen.
2. **Entscheidungen sind Daten.** Was der Spieler tut, wird als Auftrag in der Welt abgelegt (z. B. „Angebot an X: Gehalt, Laufzeit“, „Aufstellung für die nächste Serie“). Die Welt arbeitet die Aufträge in `advance_week` ab, zur selben Stelle, an der die KI entscheidet. Aufträge stehen im Spielstand. So bleiben Oberfläche (liest) und Simulation (ändert) getrennt, Speichern = ohne Speichern gilt weiter, und Aktionen laufen wie heute im Hintergrund-Thread.
3. **Autopilot je Bereich.** Für „dein Team“ kann jeder Bereich (Aufstellung, Verlängerungen, Transfers, Gespräche) an die KI abgegeben werden. Mit Autopilot überall verhält sich die Welt genau wie heute; das wird eine Prüfung (Sollwerte unverändert). **Rückfallregel (19.12.2026):** Wird ein selbst gesteuerter Bereich ungültig (z. B. keine gültige Aufstellung, weil ein Starter fehlt oder die Importregel verletzt ist), springt die KI für genau diesen Fall ein, und eine Nachricht im Posteingang sagt, was sie entschieden hat und warum. Der Bereich bleibt selbst gesteuert.
4. **Weiter hält an, wenn etwas zu entscheiden ist** (FM-Stil): offene Pflicht-Entscheidungen im Posteingang (z. B. Angebot für deinen Spieler mit Frist) stoppen „Weiter bis Phasenende“; „eine Woche“ geht immer, offene Fristen entscheidet dann der Autopilot.
5. **Erst spielbar, dann tief.** Jede Phase endet mit etwas, das man spielen kann. Werte bleiben in CSV (`gm.csv` oder bestehende Dateien), Texte im Lexikon.

---

## 3. Phasen

### GM0 Grundlagen (ohne sichtbare Neuerung) – gebaut 19.12.2026 (GDD 17.22)

- **Gehaltsskala (Entscheidung F1):** alle Geldwerte × 3,3 über einen Faktor `geld_faktor` in market.csv; die CSV-Werte bleiben die bisherigen Grundwerte. Prüfung „Welt gleich bis auf Geld × Faktor“.
- **Einstellungen als Datenmodell** im Spielstand (Liste und Standardwerte in einer CSV); die Seite dazu kommt in GM1.
- Auftragsliste in der Welt (`World.orders`, im Spielstand, Format 21) und Stellen in `advance_week`, an denen Aufträge für „dein Team“ statt der KI greifen.
- Autopilot-Schalter je Bereich im Spielstand; Standard: alles an (Verhalten wie heute).
- Posteingang als Modell: Nachrichten mit Typ, Datum, Text, Links, optional Antworten und Frist. Erzeugt aus Chronik-Ereignissen (wie die Neuigkeiten) und aus neuen Ereignissen (Angebot, Wechselwunsch, Vorstand).
- Prüfung: Mit Autopilot überall sind alle Sollwerte unverändert; mit einem Test-Auftrag (z. B. Aufstellung) weicht nur das eigene Team ab.

### GM1 Spielstart und Rahmen

**Stand 19.12.2026:** fertig, mit Einstellungs-Seite (nach der Teamwahl und im Spiel unter Menü › Einstellungen); Einzelheiten im GDD 17.23. Anforderungen im Backlog: CEL standardmäßig 14 Teams, Turnierformate standardmäßig originalgetreu.

- **Neues Spiel:** Region und Liga wählen → Team-Karten mit Vorstandsprofil, Budget, Kader-OVR, Erwartung („Titelkandidat“, „Playoffs“, „Mittelfeld“) → Bestätigen. Seed bleibt optional. Optional ein GM-Name.
- **Spiel-Einstellungen (Entscheidung 19.12.2026):** Bei jedem neuen GM-Spiel kommt nach der Teamwahl eine Seite mit allen schaltbaren Einstellungen (Liste in Abschnitt 7.2). Jede wird einzeln gesetzt, keine Sammel-Stufe, jede mit Tooltip und Standard. Die Werte stehen im Spielstand; einige sind im laufenden Spiel änderbar (Hauptmenü › Einstellungen bzw. Verein), andere nur beim Start.
- **Saisonziele vom Vorstand** zum Start und in jeder Offseason (siehe GM5, hier nur Anzeige auf Portal und Vorstand).
- **Laden/Speichern/Autosave** gibt es; ergänzt um eine Speicher-Abfrage beim Verlassen und den Namen des GM in der Liste.
- **Posteingang** als Seite (Portal › Nachrichten, heute ausgegraut): gelesen/ungelesen, Filter, Links; Pflicht-Entscheidungen oben.
- **Weiter** mit Stopp bei Pflicht-Entscheidungen (Leitlinie 4).

### GM2 Wochenablauf in der Saison

**Gebaut am 30.12.2026** (GDD 17.25). Angebote anderer Teams als Nachricht kommen mit GM4.

- **Aufstellung:** Starter je Rolle selbst setzen (Seite Kader › Aufstellung wird bedienbar), gilt bis zur Änderung. Importregel und fehlende Rollen werden geprüft; mit Autopilot setzt die KI wie heute.
- **Training (Platzhalter):** Teamfokus je Woche aus dem GDD-Wochenplan (Scrims, Solo Queue, VOD-Review, Pause) mit kleiner Wirkung auf Chemistry und Trainingsfokus, ohne Burnout. Alternativ nur Anzeige, siehe Frage F7.
- **Taktik (Platzhalter):** ausgegraute Seite mit Hinweis; kein Einfluss.
- **Wöchentliche Nachrichten:** Ergebnisse, Wechselwünsche, Stimmung, Angebote anderer Teams für deine Spieler (kleine Fenster).

### GM3 Verträge und Spielergespräche

**Reihenfolge (01.01.2027):** Vorher kommt das Match-Erlebnis, siehe `docs/PLAN_MATCH.md`.

- **Verlängern:** Angebot mit Gehalt und Laufzeit (1–3 Jahre); der Buyout ergibt sich wie heute aus Marktwert und Laufzeit (oder verhandelbar, Frage F4). Der Spieler antwortet mit U: annehmen, Gegenforderung, ablehnen. Höchstens drei Runden; jede Ablehnung senkt die Zufriedenheit leicht.
- **Entlassen:** Vertrag auflösen mit Abfindung (Restgehalt × Anteil, Wert in CSV), Spieler wird vereinslos.
- **Spielergespräche:** aus der Akte oder aus einer Nachricht (Wechselwunsch). Optionen: Spielzeit versprechen, Gehaltserhöhung anbieten, Wechsel erlauben (auf die Transferliste), beruhigen. Versprechen haben eine Frist; gehalten → Zufriedenheit +, gebrochen → Zufriedenheit −, Wechselwunsch sofort, und ein Gedächtnis „gebrochenes Versprechen“, das künftige Gespräche erschwert. Der Teil „Versprechen“ kommt als sechster Teil in die Zufriedenheit (6.3).
- Moral-Werte in `morale.csv`, Gesprächswerte in einer neuen Datei.

### GM4 Transfers

- **Angebote machen:** an Vereinslose (Gehalt, Laufzeit) und an Spieler unter Vertrag (Ablöse + Gehalt). Regeln wie bei der KI: Kaderplatz, Gehaltsrahmen, Cap, Ablöse-Budget, 1 Ablöse-Kauf je Fenster (Frage F9).
- **Verhandeln:** Das abgebende Team antwortet (annehmen ab Buyout, unter Buyout nur bei Geldnot oder mit Gegenforderung); der Spieler antwortet mit U. Antworten kommen in der nächsten Transferrunde (Woche), wie bei der KI.
- **Angebote für deine Spieler:** kommen als Nachricht mit Frist; annehmen, ablehnen oder Gegenforderung. Ab Buyout muss angenommen werden (Regel 12.5); der Spieler entscheidet trotzdem selbst.
- **Shortlist** (beobachtete Spieler) und Filter auf den Markt-Seiten. Markt › Angebote wird bedienbar.
- Scouting bleibt Schätzung (Sterne), siehe Abschnitt 5.

### GM5 Vorstand

- **Ziele je Saison** aus Profil, Kader-Rang in der Liga und Budget: z. B. Liga-Platz (Split-Ziel), international (Teilnahme Mid-Year Masters/World Championship), Finanzen (kein Zuschuss), profilabhängig Talente einsetzen (Talentschmiede) oder Spieler der Teamsprache (Heimatverein).
- **Vorstandszufriedenheit** 0–100, monatlich aus Zielen, Ergebnissen und Finanzen, mit Aufschlüsselung im Tooltip wie die Spielerzufriedenheit.
- **Entlassung des GM:** unter einer Schwelle über mehrere Monate, frühestens nach einer Probezeit. Danach Spielende oder Angebote anderer Teams (Frage F6).
- **Budget-Anfragen** (optional): mehr Ablöse-Budget gegen Vorstandszufriedenheit.

### GM6 Staff (soweit nötig)

- Minimal: Head Coach entlassen und einen Coach aus einem kleinen Pool verpflichten (Vertrag, Gehalt wie `MarketRules.coach_cost`). KI-Teams wechseln Coaches selten (Mitarbeitermarkt GDD 5.1, einfache Fassung).
- Assistant Coach, Analyst, Scout und Sportpsychologe erst nach dem ersten spielbaren Stand.

### GM7 Feinschliff und Spieltests

- Wappen (Entscheidung F2): SVG-Wappen für alle Teams und ein Wappen-Baukasten im Spiel aus denselben Bausteinen (Form, Muster, Symbol, Teamfarben). Stil und Musterreihe entwirft der Designer extern; vorher wird daran nichts gebaut. Stand 19.12.2026: SVG-Wappen der 60 Tier-1-Teams eingebaut (Anzeige, Teamfarben); offen sind der Baukasten im Spiel und Wappen für Tier 2/3.
- Spieltests: Dynastie-Serien, Moral-Teil Erfolg, Meister-Rückkäufe (Backlog 18.3) mit Blick aus Spielersicht nachjustieren.
- Lexikon-Einträge für alle neuen Aktionen, kurze Einführung beim ersten Start (Hinweise im Posteingang).

**Erster spielbarer Stand = GM0–GM5.** GM6 kann vorgezogen werden, wenn der Coach in Spieltests fehlt.

---

## 4. Prüfungen je Phase

- Autopilot überall: alle Sollwerte der Debug-Prüfung unverändert (`python tools/checks/run_godot.py quick` / `full`).
- Neue Prüfungen je Phase: Auftrag landet im Spielstand und wirkt nach dem Laden gleich; menschliche Entscheidungen halten dieselben Regeln ein (Kader 6–8, Cap, Importregel, Ablöse-Grenze); eine Saison mit festen Test-Aufträgen ist reproduzierbar.
- Mehr-Seed-Messung nur, wenn sich KI-Regeln ändern.

---

## 5. Bewusst nicht im ersten spielbaren Stand

- Champions, Meta und Draft (Spiele bleiben ohne Draft; Coach-DRA wirkt wie heute).
- Taktik-Bildschirm (nur Platzhalter).
- Career-Modus (Solo-Karriere).
- Tier-2- und Tier-3-Ligen, Auf- und Abstieg; Start nur mit Tier-1-Teams.
- Scouting mit Wertespannen und Scout-Berichten; Potential bleibt Schätzung.
- Burnout, Konflikte (Kapitel 7), Interviews und Medien.
- Mitarbeitermarkt mit allen Staff-Rollen.
- Mehrspieler, mehrere menschliche Teams.

---

## 6. Offene Fragen an den Designer

| Nr. | Frage | Vorschlag |
| --- | --- | --- |
| F1 | **Gehaltsskala:** Wirtschaft auf echte Werte hochskalieren (× 3,3: Marktwert, Budgets, Sponsoren, Preisgeld, Staff, salary_rules.csv) oder Spielwerte behalten und kennzeichnen? | Hochskalieren in GM7, vor den ersten Spieltests mit echten Zahlen; Verhalten bleibt gleich, nur Anzeige und Vergleichbarkeit. Ein einziger Faktor in CSV, Prüfung „Welt identisch bis auf Geld × Faktor“ |
| F2 | **Wappen:** prozeduraler Wappen-Baukasten (Form, Muster, Symbol, zwei Teamfarben, aus dem Kürzel erzeugt) oder bei Initialen und optionalen PNGs bleiben? | Baukasten klein anfangen (5 Formen, 6 Muster, 20 Symbole), Daten in CSV, gleiche Eingabe = gleiches Wappen; PNGs gehen weiter vor |
| F3 | Soll **Weiter bis Phasenende** bei Pflicht-Entscheidungen anhalten, oder entscheidet nach Ablauf der Frist immer der Autopilot? | Anhalten (FM-Stil), „eine Woche“ geht immer |
| F4 | **Buyout verhandelbar?** Heute fest aus Marktwert × Laufzeit. Im GM-Modus als Ausstiegsklausel verhandelbar (höher = Spieler will mehr Gehalt)? | Erst fest lassen; verhandelbar als GM3-Ausbau |
| F5 | Welche **Versprechen** gibt es, und wie hart ist ein Bruch? | Spielzeit (Starter bis Split-Ende), Gehaltserhöhung bei Verlängerung, Wechsel im nächsten Fenster erlauben; Bruch: −25 Zufriedenheit, sofort Wechselwunsch, ein Jahr keine neuen Versprechen bei diesem Spieler |
| F6 | **Entlassung des GM:** Spielende, oder Angebote anderer (schwächerer) Teams mit GM-Reputation? | Für den ersten Stand Spielende mit Rückblick; GM-Reputation und Jobangebote später |
| F7 | **Training** im ersten Stand: Teamfokus je Woche mit Wirkung, oder nur Anzeige? | Teamfokus mit kleiner Wirkung, ohne Burnout |
| F8 | **Vorstandsziele:** wie streng, und gibt es eine Probezeit? | Ziel aus Kader-Rang (z. B. Rang 1–2 → Titel, 3–5 → Playoffs), Probezeit eine Saison, Entlassung nach drei Monaten in Folge unter 25 |
| F9 | Gelten **KI-Grenzen** auch für den Spieler (1 Ablöse-Kauf je Fenster, Ablösen höchstens 50 % des Kontostands)? | Ja, gleiche Regeln für alle; Lockerung höchstens über den Vorstand (Budget-Anfrage) |
| F10 | **Verdeckte Werte:** Sieht der Spieler Potential, Professionalität und Charisma genau, oder nur als Schätzung? | Nur Schätzung wie heute (Sterne), genaue Werte erst mit Scouting |
| F11 | **Posteingang:** wie viele Nachrichten je Woche, und welche Typen sind Pflicht? | Pflicht nur: Angebot für eigenen Spieler, Vertragsende in der Offseason, Vorstand; Rest lesen; Filter je Typ |
| F12 | **Schwierigkeit:** eine Stufe, oder Einstellungen (z. B. Vorstandsgeduld, Startbudget)? | Eine Stufe für den ersten Stand; Vorstandsgeduld als Einstellung später |
| F13 | Darf der Spieler **mitten in der Saison** Starter tauschen, und kostet das Zufriedenheit beim Verdrängten sofort? | Ja; Zufriedenheit wirkt über den Spielanteil wie heute (verzögert) |

---

## 7. Entscheidungen

### 7.1 Entscheidungen vom 19.12.2026

| Nr. | Entscheidung |
| --- | --- |
| F1 | **Gehaltsskala hochskalieren**, Faktor 3,3 als ein Wert in CSV (`geld_faktor` in market.csv). Umsetzung in GM0 statt GM7, damit alle GM-Phasen mit echten Zahlen getestet werden. Prüfung „Welt gleich bis auf Geld × Faktor“. |
| F2 | **SVG-Wappen** für alle Teams plus Wappen-Baukasten im Spiel, beide aus denselben Bausteinen (Form, Muster, Symbol, Teamfarben). Stil und Musterreihe entwirft der Designer extern; Umsetzung danach in GM7 (Godot importiert SVG). **Stand 19.12.2026:** Die SVG-Wappen der 60 Tier-1-Teams sind drin (Anzeige, Teamfarben aus den Wappen). Offen: Baukasten im Spiel und Wappen für Tier 2/3. |
| F3 | Vorschlag übernommen: Weiter bis Phasenende hält bei Pflicht-Entscheidungen an, „eine Woche“ geht immer. |
| F4 | Vorschlag übernommen: Buyout erst fest, verhandelbar als GM3-Ausbau. |
| F5 | **Versprechen** zuerst wie vorgeschlagen: Spielzeit, Gehaltserhöhung bei Verlängerung, Wechsel im nächsten Fenster erlauben. Bruch: Zufriedenheit −25, sofort Wechselwunsch, ein Jahr keine neuen Versprechen bei diesem Spieler. Traits wirken wie unten (**entschieden 19.12.2026**, inkl. neuem Trait „Loyal“, selten, etwa so häufig wie Mentor). Anpassung nach Spieltests. |
| F6 | **Entlassung des GM als Einstellung** (an/aus). Wenn an: Im ersten Stand ist die Entlassung das Spielende mit Rückblick. Eine echte GM-Karriere mit Teamwechsel, GM-Reputation und Jobangeboten kommt später (Backlog, Brücke zum Career-Modus). |
| F7 | Vorschlag übernommen: Training als Teamfokus je Woche mit kleiner Wirkung, ohne Burnout. |
| F8 | Wie vorgeschlagen (Ziel aus Kader-Rang, Probezeit eine Saison, Entlassung nach drei Monaten in Folge unter 25), zusätzlich **Geduld je Vorstandsprofil**: Titeljagd ungeduldig, Talentschmiede geduldig; Werte in boards.csv. |
| F9 | Vorschlag übernommen: gleiche Grenzen für Spieler und KI; Lockerung höchstens über eine Budget-Anfrage beim Vorstand. |
| F10 | Vorschlag übernommen: verdeckte Werte nur als Schätzung, genau erst mit Scouting. |
| F11 | Vorschlag übernommen: Pflicht sind nur Angebote für eigene Spieler, Vertragsende in der Offseason und Vorstand; Filter je Typ. |
| F12 | Vorschlag übernommen: eine Stufe; einzelne Stellschrauben stehen als Einstellungen (7.2) bereit. |
| F13 | Vorschlag übernommen: Starter dürfen mitten in der Saison getauscht werden; die Zufriedenheit wirkt über den Spielanteil (verzögert). |
| neu | **Spiel-Einstellungen beim Start** (GM1): nach der Teamwahl eine Seite mit allen schaltbaren Einstellungen, jede einzeln, mit Tooltip und Standard, im Spielstand. Datenmodell schon in GM0. |
| neu | **Rückfallregel** zu Leitlinie 3: Wird ein selbst gesteuerter Bereich ungültig, springt die KI für diesen Fall ein, mit Nachricht im Posteingang. |

**Traits bei Versprechen (F5, entschieden 19.12.2026, gebaut als Regel `MoraleRules.promise_break`, angewendet ab GM3):**

| Trait | Wirkung bei einem gebrochenen Versprechen |
| --- | --- |
| Teamplayer | Abzug × 0,6; Wechselwunsch erst, wenn die Zufriedenheit unter die Schwelle fällt (nicht sofort) |
| Mentor | Abzug × 0,7 |
| Tilt-Proof | Abzug × 0,8 |
| Arrogant | Abzug × 1,5, Sperre für neue Versprechen 2 Jahre (verzeiht nicht) |
| Egoist | Abzug × 1,3 |
| Hot-Headed | Abzug × 1,2 (der Abzug wirkt für alle sofort, nicht über die Trägheit) |
| **Loyal** (neuer Trait, Gewicht 2 im Rookie-Generator) | Abzug × 0,5, kein sofortiger Wechselwunsch, Sperre nur ein halbes Jahr; dazu im Markt: Wechselwunsch erst nach 3 statt 2 Updates unter der Schwelle |

Umsetzung als drei neue Trait-Bausteine (`versprechen_bruch|faktor=…|sofort_wunsch=0`, `versprechen_sperre|jahre=…`, `wechselwunsch_updates|wert=…`), Werte in traits.csv, Grundwerte in morale.csv.

**Weitere Entscheidungen 19.12.2026 (zweiter Teil):**

- Welt-Einstellungen stehen auf der Startseite einzeln, nicht als Sammelpunkt (Liste 7.2). Einstellungen, die es nur im GDD gibt, erscheinen ausgegraut als „kommt später“ mit Tooltip.
- Frist für Pflicht-Entscheidungen auch im laufenden Spiel änderbar.
- Neu: „Vor eigenen Spielen anhalten“ (an/aus, Standard an, laufend): Weiter hält vor jeder Serie des eigenen Teams. Wirkung ab GM2, Einstellung schon in GM1.
- „Verdeckte Werte anzeigen“ wird in der Spielstand-Liste sichtbar markiert.
- Salary Caps als Welt-Einstellung: vorerst nicht, Backlog (nach Spieltests).


### 7.2 Einstellungen: vollständige Liste (geprüft und übernommen 19.12.2026)

Gesammelt aus GDD (inkl. Backlog), PLAN_GM, PLAN_UI und `GameSettings`. Die Startseite zeigt jede Einstellung einzeln mit Tooltip, Standard und „nur Start“ oder „laufend“. **Stand** sagt, ob sie schon wirkt; „kommt später“ erscheint ausgegraut (Wert steht auf dem Standard und wird gespeichert, damit ein Spielstand ihn später schon hat).

| Gruppe | Einstellung | Werte | Standard | Änderbar | Stand | Quelle |
| --- | --- | --- | --- | --- | --- | --- |
| Welt | Tier-1-Modell (Auf- und Abstieg) | Geschlossen / Wie 2026 / Offen | Wie 2026 | nur Start | kommt später (die Welt spielt heute ohne Auf- und Abstieg) | GDD 10.4, GameSettings |
| Welt | Turnierformate | Originalgetreu / Einheitlich | Originalgetreu | nur Start | wirkt seit 20.12.2026 | GDD 10.3, GameSettings |
| Welt | CEL mit 14 oder 16 Teams | 14 / 16 | 14 | nur Start | wirkt seit 19.12.2026 | GDD 10.3, GameSettings |
| Welt | Regionale Entwicklung | Realistisch / Gleich | Realistisch | nur Start | wirkt seit 01.01.2027 (Potential der Startspieler und Nachwuchs je Region) | GDD 9.4, GameSettings |
| Welt | Spielerinnen | an / aus (ohne Quote) | an | nur Start | wirkt (Generator). Aus: Es entstehen keine neuen Spielerinnen; Spielerinnen aus den Standarddaten bleiben (entschieden 19.12.2026) | GDD 13, GameSettings |
| Welt | Burnout | an / aus | an | nur Start | kommt später | GDD 9, GameSettings |
| Welt | Draft | Coach draftet / selbst draften | Coach draftet | laufend | kommt später | GDD 3.4, GameSettings |
| Welt | Verletzungen (Gesundheitswert) | an / aus | aus | nur Start | kommt später (aufgenommen 19.12.2026) | GDD 18.5 |
| Welt | Seed | Zahl | zufällig | nur Start | wirkt | PLAN_UI |
| Vorstand und Entlassung | Entlassung des GM | an / aus | an | nur Start | kommt später (GM5) | F6 |
| Vorstand und Entlassung | Vorstandsgeduld | wie Profil / geduldiger / ungeduldiger | wie Profil | nur Start | kommt später (GM5) | F8 |
| Autopiloten | Aufstellung | an / aus | aus | laufend | wirkt seit GM2 (30.12.2026) | GM0 |
| Autopiloten | Verlängerungen | an / aus | aus | laufend | kommt später (GM3) | PLAN_GM |
| Autopiloten | Transfers | an / aus | aus | laufend | kommt später (GM4) | PLAN_GM |
| Autopiloten | Spielergespräche | an / aus | aus | laufend | kommt später (GM3) | PLAN_GM |
| Autopiloten | Training | an / aus | an | laufend | wirkt seit GM2 (30.12.2026, Wochenfokus); Fokus wählen schaltet ihn aus (01.01.2027) | F7 |
| Ablauf | Weiter hält bei Pflicht-Entscheidungen | an / aus | an | laufend | wirkt ab GM1 | F3 |
| Ablauf | Frist für Pflicht-Entscheidungen | 1 / 2 / 3 Wochen | 1 | laufend (geändert) | einstellbar ab GM1, wirkt mit den ersten Pflicht-Entscheidungen (GM3/GM4) | F11 |
| Ablauf | Vor eigenen Spielen anhalten | an / aus | an | laufend | wirkt seit GM2 (30.12.2026) | neu 19.12.2026 |
| Ablauf | Autosave | an / aus | an | laufend | wirkt | GameSettings |
| Anzeige | Verdeckte Werte genau anzeigen | an / aus | aus | nur Start | kommt später (Schätzungen, F10); im Spielstand markiert | F10 |
| Anzeige | Nachrichten je Typ | je Typ an / aus | alle an | laufend | kommt später (sobald es mehr Nachrichtentypen gibt; Pflicht-Nachrichten immer) | F11 |

Nicht auf der Startseite: UI-Skalierung und Tooltip-Zeiten (Oberfläche, `user://ui.cfg`, Hauptmenü › Einstellungen).
Bewusst keine Einstellung: Geldfaktor (fest 3,3), Schwierigkeit als Stufe, Startbudget, Salary Caps (Backlog, nach Spieltests).
