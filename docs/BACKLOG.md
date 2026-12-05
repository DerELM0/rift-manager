# Rift Manager – Backlog

Stand: 27.11.2026

Offene Punkte zwischen dem aktuellen Godot-Stand und dem Design in `docs/GDD.md`, gruppiert nach System. Das GDD ist maßgeblich; die Hinweise „Prototyp-Stand“ dort beschreiben, was davon heute im Code steckt. Erledigte Punkte abhaken und im GDD den jeweiligen Prototyp-Hinweis anpassen oder entfernen.

## Roadmap Weltbau

Reihenfolge für den Weltbau aus dem GDD (Abschnitt Jahresablauf). Die Einzelpunkte stehen weiter unten in den Gruppen.

- [x] 1. Ligen und Einstellungen als Daten (`leagues.csv`, `GameSettings`) – 27.11.2026, ohne Verhaltensänderung
- [x] 2. Weltkalender: alle Tier-1-Ligen parallel durch 3 Splits (vorerst einheitliches Format), dazu ein einfacher Welt-Bildschirm (Tab „Welt“) – 27.11.2026, Sollwerte Welt Seed 1 in der Debug-Szene
- [x] 3. Speichern/Laden (früh, weil der Weltzustand mit jedem weiteren Schritt wächst) – 27.11.2026, JSON mit gzip, Version 1, Autosave am Phasenende
- [x] 4. Internationale Turniere (First Stand, MSI, Worlds mit Swiss) – 27.11.2026
  - [x] 4a. Turnier-Engine (Single/Double Elimination, Swiss, Gruppen, mehrstufig) und First Stand in der Welt – 27.11.2026, Speicherformat Version 2
  - [x] 4b. MSI (Play-In, Bracket Stage, Bonus für die First-Stand-Siegerregion) und Worlds (Play-In, Swiss Stage, K.-o.) – 27.11.2026, Logik zuerst, Speicherformat Version 3
  - [x] MSI-Sonderfall: Bonus an die Region des First-Stand-Finalisten, wenn die Siegerregion keinen zweiten MSI-Platz hat – bestätigt 27.11.2026
  - [ ] Turnier-Oberfläche: Feinschliff (Swiss-Bilanzen in der Ansicht, Play-In und Hauptturnier übersichtlicher, Turnierhistorie früherer Jahre)
- [x] 5. Offseason (Alterung, Rücktritte, Rookie-Generator) – vorgezogen und erledigt am 27.11.2026, Speicherformat Version 4
  - [ ] Weltentwicklung kalibrieren, erst nach Verträgen und Transfers: Rücktritte im Schnitt 4,3 % statt rund 8 %, Liga-Schnitt bis 5,2 OVR statt ±2 (Werte im GDD, Prüfung in der vollen Debug-Prüfung meldet [ABWEICHUNG])
