# Plan: Verträge, Transfers und KI-Manager

Stand: 05.12.2026 · Roadmap-Schritt 6 (vor den originalgetreuen Formaten) · Entscheidungen getroffen (Abschnitt 6), P0 und V1–V6 erledigt

Grundlage: GDD-Abschnitte Spielerwerte, Markt und Geld, Mitarbeitermarkt, Weltentwicklung und KI-Manager, Rücktritte (Weltentwicklung) sowie die Entscheidungen zu Professionalität und „Rücktritt nach Abstieg“. Abschnitt 6 enthält die Design-Fragen mit den Entscheidungen vom 27.11.2026; sie sind ins GDD übernommen.

---

## 1. Was das GDD festlegt und was fehlt

### Festgelegt

| Thema | Regel im GDD |
| --- | --- |
| Marktwert | `Wert = 10 000 € · 1,12^(OVR − 50) · AltersMult · (0,8 + 0,4 · REP/100)`; AltersMult 1,3 bis 21 Jahre, 1,0 bis 25, danach −0,1 pro Jahr |
| Gehaltsforderung | `0,25 · Wert` pro Jahr |
| Budget | Kommt aus Sponsoren und Preisgeld; Sponsoren wachsen mit Team-Reputation, Fans und Fan-Favorite-Spielern |
| Vorstandsprofile | Titeljagd, Talentschmiede, Sparkurs, Heimatverein (färben die Entscheidungen) |
| Transferfenster | Hauptfenster in der Offseason, kleine Fenster vor Split 2 und vor Split 3 |
| Bedarf je Rolle | `max(0, OVR_Ziel − OVR_eff) + 5·[Alter ≥ 28] + 5·[Vertrag endet]`; OVR_Ziel hängt an Liga und Profil |
| Angebot | Kandidat mit bestem Verhältnis OVR-Gewinn zu Preis, wenn er die Rolle um mindestens 3 OVR verbessert und ins Budget passt |
| Import-Regeln | Je Liga in den Daten (z. B. höchstens 2 Nicht-Residenten im Line-up); nach 4 Jahren in einer Region gilt ein Spieler als Resident |
| Spielerentscheidung | `U = 0,35·Gehalt + 0,30·Teamstärke + 0,20·Spielzeit + 0,15·Heimat`, alle Teile 0–1; Junge gewichten Spielzeit doppelt, ab 28 Heimat und Gehalt stärker; nimmt das beste U, wenn es über dem aktuellen Team liegt |
| Rücktritte | Ab 27: 4 % pro Jahr über 26, +20 % ohne Vertragsangebot; erhöht, wenn ein Ex-Tier-1-Stammspieler oder Spieler mit hoher REP nur Tier-2/3-Angebote bekommt |
| Professionalität | Verdeckt, 0–100, bremst Alterung, senkt Burnout-Zuwachs und Rücktrittschance, per Scouting als Spanne |
| Kader | Mindestens ein Spieler pro Rolle, höchstens 8 (CSV-Regeln) |
| Ziele der 10-Jahres-Prüfung | Liga-Schnitt ±2 OVR, 1–2 Starterwechsel je Team und Jahr, rund 8 % Rücktritte, Titelserien selten |
| Staff | Mitarbeitermarkt mit Verträgen und Gehalt `20 000 € · 1,08^(Schnitt − 50)` |
| CSV | teams.csv mit `budget`, `reputation`, `fans`; players.csv mit `reputation`; leere `team_id` = vereinslos |

### Fehlt oder ist unklar

1. **Kader und Bank:** Heute hat jedes Team genau 5 Spieler. Für Transfers und „1–2 Starterwechsel“ braucht es Ersatzspieler und eine Aufstellung.
2. **Vertrag:** Laufzeit, wann Verträge enden, Rookie-Verträge, Verlängerung.
3. **Ablöse:** Keine Formel. Ohne Ablöse gibt es nur Wechsel ablösefreier Spieler.
4. **Finanzen:** Startbudgets, Sponsor-Formel, Preisgeld-Tabellen, Takt der Buchung (wöchentlich oder jährlich), was bei leerem Konto passiert.
5. **Reputation:** Startwerte (Spieler, Team, Coach) und wie sie sich ändert.
6. **Professionalität:** Startwerte und konkrete Formeln.
7. **OVR_Ziel** je Liga und Profil: keine Zahlen.
8. **U-Normierung:** Wie Gehalt, Teamstärke, Spielzeit und Heimat auf 0–1 kommen.
9. **Residenz:** Startwerte für die Spieler der Standarddatenbank, z. B. für Koreaner in der NAPL.
10. **„Kein Angebot“:** In welchem Moment geprüft wird (Rücktritt heute am Anfang der Offseason, Angebote kommen danach).
11. **Chemistry bei Wechseln:** Es gibt nur einen Teamwert, Paar-Chemistry fehlt.
12. **Coaches:** Ob der Mitarbeitermarkt in diesen Schritt gehört.

---

## 2. Datenmodell

### Spieler (Player)

| Feld | Bedeutung | Quelle |
| --- | --- | --- |
| `reputation` | REP 0–100 | players.csv (Spalte `reputation`); fehlt sie, wird sie aus OVR, Alter und Liga erzeugt |
| `professionalism` | PRO 0–100, verdeckt | players.csv (neue Spalte); fehlt sie: Normalverteilung (Parameter in generator.csv) |
| `contract` | Vertrag oder null (vereinslos) | players.csv: `contract_end`, `salary` (optional, sonst erzeugt) |
| `region_years` | Jahre in der aktuellen Region (Residenz ab 4) | erzeugt; Startwert siehe Frage 9 |
| `career` | Kurz-Historie für Regeln: war Tier-1-Stammspieler (Jahre), Titel | aus Chronik und Saisons fortgeschrieben |

### Vertrag (neue Klasse `Contract`, reine Daten)

| Feld | Bedeutung |
| --- | --- |
| `team` | Kürzel |
| `salary` | Gehalt pro Jahr in € |
| `end_year` | Letztes Jahr; der Vertrag endet in der Offseason dieses Jahres |
| `starter` | Rolle beim Abschluss: Stammspieler oder Ersatz (für die Spielzeit im U) |
| `buyout` | Fester Buyout in €, beim Abschluss aus Marktwert und Laufzeit berechnet (Faktoren in market.csv). Zahlt ein Team ihn, darf der Spieler wechseln, wenn er will |

### Team

| Feld | Bedeutung | Quelle |
| --- | --- | --- |
| `budget` | Kontostand in € | teams.csv (`budget`); fehlt er: Standard je Liga |
| `reputation`, `fans` | Team-REP und Fans | teams.csv; fehlen sie: aus Liga und Tabellenplatz erzeugt |
| `board` | Vorstandsprofil | teams.csv (neue Spalte `vorstand`); fehlt es: gewichtet zufällig je Liga |
| `roster` | 6 bis 8 Spieler (5 Starter + mindestens 1 Ersatz) | heute `players` (5) |
| `lineup` | Die 5 Starter (je Rolle einer) | von der KI gesetzt |

### Neue oder erweiterte CSV-Daten

| Datei | Inhalt |
| --- | --- |
| `leagues.csv` (neue Spalten) | `sponsor_basis`, `start_budget`, `ovr_ziel`, `import_max` |
| `boards.csv` (neu) | Je Profil: OVR_Ziel-Zuschlag, Gewichte (Alter, Potential, Preis, Sprache), Budgetanteil fürs Gehalt, Gewicht bei der Zufallsverteilung je Liga, Bereitschaft, Angebote unter dem Buyout anzunehmen (Sparkurs hoch, Titeljagd niedrig) |
| `market.csv` (neu, Schlüssel/Wert wie generator.csv) | Formel-Parameter für Wert, Gehalt, Buyout (Faktor je Laufzeit), Verhandlung unter Buyout, Laufzeiten, U-Gewichte, Rücktritts-Zuschläge, Chemistry-Abzug bei Wechseln, Fenster |
| `prize_money.csv` (neu) | Preisgeld je Wettbewerb und Platz (Liga-Split, Season Opener, Mid-Year Masters, World Championship) |
| `generator.csv` | Ergänzt um REP und PRO für Rookies |