- [ ] 6. Verträge und Transfers mit KI-Managern (Plan: `docs/PLAN_VERTRAEGE.md`, Schritte P0, P1 und V1–V8; danach erste Kalibrierung der Weltentwicklung)
  - [x] V4 Vertragsende und Verlängerung im Gehaltsrahmen, Spielerentscheidung per U, Nicht-Verlängerte werden vereinslos, Behelfs-Kaderregel nur im Budget; Speicherformat 8 – 29.11.2026 (PRO-Wirkung nach V7 verschoben)
  - [x] V6b Stars finden einen Verein: Sprachabzug lernt sich ab, Pokern statt verlängern, Ambitions-Rabatt; Info Star-Info je Jahr – 05.12.2026
  - [x] Pokern eingegrenzt (nur Stars, höchstens 2 Teams je Star, nicht bei starkem eigenen Starter, Rückkehr-Treue) – 05.12.2026; Ziele 3–8 Fälle, „verloren“ ≤ ein Drittel, Starterwechsel Ø ≤ 1,3, Liga-Schnitt ≤ 2,6 mit dem nächsten Lauf prüfen
  - [x] Jahr-1-Sollwerte (CBLOL, MSI, Worlds) neu eingetragen – 05.12.2026 (kleine Fenster nutzen seit V6b Sprachabzug mit Regionsjahren und Ambitions-Rabatt)
  - [ ] V8: Liga-Schnitt über mehrere Seeds messen; die Kennzahl „größte Abweichung“ hängt bei einem Seed stark vom Zufall ab (V6b-Vergleich 05.12.2026: LCS −4,7 gegen CBLOL −2,4)
  - [ ] Nachwuchs (Analyse 05.12.2026): Ein Rookie mit Ø Potential 76 erreicht mit vollem Training bis 25 nur ca. 73,5 OVR (Training nähert sich dem Potential nur an), Vereinslose trainieren gar nicht; der Ø der jungen Stammspieler fällt von 77 auf ca. 73. Vorschlag zuerst Wachstum, dann Potential, dann Rookie-Stärke je Region; Nachwuchs-Info (Jahrgänge 2027/2029/2031) in der vollen Prüfung seit 05.12.2026
  - [x] V6c Reife-Schub (im Team bis 23) und SoloQ-Wachstum junger Vereinsloser (bis 21, statt Wertverlust); Trainings-Info und Nachwuchs-Info getrennt nach Team/ohne Team – 05.12.2026
  - [x] Training je Liga normiert (wie 29 Wochen im Jahr), Form in der Offseason zur Hälfte zur Mitte, Reife-Schub auf 5 % nachkalibriert – 05.12.2026
  - [x] Jahr-1-Sollwerte neu eingetragen (LPL, LEC, LCP, First Stand, MSI, Worlds; Training normiert, Spielbonus und Startwelt-Potential) – 05.12.2026
  - [x] V6d Spielbonus, Basistraining × 0,8, Rookie-Potential 74–82 ± 6, Startwelt-Potential gedämpft, Entwicklungs-Info – 05.12.2026
  - [x] V6e Saisonform (Spielerform relativ zur Erwartung, Team-Moral, Spanne über das Jahr, Peaks/Crashouts, Reset in der Offseason; Baustein moral_team) – 05.12.2026
  - [ ] Jahr-1-Sollwerte nach dem nächsten Lauf neu eintragen (Saisonform ändert Jahr 1)
  - [ ] GDD-Ziel 65 % Siegchance bei 5 OVR Abstand (heute 60,6 %): Zufallsstreuung im Match (z. B. sigmaBase) als eigenen Schritt anpassen; die Saisonform allein erreicht das nicht
  - [ ] Saisonform-Werte (Spannen, Moral, Zug zur Mitte) nach dem ersten Lauf prüfen: Ø Form junger Spieler darf nicht mehr sinken; Entwicklungs-Info (in % des Abstands) erneut ansehen, LPL-Starter sollten durch den Spielbonus vorne liegen
  - [ ] V8: C7 (Titeljagd) 3 Jahre in Folge im Defizit (Lauf 05.12.2026); Staff-Kosten 157 Tsd. € im Verhältnis zu den Einnahmen prüfen (Coach-Kosten 20 000 € × 1,08^(Schnitt − 50) und Sponsor-Basis abstimmen)
  - [ ] V8: Warnung Budgets LPL ×0,49 und LCP ×0,46 (Lauf 05.12.2026), HLB 3 Jahre in Folge im Defizit; Startbudgets, Sponsor-Basis, Rücklage-Faktoren und Rahmen gemeinsam abstimmen
  - [x] Potential angenähert (Rookies 74–82 ± 6, Startwelt gedämpft) – 05.12.2026; Wirkung auf Überschwinger und Trend im nächsten Lauf prüfen
  - [ ] V8: Vereinslose Stars 88+ steigen mit stärkerer Welt wieder auf bis zu 13 pro Jahr (Lauf mit Reife-Schub, 05.12.2026): Gehaltskurve gegen Gehaltsrahmen wird dringlicher
  - [ ] V8: TUK (Heimatverein) zahlte 4 Jahre lang etwa doppelt so viel Gehalt wie Einnahmen, der Vorstand glich aus. Teams sollten nicht dauerhaft so weit über ihren Einnahmen verpflichten (Rahmen, Notfall- und Star-Regeln, Spar-Regel nach Zuschuss prüfen)
  - [ ] Liga-Schnitt fällt ab ca. 2031 in allen Ligen (V6b-Lauf 05.12.2026: größte Abweichung 4,70, LCS 73,4 -> 68,7; Stammspieler ab 30 bis 63, Rücktritte 3,9 %, Pool 92). Vergleichslauf mit V6b aus (market.csv) und Alters-Info je Jahr klären, ob es an Alterung/Rücktritten (V7) liegt
  - [ ] Falls die Starterwechsel über Ø 1,3 bleiben: nächster Hebel ist die V4-Regel „abgegeben für einen besseren Vereinslosen“ (30–52 Starter pro Jahr im V6b-Lauf), z. B. wechsel_schwelle höher
  - [ ] TQP 3 Jahre in Folge im Defizit (V6b-Lauf): mit der neuen Defizit-Info prüfen, ob Pokern oder Star-Gehälter die Ursache sind
  - [ ] V7: hohe Professionalität lernt Sprachen schneller (Sprachabzug im Markt und K im Spiel)
  - [ ] Kalibrierung V8: Sprachen-Lernen je Sprache unterschiedlich schnell statt pauschal −25 % Sprachabzug pro Jahr (z. B. Englisch schnell, Koreanisch/Chinesisch langsamer), evtl. abhängig von der Muttersprache; Werte als Daten
  - [ ] Kalibrierung V8, zusammen mit dem Punkt davor: Abweichung vom GDD (Abschnitt Sprache) lösen. Im Spiel lernt ein Spieler bisher nur Englisch als Teamsprache; andere Teamsprachen (Koreanisch, Chinesisch …) bleiben bei K 10, obwohl das GDD „lernt wie Englisch“ vorsieht. Künftig sind alle Teamsprachen lernbar, mit derselben Geschwindigkeit je Sprache wie im Markt (verändert Spielergebnisse)
  - [ ] Später: „Probleme“/Skandale, die die Reputation senken; Stars mit Ruf-Problemen finden schwerer ein Team (Pokern und Ambitions-Rabatt erst ab Reputation 50)
  - [x] V6 Wechsel zwischen Teams (Ablöse, Buyout, Verhandlung je Vorstand, Unzufriedenheit), verdrängte Starter verkaufen, kleine Fenster vor Split 2 und 3, Importregel im Line-up; Speicherformat 11 – 05.12.2026 (Welt-Sollwerte Jahr 1 neu aus dem nächsten Godot-Lauf)
  - [ ] V8: Gehaltskurve (1,12^OVR) und Budgets so abstimmen, dass Topteams einen Topstar regulär bezahlen können (Richtwert: ein Superstar ca. 30–40 % der Gehaltssumme eines Topteams); sonst bleiben 90+-Spieler 2–4 Jahre im Pool (z. B. Zubr 92, Zongzi 93, Lauf vom 05.12.2026)
  - [x] Vereinslose verlieren an Wert (weniger Reife, Verlust je Jahr ohne Team, Info je Jahr) – 05.12.2026
  - [x] Diagnose ausgewertet (05.12.2026): Stars wie HoiAn (OVR 95, 2032–2035 im China-Pool) bleiben wegen des Gehaltsrahmens vereinslos (30–58 von 60 Teams), „Kader voll“ fast nie (0–1). Mit dem Wertverlust Vereinsloser finden Stars nach 2–3 Jahren einen Verein (2035 bester Vereinsloser 78,5). Die Diagnose-Zeilen bleiben in der vollen Prüfung
  - [ ] V8: Gehaltskurve (1,12^OVR) gegen Gehaltsrahmen abstimmen – durch die Diagnose (05.12.2026) als Hauptursache für unverpflichtete Stars bestätigt (siehe Punkt „Gehaltskurve und Budgets“)
  - [ ] V8: Warnung „LPL-Budget ×0,49“ (Lauf vom 05.12.2026). Ursache laut Code: Das LPL-Startbudget (950 Tsd. €) ist im Verhältnis zur Sponsor-Basis (440 Tsd. €) das höchste; die Rücklage-Obergrenze (ruecklage_faktor × Gehälter und Staff) zieht die Budgets jedes Jahr auf das 1,2- bis 2-Fache der Jahresausgaben, der Rest wird entnommen; mit 14 Teams gehen mehr Teams beim Liga-Preisgeld (nur Plätze 1–6) leer aus. Startbudgets, Sponsor-Basis und Rücklage-Faktoren gemeinsam abstimmen
  - [ ] V8: Ablösen fließen direkt aufs Konto; ggf. als eigene Zeile in die Jahresbilanz (Einnahmen/Ausgaben aus Transfers)
  - [x] V5 Transferfenster: Runden in den Offseason-Wochen 2–5 mit gleichzeitigen Angeboten, U-Entscheidung der Vereinslosen mit sinkender Schwelle, Bieterwettbewerb, Upgrades, Importe/Residenz, Rookies im Markt, Notfallregel in Woche 6; Speicherformat 9 – 05.12.2026
  - [ ] Nach V5 prüfen (Beobachtung aus V4, 05.12.2026): Ø-Gehälter sanken über 10 Jahre um ca. 45 % (Pool wuchs auf 132 Vereinslose, keine Konkurrenz um Spieler) und es gab nur 0,5–1 Starterwechsel je Team und Jahr (Ziel 1–2). Mit V5-Lauf vergleichen; Rest in V6 (Ablöse-Wechsel) und V8 (Kalibrierung)
  - [x] Spielerinnen ohne Quote: Mindestzahl nur noch sanft beim Anlegen der Welt und bei den Rookies eines Jahres, Prüfung als Info – 05.12.2026
  - [ ] Regionen driften auseinander (V5-Lauf, 05.12.2026): Liga-Schnitt nach 10 Jahren LCK 76,3 -> 78,4, LEC 75,2 -> 70,3, LCS 73,4 -> 69,3 (größte Abweichung 4,9). Analyse-Ausgaben in der vollen Prüfung seit 05.12.2026 (Wechsel-Matrix, Ø OVR Rookies und Pool je Region, Importe im Kader je Liga). Ergebnis (05.12.2026): Wechsel nach Korea mit Ø OVR 80–85, aus Korea meist 60–70, Ausländeranteil 28–38 % in allen Ligen. Umgesetzt 05.12.2026: Sprachbarriere K in der KI-Bewertung, Heimat 0,25 im U, Preis-Maßstab = eigener Gehaltsrahmen. Mit dem nächsten vollen Lauf prüfen
  - [x] Stars im Pool (z. B. OVR 93,7 von 2028 bis 2035 vereinslos): Ursache bestätigt, die Forderung (1,12^OVR) ist so groß wie ein ganzer Gehaltsrahmen. Forderung sinkt je Runde und Jahr ohne Vertrag; Star-Angebote über den Rahmen; Info „bester Vereinsloser je Region“ – 05.12.2026
  - [ ] V8: Rookie-Stärke je Region als Anker für den Liga-Schnitt, falls die Drift bleibt
  - [ ] V8: echte Werte für import_max je Liga (siehe Recherche) eintragen
  - [x] Importregel im Line-up statt im ganzen Kader; verdrängte Starter bei Star-Angeboten verkaufen statt auflösen – 05.12.2026 (V6)
  - [x] V4 angepasst: Spielerwert (OVR, Saisonleistung, REP, Zukunft; Gewichte je Vorstand), Vergleich mit bezahlbaren Vereinslosen (Starter werden nicht mehr immer gehalten), Saisonleistung in der Forderung – 29.11.2026; nimmt einen Teil von V5 vorweg (siehe PLAN_VERTRAEGE)
  - [ ] V4 prüfen: Gewichte und wechsel_schwelle nach dem ersten Lauf einschätzen (wie viele Starter werden ersetzt?); internationale Turniere in die Saisonleistung aufnehmen
  - [x] V3 Kader 6–8 mit Aufstellung vor jeder Serie, Ersatz trainiert mit, Offseason erst Ersatz aus dem Kader, dann Vereinslose; Speicherformat 7 – 27.11.2026 (Welt-Sollwerte aus dem ersten Godot-Lauf übernommen, 27.11.2026)
  - [ ] Aufstellung genauer: Chemistry pro Paar, Rollenvertrautheit, Meta/Champion Pool, Rotation bei Burnout; Starter-Status (Spielzeit im Nutzen U) aus der Aufstellung ableiten
  - [x] V2 Finanzen (Sponsoren, Preisgeld, Gehälter, Coach-Kosten, Bilanz in der Chronik) und Reputation pro Jahr; Speicherformat 6 – 27.11.2026, ohne Wirkung auf den Sport
  - [ ] Kalibrierung V8: Defizit-Serien einzelner Teams (z. B. TQP, PSS) kommen von der Behelfs-Verlängerung zur steigenden Gehaltsforderung; das lösen V4 (Vertragsende/Verlängerung) und V6 (Wechsel). Danach Rücklage-Faktoren und Sponsor-Basis prüfen
  - [ ] Recherche (zusammen mit Salary Cap und Mindestverträgen): Importregeln je Liga 2026 prüfen (LEC/LCS vermutlich höchstens 2 Nicht-Residenten, LPL höchstens 2 Ausländer, LCK/CBLOL/LCP unklar) und die Residenzregeln je Region; danach import_max und Residenzjahre je Liga in leagues.csv anpassen
  - [ ] Recherche: Ligen wie die LEC haben so etwas wie einen Salary Cap und Mindestverträge (Mindestgehalt, Mindestlaufzeit?). Recherchieren und als Liga-Daten (leagues.csv) einplanen
  - [ ] Kalibrierung V8: Die absoluten Geldbeträge sind niedriger als im echten LoL-Esport (Topspieler in LCK/LPL real siebenstellig); die Verhältnisse passen. Später ggf. alle Beträge per Faktor hochskalieren (Marktwert-Basis, Budgets, Sponsoren, Preisgeld, Staff-Kosten)
  - [x] V1 Datenmodell (Reputation, Professionalität, Verträge mit Buyout, Residenz, Budget, Vorstand; Speicherformat 5) – 27.11.2026, ohne Wirkung auf die Simulation
  - [x] P0 Laufzeit: Messung nur Simulation, Log-Texte erst beim Anzeigen, Trait-Effekte zwischengespeichert, schnelleres Sortieren – 27.11.2026, Ergebnisse unverändert
  - [ ] P1 Ligen parallel in Threads (reproduzierbar, vor Tier 2/3)
  - [ ] Mit Tier 2: Teams mit Academy nutzen Ersatzspieler aus der Academy
  - [ ] Manche Teams spielen bewusst mit größerem Kader und rotieren oder probieren Spieler aus