Speicherformat: Version 5 mit Migration (fehlende Felder werden wie beim CSV-Import erzeugt).

---

## 3. Ablauf im Jahr

```
Split 1 ─ Season Opener [kleines Fenster, 1 Woche] ─ Split 2 ─ Mid-Year Masters [kleines Fenster] ─ Split 3 ─ World Championship ─ Offseason (6 Wochen)
```

### Offseason (6 Wochen), neue Reihenfolge

| Woche | Schritt |
| --- | --- |
| 1 | Chronik und Schnappschuss; Finanzen des Jahres verbuchen (Preisgeld, Sponsoren, Gehälter); Alterung (mit PRO); Rücktritts-Ankündigungen (Grundchance nach Alter und PRO); Rookies in den Pool; Verträge mit `end_year` = dieses Jahr laufen aus, die Spieler werden „vertragslos zum Saisonende“ |
| 1 | KI-Teams bewerten ihren Kader: Verlängerungsangebote an auslaufende Spieler, die sie halten wollen |
| 2–5 | Hauptfenster in Runden, eine Runde pro Woche: Bedarf je Rolle, Angebote an Vereinslose und (mit Ablöse) an Spieler anderer Teams; Spieler entscheiden per U; angenommene Wechsel werden sofort wirksam; Kader neu bewerten |
| 6 | Fenster schließt. Vertragslose ohne Angebot würfeln den Zuschlag „kein Angebot“ (+20 %). Später zusätzlich „nur Tier-2/3-Angebote“. Wer nicht aufhört, bleibt im Pool. Notfallregel: Fehlt einem Team ein Spieler auf einer Rolle, verpflichtet es den besten bezahlbaren Vereinslosen zum Mindestgehalt. Danach Aufstellungen setzen |

### Kleine Fenster

Je eine Runde im Takt des Hauptfensters: in der Season-Opener-Woche vor Split 2 und in der letzten Mid-Year-Masters-Woche vor Split 3. Nur für Teams, die gerade kein Turnier spielen. Empfehlung: dort nur Vereinslose und Bankspieler, keine Ablöse-Wechsel von Startern (Frage 4).

### Bedarf erkennen (KI)

Für jede Rolle:

`Bedarf = max(0, OVR_Ziel − OVR_eff) + 5·[Starter ≥ 28] + 5·[Vertrag des Starters endet]`

OVR_Ziel kommt aus Liga plus Profil-Zuschlag. Die Rolle mit dem höchsten Bedarf wird zuerst bearbeitet. Zusätzlich hält das Profil Talentschmiede einen Bankplatz für ein junges Talent mit hohem POT frei.

### Bieten

1. Kandidaten sind Vereinslose der Region, mit Import-Regel auch anderer Regionen, und Spieler anderer Teams, wenn die Ablöse ins Budget passt.
2. Score: `OVR-Gewinn / (Gehalt + Ablöse/Laufzeit)`, gewichtet nach Profil (Talentschmiede: POT und Alter; Heimatverein: Sprache; Sparkurs: Preis).
   Ablöse für Spieler anderer Teams: Wer den festen Buyout zahlt, bekommt den Wechsel, sofern der Spieler will (U). Darunter kann das kaufende Team ein niedrigeres Angebot machen; das abgebende Team nimmt es je nach Vorstandsprofil an (Sparkurs eher ja, Titeljagd eher nein, Wahrscheinlichkeit aus boards.csv) und wenn es den Spieler ersetzen kann.
3. Angebot nur, wenn der Kandidat die Rolle um mindestens 3 OVR verbessert. Ausnahme: Bankplatz oder Notfall.
4. Gehalt im Angebot: die Forderung, je nach Profil 0,9–1,1 × Forderung.

### Spieler entscheidet

U nach dem GDD, die Normierung steht in Frage 8. Er vergleicht alle Angebote der Runde und sein aktuelles Team (bzw. 0 für Vereinslose) und nimmt das beste U, wenn es höher ist.

### Behelfs-Kaderregel

Sie fällt weg, sobald Schritt V5 läuft. Übrig bleibt nur die Notfallregel in Woche 6: Jedes Team hat am Ende einen Spieler je Rolle.

### Rücktritte

- **Zwei Stufen:** In Woche 1 kommt die Grundchance (Alter, PRO) für alle. In Woche 6 kommt der Zuschlag nur für Vertragslose ohne Angebot.
- **„Nur Tier-2/3-Angebote“:** Die Regel wird angelegt, wirkt aber erst mit Tier 2/3. Bis dahin gibt es keine Tier-2/3-Angebote.

---

## 4. Schritte (einzeln prüfbar)

Jeder Schritt hat eigene Debug-Prüfungen (schnell, wo möglich) und hält bis dahin gültige Sollwerte, außer wo „Verhalten ändert sich“ steht.

| Schritt | Inhalt | Prüfung | Sollwerte |
| --- | --- | --- | --- |
| **P0** | Laufzeit messen und senken (Abschnitt 5) | Zeitaufteilung je Teil der Welt-Woche; alle Prüfungen weiter [OK] | unverändert |
| **V1** ✓ | Datenmodell: REP, PRO, Vertrag, Team-Budget/REP/Vorstand, Residenz, CSV-Spalten, Erzeugung fehlender Werte mit eigenem Zufall, Speicherformat 5 – erledigt 27.11.2026 (Fans folgen mit V2) | Alle Spieler haben einen gültigen Vertrag (Start und nach dem ersten Jahr), gestaffelte Enden, Vorstand je Team, Laden von Version 4 erzeugt die Werte; Info je Liga (Gehalt/Budget, REP, PRO, Vorstand) | unverändert (keine Wirkung) |
| **V2** ✓ | Marktwert, Gehaltsforderung, Finanzen pro Jahr (Sponsoren mit Fan-Favorite-Baustein, Preisgeld je Split und Turnier, Gehälter, Coach-Kosten), Bilanz in der Chronik, Reputation jährlich (Spieler, Teams, Legenden-Vorschlag), Speicherformat 6 – erledigt 27.11.2026 | Schnell: Bilanz nach Jahr 1 je Liga (Info); voll: Budget- und REP-Verlauf über 10 Jahre mit Warnungen (Budgets laufen davon, Defizit 3 Jahre in Folge) | unverändert (Geld wirkt noch nicht auf den Sport) |
| **V3** ✓ | Kader 6–8 und Aufstellung (KI vor jeder Serie: je Rolle beste Spielstärke = OVR + Formwirkung), Ersatz trainiert mit, Form und Statistik nur beim Spielen; zum Start je Team ein Ersatz (Rolle des ältesten Starters, neues Talent mit Vertrag nach V1); Offseason: erst Ersatz aus dem eigenen Kader, dann der beste Vereinslose, Kader immer ≥ 6; Speicherformat 7 – erledigt 27.11.2026 | Kader 6–8 und je Rolle ein Starter (Start, nach Jahr 1, nach 10 Jahren); Info Ersatz-Einsätze pro Jahr | **Verhalten ändert sich**: Welt-Sollwerte neu aus dem ersten Godot-Lauf |
| **V4** ✓ | Vertragsende und Verlängerung: Gehaltsrahmen aus Einnahmen, Staff und Rücklage (Sparfaktor nach Zuschuss), Team bietet nach Bedarf (Starter, Talente, Kaderminimum) im Rahmen, Spieler entscheidet per U gegen eine Schwelle (Forderung mit Reputationsaufschlag), Nicht-Verlängerte werden vereinslos; Spielerwert (OVR, Saisonleistung, REP, Zukunft; Gewichte je Vorstand) und Vergleich mit bezahlbaren Vereinslosen derselben Rolle (Starter nicht mehr „immer“), Saisonleistung in der Forderung; Behelfs-Kaderregel nur im Gehaltsrahmen (sonst der günstigste); Behelfs-Verlängerung aus V1 entfällt; Speicherformat 8 – erledigt 29.11.2026. PRO auf Alterung und Rücktritt wandert nach V7 | Info je Jahr: auslaufend, verlängert, kein Angebot, durch Vereinslose ersetzt (Starter, davon schwache Saison), abgelehnt, neu vereinslos, Nachrücker; voll: Budget-/Defizit-Warnungen und Ø-Gehalt je Liga über 10 Jahre | Jahr 1 unverändert (Verträge laufen erst in der Offseason aus); ab Jahr 2 neu |
| **V5** ✓ | Transferfenster mit Angeboten an Vereinslose: Runden in den Offseason-Wochen 2–5, alle Teams bieten gleichzeitig (Wunsch aus V4, Lücken, Kader unter 6, Talentplatz, ein Upgrade), Vereinslose entscheiden per U gegen eine sinkende Schwelle und können warten, Bieterwettbewerb bis zum zweithöchsten Höchstgebot (U-Gehalt bis 1,3), Upgrades mit Schwelle je Vorstand, Importe gegen import_max (ganzer Kader) und Residenz, Rookies als normale Vereinslose, Notfallregel und Aufstellung in Woche 6; Behelfs-Kaderregel entfällt (bleibt nur als Notfallregel); Speicherformat 9 – erledigt 05.12.2026. Nachgezogen (05.12.2026): Sprachbarriere K in der KI-Bewertung, Heimat 0,25 im U, Preis-Maßstab = eigener Gehaltsrahmen, Forderung Vereinsloser sinkt je Runde und Jahr ohne Vertrag, Star-Angebote über den Rahmen (mit Abgabe bei vollem Kader); Speicherformat 10 | Jeder Spieler genau einmal (Kader oder Pool) mit passendem Vertrag, Kader 6–8 mit je Rolle einem Starter, Speichern/Laden mitten im Transferfenster; Info je Jahr: Angebote je Verpflichtung, Bieterwettbewerbe, Gehalt/Forderung, Upgrades, Importe, Notfall, Starterwechsel je Team, Pool, Teams über dem Gehaltsrahmen; voll: Ø Starterwechsel je Team und Jahr über 10 Jahre (Ziel 1–2, Info) | Jahr 1 unverändert (alles in der Offseason); ab Jahr 2 neu |
| **V6** ✓ | Wechsel zwischen Teams: Spieler unter Vertrag als Kandidaten (Preis = Gehalt + Ablöse/Laufzeit), Ablöse-Gebot je Vorstand, Buyout zwingt zur Annahme, darunter Chance aus Vorstand, Ersatz und Starter/Ersatz; Ablöse direkt aufs Konto; Spieler wechselt nach U gegen sein Team (Unzufriedenheit durch Bank und Unterbezahlung); verdrängte Starter verkaufen statt auflösen; kleine Fenster in der letzten Season-Opener- und Mid-Year-Masters-Woche (nur Vereinslose und Ersatz, keine Turnierteams); Importregel im Line-up (Aufstellung und Verpflichtungen); Speicherformat 11 – erledigt 05.12.2026. Nachgezogen: Vereinslose verlieren an Wert (weniger Reife, Verlust je Jahr ohne Team); Diagnose-Protokoll für starke Vereinslose (warum kein Team bietet) | Jeder Spieler genau einmal, Importregel im Line-up nach Jahr 1 und 10 Jahren; Info je Jahr: Ablöse-Wechsel (Anzahl, Summe, Ablöse/Buyout), Buyout-Zahlungen, verkauft/aufgelöst, Einnahmen je Liga, kleine Fenster, Wechselwillige | **Verhalten ändert sich in Jahr 1** (kleine Fenster, Importregel in der Aufstellung): Welt-Sollwerte neu aus dem ersten Godot-Lauf |
| **V6b** ✓ | Stars finden einen Verein: Sprachabzug der KI sinkt je Jahr in der Region (−25 %, nach 4 Jahren 0), Pokern statt verlängern (klar besserer, bezahlbarer Vereinsloser; eigener Spieler kann zurückgeholt werden; einmal je Team und Jahr), Ambitions-Rabatt für Stars bei Spitzenteams – erledigt 05.12.2026. Nach dem ersten Lauf eingegrenzt: Pokern nur auf Stars (OVR 85+, REP 65+), nicht bei starkem eigenen Starter oder guter Saison, höchstens 2 Teams je Star, Rückkehr mit Treue-Bonus | Info je Jahr: Pokern (Star bekommen, zurückgeholt, verloren), Rabatt-Verpflichtungen und -Verlängerungen, Vereinslose 88+ und 90+, bester Vereinsloser, Starterwechsel je Team (Verteilung), Pokern je Star (max/Ø Teams), Defizit-Info je Team; Diagnose bleibt | **Jahr 1 ändert sich** (kleine Fenster nutzen Sprachabzug und Rabatt): Sollwerte neu aus dem nächsten Godot-Lauf |
| **V6c** ✓ | Nachwuchs: Reife-Schub in der Offseason (im Team bis 23, 15 % des Abstands zum Potential), SoloQ-Wachstum für Vereinslose bis 21 statt Wertverlust – erledigt 05.12.2026. Nachgezogen: Training je Liga normiert (wie 29 Wochen im Jahr), Form in der Offseason zur Hälfte zur Mitte, Reife-Schub 5 %; Speicherformat 12 | Nachwuchs-Info je Jahrgang (durchgehend im Team vs. mit Jahren ohne Team), Trainings-Info je Jahr | **Jahr 1 ändert sich** (Training normiert): Sollwerte neu aus dem nächsten Lauf |
| **V6d** ✓ | Spielbonus je gespieltem Spiel (Playoffs/international mehr), Basistraining × 0,8; Rookie-Potential 74–82 ± 6; Startwelt-Potential junger Spieler gedämpft; Speicherformat 13 – erledigt 05.12.2026 | Entwicklungs-Info je Jahr (junge Starter je Liga, junge Ersatzspieler; Training und Spielbonus getrennt) | **Jahr 1 ändert sich**: Sollwerte neu aus dem nächsten Lauf |
| **V6e** ✓ | Saisonform: Zuschlag aus Spielerform (relativ zur Erwartung) und Team-Moral, Spanne wächst über das Jahr (±1 bis ±3), Peaks/Crashouts, Titel und frühes Aus, Chemistry und Traits dämpfen, Zug zur Mitte, Reset in der Offseason; ersetzt die Formwirkung im Match; Speicherformat 14 – erledigt 05.12.2026 | Saisonform-Info je Jahr; keine Endlosspiralen; 65 % bei 5 OVR braucht eine eigene Anpassung der Zufallsstreuung | **Jahr 1 ändert sich**: Sollwerte neu aus dem nächsten Lauf |
| **V7** | Professionalität auf Alterung und Rücktrittschance (aus V4 verschoben), hohe Professionalität lernt Sprachen schneller (Sprachabzug und K), Rücktritts-Zuschläge („kein Angebot“; „nur Tier 2/3“ angelegt), Chemistry-Abzug bei Wechseln | Rücktrittsquote je Jahr | neu |
| **V8** | Kalibrierung Weltentwicklung: Parameter in den CSVs justieren, mehrere Seeds; Rookie-Stärke je Region als Anker für den Liga-Schnitt (falls die Drift nach V5 bleibt) | Ziele: Liga-Schnitt ±2 OVR, ~8 % Rücktritte, 1–2 Starterwechsel je Team und Jahr; Titelserien über 10 Durchläufe × 10 Jahre (eigene Langzeit-Szene) | neu, danach fest |
| V9 (später) | Mitarbeitermarkt (Coach-Verträge, Wechsel, Rente) | — | — |