- [ ] 7. Originalgetreue Formate je Liga
- [ ] 8. Tier 2/3, Auf- und Abstieg, LPL 14 (dann auch die Platzhalter-Liga `EMEA T3` in leagues.csv ersetzen; danach Weltentwicklung neu kalibrieren)
  - [ ] Vereinslosen-Pool neu bewerten: Er wächst mit nur Tier 1 auf ca. 137 Spieler (99 davon länger vereinslos), weil mehr Spieler erzeugt werden, als Tier 1 braucht (V5-Lauf, 05.12.2026). Mit Tier 2/3 als Abnehmer Rookie-Zahl und Pool-Größe neu einschätzen
- [ ] 9. Voller Welt-Bildschirm

## Traits

- [x] `traits.csv` einführen: Traits als Daten aus programmierten Effekt-Bausteinen (Wertebonus je Phase, Mental-Schwankung, Training, Chemistry, Bedingungen Rolle/Druck). Neue Traits ohne Code. Erledigt am 20.11.2026, ohne Verhaltensänderung.
- [x] Kontext „international“ für Trait-Bausteine angelegt (27.11.2026); aktiv seit First Stand (Teil 4a, 27.11.2026) (siehe Saison und Jahresablauf)
- [x] Trait-Abgleich mit der GDD-Tabelle (27.11.2026), danach Prüfwerte der Debug-Szene neu erzeugt:
  - [x] Rollenbedingungen: Carry nur Mid/ADC, Engage Caller und Vision Master nur Support/Jungle
  - [x] Bühnenangst nur bei internationalen Turnieren (wirkt seit First Stand)
  - [x] Early-Game-Spezialist: +4 auf alle Werte bis Minute 14
  - [x] Invader: +3 J und mehr Kill-Anteil wie im GDD; der Extra-Kill aus dem Web-Simulator ist entfernt
  - [x] Weak-Side-Spezialist: keine Strafe (volle Fokus-Hilfe 0,10 × J)
  - [x] Late-Game-Monster ab Minute 30, inklusive Tooltip
  - [x] Tilt-Proof: Form sinkt nach verlorenen Serien nur halb so stark
  - [x] Perfektionist: nach jeder verlorenen Serie −3 Form
  - [x] Hot-Headed: Chemistry −0,5 pro Woche bei Form < 45
  - [x] Shotcaller: zwei Shotcaller kosten Chemistry −1 pro Woche
  - [x] Risikoarm: stirbt nur in Teamfights 30 % seltener (vorher in allen Phasen)
  - [x] Roamer nur auf einer Nachbarlane
  - [x] Tooltip-Texte und Art aus dem GDD