**Wann kalibriert wird:**
- **V8** ist die erste Kalibrierung, nur für Tier 1.
- **Nach Tier 2/3** wird neu kalibriert. Erst dann gibt es Aufstieg von Talenten und Tier-2/3-Angebote.
- **Bis V8** dürfen die Ziele [ABWEICHUNG] zeigen.

---

## 5. Laufzeit (Welt-Jahr 3,5 s → 5,5 s)

### Ursache

Wahrscheinlich ein Messfehler, nicht die Kopien:

- **Messung:** Seit der schnellen Prüfung läuft das Referenz-Jahr Woche für Woche. Dabei werden an drei Stellen Spielstände festgehalten, jeweils als kompletter Weltzustand plus Vergleichs-JSON, also sechs Komplett-Kodierungen. Die Zeitmessung „Welt-Jahr gespielt in“ schließt das ein.
- **Warum das teuer ist:** Jede Kodierung prüft jede Kommazahl einzeln mit `JSON.stringify`. Mitte und Ende des Jahres sind das zehntausende Zahlen, weil alle Spiele des Jahres gespeichert sind.
- **Kopien:** Die neuen Kopien (60 Teams, rund vier Mal im Jahr) kosten nur Millisekunden.
- **Offseason** (Alterung von 300 Spielern, Rookies): ebenfalls im Millisekundenbereich.

### Sparpotential, Reihenfolge nach Nutzen

1. **Messung trennen** (sofort): Spielzeit ohne die Kodierungen messen, Kodierzeit extra ausgeben.
2. **Ligen parallel simulieren:**
   - Jede Liga hat ihren eigenen Zufall, und innerhalb einer Woche hängen die Ligen nicht voneinander ab. Mit dem WorkerThreadPool kann jede Liga ihre Woche in einem eigenen Thread spielen; das Ergebnis bleibt exakt gleich.
   - Mit Tier 2/3 (rund 5× so viele Spiele) ist das der größte Hebel.
   - Voraussetzung: Die statischen Daten (TraitRules, RiftSim) werden nur gelesen. Das ist heute schon so.
3. **Match-Simulation:**
   - Event-Log-Texte erst beim Anzeigen bauen (heute rund 40 formatierte Texte pro Spiel). Gespeichert würden nur Ereignis-Codes und Zahlen; das macht auch die Spielstände kleiner.
   - Trait-Effekte je Spieler einmal pro Spiel nachschlagen statt bei jeder Abfrage.
4. **Sortieren:** `RiftSim.stable_sort` ist ein Insertion Sort mit Callable je Vergleich. Ersatz: `sort_custom` mit Index als Gleichstands-Regel. Das Ergebnis ist gleich, aber schneller (Tabelle, Awards).
5. **Spielstand:** Die Prüfung der Kommazahlen (`_f`) nur noch für Spielerwerte, Form und Chemistry. Für Anzeigewerte reichen 4 Nachkommastellen.
6. **Tier 2/3:**
   - Vom laufenden Jahr nur Tier 1 voll speichern, Tier 2/3 als Zusammenfassung.
   - Den GDD-Schnellmodus nur einsetzen, falls 2. bis 4. nicht reichen.