- [ ] Erste Prüfung in Godot: Sollwerte der Debug-Szene (aus dem Python-Spiegel berechnet) mit einem echten Godot-Lauf bestätigen, inklusive Welt Seed 1 und Speichern/Laden
- [ ] Invader: „Kills und Tode in Phase 2 doppelt so häufig“ – braucht eine Mechanik, in der Jungler in der Laning-Phase sterben können
- [ ] Risikoarm: „−3 MEC bei Outplays“ – braucht eine Outplay-Mechanik (z. B. Solo-Kills gegen den Lane-Favoriten)
- [ ] Traits mit Abhängigkeit zu fehlenden Systemen: Grinder (Burnout), Ironman, Langlebig (nur noch der Burnout-Teil), Champion Ocean, Meta-Chaser, Meta-Macher, One-Trick, Fan Favorite, Medienprofi
- [ ] Herkunft von Traits: Start-Traits passend zu Werten, Traits durch Ereignisse und Entscheidungen, Obergrenze 5, Mentor entfernt negative Traits

## Spielerwerte

- [x] Reputation (REP) für Spieler in Daten und Modell – 27.11.2026 (Schritt V1), Startwerte erzeugt
- [x] Reputation verändert sich (jährliche Annäherung an die Leistungs-REP, Entscheidung 6) und wirkt auf Marktwert und Sponsoren – 27.11.2026 (Schritt V2)
- [x] Legendenstatus bestätigt (27.11.2026)
- [x] Defizit-Regel (Vorstand gleicht bis 0 aus) bestätigt (27.11.2026); mit Transfers sollen Teams mit Zuschuss sparen (V5/V6)
- [x] Rücklage-Obergrenze 1,5 × Jahresausgaben je Vorstandsprofil (boards.csv), Rest wird entnommen – 27.11.2026
- [ ] Team-Fans (Spalte `fans` in teams.csv) als Wert, wirkt auf Sponsoren (in V2 noch nicht gebaut; Sponsoren hängen bisher an Team-Reputation und Fan Favorites)
- [ ] Rollenvertrautheit (FAM) pro Rolle, OVR_eff auf fremder Rolle
- [ ] Charisma und Potential verdeckt, per Scouting als Spanne bzw. Sterne
- [ ] Professionalität (PRO, 0–100, verdeckt, per Scouting als Spanne): bremst Alterung, senkt Burnout-Zuwachs und Rücktrittschance (Entscheidung im GDD; Formeln beim Bau festlegen)
- [ ] Optional: Gesundheitswert mit Verletzungen
- [ ] Sonderereignisse, die das Potential eines Spielers später erhöhen (z. B. Durchbruch-Saison, Mentor, Wechsel in eine stärkere Liga)