Schritt P0 (27.11.2026): 1. Messung getrennt (Simulation, Kodierung), 3. Log-Texte erst beim Anzeigen und Trait-Effekte zwischengespeichert, 4. schnelleres Sortieren; alle Ergebnisse unverändert. 2. (Ligen parallel) wird ein eigener Schritt P1 vor Tier 2/3, siehe unten.

### P1: Ligen parallel (eigener Schritt, vor Tier 2/3)

Reproduzierbar ist das grundsätzlich, weil jede Liga ihren eigenen Zufall hat und innerhalb einer Woche nichts mit anderen Ligen teilt. Vor dem Bau zu klären und zu prüfen:

- Alle statischen Daten (TraitRules samt Zwischenspeicher, RiftSim-Matrix, PlayerGenerator) müssen vor dem ersten Thread fertig gefüllt sein und dürfen danach nur gelesen werden. Der Zwischenspeicher aus P0 füllt sich heute bei Bedarf; für Threads wird er beim Laden der Traits vorab gefüllt oder per Mutex geschützt.
- Warnungen (push_warning) und Zähler dürfen aus Threads kommen, aber keine gemeinsamen Listen verändern.
- Die Reihenfolge der Ergebnisse (Split-Ergebnisse, Chronik) muss unabhängig von der Thread-Reihenfolge sein: Threads rechnen, eingetragen wird danach in fester Liga-Reihenfolge.
- Prüfung: Welt mit Threads = Welt ohne Threads (kompletter Zustand als JSON), mehrere Seeds, plus alle bisherigen Prüfungen.

---

## 6. Design-Fragen und Entscheidungen (27.11.2026)

1 und 3 sind geändert entschieden, alle anderen wie empfohlen übernommen.

| # | Frage | Entscheidung |
| --- | --- | --- |
| 1 | Kadergröße und Bank? | **Entschieden:** mindestens 6 Spieler (5 Starter + mindestens 1 Ersatz), höchstens 8; die KI stellt je Rolle den besten auf. Später (mit Tier 2): Ersatz aus der eigenen Academy; manche Teams spielen bewusst mit größerem Kader und rotieren (BACKLOG) |
| 2 | Vertragslaufzeiten? | 1–3 Jahre, Ende immer in der Offseason; Rookies 2 Jahre; die Standarddatenbank bekommt gestaffelte Enden (je Team rund ein Drittel pro Jahr), damit nicht alle gleichzeitig auslaufen |
| 3 | Ablöse? | **Entschieden:** fester Buyout je Vertrag, beim Abschluss aus Marktwert und Laufzeit (Daten). Mit dem Buyout darf der Spieler wechseln, wenn er will; darunter wird verhandelt, das Vorstandsprofil entscheidet mit (Sparkurs eher ja, Titeljagd eher nein) |
| 4 | Was ist in den kleinen Fenstern erlaubt? | Nur Vereinslose und Bankspieler, keine Ablöse-Wechsel von Startern; Teams im laufenden Turnier nicht |
| 5 | Finanzen: Takt und Startwerte? | Jährlich in der Offseason verbuchen; Startbudget und Sponsor-Basis je Liga als Daten; Sponsor = Basis × (0,6 + 0,8 × Team-REP/100); Preisgeld-Tabelle; Gehaltssumme darf das Budget nicht überschreiten, ein Minus gibt es nicht |
| 6 | Reputation: Start und Entwicklung? | Spieler-REP am Start aus OVR, Alter und Liga (Tier 1 höher); pro Jahr Richtung „Leistungs-REP“ (OVR, Titel, Awards, internationale Erfolge) mit 30 % Annäherung; Team-REP aus Platzierungen der letzten Jahre; Coach-REP vorerst fest |
| 7 | Professionalität: Start und Formeln? | Start N(60, 15), begrenzt 10–95; Alterungsverluste × (1,25 − 0,5 · PRO/100) (PRO 50 neutral); Rücktrittschance × (1,3 − 0,6 · PRO/100); Burnout-Wirkung mit dem Burnout. Wirkt ab V4 |
| 8 | U-Normierung? | Gehalt = min(1, Angebot / Forderung); Teamstärke = (Team-OVR − 60) / 30, begrenzt 0–1; Spielzeit = 1 als Starter, 0,3 auf der Bank; Heimat = 1 (eigene Region und Teamsprache = Muttersprache), 0,5 (eigene Region), 0 (fremd). Sein jetziges Team bekommt +0,05 Treue-Bonus |
| 9 | Import-Regel und Residenz? | Spalte `import_max` in leagues.csv, Standard 2 im Line-up; Muttersprache passt zur Region = Resident; Importe der Standarddatenbank starten mit 2 Jahren |
| 10 | Chemistry bei Wechseln? | Je neuem Starter −8 Team-Chemistry (begrenzt), bis Paar-Chemistry kommt |
| 11 | Coaches und Mitarbeitermarkt jetzt? | Nein, eigener Schritt V9; Coaches bleiben bis dahin fest bei ihren Teams |
| 12 | Sollwerte bei neuen Systemen? | Ab V4 nicht mehr mit dem Python-Nachbau rechnen: Den ersten Godot-Lauf übernehmen (du schickst mir die Ausgabe), abgesichert durch Speichern = ohne Speichern, wochenweise = am Stück und die Regel-Prüfungen. Der Nachbau wird bei so viel neuer Logik fehleranfällig und kostet viel Zeit |
| 13 | Titelserien-Prüfung (10 Durchläufe)? | Eigene Langzeit-Szene, nur bei Bedarf gestartet (dauert Minuten) |
| 14 | Wohin wechseln Rookies, solange es nur Tier 1 gibt? | Auf Bankplätze von Tier-1-Teams (vor allem Profil Talentschmiede); mit Tier 2/3 zuerst dorthin |
| 15 | Vorstandsprofile verteilen? | Spalte `vorstand` in teams.csv; fehlt sie: Titeljagd häufiger bei hoher Team-REP, Sparkurs bei kleinem Budget, Heimatverein bei Teams mit einheitlicher Sprache |