## Champions, Meta und Draft

- [ ] Champion Pool mit Mastery pro Spieler und Champion (ChampMod statt fester Mastery 85)
- [ ] `champions.csv` mit Rollen, Archetypen und Gewichten
- [ ] Meta-Tiers pro Patch, ein Patch pro Monat, MetaMod im Spiel
- [ ] Lernen und Verfall der Mastery
- [ ] Draft mit 5 Bans und 5 Picks, PickWert, Comp-Identität und Comp-Score aus Archetyp-Summen
- [ ] Draft-Einstellung: selbst draften mit Coach-Notizen oder Coach draftet

## Teamwerte und Konflikte

- [ ] Chemistry pro Spielerpaar, Duos Jungle–Mid und ADC–Support doppelt gewichtet
- [ ] Startwerte neuer Paare 20, mit gemeinsamer Vergangenheit 40; `chemistry.csv`
- [ ] Scrim-Faktor S aus dem Wochenplan
- [ ] Konflikte: Typen, Entstehung, Schwere, Folgen, Reaktionen (Gespräch, Strafe, Bank, Ignorieren), Wechselwunsch

## Training und Entwicklung

- [ ] Wochenplan des Teams (Scrims, Solo Queue, VOD-Review, Pause) und Trainingsfokus pro Spieler statt fest pro Rolle
- [ ] Alle Teams trainieren in jeder Woche, auch in Turnier- und Offseason-Wochen ohne eigenes Spiel (GDD-Wochenloop). Kommt mit dem Wochenplan. Bis dahin: Wochenentwicklung nur für Teams, die in der Woche spielen (Liga oder Turnier)
- [ ] Altersfaktor A wie im GDD (26–27: 0,2; 28–30: 0,15; 31+: 0,1)
- [x] Alterung pro Saison (MEC und LAN sinken, MAC, TEA, MEN wachsen) – 27.11.2026, in der Offseason nach aging.csv, Langlebig über den Baustein alterung
- [ ] Burnout als Einstellung (Zuwachs, Wirkung ab 70, Alterszuschlag +10 % pro Lebensjahr über 27; Ironman und Langlebig halbieren den Zuschlag – Langlebig dafür um einen Burnout-Baustein ergänzen)
- [ ] Sprachen lernen für jede fremde Teamsprache, nicht nur Englisch; Sprachwert je Sprache

## Coach und Staff

- [ ] Coach-Reputation (REP)
- [ ] Assistant Coach mit Bereichszuteilung
- [ ] Coach-Traits (Meta-Leser, Talent-Schmied, Disziplinarisch, Spieler-Versteher)
- [ ] Analyst, Scout, Sportpsychologe mit ihren Effekten
- [ ] Mitarbeitermarkt mit Verträgen und Gehältern; `staff.csv`
- [ ] Doppelrolle Spieler/Staff (z. B. caedral)

## Saison, Formate und Jahresablauf

Die Formatpunkte werden mit dem Jahresablauf gebaut. Heute: einfache Runden plus Top-6-K.-o.-Playoffs im Bo5.

- [ ] Jahresablauf mit drei Splits, First Stand, MSI, Worlds, Offseason; Split-Längen in Wochen wie im GDD. Seit 27.11.2026: Kalender in `World` mit allen Phasen; Turnier- und Offseason-Wochen sind noch leer
- [ ] Alle Ligen aller Stufen parallel im selben Wochentakt (Tier 1 seit 27.11.2026, Tier 2/3 fehlen)
- [ ] LCK: LCK Cup (Split 1), Road to MSI (Split 2), Runden 3–4 mit Play-In (Legend 5 und Rise 1–3)
- [ ] LPL: Standard 14 Teams mit Ascend/Perseverance/Nirvana 6/4/4 und Knight's Road; überzählige Teams in die LPL-Academy-Liga; Einstellung „LPL mit 16 Teams“ (heute nur dieser Modus)
- [ ] LEC Versus: 12 Teams (2 Gäste aus Tier 2), einfache Runde im Bo1, Top 8 in Double Elimination
- [ ] LCS Lock-In: Swiss Stage im Bo3, Top 6 in Double Elimination
- [ ] CBLOL Cup, LCP-Formate inklusive Swiss Stage in Split 3
- [ ] Double-Elimination-Playoffs, wo das Format es vorsieht (Baustein `BracketStage` „double_elim“ gibt es seit 27.11.2026, Ligen nutzen ihn noch nicht)
- [ ] Ligaformate auf die Turnier-Bausteine umstellen (LCS Lock-In Swiss, LEC Double Elimination usw.), dabei die Druck-Regel aus dem GDD (Verlierer scheidet aus) anwenden
- [ ] Turniere: Grand Final mit Bracket-Reset als Option (heute ohne)
- [ ] Turniere: Wer in einem mehrwöchigen Turnier (MSI, Worlds) ausgeschieden ist oder erst später einsteigt, bekommt trotzdem jede Turnierwoche die Wochenentwicklung der Turnier-Engine; Ausgeschiedene kehren erst nach dem Turnier in ihre Liga zurück
- [ ] Qualifikation: echte Platzierungen je Ligaformat statt „Meister, Finalist, besserer Halbfinal-Verlierer“
- [ ] Championship Points (LPL, LCP)
- [ ] Preset „Einheitlich“ als Einstellung: Die Welt spielt seit 27.11.2026 immer „Einheitlich“ (`World.UNIFORM_FORMATS`); `GameSettings.formate` wirkt erst, wenn es originalgetreue Formate gibt
- [x] Internationale Turniere: First Stand, MSI, Worlds mit ihren Formaten und Plätzen (27.11.2026)
- [ ] Tier-1-Modell als Einstellung (Geschlossen, Wie 2026, Offen) (Einstellung `GameSettings.tier1_modell` und Spalten `tier1_modell`/`gastplaetze` in leagues.csv gibt es seit 27.11.2026, Wirkung fehlt)
- [ ] Auf- und Abstieg zwischen Tier 2 und Tier 3 je Region; Tier-2/3-Ligen in `leagues.csv` (Datei mit den Tier-1-Ligen gibt es seit 27.11.2026)
- [ ] Offseason: Promotion-Turniere, Verträge, Transferfenster (Alterung, Rücktritte und Rookies seit 27.11.2026)

## Welt

- [ ] Sieben Regionen mit bis zu drei Ligastufen (rund 290 Teams, etwa 3.000 Spieler)
- [x] Generator für neue Spieler (Namensmuster, Sprache nach Herkunft, Spielerinnen als Einstellung) – 27.11.2026, Daten in generator.csv, regions.csv, names.csv, rookie_traits.csv
- [ ] Einstellung Spielerinnen aus: Spielerinnen der Standarddatenbank als Spieler führen, Realnamen neu erzeugen
- [ ] Vereinslose trainieren und spielen SoloQ (heute bleiben ihre Werte bis auf die Alterung stehen)
- [ ] Kaderregel „bester Vereinsloser rückt nach“ durch Transfers und KI-Manager ersetzen (Behelf im GDD markiert)
- [ ] Start-Traits auch durch Ereignisse und Entscheidungen; Rookie-Startwerte (Annahme in generator.csv) mit dem GDD abstimmen
- [ ] Stärke der Rookies je Region einstellbar (z. B. Korea und China stärker), als Daten in regions.csv bzw. generator.csv
- [ ] KI-Manager mit Vorstandsprofil, Bedarf pro Rolle, Transfers, Import-Regeln
- [ ] Spielerentscheidung bei Angeboten (Nutzen U)
- [x] Rücktritte und Rookies pro Jahr – 27.11.2026
- [ ] Rücktritte: Zuschlag +20 %, wenn kein Team einen Vertrag anbietet (braucht Verträge)
- [ ] Rücktritte: erhöhte Chance für ehemalige Tier-1-Stammspieler oder Spieler mit hoher Reputation, die nur Angebote aus Tier 2/3 bekommen (Entscheidung im GDD, braucht Verträge)
- [ ] Prüfung: zehn Saisons ohne menschlichen Spieler, Ziele aus dem GDD (Liga-Schnitt und Rücktritte seit 27.11.2026 in der Debug-Szene; Starterwechsel je Team seit 05.12.2026 als Info in der vollen Prüfung; Titelserien fehlen, braucht mehrere Durchläufe)

## SoloQ und Scouting

- [ ] SoloQ-Ladder pro Region mit MMR, Rang und LP
- [ ] Scouting mit Wertespannen, Scout-Berichte, Tryouts

## Markt und Geld

- [ ] Marktwert und Gehaltsforderung
- [ ] Verträge, Budget, Sponsoren, Preisgeld (Daten und Startwerte seit 27.11.2026, Schritt V1; Verbuchung ab V2, Vertragsende ab V4)
- [x] Behelf „auslaufende Verträge verlängern sich um 2 Jahre“ (Schritt V1) durch Vertragsende und Verlängerung ersetzt – 29.11.2026 (Schritt V4)

## Spielmodi

- [ ] Wochenloop mit Ereignissen (Mails, Angebote, Konflikte, Medien)
- [ ] GM-Modus: Kader, Verträge, Coach, Trainingsplan, Vorstandsziele, Entlassung
- [ ] Career-Modus: eigener Spieler, Wochenentscheidungen, Interviews, Vertragsangebote, Wechselwünsche

## Daten und Import

- [ ] CSV-Format wie im GDD: sieben Dateien mit `id`-Verknüpfung (teams, players, staff, champions, traits, leagues, chemistry); Standarddatenbank umstellen. Vorhanden: traits.csv, leagues.csv
- [ ] Import-Regeln: fehlende Werte generieren statt 0, bis zu 8 Spieler pro Team (mindestens einer pro Rolle), Fehlerliste mit Zeilennummern in der Oberfläche
- [ ] Gleiche `id` überschreibt, neue `id` ergänzt

## Historie und Statistik

- [ ] Schnappschüsse nach jedem Split, Turnier und jeder Saison; Hall of Fame, All-Time-Statistiken. Seit 27.11.2026: `World.SplitRecord` je Liga und Split (Meister, Finalist, Tabelle, Auszeichnungen)
- [ ] Speicherregeln für Matches (laufende Saison voll, danach zusammengefasst). Seit 27.11.2026 bewusst vereinfacht: laufendes Jahr voll, danach nur Split-Zusammenfassung. Die GDD-Regel „Finals, internationale Turniere und Spiele des eigenen Teams bleiben dauerhaft voll“ wird umgesetzt, sobald es internationale Turniere bzw. ein eigenes Team gibt. Offen außerdem: laufende Zähler pro Champion
- [x] Speicherstände (27.11.2026): `WorldSave`, Tab „Welt“ mit Speichern, Laden, Löschen und Autosave
- [ ] Spielstände: Migration schreiben, sobald sich das Speicherformat ändert (`WorldSave.VERSION` erhöhen, Schritt in `_migrate()`)
- [ ] Spielstände: Laden prüft keine Querbezüge zwischen Liga-Teams und Saison-Teams (eine von Hand veränderte Datei kann unsinnige, aber lauffähige Welten ergeben)
- [ ] Schnellmodus nur, falls die Zeitmessung ihn nötig macht (Laufzeit eines Welt-Jahres gibt die Debug-Szene aus)
- [x] Welt-Bildschirm: lange Vorgänge im Hintergrund mit Overlay, Fortschritt und Abbrechen (27.11.2026, `BackgroundJob` und Komponente `ProgressOverlay`)
- [ ] Hintergrund-Vorgänge: Fortschritt beim Speichern und Laden ist nur ein unbestimmter Balken (JSON wird am Stück geschrieben bzw. gelesen)
- [ ] Hintergrund-Vorgänge: Die erste Welt beim Start entsteht noch synchron (dauert nur Millisekunden); später auch Startbildschirm/Laden beim Start über das Overlay

## Darstellung

- [ ] Gold-Graph pro Spiel im Match-Bildschirm (Design-Säule „Jedes Match erzählt eine Geschichte“)
- [ ] Formeln über Tooltips einsehbar (Design-Säule „Durchschaubar“)
- [ ] Form und Chemistry zum Zeitpunkt eines Saisonspiels anzeigen (dafür pro Serie mitschreiben)
- [ ] Später: einfache 2D-Minimap
