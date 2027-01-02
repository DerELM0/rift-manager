# Rift Manager – Game Design Document

Stand: 02.01.2027 (Eigenes Universum: neue Namen und Logos für alle Ligen und Turniere, alte Spielstände laden mit den neuen Namen. Match-Erlebnis M0 fertig: Ereignisse mit Beteiligten, Ort und Gold, eigene Spiele und Liga-Finals bleiben dauerhaft, Speicherformat 26; an Ergebnissen ändert sich nichts. M1 fertig: Ablaufplan und Kommentare der Übertragung, noch ohne Bildschirm. Im Teamfight fällt jeder höchstens einmal, neue Sollwerte. Match-Erlebnis hat Vorrang vor GM3, Entscheidungen in `docs/PLAN_MATCH.md`. Vorher 01.01.2027: Regionsstärke abgeschlossen: Welt-Einstellung „Regionale Entwicklung“ mit den Werten „A Mittelweg“ und Potential als weiche Obergrenze fest eingebaut, neue Sollwerte. Fokuswahl im Training schaltet den Autopiloten Training aus. Vorher 30.12.2026 (GM2 fertig: Aufstellung selbst setzen, Halt vor eigenen Spielen mit Vor-Spiel-Bildschirm, Wochenfokus im Training, Taktik-Seite als Platzhalter, wöchentliche Nachrichten; Speicherformat 25; Regionsstärke im Backlog vor den ersten Spieltests. Vorher 20.12.2026 (Welt-Standards fertig: CEL standardmäßig 14 Teams, 16 als Einstellung; Turnierformate standardmäßig originalgetreu für alle sechs Tier-1-Ligen auf den Turnier-Bausteinen, CEL und PPC mit Championship Points (eigene CSV), CEL Regional Finals, World-Championship-Plätze aus Punkten; Speicherformat 24. Vorher 19.12.2026 (GM1 fertig: Einstellungs-Seite mit allen Einstellungen einzeln, auch im laufenden Spiel, Verletzungen als Einstellung, dunkler Hintergrund hinter Dialogen; Teamwahl mit Liga-Reitern und Team-Karten, Saisonziele des Vorstands, Posteingang-Seite, Weiter hält bei Pflicht-Entscheidungen, Speicher-Abfrage, GM-Name, Speicherformat 22; Trait Loyal und Trait-Wirkung bei gebrochenen Versprechen, Sollwerte neu; vollständige Einstellungsliste zur Prüfung in PLAN_GM 7.2; SVG-Wappen der 60 Tier-1-Teams mit Teamfarben aus den Wappen; GM-Plan: Entscheidungen F1–F13, Spiel-Einstellungen beim Start, Rückfallregel; GM0 gebaut: Geldfaktor 3,3, Speicherformat 21 mit Einstellungen, Aufträgen und Posteingang, Aufstellungs-Auftrag; 13.12.2026 Entwurf GM-Plan `docs/PLAN_GM.md`; Prüfungen beenden sich headless selbst mit Exit-Code, Startskript `tools/checks/run_godot.py`; Simulationsphase vorerst abgeschlossen; V9d Marktfaktor je Region, Ablösen für Spieler unter Vertrag, Moral v1 mit Zufriedenheit, Stimmung und Wechselwunsch, Speicherformat 20, Ziel Titelserien neu eingeordnet; V9 Mindestgehälter, Salary Caps mit Luxussteuer und Umverteilung, Star-Rabatt, Gehaltsanstieg nach Erfolgen, Speicherformat 19; V9b niedrigere Cap-Schwellen (Faktor 0,24), Titeljagd-Grenze 15 %, REP-Aufschlag erst ab +3; V9c Messung Star-Forderungen und Titel je Region (20 Seeds), Vorschläge offen; Schritt V7 Rücktritte und Professionalität, V7b Nachwuchs nur für Rücktritte aus Kadern, V7c Rookie-Regler; Match-Kalibrierung fightDiv 90; V8a Talentfluss: Rookie-Stärke und Rookie-Grenzen je Region, Dynastie-Messung; V8b Chemistry: abnehmender Nutzen ab 70 und Offseason-Abbau; V8c Messung Finanzen und Gegendruck nach Titeln (zurückgestellt); V8d Grenze für Rücktritts-Zuschlag „kein Angebot“ (OVR 78, REP 70) und Diagnose des Star-Markts; V8e eigene Stars halten (Markt-Korrektur), Rücktritts-Prüfband 5–10 %, Comebacks, Speicherformat 18; Wertebalken der Akte mit Schlüsselwerten statt Gewichten; UI4: Seiten Finanzen, Vorstand, Coach, Verträge, Transfers, Aufstellung, Kalender, Teamlogos, Historie, Statistiken, Hall of Fame als Entwurf, Neuigkeiten)))

> Diese Datei (`docs/GDD.md`) ist die verbindliche Design-Grundlage. Kapitel 1–15 beschreiben das Design, Kapitel 16 was noch kommt, Kapitel 17 den Stand im Code und Kapitel 18 den Backlog. Design-Entscheidungen stehen mit Datum direkt im passenden Kapitel.

## Inhalt

- [1. Vision und Rahmen](#1-vision-und-rahmen)
- [2. Spielmodi](#2-spielmodi)
- [3. Spieler](#3-spieler)
  - [3.1 Overall pro Rolle](#31-overall-pro-rolle)
  - [3.2 Champion Pool](#32-champion-pool)
  - [3.3 Charisma](#33-charisma)
  - [3.4 Sprache](#34-sprache)
- [4. Traits](#4-traits)
  - [4.1 Traits als Daten: Bausteine](#41-traits-als-daten-bausteine)
- [5. Coach und Staff](#5-coach-und-staff)
  - [5.1 Mitarbeitermarkt](#51-mitarbeitermarkt)
- [6. Teamwerte](#6-teamwerte)
  - [6.1 Form und Saisonform](#61-form-und-saisonform)
  - [6.2 Chemistry](#62-chemistry)
  - [6.3 Zufriedenheit und Stimmung (Moral v1)](#63-zufriedenheit-und-stimmung-moral-v1)
- [7. Konflikte](#7-konflikte)
  - [7.1 Typen](#71-typen)
  - [7.2 Entstehung](#72-entstehung)
  - [7.3 Schwere und Folgen](#73-schwere-und-folgen)
  - [7.4 Reaktionen](#74-reaktionen)
- [8. Match-Simulation](#8-match-simulation)
  - [8.1 Tagesform und effektive Werte](#81-tagesform-und-effektive-werte)
  - [8.2 Phase 1: Draft](#82-phase-1-draft)
  - [8.3 Phase 2: Laning (Minute 0–14)](#83-phase-2-laning-minute-014)
  - [8.4 Phase 3: Midgame (Minute 14–25)](#84-phase-3-midgame-minute-1425)
  - [8.5 Phase 4: Teamfights (ab Minute 25)](#85-phase-4-teamfights-ab-minute-25)
  - [8.6 Spielbewertung und Ausgabe](#86-spielbewertung-und-ausgabe)
  - [8.7 Kalibrierung](#87-kalibrierung)
- [9. Training und Entwicklung](#9-training-und-entwicklung)
  - [9.1 Training](#91-training)
  - [9.2 Trainingsmenge und Spielbonus](#92-trainingsmenge-und-spielbonus)
  - [9.3 Reife durch Pro-Play](#93-reife-durch-pro-play)
  - [9.4 Nachwuchs und Potential](#94-nachwuchs-und-potential)
- [10. Saison und Jahresablauf](#10-saison-und-jahresablauf)
  - [10.1 Internationale Turniere](#101-internationale-turniere)
  - [10.2 Qualifikation und Setzlisten](#102-qualifikation-und-setzlisten)
  - [10.3 Formate der Tier-1-Ligen (Preset „Originalgetreu“)](#103-formate-der-tier-1-ligen-preset-originalgetreu)
  - [10.4 Tier-1-Modell (Einstellung mit drei Stufen)](#104-tier-1-modell-einstellung-mit-drei-stufen)
  - [10.5 Auf- und Abstieg zwischen Tier 2 und Tier 3](#105-auf--und-abstieg-zwischen-tier-2-und-tier-3)
  - [10.6 Offseason](#106-offseason)
- [11. Welt](#11-welt)
  - [11.1 Regionen und Ligen](#111-regionen-und-ligen)
  - [11.2 Simulationstiefe](#112-simulationstiefe)
  - [11.3 Spielstände und lange Vorgänge](#113-spielstände-und-lange-vorgänge)
  - [11.4 SoloQ-Ladder und Scouting](#114-soloq-ladder-und-scouting)
  - [11.5 Weltentwicklung und KI-Manager](#115-weltentwicklung-und-ki-manager)
  - [11.6 Historie](#116-historie)
- [12. Markt, Verträge und Transfers](#12-markt-verträge-und-transfers)
  - [12.1 Marktwert und Gehaltsforderung](#121-marktwert-und-gehaltsforderung)
  - [12.2 Reputation](#122-reputation)
  - [12.3 Finanzen](#123-finanzen)
  - [12.4 Kader, Aufstellung und Importe](#124-kader-aufstellung-und-importe)
  - [12.5 Verträge und Buyout](#125-verträge-und-buyout)
  - [12.6 Vorstandsprofile und Bewertung](#126-vorstandsprofile-und-bewertung)
  - [12.7 Nutzen U: wie Spieler entscheiden](#127-nutzen-u-wie-spieler-entscheiden)
  - [12.8 Vertragsende und Verlängerung](#128-vertragsende-und-verlängerung)
  - [12.9 Transferfenster](#129-transferfenster)
  - [12.10 Wechsel zwischen Teams](#1210-wechsel-zwischen-teams)
  - [12.11 KI-Bedarf langfristig](#1211-ki-bedarf-langfristig)
  - [12.12 Gehaltsregeln: Mindestgehalt, Salary Cap, Gehaltsanstieg](#1212-gehaltsregeln-mindestgehalt-salary-cap-gehaltsanstieg)
- [13. Standarddatenbank](#13-standarddatenbank)
  - [13.1 Coaches und Staff](#131-coaches-und-staff)
  - [13.2 Namenspool](#132-namenspool)
  - [13.3 Namensabgleich mit Leaguepedia](#133-namensabgleich-mit-leaguepedia)
- [14. CSV-Import](#14-csv-import)
- [15. Oberfläche](#15-oberfläche)
  - [15.1 Hauptmenü](#151-hauptmenü)
  - [15.2 Spielrahmen](#152-spielrahmen)
  - [15.3 Spielerakte und Teamseite](#153-spielerakte-und-teamseite)
  - [15.4 Bedienung](#154-bedienung)
  - [15.5 Tooltips und Lexikon](#155-tooltips-und-lexikon)
  - [15.6 Seiten für den GM-Modus (UI4)](#156-seiten-für-den-gm-modus-ui4)
- [16. Ausblick: Was noch kommt](#16-ausblick-was-noch-kommt)
  - [16.1 Nächste Schritte](#161-nächste-schritte)
  - [16.2 Weltbau](#162-weltbau)
  - [16.3 Spielsysteme](#163-spielsysteme)
  - [16.4 Spielmodi und Darstellung](#164-spielmodi-und-darstellung)
  - [16.5 Später und Ideen](#165-später-und-ideen)
- [17. Prototyp-Stand: Umsetzung im Code](#17-prototyp-stand-umsetzung-im-code)
  - [17.1 Spieler: Werte](#171-spieler-werte)
  - [17.2 Spieler: Overall pro Rolle](#172-spieler-overall-pro-rolle)
  - [17.3 Spieler: Champion Pool](#173-spieler-champion-pool)
  - [17.4 Spieler: Sprache](#174-spieler-sprache)
  - [17.5 Traits](#175-traits)
  - [17.6 Teamwerte: Chemistry](#176-teamwerte-chemistry)
  - [17.7 Match-Simulation: Phase 1: Draft](#177-match-simulation-phase-1-draft)
  - [17.8 Training und Entwicklung: Training](#178-training-und-entwicklung-training)
  - [17.9 Saison und Jahresablauf: Ligen und Weltkalender](#179-saison-und-jahresablauf-ligen-und-weltkalender)
  - [17.10 Saison und Jahresablauf: CEL-Format](#1710-saison-und-jahresablauf-cel-format)
  - [17.11 Welt: Simulationstiefe](#1711-welt-simulationstiefe)
  - [17.12 Standarddatenbank: Namenspool](#1712-standarddatenbank-namenspool)
  - [17.13 CSV-Import](#1713-csv-import)
  - [17.14 Saison und Jahresablauf: Offseason](#1714-saison-und-jahresablauf-offseason)
  - [17.15 Markt, Verträge und Transfers](#1715-markt-verträge-und-transfers)
  - [17.16 Training, Entwicklung und Saisonform](#1716-training-entwicklung-und-saisonform)
  - [17.17 Welt: Weltentwicklung](#1717-welt-weltentwicklung)
  - [17.18 Oberfläche](#1718-oberfläche)
  - [17.19 Sollwerte und Prüfung](#1719-sollwerte-und-prüfung)
  - [17.20 Bisheriger Weg](#1720-bisheriger-weg)
  - [17.21 Match-Simulation: Kalibrierung](#1721-match-simulation-kalibrierung)
  - [17.22 GM-Modus: Grundlagen (GM0)](#1722-gm-modus-grundlagen-gm0)
  - [17.23 GM-Modus: Spielstart und Rahmen (GM1)](#1723-gm-modus-spielstart-und-rahmen-gm1)
  - [17.24 Welt-Standards: CEL-Größe und originalgetreue Formate](#1724-welt-standards-cel-größe-und-originalgetreue-formate)
  - [17.25 GM-Modus: Wochenablauf in der Saison (GM2)](#1725-gm-modus-wochenablauf-in-der-saison-gm2)
  - [17.26 Regionale Entwicklung](#1726-regionale-entwicklung)
  - [17.27 Eigenes Universum: Namen und Logos](#1727-eigenes-universum-namen-und-logos)
  - [17.28 Match-Ereignisse (M0)](#1728-match-ereignisse-m0)
  - [17.29 Ablaufplan und Kommentare (M1)](#1729-ablaufplan-und-kommentare-m1)
- [18. Backlog](#18-backlog)
  - [18.1 Roadmap Weltbau](#181-roadmap-weltbau)
  - [18.2 Oberfläche (UI1–UI4, vor V7)](#182-oberfläche-ui1ui4-vor-v7)
  - [18.3 Verträge und Weltentwicklung](#183-verträge-und-weltentwicklung)
  - [18.4 Traits](#184-traits)
  - [18.5 Spielerwerte](#185-spielerwerte)
  - [18.6 Champions, Meta und Draft](#186-champions-meta-und-draft)
  - [18.7 Teamwerte und Konflikte](#187-teamwerte-und-konflikte)
  - [18.8 Training und Entwicklung](#188-training-und-entwicklung)
  - [18.9 Saison, Formate und Jahresablauf](#189-saison-formate-und-jahresablauf)
  - [18.10 Welt](#1810-welt)
  - [18.11 SoloQ und Scouting](#1811-soloq-und-scouting)
  - [18.12 Spielmodi](#1812-spielmodi)
  - [18.13 Daten und Import](#1813-daten-und-import)
  - [18.14 Historie und Statistik](#1814-historie-und-statistik)
  - [18.15 Darstellung](#1815-darstellung)

## 1. Vision und Rahmen

Rift Manager ist ein Esport-Managementspiel mit zwei Modi: General Manager und Spieler-Karriere. Der Kern ist, wirklich unterschiedliche Teams zu bauen: aus Spielerwerten, Traits, Champion Pools, Coaches und Chemistry. Der Name Rift Manager steht fest.

**Ziel:** Ein kostenloses Fanprojekt. Es soll so etwas überhaupt geben. Verkauf ist vorerst kein Ziel.

**IP-Strategie:**

1. **Eigenes Universum (Entscheidung 02.01.2027):** Das Spiel enthält keine Inhalte von Riot Games: keine Namen von Ligen, Turnieren, Champions oder Monstern, keine Karte, keine Icons, keine Sounds, keine Riot-API. Grund: Riots Regeln für Fanprojekte ("Legal Jibber Jabber") untersagen Riots Inhalte in Spielen, auch in kostenlosen. Formate und Regeln der Ligen orientieren sich weiter an der echten Esport-Welt (Quellen in Kapitel 10), nur die Namen sind eigene.
2. Standarddatenbank mit fiktiven Teams, Spielern und Coaches. Reale Namen, Teams und Werte kommen nur per CSV-Import vom Nutzer.
3. Die Karte folgt dem Drei-Lane-Prinzip in eigener Gestaltung, später kommen eigene Champions dazu (werden außerhalb des Projekts entworfen).

**Eigene Namen:** Alle stehen in `data/default/begriffe.csv`, der Code benutzt nur Kennungen.

| Art | Namen |
| --- | --- |
| Ligen | KEL (Korea Esport League), CEL (Chinese Esport League), EPL (EMEA Pro League), NAPL (North American Pro League), LBR (Liga Brasileira), PPC (Pacific Pro Circuit) |
| Turniere | Season Opener, Mid-Year Masters, World Championship |
| Spiel | Rift (Karte), Titan, Drache, Drachenmutter, Wächter, Base |

**Design-Säulen:**

- **Teams fühlen sich verschieden an.** Zwei Teams mit gleichem Overall spielen anders, weil Traits, Pools und Chemistry anders sind.
- **Jedes Match erzählt eine Geschichte.** Gold-Graph, Event-Log und Spielerbewertungen statt nur Sieg oder Niederlage.
- **Durchschaubar, aber nicht trivial.** Formeln sind über Tooltips einsehbar. Varianz kommt aus Mental und Form, nicht aus purem Zufall.
- **Alles ist Daten.** Werte, Traits, Champions und Ligen liegen in CSV-Dateien. Nichts ist fest im Code.

**Plattform:** Godot 4.7 mit GDScript (Renderer Compatibility). Der Simulationskern ist reine Logik ohne UI und läuft auch ohne Szenen, mit festem Zufalls-Seed, damit Ergebnisse reproduzierbar und prüfbar sind. Der frühere Web-Prototyp dient nur noch als Referenz für Formeln.

**Skala:** Alle Werte laufen von 0 bis 100. 50 ist ein solider Profi in einer Regionalliga, 75 ist Top-Liga-Stammspieler, 90+ ist Weltklasse.

## 2. Spielmodi

Beide Modi laufen in derselben Welt, mit derselben Simulation und demselben Wochentakt. Sie unterscheiden sich nur darin, was der Spieler steuert.

**Bauplan GM-Modus:** `docs/PLAN_GM.md` (Entwurf vom 13.12.2026, Phasen GM0–GM7). Erster spielbarer Stand sind GM0–GM5: Entscheidungen als Aufträge an die Welt, Spielstart, Wochenablauf, Verträge und Spielergespräche, Transfers, Vorstand.

**Entscheidungen zum GM-Modus (19.12.2026, Einzelheiten in PLAN_GM Abschnitt 7):**

- Spieler und KI entscheiden mit denselben Regeln und Grenzen (auch 1 Ablöse-Kauf je Fenster); Lockerung höchstens über eine Budget-Anfrage beim Vorstand.
- Jeder Bereich (Aufstellung, Verlängerungen, Transfers, Spielergespräche, Training) kann an den Autopilot (KI) abgegeben werden. **Rückfallregel:** Wird ein selbst gesteuerter Bereich ungültig (z. B. keine gültige Aufstellung), entscheidet die KI für diesen Fall, mit Nachricht im Posteingang.
- **Spiel-Einstellungen beim Start:** Nach der Teamwahl kommt bei jedem neuen GM-Spiel eine Seite mit allen schaltbaren Einstellungen, jede einzeln mit Tooltip und Standard (keine Sammel-Stufe). Sie stehen im Spielstand; manche sind später änderbar, manche nur beim Start (Liste: `data/default/gm_settings.csv`, PLAN_GM 7.2).
  - Ergänzt 19.12.2026: Auch die Welt-Einstellungen (Tier-1-Modell, Turnierformate, CEL 14/16, Regionale Entwicklung, Spielerinnen, Burnout, Draft, Seed) stehen einzeln auf dieser Seite, nicht als Sammelpunkt. Gruppen: Welt, Vorstand und Entlassung, Autopiloten, Ablauf (Weiter, Fristen, Anhalten), Anzeige. Was es nur im GDD gibt, erscheint ausgegraut „kommt später“ mit Tooltip. Die Frist für Pflicht-Entscheidungen ist auch laufend änderbar. Neu: **Vor eigenen Spielen anhalten** (an/aus, Standard an, laufend): Weiter hält vor jeder Serie des eigenen Teams (wirkt ab GM2). Spiele mit „Verdeckte Werte genau anzeigen“ sind in der Liste der Spielstände markiert. Salary Caps als Einstellung: vorerst nicht (Backlog, nach Spieltests).
  - Liste geprüft und übernommen 19.12.2026 (PLAN_GM 7.2), dazu **Verletzungen** (Welt, an/aus, Standard aus, nur Start, kommt später). Spielerinnen „aus“ wirkt nur im Generator; Spielerinnen der Standarddaten bleiben. Die Werte stehen in `data/default/world_settings.csv` (Welt, Werte in GameSettings) und `gm_settings.csv` (GM), jede Zeile mit Gruppe, Tooltip und „kommt später“. Laufende Einstellungen im Spiel unter Menü › Einstellungen.
- **Entlassung des GM** ist eine Einstellung (an/aus). Wenn an, ist die Entlassung im ersten Stand das Spielende mit Rückblick. Eine GM-Karriere mit Teamwechsel, GM-Reputation und Jobangeboten kommt später.
- **Vorstandsziele** aus dem Kader-Rang in der Liga, Probezeit eine Saison, Entlassung nach drei Monaten in Folge mit Vorstandszufriedenheit unter 25; die Geduld hängt am Vorstandsprofil (Titeljagd ungeduldig, Talentschmiede geduldig; Werte in boards.csv).
- **Versprechen** (Spielzeit, Gehaltserhöhung, Wechsel erlauben): Bruch kostet 25 Zufriedenheit, löst sofort einen Wechselwunsch aus und sperrt neue Versprechen bei diesem Spieler für ein Jahr. Traits verändern das (entschieden 19.12.2026, mit neuem Trait Loyal, siehe 6.3). Anpassung nach Spieltests.
- Weiter bis Phasenende hält bei Pflicht-Entscheidungen an; Buyout zunächst fest; Training als Teamfokus ohne Burnout; verdeckte Werte nur als Schätzung; eine Schwierigkeitsstufe.

|  | GM-Modus | Career-Modus |
| --- | --- | --- |
| Du bist | General Manager eines Teams | Ein einzelner Profi |
| Du steuerst | Kader, Verträge, Coach, Trainingsplan, optional Draft | Trainingsfokus, Champion Pool, Interviews, Vertragsangebote, Wechselwünsche |
| Start | Team wählen, Budget und Erwartung vom Vorstand | Eigenen Spieler erstellen: Rolle, Name, 17 Jahre, OVR 45–55, Start als Free Agent in der SoloQ oder in einem Tier-3-Team |
| Ziel | Titel, Dynastie, Budget halten | Stammplatz, Top-Liga, World Championship, Hall of Fame |
| Scheitern | Entlassung bei verfehlten Zielen | Bankplatz, kein Vertrag, Karriereende |

**Wochenloop (beide Modi):**

1. Ereignisse lesen: Mails, Angebote, Konflikte, Medienanfragen.
2. Woche planen: Training pro Spieler (GM) oder für dich selbst (Career).
3. Spieltag: Matches werden simuliert, mit Gold-Graph und Event-Log.
4. Auswertung: Form, Chemistry, Reputation und Werte werden aktualisiert.

**Career-Besonderheiten:**

- Du entscheidest pro Woche zwischen Solo Queue (MEC/LAN), VOD-Review (MAC), Scrims mit Team (TEA, Chemistry) und Pause (Mental).
- Interviews mit 2–3 Antwortoptionen verändern Reputation, Chemistry und Mental. Charisma bestimmt die Erfolgschance.
- Du kannst einen Wechsel fordern, Angebote ablehnen oder dich auf die Bank setzen lassen.
- Der GM deines Teams ist eine KI. Seine Entscheidungen folgen denselben Regeln wie im GM-Modus.

## 3. Spieler

Jeder Spieler hat fünf Leistungswerte, die in die Simulation eingehen, und einen Marktwert (Reputation). Dazu kommen drei verdeckte Werte und ein Champion Pool.

| Wert | Kürzel | Wirkt auf | Sichtbar |
| --- | --- | --- | --- |
| Mechanics | MEC | Teamfights, Solo-Kills, Outplays | ja |
| Laning | LAN | Gold- und CS-Differenz bis Minute 14 | ja |
| Macro | MAC | Objectives, Rotationen, Vision, Führung verwerten | ja |
| Teamwork | TEA | Wie viel der Teamstärke im Fight ankommt | ja |
| Mental | MEN | Leistungsschwankung, Druck, Throws, Comebacks | ja |
| Reputation | REP | Gehalt, Marktwert, Fans, Sponsoren. Nicht in der Simulation | ja |
| Charisma | CHA | Chemistry-Wachstum, Shotcaller, Interviews, Fan-Wert | verdeckt, per Scouting als Spanne |
| Potential | POT | Obergrenze der Entwicklung | verdeckt, per Scouting als Sterne |
| Professionalität | PRO | Wie gut ein Spieler auf sich achtet (Schlaf, Fitness, mentale Gesundheit). Bremst die Alterung, senkt den Burnout-Zuwachs und die Rücktrittschance | verdeckt, per Scouting als Spanne |
| Rollenvertrautheit | FAM | Pro Rolle 0–100, Hauptrolle = 100 | ja |

**Professionalität:** Startwert N(50; 15), begrenzt 10–95 (Entscheidung 05.12.2026, vorher N(60; 15): PRO 50 ist der neutrale Wert der Formeln; umgesetzt mit V7 am 12.12.2026). Sie wirkt seit Schritt V7 (12.12.2026): Alterungsverluste (Mechanics, Laning) × (1,25 − 0,5 × PRO/100), Rücktrittschance × (1,3 − 0,6 × PRO/100), Sprachenlernen (Englisch im Team und Abbau des Sprachabzugs im Markt) × (0,8 + 0,4 × PRO/100). Vorgemerkt: PRO senkt den Burnout-Zuwachs, sobald es Burnout gibt. Alle Faktoren als Daten in `generator.csv` (`pro_*`). **Reputation:** Startwerte und jährliche Entwicklung siehe Markt, Verträge und Transfers.

### 3.1 Overall pro Rolle

Der Overall ist eine rollengewichtete Summe der fünf Leistungswerte. Reputation zählt nicht mit.

```latex
OVR_{Rolle} = \sum_{s \in \{MEC,\,LAN,\,MAC,\,TEA,\,MEN\}} w_{Rolle,s} \cdot s
```

| Rolle | MEC | LAN | MAC | TEA | MEN |
| --- | --- | --- | --- | --- | --- |
| Top | 0,25 | 0,30 | 0,15 | 0,10 | 0,20 |
| Jungle | 0,20 | 0,05 | 0,40 | 0,20 | 0,15 |
| Mid | 0,30 | 0,25 | 0,25 | 0,10 | 0,10 |
| ADC | 0,35 | 0,30 | 0,10 | 0,15 | 0,10 |
| Support | 0,10 | 0,15 | 0,30 | 0,35 | 0,10 |

Auf einer fremden Rolle sinkt der Wert über die Rollenvertrautheit:

```latex
OVR_{eff} = OVR_{Rolle} \cdot \left(0{,}75 + 0{,}25 \cdot \frac{FAM_{Rolle}}{100}\right)
```

**Beispiel:** Ein Mid mit MEC 85, LAN 80, MAC 75, TEA 60, MEN 70 hat als Mid OVR 77. Als Jungler hätte er mit denselben Werten 73,5. Bei FAM 40 auf Jungle bleiben davon effektiv 62.

### 3.2 Champion Pool

Jeder Spieler hat pro Champion eine Mastery von 0 bis 100. Erst der Pool macht Draft und Meta-Wechsel spannend. In einem Match gilt für alle Leistungswerte:

```latex
s_{Champ} = s \cdot \left(0{,}85 + 0{,}15 \cdot \frac{Mastery}{100}\right)
```

Auf einem unbekannten Champion verliert ein Spieler also bis zu 15 %.

- **Pool-Tiefe** ist die Zahl der Champions mit Mastery ≥ 70. Unter 3 macht den Spieler im Draft angreifbar.
- **Meta-Tier** pro Patch: S +8, A +4, B 0, C −4, D −8 auf den PickWert im Draft. Im Spiel wirkt die Hälfte davon (MetaMod, +4 bis −4) auf die effektiven Werte des Spielers. Ein neuer Patch erscheint einmal pro Monat.
- **Lernen und Verfall:** Gespielte Champions steigen um 1–3 pro Woche. Ungespielte verlieren 0,5 pro Woche bis zu einem Boden von 50.

### 3.3 Charisma

Charisma ist kein Leistungswert. Es entscheidet, wie schnell ein Team zusammenwächst (Teamwerte), wer Shotcaller sein kann (Traits) und wie Interviews und Sponsoren laufen. Ein charismatischer Spieler mit OVR 72 kann für ein junges Team mehr wert sein als ein stiller mit OVR 76.

### 3.4 Sprache

Sprache ist ein eigenes System: Wer die Teamsprache nicht spricht, spielt schlechter zusammen und wächst langsamer ins Team. Importe starten deshalb mit einem echten Nachteil, der sich über etwa eine Saison abbaut.

Jeder Spieler hat eine Muttersprache und einen Englischwert von 0 bis 100. Der Generator setzt ihn nach Herkunft: In EMEA haben 95 % der Spieler einen Wert von 70 oder mehr, Koreaner, Chinesen und Japaner liegen meist zwischen 10 und 50. Jedes Team hat eine Teamsprache. Daraus ergibt sich der Kommunikationswert K:

| Situation | K |
| --- | --- |
| Muttersprache = Teamsprache | 100 |
| Teamsprache ist Englisch | Englischwert |
| Andere Fremdsprache als Teamsprache | 10 (lernt wie Englisch) |

K wirkt im Match auf Teamwork und in der Woche auf Chemistry (siehe Teamwerte). Ein Spieler mit K = 10 verliert 18 % Teamwork, und seine Paare wachsen nur gut halb so schnell.

**Lernen:** In einem Team mit fremder Teamsprache steigt K um 1,5 pro Woche, bei Spielern ≤ 21 um 2,5. Der Trait Sprachtalent verdoppelt das. Ein 24-jähriger Import mit Englisch 20 braucht so rund 33 Wochen bis K 70.

**Mehrere Sprachen:** Ein Spieler kann mehrere Sprachen sprechen. Für die Chemistry eines Paares zählt ihre beste gemeinsame Sprache: Zwei Koreaner in einem englischsprachigen Team verstehen sich untereinander voll, nur ihr K im Match hängt an der Teamsprache. Ein Spieler mit Englisch und Koreanisch wird so zur Brücke zwischen Imports und Team.

## 4. Traits

Jeder Spieler hat 1 bis 5 Traits. Rookies starten mit 1–2, ein etablierter Profi hat 3, und 5 Traits haben nur Elite-Spieler. Traits verändern Werte nur in bestimmten Situationen und machen so aus Zahlen einen Charakter. Negative Traits sind gewollt: Ein Hot-Headed-Superstar ist eine Managemententscheidung.

| Trait | Art | Effekt | Bedingung |
| --- | --- | --- | --- |
| Shotcaller | positiv | Team-Macro + 4 × CHA/100 | Nur der beste Shotcaller im Team zählt. Zwei Shotcaller: Chemistry −1 pro Woche |
| Clutch Player | positiv | +5 MEC, Mental-Schwankung halbiert | Playoffs, Finals, entscheidendes Spiel einer Serie |
| Mentor | positiv | Spieler ≤ 21 im Team trainieren 15 % schneller | Alter ≥ 24 |
| Loyal | positiv | Wechselwunsch erst nach 3 statt 2 Updates unter der Schwelle; verzeiht gebrochene Versprechen eher (6.3) | Immer, selten (Entscheidung 19.12.2026) |
| Lane Bully | positiv | +5 LAN in der Laning-Phase | Immer |
| Weak-Side-Spezialist | positiv | Keine Laning-Strafe, wenn der eigene Jungler eine andere Lane fokussiert | Top oder ADC |
| Roamer | positiv | +3 L in einer Nachbarlane, −2 L in der eigenen | Mid oder Support |
| Late-Game-Monster | positiv | +4 MEC in Teamfights ab Minute 30 | Immer |
| Early-Game-Spezialist | positiv | +4 auf alle Werte bis Minute 14 | Immer |
| Carry | positiv | +4 MEC in Teamfights, wenn das eigene Team Gold vorn liegt | Mid oder ADC |
| Engage Caller | positiv | +3 Teamfight-Stärke für das Team | Support oder Jungle |
| Vision Master | positiv | +3 Team-Macro bei Objectives | Support oder Jungle |
| Teamplayer | positiv | Chemistry-Wachstum seiner Paare +30 % | Immer |
| Tilt-Proof | positiv | Mental-Schwankung −25 %, Form sinkt nach Niederlagen nur halb so stark | Immer |
| Champion Ocean | positiv | Neue Champions lernen doppelt so schnell, Mastery-Verfall halbiert | Immer |
| Meta-Chaser | positiv | S- und A-Tier-Champions lernt er doppelt so schnell | Immer |
| Late Bloomer | positiv | Trainingsfaktor sinkt erst ab 26 statt ab 23 | Immer |
| Ironman | positiv | Burnout steigt 50 % langsamer | Immer |
| Langlebig | positiv | Alterung setzt 3 Jahre später ein, Verluste bei MEC und LAN halbiert, Burnout-Zuschlag durch Alter halbiert | Immer, selten (rund 5 % der Spieler) |
| Sprachtalent | positiv | Sprachwert wächst doppelt so schnell | Immer |
| Fan Favorite | positiv | Reputation wächst 50 % schneller, Sponsoreinnahmen +5 % | Immer |
| Medienprofi | positiv | Interviews gelingen mit +20 % Chance | Immer |
| One-Trick | gemischt | Ein Champion Mastery 100, alle anderen höchstens 75 | Immer |
| Grinder | gemischt | Training +10 %, Burnout-Risiko +50 % | Immer |
| Egoist | gemischt | +3 MEC, −4 TEA | Immer |
| Arrogant | gemischt | +3 MEN, Chemistry-Wachstum seiner Paare −20 % | Immer |
| Hot-Headed | negativ | Mental-Schwankung +50 %, Chemistry −0,5 pro Woche bei Form < 45 | Immer |
| Choker | negativ | −5 MEN | Playoffs, Finals, entscheidendes Spiel einer Serie |
| Bühnenangst | negativ | −4 MEC | Internationale Turniere |
| Lone Wolf | negativ | Chemistry-Wachstum seiner Paare halbiert | Immer |
| Faul | negativ | Training −20 % | Immer |

**Neue Traits aus den Spielerprofilen der Standarddatenbank:**

| Trait | Art | Effekt | Bedingung |
| --- | --- | --- | --- |
| Risikoarm | gemischt | Stirbt in Teamfights 30 % seltener, −3 MEC bei Outplays | Immer |
| Invader | gemischt | +3 J in der Laning-Phase, aber Kills und Tode in Phase 2 doppelt so häufig | Nur Jungle |
| Bühnentier | positiv | +3 MEC | Playoffs, Finals, internationale Turniere |
| Perfektionist | gemischt | Training +15 %, nach jeder Niederlage zusätzlich −3 Form | Immer |
| Meta-Macher | positiv | Seine Top-3-Champions zählen im eigenen Team ein Meta-Tier höher | Immer, sehr selten |

**Woher Traits kommen:**

- **Start:** Rookies bekommen 1–2 Traits, passend zu ihren Werten. Shotcaller gibt es zum Beispiel nur bei MAC ≥ 70 und CHA ≥ 60.
- **Ereignisse:** Drei gewonnene Finals mit Spielbewertung ≥ 70 geben eine Chance auf Clutch Player. Drei verlorene Entscheidungsspiele mit schlechter Bewertung geben eine Chance auf Choker. Ein Jahr im Ausland gibt eine Chance auf Sprachtalent.
- **Entscheidungen:** Interviews, Trainingsschwerpunkte und Rollen im Team können Traits auslösen. Zehn Wochen VOD-Review-Fokus geben zum Beispiel eine Chance auf Vision Master, eine Saison als Shotcaller festigt den Trait.
- **Obergrenze 5:** Bei 5 Traits ersetzt ein neuer Trait einen alten. Im Career-Modus wählst du, im GM-Modus entscheidet der Zufall gewichtet nach Werten.
- **Mentor:** Ein Mentor kann einen negativen Trait eines jungen Spielers mit 10 % pro Saison entfernen.
- **Daten:** Traits werden als Daten in `traits.csv` gepflegt (Format siehe CSV-Import). Jeder Trait setzt sich aus programmierten Effekt-Bausteinen zusammen, zum Beispiel Wertebonus in einer Spielphase, Faktor auf die Mental-Schwankung, Trainings- oder Chemistry-Faktor, mit Bedingungen wie Rolle, Druckspiel oder internationales Turnier. Neue Traits aus vorhandenen Bausteinen brauchen keinen Code, nur neue Bausteine.
- **Maßgeblich:** Die Traits wirken so, wie sie in diesem Dokument stehen (Rollenbedingungen, Bühnenangst nur bei internationalen Turnieren usw.), nicht wie im Web-Simulator.

### 4.1 Traits als Daten: Bausteine

Jeder Trait ist eine Zeile in `data/default/traits.csv` mit den Spalten `name`, `art` (positiv, gemischt, negativ), `effekte` und `tooltip`. Die Effekte sind eine Liste von Bausteinen, getrennt mit `;`. Jeder Baustein hat die Form `typ|parameter=wert|parameter=wert`. Beispiel Clutch Player:

```text
stat_bonus|stat=mec|wert=5|kontext=druck;schwankung|faktor=0.5|kontext=druck
```

| Baustein | Parameter | Wirkung |
| --- | --- | --- |
| stat_bonus | stat, wert, [phase], [kontext], [rolle], [ab_minute] | +wert auf MEC, LAN, MAC, TEA oder MEN. phase: spiel (ganzes Spiel, Standard), laning (bis Minute 14: Lane- und Jungle-Wert sowie Tode in der Lane), teamfight (Fight-Stärke); ab_minute nur bei teamfight |
| schwankung | faktor, [kontext], [rolle] | Tagesform-Schwankung σ\_d × faktor |
| jungle\_druck | wert | Jungle-Wert J + wert |
| fokus\_lane\_kills | wert | + wert Kill-Ereignisse in der Lane, die der Jungler fokussiert (derzeit von keinem Trait genutzt) |
| gank\_anteil | wer, wert, [rolle] | Anteil der Lane-Kills für den Jungler + wert; wer: jungler oder killer (Trait beim Laner) |
| todes\_gewicht | faktor, [phase] | Chance, Opfer eines Kills zu werden × faktor; phase: laning, midgame (Scharmützel bei Objectives) oder teamfight, ohne phase immer |
| roam | bonus, eigene, [rolle] | + bonus auf die schwächere Nachbarlane (Top und Bot grenzen an Mid), + eigene auf die eigene Lane |
| weak\_side | faktor, [rolle] | Jungle-Hilfe bei Fokus auf eine andere Lane: faktor × J statt 0,025 × J |
| shotcaller | wert | Team-Macro + wert × CHA/100, nur der Shotcaller mit dem höchsten CHA zählt |
| team\_macro | wert, [rolle] | Team-Macro bei Objectives + wert, einmal je Team |
| team\_fight | wert, [rolle] | Fight-Stärke + wert, einmal je Team |
| training | wert | Trainingsfaktor B + wert (0.10 = +10 %) |
| mentor | wert, min\_alter, schueler\_bis | Spieler bis schueler\_bis Jahre trainieren + wert, wenn der Mentor mindestens min\_alter ist |
| spaetstarter | bis\_alter, wie\_alter | Bis bis\_alter Jahre trainiert der Spieler wie ein wie\_alter-Jähriger |
| chemie | faktor | Chemistry-Wachstum seiner Paare × faktor |
| sprache\_lernen | faktor | Sprach-Lernen × faktor |
| niederlage\_form | [faktor], [wert] | Nach einer verlorenen Serie: Formverlust durch Moral × faktor, danach Form + wert (mindestens einer der beiden). Mit der Saisonform (V6e, Welt): faktor wirkt auf den Anteil negativer Team-Moral beim Spieler, wert weiter direkt auf die Form |
| moral\_team | faktor | Saisonform: Moral-Verluste des Teams nach Niederlagen × faktor (je Starter mit dem Trait; Shotcaller 0,8) |
| chemie\_woche | wert, [form\_unter], [ab\_anzahl] | Team-Chemistry + wert pro Woche. Mit form\_unter je Spieler, dessen Form darunter liegt; mit ab\_anzahl einmal, wenn so viele Spieler im Team den Trait haben |
| alterung | jahre, verlust | Offseason: Alterung setzt jahre später ein, Verluste bei MEC und LAN × verlust (Langlebig) |
| sponsor | faktor | Offseason: Sponsoreinnahmen des Teams × faktor je Spieler mit dem Trait (Fan Favorite) |
| reputation | faktor | Offseason: Wachstum der Reputation × faktor (Fan Favorite) |
| zufriedenheit | teil, faktor | Moral v1: Beitrag eines Zufriedenheits-Teils × faktor; teil: rolle, gehalt, erfolg, chemie oder heimat (siehe 6.3) |
| zufriedenheit\_traegheit | faktor | Moral v1: Zufriedenheit folgt ihrem Zielwert × faktor so schnell (unter 1 träger, über 1 sprunghafter) |
| versprechen\_bruch | faktor, [sofort\_wunsch] | GM-Modus: Zufriedenheits-Abzug bei einem gebrochenen Versprechen × faktor; sofort\_wunsch=0: kein sofortiger Wechselwunsch (6.3, 19.12.2026) |
| versprechen\_sperre | jahre | Nach einem Bruch so viele Jahre keine neuen Versprechen (statt 1 Jahr) |
| wechselwunsch\_updates | wert | Wechselwunsch erst nach wert Updates in Folge unter der Schwelle (statt 2) |

Bedingungen: `kontext=druck` (Playoffs und Entscheidungsspiel einer Serie), `kontext=playoffs` (nur Playoffs), `kontext=international` (internationales Turnier) oder `kontext=gold_vorne` (eigenes Team liegt in Gold vorn); mehrere Kontexte mit `/`, dann reicht einer. `rolle=MID/SUP` (mehrere Rollen mit `/`), `ab_minute=30`. Zahlen mit Punkt als Dezimaltrenner.

**Auslegung einzelner Traits (27.11.2026):** „Niederlage“ heißt verlorene Serie (Tilt-Proof, Perfektionist). Weak-Side-Spezialist bekommt ohne Fokus des eigenen Junglers die volle Fokus-Hilfe (0,10 × J statt 0,025 × J). Roamer hilft auf einer Nachbarlane: Mid auf der schwächeren von Top und Bot, Support nur auf Mid. Early-Game-Spezialist bekommt +4 auf alle fünf Werte bis Minute 14; im Laning wirken davon LAN, MEC, MAC (Jungler) und MEN (Tode in der Lane). Clutch Player und Choker wirken im Kontext druck, also auch im Entscheidungsspiel einer Serie der regulären Saison; Bühnentier nur in Playoffs und international.

**Neuen Trait anlegen:** Eine Zeile in traits.csv ergänzen und den Namen bei den Spielern in players.csv (Spalte traits) eintragen. Reichen die vorhandenen Bausteine nicht, braucht es einen neuen Baustein im Code (`scripts/sim/trait_rules.gd`). Beim Start prüft das Spiel alle Traits und meldet unbekannte Bausteine, fehlende oder falsche Parameter und Spieler mit unbekannten Traits als Warnung.

**Reihenfolge:** Effekte werden in der Reihenfolge der Zeilen angewendet. Weil Kommazahlen je nach Reihenfolge minimal anders gerundet werden, ändert ein Umsortieren die Ergebnisse bei gleichem Seed. Danach müssen die Prüfwerte in der Debug-Szene neu erzeugt werden.

## 5. Coach und Staff

Der Head Coach ist eine eigene Person mit sechs Werten von 0 bis 100. Er wirkt nicht im Spiel selbst, sondern auf Draft, Entwicklung, Form und Chemistry.

| Wert | Kürzel | Effekt | Formel |
| --- | --- | --- | --- |
| Drafting | DRA | Wie gut Picks und Bans sind | Counter-Chance p = 0,30 + 0,50 × DRA/100 |
| Development | DEV | Trainingsfortschritt aller Spieler | Faktor m\_dev = 0,6 + 0,8 × DEV/100 |
| Motivation | MOT | Wie stark Niederlagen die Form drücken | Form-Verlust × (1 − 0,4 × MOT/100) |
| Tactics | TAC | Bonus auf Team-Macro | + (TAC − 50) / 10, also −5 bis +5 |
| Man-Management | MAN | Chemistry-Wachstum, Konflikte lösen | Faktor 0,8 + 0,4 × MAN/100 |
| Reputation | REP | Gehalt, welche Spieler kommen wollen | Nicht in der Simulation |

**Assistant Coach (optional):** Er wird einem Bereich zugeteilt, zum Beispiel Drafting. Dort zählt der bessere Wert voll und der schwächere zu 25 %, gedeckelt bei 100:

```latex
Wert_{Team} = \min\left(100,\; \max(H, A) + 0{,}25 \cdot \min(H, A)\right)
```

**Coach-Traits (Auswahl):**

- **Meta-Leser:** Nach einem Patch hat sein Team die neue Meta sofort drin, andere Teams nach zwei Wochen.
- **Talent-Schmied:** Spieler ≤ 20 bekommen zusätzlich +20 % Training.
- **Disziplinarisch:** Hot-Headed wirkt nur halb so stark. Chemistry wächst aber 10 % langsamer.
- **Spieler-Versteher:** Konflikte zwischen Spielern lösen sich doppelt so oft von selbst.

**Draft als Einstellung:** Ist sie aus, draftet der Coach mit seiner DRA-Qualität. Ist sie an, draftet der Spieler selbst und bekommt Notizen vom Coach, zum Beispiel "Gegner-Mid spielt nur drei Champions, bannt Azir". Wie viele Notizen kommen und wie treffend sie sind, hängt an DRA.

### 5.1 Mitarbeitermarkt

Neben Spielern gibt es einen kleinen Markt für Staff. Mitarbeiter haben Alter, Vertrag, Gehalt und Werte von 0 bis 100. Sie altern, wechseln Teams und gehen in Rente wie Spieler.

| Rolle | Werte | Effekt |
| --- | --- | --- |
| Head Coach | DRA, DEV, MOT, TAC, MAN, REP | Siehe Coach |
| Assistant Coach | wie Head Coach | Verstärkt einen Bereich (siehe Coach) |
| Analyst | Analyse (ANA), Daten (DAT) | Counter-Chance im Draft + 0,10 × ANA/100. Erkennt mit Chance 0,5 × DAT/100 den gegnerischen Jungle-Plan vor dem Spiel |
| Scout | Urteil (URT), Netzwerk (NET), Heimatregion | Engt Wertespannen ein, findet vereinslose Talente (siehe unten) |
| Sportpsychologe | Psychologie (PSY), Gesprächsführung (GES) | Mental-Schwankung × (1 − 0,25 × PSY/100), Burnout sinkt schneller, Lösungschance bei Konflikten + GES/4 % |

**Scouting-Formel:** Ein ungescouteter Spieler zeigt jeden Wert als Spanne von ±15. Pro Woche Beobachtung schrumpft sie:

```latex
Spanne_{neu} = Spanne \cdot \left(1 - 0{,}25 \cdot \frac{URT}{100}\right), \quad \text{minimal } \pm 2
```

Ein Scout mit URT 80 braucht so rund 9 Wochen von ±15 auf ±2. Außerhalb seiner Heimatregion arbeitet er halb so schnell. NET bestimmt, wie viele unbekannte Talente pro Woche in seinen Berichten auftauchen (1 + NET/25).

**Gehalt:** Staff fordert 20.000 € × 1,08^(Schnitt − 50) pro Jahr. Ein Mitarbeiter mit Schnitt 80 kostet so rund 200.000 €. Wie viele Mitarbeiter ein Team halten kann, hängt nur am Budget.

## 6. Teamwerte

Das Team hat drei Ebenen: die Saisonform aus Spielerform und Team-Moral (kurzfristig), Chemistry (mittelfristig) und den Coach (langfristig).

### 6.1 Form und Saisonform

Leistung schwankt über die Saison, getrennt vom echten OVR. Dafür gibt es zwei Zustände: die **Spielerform** jedes Spielers und die **Team-Moral**. Zusammen ergeben sie im Match den **Saisonform-Zuschlag**. Er ersetzt die frühere Formwirkung (bis ±4 OVR) und kommt nicht obendrauf (Entscheidung 05.12.2026).

**Saisonform-Zuschlag** je Spieler, auf jeden Leistungswert im Match:

```latex
SF = Spanne \cdot \mathrm{clamp}\left(0{,}5 \cdot \mathrm{clamp}\left(\frac{Form - 71}{15},\ -1,\ 1\right) + 0{,}5 \cdot Moral,\ -1,\ 1\right)
```

Die Spanne wächst über das Jahr: Split 1 ±1, Season Opener ±1,5, Split 2 und Mid-Year Masters ±2, Split 3 und World Championship ±3 (harte Obergrenze). Gegen Saisonende entscheiden Peaks und Crashouts also mehr. Die Aufstellung vor jeder Serie nutzt OVR plus den Formanteil.

#### Spielerform

Jeder Spieler hat eine Form zwischen 25 und 99, Mitte 71. Sie misst die eigene Leistung **relativ zur Erwartung**, nicht die reine Note: Nach jedem Spiel wird die Note mit der erwarteten Note bei diesem Gegner verglichen (OVR gegen den Gegenspieler derselben Rolle, ohne den Sieg-Anteil), dann wird der Schnitt aller zehn Spieler des Spiels abgezogen. Ein schwacher Rookie, der gegen einen Favoriten ordentlich spielt, verliert so keine Form.

```latex
Ziel = 71 + 2 \cdot Abweichung, \qquad Form_{neu} = \mathrm{clamp}\left(0{,}7 \cdot Form_{alt} + 0{,}3 \cdot Ziel,\ 25,\ 99\right)
```

Liegt das Ziel unter der aktuellen Form, mildert der Coach den Einbruch: Ziel = Form − (Form − Ziel) × (1 − 0,4 × MOT/100). Jede Woche zieht die Form um 10 % zur Mitte, dazu schwankt sie bei Startern zufällig um N(0; 1,5). Das Teamergebnis wirkt nicht auf die Form, sondern auf die Moral.

#### Team-Moral

Die Team-Moral ist ein Teamwert von −1 bis 1 (0 = neutral):

| Ereignis | Moral |
| --- | --- |
| Gewonnene Serie | + 0,06 × (1 − Moral) |
| Verlorene Serie | − 0,06 × (1 + Moral) |
| Playoffs und internationale Serien | Änderung × 1,5 |
| 3 Siege in Folge (einmal je Serie) | Peak + 0,12 |
| 3 Niederlagen in Folge (einmal je Serie) | Crashout − 0,2 |
| Titel (Split, Turnier) | + 0,25, Finalist + 0,125 |
| Frühes Aus (erste Playoff-Runde bzw. erste Turnierstufe) | − 0,15 |

Gegen Endlosspiralen: Änderungen werden kleiner, je näher die Moral an ±1 liegt; jede Woche gehen 8 % zur Mitte zurück; die Spanne ist hart begrenzt. Hohe Chemistry dämpft Verluste (× (1 − 0,4 × Chemistry/100)). Traits wirken mit: Ein Shotcaller im Team dämpft Moral-Verluste um 20 % (Baustein moral\_team), Tilt-Proof halbiert den eigenen Anteil negativer Moral (Baustein niederlage\_form), Perfektionist verliert nach einer verlorenen Serie zusätzlich 3 Form.

**Reset:** In der Offseason geht die Moral auf 0 und die Form auf 71.

**Wirkung außerhalb des Matches:** Training nutzt den Formfaktor B × (1 + (Form − 71)/60), jetzt mit der relativen Form. Der Markt bewertet den echten OVR; die Ø-Form zählt nur mit 20 % in die Saisonleistung (siehe Markt, Verträge und Transfers).

**Siegchance:** Die Saisonform ist im Mittel 0 und bringt zusätzliche Streuung auf Teamebene. Sie hebt die Siegchance des Favoriten nicht; das Ziel 65 % bei 5 OVR Abstand (siehe Match-Simulation, Kalibrierung) wird über die Zufallsstreuung im Match eingestellt.

### 6.2 Chemistry

Chemistry wird pro Spielerpaar gespeichert. Fünf Spieler ergeben zehn Paare. Die Duos Jungle–Mid und ADC–Support zählen doppelt, weil sie im Spiel am meisten zusammen machen.

```latex
Chem_{Team} = \frac{\sum_{Paare} g_p \cdot Chem_p}{\sum_{Paare} g_p}, \quad g_p = 2 \text{ für Duos, sonst } 1
```

Neue Paare starten bei 20, Paare mit gemeinsamer Vergangenheit bei 40.

**Wöchentliches Wachstum (Teamwert, kalibriert):** Für jedes der zehn Paare wird ein Beitrag berechnet, der Mittelwert wächst umso langsamer, je höher die Chemistry schon ist:

```latex
\Delta Chem = 1{,}2 \cdot \frac{1}{10} \sum_{Paare} \left(0{,}5 + \frac{CHA_1 + CHA_2}{200}\right) \cdot L \cdot \left(0{,}8 + 0{,}4 \cdot \frac{MAN}{100}\right) \cdot f_{Traits} \;\cdot\; \left(1 - \frac{Chem}{110}\right)
```

- CHA₁ und CHA₂ sind das Charisma der beiden Spieler.
- L ist der Sprachfaktor: L = 0,5 + 0,5 × min(K₁, K₂)/100. Sprechen beide eine gemeinsame Sprache, ist L = 1 (siehe Sprache).
- MAN ist das Man-Management des Coaches.
- f\_Traits: Teamplayer ×1,3, Lone Wolf ×0,5, Arrogant ×0,8 je beteiligtem Spieler.
- Ziel (noch nicht gebaut): S als Scrim-Faktor aus dem Wochenplan, viele Scrims 1,3, normal 1,0, Pause 0,5.

**Nach jeder Serie:** Der Sieger bekommt +1. Der Verlierer verliert

```latex
2 \cdot \left(1 - 0{,}4 \cdot \frac{MAN}{100}\right) \cdot \left(1{,}3 \text{ ab 3 Niederlagen in Folge, sonst } 1\right) \cdot \min\left(1,\ \frac{Chem}{50}\right)
```

mit einem Boden von 15. Unter 50 bröckelt sie also langsamer.

Chemistry sinkt außerdem durch Konflikte (−5 bis −15 pro Ereignis) und durch negative Traits. Bei durchschnittlichem Charisma und Coach wächst ein Team bei Chemistry 20 um etwa 1,2 pro Woche, bei 60 nur noch um etwa 0,65. Ein komplett neues Line-up braucht also lange, um zusammenzuwachsen. Das ist das Gegengewicht zum Superteam-Kauf.

Im Match wirkt Chemistry auf Teamwork:

```latex
TEA_{eff} = TEA \cdot \left(0{,}80 + 0{,}40 \cdot \frac{Chem_{Team}}{100}\right) \cdot \left(0{,}80 + 0{,}20 \cdot \frac{K}{100}\right)
```

Bei Chemistry 0 kommen also nur 80 % des Teamworks an, bei 50 sind es 100 %. Ein Spieler ohne Teamsprache (K = 10) verliert zusätzlich 18 %.

**Abnehmender Nutzen (Entscheidung 12.12.2026, V8b):** Oberhalb von Chemistry 70 wirkt jeder weitere Punkt nur noch halb so stark (`chem_knie` 70 und `chem_oben_faktor` 0,5 in generator.csv). Chem_Team in der Formel ist also bis 70 die echte Chemistry, darüber 70 + 0,5 × (Chemistry − 70). Bei 100 kommen damit 114 % statt 120 % des Teamworks an. Gemessen (40 gleich starke Paare, Bo1): Chemistry 100 gegen 50 war vorher etwa 3,7 OVR wert, jetzt etwa 2,7 OVR (70 gegen 50 unverändert etwa 1,5, 85 gegen 50 etwa 2,2). Grund: Meister hatten im Schnitt Chemistry 85 gegen 49 im Liga-Schnitt, und eingespielte Teams sollen im Vorteil sein, ohne dass volle Chemistry Titelserien trägt.

**Offseason-Abbau (Entscheidung 12.12.2026, V8b):** In Offseason-Woche 1 geht jede Team-Chemistry um 25 % des Abstands Richtung 50 zurück (`chem_offseason_abbau` 0,25 in market.csv; aus 100 wird 87,5, aus 30 wird 35), zusätzlich zum Abzug für neue Starter in Woche 6. So muss auch ein unveränderter Kader seine Chemistry in jeder Saison wieder ein Stück aufbauen.

### 6.3 Zufriedenheit und Stimmung (Moral v1)

**Entscheidung 13.12.2026 (V9d):** Statt einer festen Regel „Meister geben Spieler ab“ bekommt jeder Spieler eine Moral in zwei Ebenen. Alle Gewichte, Schwellen und Zeiten stehen in `data/default/morale.csv`, die Rechnung in `scripts/sim/morale_rules.gd`.

**Stimmung (kurzfristig):** Sie ergibt sich aus der Team-Moral (Siege und Niederlagen, klingt nach einigen Wochen von selbst ab), der eigenen Form und dem Bankplatz. Sie wird in der Akte als kleines Symbol gezeigt (▲ gut gelaunt, ● ausgeglichen, ▼ schlecht gelaunt). In v1 ist sie nur Anzeige: Sie verändert weder die Form noch die Zufriedenheit und löst nie einen Wechselwunsch aus. Ihre Wirkung auf das Spiel läuft weiter über die Saisonform (6.1).

**Zufriedenheit 0–100 (langfristig):** Alle 4 Wochen (`update_wochen`) bewegt sie sich um 35 % des Abstands auf einen Zielwert zu (`anpassung`, Trägheit). Neue Spieler und Spieler nach einem Wechsel starten bei 65. Der Zielwert ist 60 (`basis`) plus die Summe von fünf benannten Teilen:

| Teil | Spanne | Rechnung (Werte aus morale.csv) |
| --- | --- | --- |
| Rolle und Spielzeit (stärkster Teil) | −40 bis +8 | Anteil der Spiele des Teams, die der Spieler bestritten hat. Ab 80 % +8, darunter linear bis zum Abzug bei 0 %. Der Abzug hängt am Anspruch: −16 für einen Spieler ohne Anspruch, −40 bei vollem Anspruch. Vor 6 Spielen zählt der Status (Starter voll, Ersatz 25 %) |
| Gehalt | −20 bis +5 | Gehalt gegen die aktuelle Forderung in der Region des Teams. Unter 85 % je Prozentpunkt −0,6; über 100 % je Prozentpunkt +0,3 |
| Erfolg gegen Anspruch | −20 bis +10 | Platz in den letzten 3 Splits der Liga (1. Platz = 1, letzter = 0) minus Anspruch, × 25 |
| Team-Chemistry | −8 bis +8 | (Chemistry − 50) / 50 × 8 |
| Heimat und Sprache | bis −14 | Import: −8, in 3 Jahren in der Region abgebaut. Spricht er die Teamsprache nicht: bis −6, weniger mit gutem Englisch |

Der **Anspruch** (0–1) kommt zu 60 % aus dem OVR (65 → 0, 90 → 1) und zu 40 % aus der Reputation; Spieler bis 19 Jahre haben den halben Anspruch. Ein Star will also spielen und gewinnen, ein Rookie ist mit wenig zufrieden.

**Wechselwunsch:** Liegt die Zufriedenheit 2 Updates in Folge unter 35, will der Spieler weg. Der Grund ist der Teil mit dem größten Abzug. Der Wunsch endet ab 45 oder mit dem Wechsel. Wirkung: Bei der Verlängerung zählt sein Nutzen U für das eigene Team 0,15 weniger, und bei Angeboten anderer Teams sinkt seine Wechselhürde um 0,1. Außerdem gilt er für Ablöse-Angebote als wechselwillig (12.10).

**Schutzregeln:** Wirkung nur in eine Richtung, Chemistry → Zufriedenheit; die Zufriedenheit wirkt nicht auf die Chemistry zurück. Der Erfolgsteil bleibt auch mit Traits zwischen −20 und +10. Eine Niederlagenserie allein kann den Zielwert also nicht unter 40 drücken und keinen Wechselwunsch auslösen; die Debug-Prüfung prüft das für jeden Trait.

**Traits (Bausteine `zufriedenheit` und `zufriedenheit_traegheit`, 4.1):**

| Trait | Wirkung |
| --- | --- |
| Arrogant | Rolle × 1,5, Gehalt × 1,3: verträgt Bank und schlechtes Gehalt am wenigsten |
| Egoist | Rolle × 1,3, Chemistry × 0,5 |
| Teamplayer | Chemistry × 1,5, Trägheit × 0,7 (bleibt länger zufrieden) |
| Lone Wolf | Chemistry × 0 |
| Hot-Headed | Trägheit × 1,5 (schwankt schneller) |
| Tilt-Proof | Erfolg × 0,7 |
| Perfektionist | Erfolg × 1,3 |
| Mentor | Rolle × 0,7, Trägheit × 0,7 |
| Sprachtalent | Heimat und Sprache × 0,5 |

**Anzeige:** Die Akte zeigt die Zufriedenheit mit einem Tooltip, der jeden Teil in Worten und als Zahl aufschlüsselt (z. B. „[−18] Rolle und Spielzeit: spielt 12 % der Spiele“), dazu die Stimmung und den Wechselwunsch mit Hauptgrund. Die Kaderliste hat die Spalte Zufriedenheit. Lexikon: „Zufriedenheit“, „Stimmung“, „Wechselwunsch“.

**Versprechen (Entscheidung 19.12.2026, GM-Plan F5; gebaut als Regel, angewendet ab GM3):** Im GM-Modus gibt es Versprechen für Spielzeit, eine Gehaltserhöhung bei der Verlängerung und einen Wechsel im nächsten Fenster. Ein Bruch kostet 25 Zufriedenheit, löst sofort einen Wechselwunsch aus, und der Spieler nimmt ein Jahr lang keine neuen Versprechen an (morale.csv). Traits verändern das:

| Trait | Bei einem gebrochenen Versprechen |
| --- | --- |
| Loyal | Abzug × 0,5, kein sofortiger Wechselwunsch, Sperre ½ Jahr; außerdem Wechselwunsch erst nach 3 statt 2 Updates unter der Schwelle |
| Teamplayer | Abzug × 0,6, kein sofortiger Wechselwunsch |
| Mentor | Abzug × 0,7 |
| Tilt-Proof | Abzug × 0,8 |
| Hot-Headed | Abzug × 1,2 |
| Egoist | Abzug × 1,3 |
| Arrogant | Abzug × 1,5, Sperre 2 Jahre |

Loyal ist ein neuer, seltener Trait (Gewicht 2 im Rookie-Generator, etwa jeder 20. Rookie). Weil der Abzug den Wert sofort senkt, gilt der Vorschlag „Hot-Headed fällt sofort statt über die Trägheit“ für alle; Hot-Headed hat nur den höheren Abzug.

**Später:** MVP-Auszeichnungen in der Stimmung, eine leichte Wirkung der Stimmung auf die Form, und die bisherige Unzufriedenheit im Markt (Bank und Gehalt, 12.9) in die Zufriedenheit überführen.

## 7. Konflikte

Konflikte sind einfache Ereignisse mit Typ, Schwere und Beteiligten. Sie verändern Chemistry, Form und Mental. Schwere Konflikte können dazu führen, dass ein Spieler auf die Bank muss oder das Team verlassen will.

### 7.1 Typen

| Typ | Typischer Auslöser |
| --- | --- |
| Spielzeit | Spieler sitzt auf der Bank oder teilt sich die Rolle |
| Shotcalling | Zwei Spieler beanspruchen die Calls, oder Calls werden ignoriert |
| Öffentliche Kritik | Interview oder Stream mit Kritik an Mitspieler oder Coach |
| Disziplin | Verspätung, schwache Scrims, Burnout |
| Vertrag | Gehalt, Vertragsverlängerung, abgelehntes Wechselangebot |
| Persönlich | Privater Streit zwischen zwei Spielern, auch außerhalb des Spiels |

### 7.2 Entstehung

Jede Woche hat jedes Spielerpaar eine Konfliktchance:

```latex
p_{Konflikt} = 0{,}01 \cdot M_{Traits} \cdot M_{Lage} \cdot \left(1{,}3 - 0{,}6 \cdot \frac{MAN}{100}\right)
```

- M\_Traits: Hot-Headed ×2, Arrogant ×1,5, Egoist ×1,5, Teamplayer ×0,5. Alle beteiligten Traits werden multipliziert.
- M\_Lage: Niederlagenserie ×(1 + Niederlagen/3), Burnout ≥ 70 ×2, Bankplatz ×1,5, laufender Vertragsstreit ×1,5.
- MAN ist das Man-Management des Coaches. Mit MAN 100 sinkt die Chance auf 70 %, mit MAN 0 steigt sie auf 130 %.

### 7.3 Schwere und Folgen

| Schwere | Chance | Folgen | Dauer ohne Eingreifen |
| --- | --- | --- | --- |
| Leicht | 60 % | Chemistry des Paares −5 | 1–2 Wochen |
| Mittel | 30 % | Chemistry des Paares −10, Team-Chemistry −3, Form beider −5 | 2–4 Wochen |
| Schwer | 10 % | Chemistry des Paares −20, Form beider −10, MEN −5 solange offen. Spielen beide zusammen, sinkt ihr TEA\_eff um 10 %. Nach 2 Wochen ohne Lösung will einer der beiden wechseln | bleibt offen |

### 7.4 Reaktionen

Der GM (oder im Career-Modus du als Beteiligter) reagiert mit einer von vier Optionen:

1. **Gespräch:** Lösungschance 30 % + MAN/2 % pro Woche. Kein Nachteil.
2. **Strafe:** Löst Disziplin-Konflikte sofort. Der bestrafte Spieler verliert 5 Form und mit 20 % Chance Chemistry zum Coach.
3. **Bank:** Einer der beiden setzt aus. Der Konflikt wirkt nicht mehr im Match, löst aber einen Spielzeit-Konflikt aus, wenn die Bank länger als 3 Wochen dauert.
4. **Ignorieren:** Der Konflikt läuft weiter. Leichte Konflikte verschwinden so oft von selbst, schwere werden schlimmer.

Will ein Spieler wechseln, sinkt seine Form um weitere 5 pro Woche, bis er verkauft wird oder ein Gespräch mit Erfolgsbedingung (MAN ≥ 60 oder hohe Chemistry mit dem Coach) ihn umstimmt.

## 8. Match-Simulation

Ein Spiel läuft in vier Phasen. Jede Phase nutzt andere Werte und gibt einen Vorsprung an die nächste weiter. Mental und Form wirken in jeder Phase. Die Zielvorgabe: Bei 5 Punkten OVR-Unterschied gewinnt der Favorit etwa 65 % der Spiele.

Ablauf: Draft → Laning (0–14) → Midgame (14–25) → Teamfight-Schleife, bis ein Team 4 Base-Druck hat.

Draft, Laning und Midgame laufen je einmal. Danach wiederholen sich Teamfights, bis ein Team 4 Base-Druck erreicht.

In allen Formeln ist σ die logistische Funktion:

```latex
\sigma(x) = \frac{1}{1 + e^{-x}}
```

### 8.1 Tagesform und effektive Werte

Vor jedem Spiel würfelt jeder Spieler eine Tagesform d. Wie stark sie schwankt, hängt an Mental:

```latex
d \sim \mathcal{N}(0,\ \sigma_d), \quad \sigma_d = 8 \cdot \left(1{,}5 - \frac{MEN}{100}\right)
```

MEN 100 ergibt eine Schwankung von 4, MEN 50 von 8, MEN 0 von 12. Hot-Headed multipliziert σ\_d mit 1,5, Clutch Player in Drucksituationen mit 0,5. Für jeden Leistungswert gilt dann im Spiel:

```latex
s_{eff} = s \cdot ChampMod + MetaMod + FormMod + d + Trait\text{-}Boni
```

In der Welt ist FormMod der Saisonform-Zuschlag SF (siehe Teamwerte, Form und Saisonform). Teamwork wird zusätzlich mit dem Chemistry-Faktor multipliziert (siehe Teamwerte).

### 8.2 Phase 1: Draft

Beide Teams bannen 5 und picken 5 Champions im Turnier-Modus. Die KI pickt nach dieser Bewertung:

```latex
PickWert = Mastery_{Spieler} + MetaTier + Synergie + Counter
```

- Es gibt sieben Archetypen: Engage, Poke, Pick, Split, Scaling, Control und Teamfight.
- Ein Champion kann mehrere Archetypen erfüllen, jeweils mit einem Gewicht von 1 bis 3. Beispiel: Orianna ist Control 3, Teamfight 3, Scaling 2.
- Die Identität einer Komposition ist der Archetyp mit der höchsten Gewichtssumme über alle fünf Champions. Ein Champion zählt also je nach Team zu einer anderen Comp.
- Der Comp-Score (0 bis +5) wächst mit dem Abstand der stärksten Summe zur zweitstärksten. Eine klare Identität ist stärker als eine gemischte.
- Eine 7×7-Matrix der Archetypen gibt ±3 gegen die gegnerische Komposition. Beispiel: Engage schlägt Poke, Poke schlägt Scaling.
- Jeder Archetyp hat eine Zeitkurve, die den Comp-Score je nach Spielphase verändert (siehe Phase 4).
- Mit Wahrscheinlichkeit p aus dem DRA-Wert des Coaches wählt die KI den besten Counter, sonst den bequemsten Pick.

### 8.3 Phase 2: Laning (Minute 0–14)

Jede Lane hat einen Laning-Wert. Bot ist ein Duo:

```latex
L = 0{,}6 \cdot LAN_{eff} + 0{,}4 \cdot MEC_{eff}, \qquad L_{Bot} = 0{,}6 \cdot L_{ADC} + 0{,}4 \cdot L_{Sup}
```

**Jungle-Plan:** Vor dem Spiel legt der Coach oder der Spieler fest, für welche Lane der Jungler spielt: Top, Mid, Bot oder Objectives. Die KI wählt nach Comp und Lane-Matchups, zum Beispiel die stärkste Carry-Lane oder die schwächste Lane zum Absichern.

Der Jungler hat den Wert J = 0,6 × MAC + 0,4 × MEC. Seine Jungle Proximity gibt einen Bonus P auf den Laning-Wert:

```latex
P_{Fokus} = 0{,}10 \cdot J, \qquad P_{andere} = \frac{P_{Fokus}}{4}
```

Ein Jungler mit J 80 gibt seiner Fokus-Lane also +8 L und den anderen Lanes je +2. Spielen beide Jungler für dieselbe Lane, heben sich die Boni größtenteils auf. Beim Plan Objectives gibt es keinen Lane-Bonus, dafür +0,05 × J auf Macro bei den ersten zwei Drachen und dem Wächter.

Die Gold-Differenz nach 14 Minuten:

```latex
\Delta Gold_{14} = \sum_{Lanes} 60 \cdot \left((L_A + P_A) - (L_B + P_B)\right) + 50 \cdot (J_A - J_B) + Events
```

Events sind First Blood, Solo-Kills und Ganks. Pro Lane gibt es im Schnitt 1,5 Kill-Ereignisse. Wer sie gewinnt, entscheidet σ((L\_A − L\_B)/10). Ein Kill bringt 400 Gold (kalibriert). Kills in der Fokus-Lane des Junglers gehen zu 20 % an ihn. Traits verschieben den Anteil: Invader +8, Early-Game-Spezialist +5, Laner mit Teamplayer +5, Laner mit Lane Bully −8, Carry −5, Egoist −8 Prozentpunkte, insgesamt zwischen 5 und 45 %.

### 8.4 Phase 3: Midgame (Minute 14–25)

Der Macro-Wert des Teams ist ein gewichteter Schnitt. Jungle zählt 1,5-fach, Support 1,25-fach, alle anderen einfach:

```latex
M = \frac{\sum g_r \cdot MAC_{eff,r}}{\sum g_r} + Shotcaller + \frac{TAC - 50}{10}
```

Um jedes Objective (Drachen, Wächter, Türme) wird einzeln gewürfelt. Ein Gold-Vorsprung hilft, Macro hilft mehr:

```latex
P_A(Objective) = \sigma\!\left(\frac{M_A - M_B}{10} + \frac{\Delta Gold}{3000} + \frac{\Delta Comp(t)}{10}\right)
```

Goldwerte: Turm 550, Drache 300 plus Buff-Stack, Wächter 600.

### 8.5 Phase 4: Teamfights (ab Minute 25)

Jetzt läuft eine Serie von Teamfights. Der Abstand zwischen zwei Fights ist zufällig 1,2 bis 3 Minuten (im Schnitt 2,1). Die Fight-Stärke eines Teams:

```latex
F = \sum_{5\ Spieler} \left(0{,}5 \cdot MEC_{eff} + 0{,}3 \cdot TEA_{eff} + 0{,}2 \cdot MAC_{eff}\right) + Comp(t) + 2 \cdot \frac{\Delta Gold}{1000}
```

```latex
P_A(Fight) = \sigma\!\left(\frac{F_A - F_B}{15}\right)
```

**Comp-Kurve:** Comp(t) ist der Comp-Score plus ein Zeitbonus des Archetyps. So entscheidet die Komposition mit darüber, ob ein Comeback möglich ist: Eine Scaling- oder Teamfight-Comp kann einen frühen Rückstand im Late Game drehen, eine Pick-Comp muss früh gewinnen.

| Archetyp | Minute 14–25 | Minute 25–35 | ab Minute 35 |
| --- | --- | --- | --- |
| Pick | +3 | +1 | −1 |
| Poke | +2 | +2 | 0 |
| Engage | +1 | +3 | +2 |
| Split | +1 | +2 | +3 |
| Control | 0 | +2 | +3 |
| Teamfight | −1 | +3 | +4 |
| Scaling | −3 | +1 | +6 |

Im Midgame fließt die Differenz ΔComp(t) auch in die Objective-Chance ein.

- **Gold:** Der Sieger eines Fights bekommt 800 bis 1500 Gold.
- **Shutdown:** Gewinnt das zurückliegende Team, bekommt es zusätzlich 15 % der aktuellen Gold-Differenz. Das ist der natürliche Comeback-Mechanismus.
- **Throw:** Liegt ein Team mehr als 5000 Gold vorn, verliert es den Fight mit der Chance 0,10 × (1 − MEN⌀/100) automatisch. Bei MEN⌀ 80 sind das 2 %, bei 50 schon 5 %.
- **Base-Druck:** Jeder gewonnene Fight gibt +1 Druck, mit Titan +2, mit Drachenmutter +3. Jeder gewonnene Fight senkt den gegnerischen Druck um 1. Bei 4 fällt die Base.
- **Zeitlimit:** Ab Minute 45 entscheidet der nächste Fight um die Drachenmutter das Spiel.

### 8.6 Spielbewertung und Ausgabe

Jeder Spieler bekommt eine Bewertung G von 0 bis 100. Sie setzt sich aus Ergebnis, Duell mit dem Gegenspieler derselben Rolle und KDA zusammen.

**KDA:** Kills, Tode und Assists entstehen aus den Events. Lane-Kills gehen an den Gewinner des Duells. In jedem Teamfight erzielt das Siegerteam im Schnitt 3,4 Kills (Poisson, mindestens 1, höchstens 5), das Verliererteam etwa ein Drittel davon (Poisson mit 3,4/3, höchstens 4). Wer den Kill macht, ist nach MEC\_eff² gewichtet. Die anderen Spieler des Teams bekommen mit der Chance TEA/100 einen Assist. Tode treffen eher Spieler mit niedrigem MEN. **Tode (Entscheidung 02.01.2027):** In einem Teamfight fällt jeder Spieler höchstens einmal. Im Laning liegen zwischen zwei Toden desselben Spielers mindestens 60 Sekunden.

```latex
KDA = \frac{K + A}{\max(1,\ D)}
```

W ist +1 bei Sieg und −1 bei Niederlage. Das Ergebnis zählt damit ±5, die KDA bis ±8:

```latex
G = \mathrm{clamp}\!\left(60 + 5W + 0{,}4 \cdot (OVR_{eff} - OVR_{eff,Gegner}) + 2 \cdot \mathrm{clamp}(KDA - KDA_{Rolle},\ -4,\ 4) + d,\ 0,\ 100\right)
```

KDA\_Rolle ist die typische KDA der Rolle (kalibriert, siehe „Gold und Kills“): Top und Mid 4,5, ADC 5, Support 5,5, Jungle 6. So werden Jungler und Supports mit ihren vielen Assists nicht automatisch MVP.

**Notenstauchung:** Die angezeigte Bewertung wird nach oben gestaucht. Der Boden steigt, die Spitze bleibt:

```latex
G_{Anzeige} = \mathrm{round}\left(100 - (100 - G) \cdot 0{,}7\right)
```

Damit liegen Sieger im Schnitt bei rund 77 und Verlierer bei rund 65. Form, Saisonschnitt und MVP nutzen die gestauchte Bewertung.

MVP ist der Spieler mit dem höchsten G im Siegerteam. Ausgegeben werden ein Gold-Graph pro Minute, ein Event-Log, K/D/A pro Spieler, die Objectives und die Bewertungen. KDA und Bewertung werden über die Saison gesammelt und fließen in Auszeichnungen und den Marktwert ein.

**Match-Darstellung (Entscheidung 01.01.2027):** Ein Match soll sich wie eine Übertragung ansehen lassen (davor, live, danach). Die Darstellung spielt ein vorher berechnetes Match ab und ändert nie das Ergebnis. Ereignisse werden mit Ort gespeichert, damit eine spätere Karte dieselben Daten abspielen kann. Sounds nur aus freien Quellen (CC0), Lizenzen dokumentiert. Plan: `docs/PLAN_MATCH.md`.

**Entscheidungen dazu (02.01.2027):** Eine Map dauert bei 1x rund 3–4 Minuten, die Highlights 60–90 Sekunden, mit 45–60 Kommentarzeilen von zwei Sprechern (Kommentator und Experte). Noten erscheinen überall als 1–10 mit einer Nachkommastelle, intern bleibt 0–100. Bei eigenen Spielen ist „Live“ vorausgewählt, „Nur Ergebnis“ steht daneben. Die Siegchance wird vor dem Match auf 5 % gerundet gezeigt, während des Matches nicht. Gefallene Türme leitet die Anzeige aus dem Base-Druck ab. Eigene Spiele und Liga-Finals bleiben dauerhaft gespeichert. Eingriffe zwischen den Maps kommen später.

### 8.7 Kalibrierung

Die Konstanten (60, 50, 10, 15, 3000) sind Startwerte. Sie werden mit 10.000 simulierten Spielen eingestellt, bis diese Ziele stimmen:

| OVR-Differenz der Teams | Siegchance Favorit (Bo1, Grundziel) | Bo5 daraus abgeleitet |
| --- | --- | --- |
| 0 | 50 % | 50 % |
| 3 | ca. 58 % | ca. 65 % |
| 5 | ca. 65 % | ca. 77 % |
| 10 | ca. 80 % | ca. 94 % |
| 15 | ca. 90 % | ca. 99 % |

**Bo1 ist das Grundziel, Bo5 abgeleitet (Entscheidung 12.12.2026):** Eingestellt wird nur auf die Bo1-Werte. Die Bo5-Werte sind keine eigenen Ziele, sondern folgen aus ihnen, wenn die Spiele einer Serie unabhängig sind: Bo5-Chance = p³ × (1 + 3q + 6q²) mit p = Bo1-Chance, q = 1 − p. Das ergibt 64,7 / 76,5 / 94,2 / 99,1 %, also genau die bisherigen Bo5-Werte. Gemessen über viele Paare liegt Bo5 etwas darüber, weil die Paare eines Abstands unterschiedlich stark sind und eine Serie kleine Vorteile verstärkt (mehr als sie kleine Nachteile ausgleicht).

**Kalibrierungsgrundlage (Entscheidung 12.12.2026):** Die Engine wird an den Tier-1-Teams der Standarddatenbank ohne Saisonform eingestellt (über viele Paare je Abstand, nicht an einem einzelnen Paar). In der Welt sind Favoriten stärker, weil Chemistry im Laufe des Jahres wächst und die Saisonform mit der Teamstärke zusammenhängt (wer gewinnt, hat meist auch gute Form und Moral). Gemessen im Split 3 der Welt sind das 2–5 Punkte mehr Bo1-Siegchance für den Favoriten; das ist gewollt.

**Kalibrierung 12.12.2026:** Teiler Fight-Stärke (`fightDiv`) von 80 auf 90. Getestet wurden auch sigmaBase (wirkt kaum), fightGold und shutdown (ändern die Form der Kurve kaum); Messwerte im Prototyp-Stand (Match-Kalibrierung).

Dazu kommen Ziele für die Spieldauer (Schnitt 30–34 Minuten) und für Comebacks (etwa 20 % der Spiele gewinnt das Team, das bei Minute 14 hinten lag).

**Erste Kalibrierung im [Simulator](https://claude.ai/artifact/XvmGdYHrTw5KKyvjQdMkFw) (15.11.2026):** Mit den Startwerten war die Simulation viel zu deterministisch: Bei 5 OVR Differenz gewann der Favorit 82 % statt 65 %. Diese Werte treffen die Ziele jetzt auf etwa 2 Prozentpunkte genau:

| Konstante | Startwert | Kalibriert |
| --- | --- | --- |
| Lane-Gold je Punkt Laning-Differenz | 60 | 50 |
| Gold je Punkt Jungle-Differenz | 50 | 25 |
| Gold pro Kill | 300 | 400 |
| Kill-Events pro Lane bis Minute 14 | 1,5 | 2,5 |
| Teiler Macro-Differenz bei Objectives | 10 | 50 |
| Teiler Golddifferenz bei Objectives | 3000 | 3500 |
| Teiler Fight-Stärke | 15 | 80 (seit 12.12.2026: 90) |
| Fight-Bonus je 1000 Gold | 2 | 3 |
| Shutdown-Anteil | 0,15 | 0,35 |
| Anteil Lane-Kills für den Jungler | 0,3 | 0,2 |

Ergebnis: 61 / 68 / 78 / 89 % Siegchance bei 3 / 5 / 10 / 15 OVR Differenz, Spieldauer 34 Minuten. Nach dem Trait-Abgleich (27.11.2026) unverändert: Über alle 170 Tier-1-Paare mit 4,5 bis 5,5 OVR Abstand gewinnt der Favorit 68,1 % (vorher 67,8 %), über 104 Paare mit höchstens 0,5 Abstand 50,7 % (je 200 Spiele pro Paar). Gold entscheidet Teamfights weniger, Shutdowns wiegen mehr. Dadurch sind Comebacks zwischen gleich starken Teams so häufig wie gewünscht:

| Rückstand nach Minute 14 | Comeback-Ziel | Simuliert |
| --- | --- | --- |
| 0–1000 | – | 47 % |
| 2000–3000 | – | 38 % |
| 4000–5000 | 30 % | 31 % |
| 5000–6000 | 25 % | 22 % |
| 6000–7000 | 20 % | 22 % (wenige Spiele) |

Zwischen ungleich starken Teams sind Comebacks seltener, weil der Rückstand dann meist vom schwächeren Team kommt.

**Gold und Kills (15.11.2026):** Der Simulator führt jetzt Gold pro Spieler. Grundeinkommen pro Minute: Top 320, Jungle 290, Mid 340, ADC 360, Support 210, dazu 500 Startgold. Lane-Vorsprung geht als Farm an die Laner (Bot 70/30 auf ADC und Support), Kill-Gold zu 70 % an den Killer und zu 30 % an die Assists, Objectives und Teamfight-Gold zu gleichen Teilen ans Team. Vorher gab es nur 23 Kills pro Spiel, die KEL lag 2025 bei rund 30 ([gol.gg](https://gol.gg/tournament/tournament-stats/LCK%202025%20Rounds%203-5/)). Mit durchschnittlich 3,4 Kills des Siegers pro Teamfight, etwa einem Drittel davon für den Verlierer und Scharmützeln bei 60 % der Objectives sind es jetzt 30 Kills pro Spiel. Ein Team holt dabei etwa 2000 Gold pro Minute. Die typische KDA pro Rolle ist dadurch leicht gestiegen: Top und Mid 4,5, ADC 5, Support 5,5, Jungle 6.

**Match-Darstellung:** zuerst Gold-Graph und Event-Log, später eine einfache 2D-Minimap.

## 9. Training und Entwicklung

Junge Spieler wachsen schnell über Mechanics, Veteranen verlieren Mechanics und gewinnen Macro und Mental. So entsteht ein Kader-Kreislauf, der ohne feste Skripte funktioniert.

### 9.1 Training

Jeder Spieler hat pro Woche einen Trainingsfokus auf einen Wert. Der Fokuswert steigt um:

```latex
\Delta s = 0{,}3 \cdot A(Alter) \cdot m_{dev} \cdot B \cdot \max\!\left(0,\ \frac{POT - OVR}{20}\right)
```

Die anderen vier Leistungswerte steigen um 30 % davon. B sammelt die Boni: Mentor im Team +15 %, Grinder +10 %, Talent-Schmied-Coach +20 %. Nahe am Potential bremst das Wachstum von selbst.

| Alter | A (Trainingsfaktor) | Veränderung pro Saison ohne Training |
| --- | --- | --- |
| 16–19 | 1,3 | keine |
| 20–22 | 1,0 | keine |
| 23–25 | 0,6 | keine |
| 26–27 | 0,2 | MAC, TEA und MEN +0,5 |
| 28–30 | 0,15 | MEC −1 bis −2, LAN −0,3 bis −0,8, MAC, TEA und MEN +0,5 bis +1 |
| 31+ | 0,1 | MEC −2 bis −3,5, LAN −0,8 bis −1,5, MAC, TEA und MEN +0,5 |

**Alterung (Stand 20.11.2026):** Ende 20 ist für die meisten Spieler die Grenze. Zuerst sinkt Mechanics, Laning folgt ab 28 schwächer. Macro, Teamwork und Mental wachsen mit Reife weiter, aber nie über das Potential. So bleibt ein Old Man's Game möglich: Ein 32-jähriger Support oder Mid mit MAC 95 und MEN 92 kann trotz MEC 70 Weltklasse sein. Mit dem Trait Langlebig setzt die Alterung 3 Jahre später ein und kostet nur halb so viel.

**Potential als weiche Obergrenze (Entscheidung 01.01.2027):** Liegt der OVR eines Spielers über seinem Potential, zählen Gewinne der Wochenentwicklung (Training und Zufall) nur noch zu 20 %, ab 3 Punkten über dem Potential gar nicht mehr. Verluste und Alterung bleiben unverändert. Gilt in allen Regionen und in beiden Stufen der Einstellung „Regionale Entwicklung“ (9.4). Grund: Die zufällige Wochenschwankung kannte das Potential nicht, rund 30 % der Starter in Topteams lagen darüber.

**Wochenplan des Teams:** Scrims (Chemistry ×1,3), Solo Queue (Fokus MEC/LAN), VOD-Review (Fokus MAC), Pause (Burnout sinkt, Chemistry ×0,5).

**Wochenfokus im GM-Modus (Entscheidung F7, umgesetzt 30.12.2026):** Der GM wählt einen Fokus für das ganze Team (die Wahl schaltet den Autopiloten Training automatisch aus, mit kurzem Hinweis; Entscheidung 01.01.2027); er gilt bis zur Änderung und wirkt in jeder Woche, in der das Team in einem Wettbewerb steht. Die Wirkung ist bewusst klein und noch ohne Burnout. Neu ist der neutrale Fokus „Ausgewogen“: So trainieren alle KI-Teams und das eigene Team mit Autopilot. Faktoren auf den wöchentlichen Zuwachs (`training.csv`):

| Fokus | Chemistry | MEC | LAN | MAC | TEA | MEN | Zusatz |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Ausgewogen | 1 | 1 | 1 | 1 | 1 | 1 | – |
| Scrims | 1,3 | 0,9 | 0,9 | 1 | 1,3 | 1 | – |
| Solo Queue | 0,9 | 1,25 | 1,25 | 0,9 | 0,8 | 1 | – |
| VOD-Review | 0,95 | 0,85 | 0,85 | 1,3 | 1,05 | 1,05 | – |
| Pause | 0,5 | 0,5 | 0,5 | 0,5 | 0,5 | 0,5 | Form unter der Mitte und schlechte Team-Moral holen 10 % des Abstands auf |

**Burnout (0–100):** Einstellung, standardmäßig an. Steigt pro Woche ohne Pause um 3 bis 5. Ab 70 gibt es −5 auf Form und mehr Konflikte. Grinder steigt 50 % schneller. Ältere Spieler brennen schneller aus: +10 % Burnout-Zuwachs pro Lebensjahr über 27 (Ironman und Langlebig halbieren den Zuschlag).

### 9.2 Trainingsmenge und Spielbonus

**Gleich viel Training in allen Regionen (Entscheidung 05.12.2026):** Teams trainieren das ganze Jahr. Ligen mit wenigen Teams haben aber weniger Spielwochen (eine einfache Runde mit 8 Teams hat 4 Spielwochen je Split, mit 14 Teams 7). Deshalb zählt jede Spielwoche wie Phasenwochen / Spielwochen des Splits. So trainiert jede Liga so viel, als würde in jeder der 29 Split-Wochen trainiert. Turnierwochen kommen für die Teilnehmer dazu.

**Spielbonus:** Jedes gespielte Pro-Spiel gibt dem Spieler auf dem Feld zusätzlich einen Entwicklungsbonus wie 0,1 Trainingswochen (Richtung Potential, mit Alter und Coach, ohne Form und Zufall). Playoff- und internationale Spiele zählen 1,5-fach. Ersatzspieler ohne Einsatz bekommen nur das Training. Dafür liegt das Basistraining bei 80 %. Bei rund 47 Spielen eines Stammspielers pro Jahr in der NAPL, 60 in KEL und EPL und 82 in der CEL gilt damit:

- Ein Starter einer mittleren Liga entwickelt sich insgesamt wie ohne Bonus (23,2 + 60 × 0,1 = 29 Trainingswochen).
- **Designziel:** Ein CEL-Starter entwickelt sich etwa 12 % schneller als ein NAPL-Starter. Im Lauf vom 05.12.2026 ist das noch nicht sichtbar (Entwicklung in Prozent des Abstands zum Potential: CEL 25,4 %, NAPL 26,5 %, PPC 29,1 %, Ersatzspieler 22,4 %); Prüfung in V8.
- Ein Ersatzspieler ohne Einsatz entwickelt sich etwa 20 % langsamer als ein Starter.

Ligen mit mehr Spielen, Stammspieler und Top-Teams (Playoffs, Turniere) haben so einen natürlichen Vorteil.

### 9.3 Reife durch Pro-Play

**Reife-Schub:** Spieler im Team bis 23 Jahre wachsen in der Offseason zusätzlich: alle fünf Werte um 5 % des Abstands zum Potential. Kalibriert auf: Ein Durchschnitts-Rookie (Potential 78, Start-OVR 64), durchgehend im Team, liegt mit 23 bis 24 etwa 1 bis 2 unter seinem Potential.

**Vereinslose:** Ohne Team gibt es kein Training und kaum Reife.

- **Bis 21 Jahre (SoloQ):** kein Wertverlust. Stattdessen wachsen Mechanics um 12 % und Laning um 6 % des Abstands zum Potential pro Jahr; Macro, Teamwork und Mental wachsen ohne Team nicht.
- **Ab 22 Jahren:** Wer in der Offseason schon mindestens ein Jahr ohne Vertrag ist, bekommt bei der Alterung nur 25 % der Zuwächse bei MAC, TEA und MEN und verliert je Jahr ohne Team: Teamwork −2,0 (kein Teamspiel), Macro −1,5 (keine Scrims), Mental −1,0 (keine Bühnenerfahrung), Mechanics und Laning je −0,3 (SoloQ hält sie fast stabil). Der Verlust wächst mit der Dauer: Jahr 1 einfach, Jahr 2 × 1,5, ab Jahr 3 doppelt. Wer erst in dieser Offseason vereinslos wurde, verliert nichts.

### 9.4 Nachwuchs und Potential

**Rookies:** Jede Region erzeugt pro Jahr neue 16- bis 17-jährige Talente: so viele, wie Spieler aus Kadern zurückgetreten sind, plus einen Ausgleich zum Ziel-Pool der Vereinslosen (Rookie-Regler seit V7c, 12.12.2026, siehe Rücktritte und Rookies; Rücktritte Vereinsloser machen keinen Platz frei und erzeugen seit V7b keinen Nachwuchs). Sie starten vereinslos in der SoloQ und bekommen ganz normal Angebote; Talentschmieden bevorzugen sie (siehe Transferfenster). Ohne Tier 2/3 wechseln sie auf Bankplätze von Tier-1-Teams, mit Tier 2/3 zuerst dorthin. Startwerte (Annahmen, Daten in generator.csv):

- Ziel-OVR 64 ± 5, mindestens 8 unter dem Potential; Charisma 55 ± 15; 1–2 Start-Traits passend zu den Werten (z. B. Shotcaller nur bei MAC ≥ 70 und CHA ≥ 60, Langlebig mit 5 % eigener Chance).
- **Potential:** Grundwert gleichverteilt 74–82 plus gleichverteilt ± 6 (realistisch 68–88, im Schnitt 78; Entscheidung 05.12.2026, vorher 72–80). Mit 1,5 % Chance ein Generationstalent mit Potential 88–99.
- Sprache und Englisch nach Herkunft, Gamertags nach den Mustern des Namenspools, nie doppelt.

**Startwelt (Entscheidung 05.12.2026):** Junge Spieler der Standarddatenbank bis 23 bekommen ihr Potential nach derselben Logik wie Rookies, bezogen auf ihren OVR: OVR + Abstand ± 2. Der Abstand ist 13 mit 17 Jahren, 1,5 weniger je Lebensjahr, mindestens 2 (ein 20-Jähriger mit OVR 76 hat also etwa 84,5). Nie höher als in players.csv; Generationstalente (1,5 %) behalten ihr Potential. Sonst würden die Startwelt-Talente (bis 20 Jahre Ø Potential 89) die Welt ein paar Jahre lang stark überhöhen und danach in den Ligen eine Lücke hinterlassen.

**Regionale Entwicklung (Entscheidung 01.01.2027):** Welt-Einstellung, nur beim Start änderbar, gilt für den GM-Modus und später für den Career-Modus.

- **Realistisch (Standard):** Potential und Nachwuchs unterscheiden sich je Region; Korea und China bleiben dauerhaft vorn (Ziel 85–90 % der World-Championship-Titel, EMEA 5–10 %, NA unter 5 %).
- **Gleich:** keine regionalen Unterschiede bei Potential, Nachwuchs und Entwicklung. Die Startstärke 2026 bleibt echt, der Westen und die kleineren Regionen können über die Jahre aufholen. Geld, Markt und Zahl der Talente bleiben je Region verschieden.
- **Kein Entwicklungsumfeld je Region:** „Gleich viel Training in allen Regionen“ (9.2) bleibt gültig, auch in der Wirkung. Ein eigener Entwicklungsfaktor je Region brachte in der Messung keinen Vorteil; er ist gebaut und steht überall auf 1.
- Werte für „realistisch“ (Entscheidung 01.01.2027, „A Mittelweg“, in `regions.csv`; Messung in 18.10), Zuschlag in Punkten:

| Region | Potential der Startspieler | Nachwuchs (Ziel-Overall und Potential) |
| --- | --- | --- |
| Korea, China | 0 | +3,5 |
| EMEA | −3,5 | −4 |
| Nordamerika | −7 | −8,5 |
| Brasilien und Lateinamerika, APAC | −2 | −7 |

**Später:** Sonderereignisse, die das Potential eines Spielers erhöhen (Durchbruch-Saison, Mentor, Wechsel in eine stärkere Liga).

## 10. Saison und Jahresablauf

Ein Spieljahr folgt dem echten Esport-Kalender 2026: drei Splits pro Region, nach Split 1 Season Opener, nach Split 2 Mid-Year Masters, nach Split 3 World Championship, danach die Offseason. Alle Ligen aller Stufen laufen parallel im selben Wochentakt. Jede Region spielt ihre Splits im eigenen Format. Die Formate liegen als Presets in den Daten.

| Phase | Zeitraum (ca.) | Wochen | Inhalt |
| --- | --- | --- | --- |
| Split 1 | Januar bis Anfang März | 8 | Regionale Cups (KEL Cup, EPL Versus, NAPL Lock-In, LBR Cup …) |
| Season Opener | März | 1 | 8 Teams: Sieger jeder Region, dazu KEL 2 und CEL 2 |
| Split 2 | Ende März bis Mitte Juni | 11 | Reguläre Saison und Playoffs, qualifiziert für die Mid-Year Masters |
| Mid-Year Masters | Ende Juni bis Mitte Juli | 2 | 11 Teams |
| Split 3 | Juli bis September | 10 | Reguläre Saison und Playoffs, qualifiziert für die World Championship |
| World Championship | Mitte Oktober bis Mitte November | 5 | 19 Teams |
| Offseason | Mitte November bis Dezember | 6 | Promotion-Turniere, Alterung, Verträge, Rücktritte, Rookies, Transferfenster |

Tier-2- und Tier-3-Ligen spielen in der Regel zwei Splits parallel zu Split 2 und 3. Ihre Auf- und Abstiegsspiele liegen in der Offseason.

### 10.1 Internationale Turniere

| Turnier | Teams | Format | Belohnung |
| --- | --- | --- | --- |
| Season Opener | 8: je 1 aus EPL, NAPL, LBR, PPC; je 2 aus KEL und CEL | Zwei Vierergruppen im Double Elimination (Bo5), dann K.-o. im Bo5 | Siegerregion: ihr Zweiter bei den Mid-Year Masters direkt in die Bracket Stage |
| Mid-Year Masters | 11: je 2 aus KEL, CEL, EPL, NAPL, PPC; 1 aus LBR | Play-In mit 4 Teams (Double Elimination, Bo5, 1 kommt weiter), Bracket Stage mit 8 Teams (Double Elimination, Bo5). Direkt in der Bracket Stage: alle Erstplatzierten und der Zweite der Season-Opener-Siegerregion | Sieger fährt fest zur World Championship; die Region des Zweiten bekommt einen zusätzlichen World-Championship-Platz |
| World Championship | 19: je 3 aus KEL, CEL, EPL, NAPL, PPC; 2 aus LBR; Mid-Year-Masters-Sieger; Zusatzplatz der Mid-Year-Masters-Zweitregion | Play-In mit 4 Teams (LBR 2, NAPL 3, EPL 3, PPC 3; Double Elimination, Bo5, 1 kommt weiter); Swiss Stage mit 16 Teams über 5 Runden (3 Siege weiter, 3 Niederlagen raus, Bo1 bis 2 Siege oder Niederlagen, dann Bo3, keine Duelle derselben Region); K.-o. mit 8 Teams im Bo5 | Weltmeister |

**Druck in Turnieren und K.-o.-Formaten:** Druck und Playoffs (Trait-Kontexte druck und playoffs) gelten in jeder Serie, deren Verlierer ausscheidet: K.-o.-Phase, Lower Bracket und Grand Final im Double Elimination, Swiss-Serien, in denen ein Team bei einer Niederlage vor dem Aus steht. Alle anderen Serien zählen wie die reguläre Saison (Druck nur im Entscheidungsspiel einer Serie). Der Kontext international gilt im ganzen internationalen Turnier. Dieselbe Regel gilt später für Ligaformate mit Double Elimination oder Swiss.

**Form, Chemistry und Training bei Turnieren:** Es gelten dieselben Regeln wie in der Liga: Form und Moral nach jeder Serie, Statistik je Spiel, nach jeder Turnierwoche einmal die Wochenentwicklung (Training, Formschwankung, Chemistry, Englisch) für die Teilnehmer. Nach dem Turnier spielen die Teams mit diesem Stand in ihrer Liga weiter.

### 10.2 Qualifikation und Setzlisten

Turniere entstehen aus wiederverwendbaren Bausteinen: Single Elimination mit Freilosen, Double Elimination mit Upper/Lower Bracket und Grand Final (ohne Bracket-Reset) oder im Gruppenmodus, Swiss mit Paarung nach Bilanz und Regionsregel, Gruppenphase mit Auslosung (Lostöpfe nach Setzliste, Regionen möglichst getrennt) und mehrstufige Turniere. Formate stehen als Presets in den Daten; dieselben Bausteine dienen später den Ligaformaten. Teams können erst in einer späteren Stufe einsteigen (z. B. direkt in die Mid-Year-Masters-Bracket-Stage); deren Setzliste ist dann „Direkteinsteiger, dahinter die Weitergekommenen der vorigen Stufe“. Mit originalgetreuen Formaten gilt die Platzierung der Stufen (siehe 10.3). Qualifikation vereinfacht bei „Einheitlich“: Platz 1 = Meister, 2 = Finalist, 3 = der in der regulären Saison besser platzierte Halbfinal-Verlierer, dann die übrigen Halbfinal- und Viertelfinal-Verlierer und der Rest nach Tabelle. Setzlisten jeweils in der Reihenfolge von leagues.csv.

- **Season Opener:** Setzliste alle Ersten, dann die Zweiten.
- **Mid-Year Masters:** Direkt in der Bracket Stage alle Ersten und der Zweite der Season-Opener-Siegerregion; die übrigen Zweiten spielen das Play-In. Setzliste der Bracket Stage: die Ersten, dann der Bonus-Zweite, zuletzt der Play-In-Sieger (Paarungen 1-8, 4-5, 2-7, 3-6).
- **Mid-Year-Masters-Sonderfall (bestätigt 27.11.2026):** Hat die Season-Opener-Siegerregion keinen zweiten Mid-Year-Masters-Platz (z. B. LBR), geht der Bonus an die Region des Season-Opener-Finalisten. Gibt es im Jahr kein Season Opener (alter Spielstand), bekommt ihn die erste Liga in leagues.csv mit zwei Mid-Year-Masters-Plätzen (KEL).
- **World-Championship-Grundverteilung (bestätigt 20.12.2026):** je 3 Plätze für KEL, CEL, EPL, NAPL und PPC, 2 für die LBR, dazu der Mid-Year-Masters-Sieger und ein Zusatzplatz für die Region des Mid-Year-Masters-Zweiten. Beides ergibt sich jedes Jahr neu aus den Mid-Year Masters; den Zusatzplatz bekommt der Nächstplatzierte der Liga (z. B. KEL-Platz 4, bei der CEL der Zweite der Regional Finals, gebaut 20.12.2026).
- **World Championship:** Der Mid-Year-Masters-Sieger ist fest dabei und steigt direkt in die Swiss Stage ein; in seiner Liga zählt er nicht mit, dort rückt der Nächste nach. Der Zusatzplatz geht an den Nächstplatzierten der Region des Mid-Year-Masters-Finalisten und steigt ebenfalls direkt in die Swiss Stage ein. Ins Play-In geht je Liga der Platz aus dem Preset (LBR 2, NAPL 3, EPL 3, PPC 3), gezählt ohne den Mid-Year-Masters-Sieger. Eine Region kann so bis zu 5 Teams haben (Mid-Year-Masters-Sieger und Zusatzplatz aus derselben Region); das ist gewollt (27.11.2026). Gibt es im Jahr keine Mid-Year Masters (alter Spielstand), entfallen Mid-Year-Masters-Sieger und Zusatzplatz.
- **World Championship Swiss Stage:** Setzliste Mid-Year-Masters-Sieger, dann alle Ersten, Zweiten, Dritten in der Reihenfolge von leagues.csv, der Zusatzplatz, zuletzt der Play-In-Sieger. Runde 1 nach Lostöpfen: obere Hälfte gegen die gelost gemischte untere Hälfte, ohne Duell derselben Region. Danach Paarung nach Bilanz; die Regionsregel wird nur gelockert, wenn es innerhalb der Bilanzgruppe anders nicht geht (die Stufe der Lockerung wird je Runde gespeichert).
- **World Championship K.-o.:** Die vier Besten aus der Swiss Stage (zuerst 3-0, dann 3-1) bekommen einen Gegner aus den vier anderen, möglichst nach Faltung (3-0 gegen 3-2), dann möglichst ohne Duell derselben Region; die Gegner werden reproduzierbar gelost. Die beiden 3-0-Teams stehen in verschiedenen Hälften.
- **Gespeichert:** Sieger, Finalist und deren Regionen, bei der World Championship auch die Halbfinalisten. Nur die Teilnehmer bekommen in der Turnierwoche Wochenentwicklung; dass alle Teams jede Woche trainieren, kommt mit dem Wochenplan.

### 10.3 Formate der Tier-1-Ligen (Preset „Originalgetreu“)

| Liga | Teams | Split 1 → Season Opener | Split 2 → Mid-Year Masters | Split 3 → World Championship |
| --- | --- | --- | --- | --- |
| KEL | 10 | KEL Cup: Gruppen, Play-In, Bo5-Playoffs; beide Finalisten | Runden 1–2: doppelte Runde im Bo3; Top 6 spielen „Road to Mid-Year Masters“; 2 Plätze | Runden 3–4: Legend Group (Top 5) und Rise Group getrennt, Bilanz läuft weiter; Play-In (Legend 5 und Rise 1–3); Playoffs; Plätze 1–3 (+4. bei Mid-Year-Masters-Bonus) |
| CEL | 14 (Einstellung: 16) | Drei Gruppen: Ascend (6), Perseverance (4), Nirvana (4); Play-In „Knight's Road“; Playoffs; beide Finalisten | Zwei Gruppen nach Split-1-Leistung; Playoffs; 2 Plätze | Ascend und Nirvana; Playoffs (Sieger fährt zur World Championship); restliche Plätze per Regional Finals der Top 4 nach Championship Points |
| EPL | 10 (+2 Gäste aus Tier 2 in Split 1) | EPL Versus: einfache Runde im Bo1 mit 12 Teams, Top 8 in Double-Elimination-Playoffs; Sieger | Einfache Runde im Bo3, Top 6 in Bo5-Playoffs; beide Finalisten | Wie Split 2; Plätze 1–3 |
| NAPL | 8 | Lock-In: Swiss Stage im Bo3, Top 6 in Double Elimination im Bo5; Sieger | Einfache Runde im Bo3, Top-6-Playoffs; Plätze 1–2 | Wie Split 2; Plätze 1–3 |
| LBR | 8 (7 Partner + 1 Gast) | LBR Cup im Bo1; Sieger | Bo3-Saison und Playoffs; Sieger | Bo3-Saison und Playoffs; Plätze 1–2 |
| PPC | 8 (6 Partner + 2 Gäste) | Einfache Runde im Bo3, Top 6 in K.-o.-Phase im Bo5; Sieger | Wie Split 1; Plätze 1–2 | Swiss Stage, dann Playoffs mit 4 Teams; Plätze 1–3 |

**Originalgetreu im Detail (Entscheidung 20.12.2026, Standard):** Die Formate stehen als Presets in `scripts/sim/league_formats.gd`, leagues.csv nennt je Split die Id. Nach der regulären Saison laufen die Stufen (Play-In, Playoffs, Swiss) auf denselben Bausteinen wie Season Opener, Mid-Year Masters und World Championship (Grand Final ohne Bracket-Reset, Druck-Regel aus 10.1).

- **KEL:** KEL Cup mit zwei Gruppen zu fünf (Titan und Drachenmutter, nach Team-OVR in Schlangenlinie verteilt), doppelte Runde im Bo3. Platz 1–2 jeder Gruppe direkt in die Playoffs, Platz 3–4 ins Play-In (Double Elimination, Bo3, 2 kommen weiter); Playoffs mit 6 Teams im Double Elimination (Bo5), die beiden Besten steigen in Runde 2 ein. Road to Mid-Year Masters: Top 6 der Runden 1–2 im Double Elimination (Bo5). Runden 3–4: Legend (Platz 1–5 nach Runde 2) und Rise getrennt, Bilanz läuft weiter; Legend 1–4 direkt in die Playoffs, Legend 5 und Rise 1–3 ins Play-In (Double Elimination, Bo5, 2 kommen weiter); Playoffs mit 6 Teams im Double Elimination (Bo5).
- **EPL:** EPL Versus vorerst mit den 10 EPL-Teams, bis es Tier 2 gibt (Entscheidung 20.12.2026); Top 8 im Double Elimination, Runde 1 und 2 im Bo3, danach Bo5. Vereinfachung (akzeptiert 20.12.2026): Die ersten beiden Runden spielen im Upper *und* im Lower Bracket im Bo3, weil die Quellen nicht eindeutig sagen, welche Lower-Runden Riot dazuzählt. Spring und Summer: einfache Runde im Bo3, Top 6 im Double Elimination (Bo5).
- **NAPL:** Lock-In als Swiss Stage im Bo3 mit allen 8 Teams (3 Siege weiter, 3 Niederlagen raus, Setzliste nach Team-OVR); die besten 6 der Swiss-Platzierung spielen Double Elimination (Bo5). Spring und Summer wie die EPL.
- **LBR:** Cup als einfache Runde im Bo1, Split 2 und 3 im Bo3; jeweils Top 6 im Double Elimination (Bo5). Die LBR behält 2 World-Championship-Plätze (das reale Vorbild hat 2026 auf 2 erhöht, World Championship hat 19 Teams; bestätigt 20.12.2026).
- **CEL (gebaut 20.12.2026):** Die Gruppen werden nach der Platzierung des vorigen Splits gebildet (Split 1: Split 3 des Vorjahres; im ersten Jahr nach Team-OVR), ohne Bilanz zu übernehmen; jede Gruppe spielt eine doppelte Runde im Bo3. Split 1: Ascend (6), Perseverance (4), Nirvana (4); Knight's Road mit Ascend 5–6, Perseverance 1–2 und Nirvana 1–2 im Double Elimination (Bo5), die besten 4 kommen zu Ascend 1–4 in die Playoffs mit 8 Teams (Double Elimination, Bo5). Split 2 und 3: Ascend (Platz 1–8 des vorigen Splits) und Nirvana (6); Playoffs mit Ascend 1–6 und Nirvana 1–2. Nach Split 3 die Regional Finals: die nächsten 4 nach Championship Points ohne den Meister und den Punktbesten, K.-o. im Bo5. World Championship wie 2026 (Entscheidung 20.12.2026): Seed 1 der Grand-Final-Sieger von Split 3, Seed 2 der Punktbeste der Übrigen, Seed 3 der Sieger der Regional Finals, ein Mid-Year-Masters-Zusatzplatz an den Zweiten der Regional Finals. Mit 16 Teams (Einstellung): je Split Ascend 8 und Nirvana 8, Top 6 der Ascend im Double Elimination (Bo5), Regional Finals und World Championship wie mit 14.
- **PPC (gebaut 20.12.2026):** Split 1 und 2: einfache Runde im Bo3, Top 6 im einfachen K.-o. (Bo5), Platz 1 und 2 steigen im Halbfinale ein. Mid-Year Masters: der Meister von Split 2 und der Punktbeste der Übrigen. Split 3: Swiss Stage mit allen 8 Teams im Bo3 (3 Siege weiter, 3 Niederlagen raus), die besten 4 im Double Elimination (Bo5). World Championship: Platz 1 und 2 der Playoffs in Split 3, Platz 3 der Punktbeste der Übrigen.
- **Platzierung und Qualifikation:** Platz im Split = Platzierung der Stufen (Sieger, Verlierer des Grand Final, Verlierer des Lower-Finales, dann wer später ausgeschieden ist; Gleichstand nach Setzplatz), danach wer in einer früheren Stufe ausschied, dahinter der Rest nach Tabelle. Daraus kommen die Plätze für Season Opener, Mid-Year Masters und World Championship (z. B. KEL-Platz 4 für den Mid-Year-Masters-Zusatzplatz).
- **Training:** Bei originalgetreuen Formaten entwickelt sich jede Liga einmal je Phasenwoche (auch in Wochen mit Play-In oder Playoffs), damit alle Ligen gleich viel trainieren, egal wie viele Spiele ihr Format hat.

**Championship Points:** CEL und PPC vergeben Punkte für Platzierungen in allen drei Splits. Sie entscheiden über World-Championship-Plätze (CEL Seed 2 und die Regional Finals, PPC Platz 3), den zweiten Mid-Year-Masters-Platz der PPC und darüber, welche Gastteams ihren Platz verteidigen müssen (PPC, kommt mit dem Tier-1-Modell). Die Punktetabellen liegen in `data/default/championship_points.csv` (Werte 2026 nach Liquipedia und LoL Esports, Stand 20.12.2026):

| Liga | Split 1 | Split 2 | Split 3 |
| --- | --- | --- | --- |
| CEL | Platz 1–8: 80, 50, 40, 20, 10, 10, 5, 5 | 110, 80, 50, 30, 15, 15, 10, 10 | Platz 2–8: 110, 80, 50, 30, 30, 15, 15 (der Meister fährt als Seed 1) |
| PPC | Tabelle 7 bis 0, Map-Bilanz ×1, Playoffs 20, 15, 10, 5; negativer Stand danach auf 0 | wie Split 1, Map-Bilanz ×2 | Swiss-Bilanz 3-0: 50, 3-1: 40, 3-2: 30, 2-3: 15, 1-3: 3, 0-3: 0 |

Vereinfachungen: Bei der PPC fehlen das Entscheidungsspiel in der Swiss Stage (+5 Punkte) und die Sonderregeln bei Gleichstand; die Quellen nennen für Split 2 nicht übereinstimmende Werte, übernommen ist die Fassung von LoL Esports. Bei Punktgleichheit entscheidet die bessere Platzierung im letzten Split.

**CEL mit 14 oder 16 Teams (Einstellung):** Standard sind 14 Teams im Format wie 2026 mit den Gruppen Ascend (6), Perseverance (4) und Nirvana (4). Die Standarddatenbank hat 16 CEL-Teams. Im 14er-Modus spielen Dumpling Dynasty (DDY) und Golden Koi Gaming (GKG) nicht mit: Sie bleiben in den Daten, ihre Spieler starten als Vereinslose im Pool der Region China (Entscheidung 19.12.2026, ersetzt die frühere Idee mit der CEL-Academy-Liga). Welche Teams das sind, steht in leagues.csv (Spalte `teams_nur_einstellung`). Mit der Einstellung „CEL mit 16 Teams“ spielen alle 16 in der CEL, aufgeteilt in Ascend Group (8 stärkste nach OVR) und Nirvana Group (8), jede mit doppelter Runde im Bo3; die Top 6 der Ascend Group erreichen die Playoffs (wie im Web-Simulator).

**Preset „Einheitlich“ (Einstellung):** Alle Tier-1-Ligen spielen dasselbe Format. Split 1 als einfache Runde im Bo1, Split 2 und 3 als einfache Runde im Bo3, jeweils Top 6 in Bo5-Playoffs. Keine Championship Points. Die Plätze beim Season Opener, Mid-Year Masters und World Championship bleiben wie oben.

### 10.4 Tier-1-Modell (Einstellung mit drei Stufen)

| Stufe | Bedeutung |
| --- | --- |
| Geschlossen | Kein Team verlässt Tier 1. Gastteams gelten als feste Partner. |
| Wie 2026 (Standard) | KEL, CEL und EPL sind geschlossene Franchise-Ligen. NAPL, LBR und PPC haben Gastplätze, die in der Offseason in einem Promotion-Turnier verteidigt werden: NAPL gegen den Sieger der Tier-2-Liga (Vorbild NACL); LBR gegen die Top 2 der brasilianischen und die Top 2 der südamerikanischen Tier-2-Liga (Vorbild Circuito Desafiante und LRS); PPC mit den 2 schwächsten Gastteams nach Championship Points gegen die besten Teams aus PCS, VCS, LJL und Ozeanien. |
| Offen | In jeder Region steigt der Letzte der Tier-1-Liga ab, der Sieger des regionalen Tier-2-Turniers steigt auf. |

### 10.5 Auf- und Abstieg zwischen Tier 2 und Tier 3

Immer aktiv, aber je Region verschieden geregelt. Die Regeln liegen in `leagues.csv`.

| Region | Regel (Standard) |
| --- | --- |
| EMEA | Jede Tier-2-Liga (Vorbild ERLs) hat eine zweite Division. Der Letzte steigt ab, der Erste der zweiten Division steigt auf. Die besten Tier-2-Teams treffen sich nach jedem Split beim regionalen Turnier (Vorbild EMEA Masters). |
| Nordamerika | Die zwei Letzten der Tier-2-Liga spielen gegen die besten Amateurteams um ihren Platz (Vorbild NACL mit Open Qualifier). |
| Brasilien und Lateinamerika | Promo/Relegation zwischen Tier 2 und den Amateurligen nach jedem Jahr (Vorbild Circuito Desafiante). |
| APAC | Die Letzten aus PCS, VCS und LJL spielen gegen die besten Amateurteams. |
| Korea und China | Tier 2 sind Academy-Ligen der Franchise-Teams, daher kein Abstieg. Tier 3 ist Talentpool, aus dem Academy-Teams Spieler holen. |
| Ozeanien | Keine Tier-1-Liga. Die regionale Liga (Vorbild FLASH Oceania) ist der höchste Wettbewerb; ihr Sieger spielt im PPC-Promotion-Turnier um einen Gastplatz. Darunter Auf- und Abstieg mit der Amateurliga. |

### 10.6 Offseason

Die Offseason dauert 6 Wochen:

| Woche | Inhalt |
| --- | --- |
| 1 | Chronik des Jahres; Finanzen verbuchen und Reputation fortschreiben; Alterung (mit Reife-Schub, SoloQ-Wachstum und Wertverlust der Vereinslosen); Rücktritte; Rookies in den Pool; Comebacks (V8e); Verträge laufen aus, Teams entscheiden über Verlängerungen (mit Pokern, eigene Stars auch über den Rahmen); Form und Moral zurück auf die Mitte |
| 2–5 | Hauptfenster für Transfers, eine Runde pro Woche (siehe Markt, Verträge und Transfers) |
| 6 | Fenster schließt: Notfallregel (jede Rolle besetzt, Kader 6–8), Aufstellungen setzen. Rücktritte aus Zuschlägen (kein Angebot, nur Bankangebote, lange vereinslos; V7, ohne Nachwuchs seit V7b), Chemistry-Abzug je neuem Starter |

Dazu kommen später die Promotion- und Relegationsturniere (siehe oben). Kleinere Transferfenster liegen vor Split 2 und vor Split 3.

Quellen (Stand November 2026): [LoL Esports Handbook 2026](https://lolesports.com/en-US/season/115547545029543948/handbook) · [Mid-Year Masters und World Championship 2026](https://lolesports.com/en-GB/news/msi-and-worlds-updates) · [Season Opener 2026](https://lolesports.com/en-GB/season/115547545029543948/handbook/115548016979679444) · [World Championship 2026 Format](https://rft.gg/news/league-of-legends-worlds-2026-the-complete-guide) · [KEL 2026](https://www.esports.net/wiki/tournaments/lck/) · [CEL Split 1 2026](https://www.sheepesports.com/de/lol/articles/everything-to-know-about-the-lpl-split-1/en) · [EPL 2026](https://lolesports.com/en-GB/news/lec-2026-format-update) · [NAPL 2026](https://lolesports.com/en-US/news/lcs-2026-updates) · [PPC 2026](https://lolesports.com/en-AU/news/lcp-2026-season-primer) · [LBR Promotion 2027](https://www.sheepesports.com/de/articles/cblol-2027-promotion-tournament-five-team-introduction/en) · [NACL 2025 Split 2](https://lolesports.com/news/2025-nacl-split-2-primer) · [FLASH Oceania](https://www.strafe.com/event/flash-oceania-4bf990/)

## 11. Welt

### 11.1 Regionen und Ligen

Die Welt hat sieben Regionen mit bis zu drei Ligastufen. Erst diese Tiefe macht Scouting, Talentaufstieg und Importe interessant. Die Standarddatenbank nutzt fiktive Liga- und Teamnamen nach diesen Vorbildern. Echte Namen kommen per leagues.csv.

| Region | Tier 1 (Vorbild) | Tier 2 (Vorbild) | Tier 3 | Teams (Standard-DB) |
| --- | --- | --- | --- | --- |
| EMEA | EPL | Prime League, LFL, TCL, LES; dazu EMEA Masters als Turnier | Je eine zweite Division unter jeder Tier-2-Liga | 10 + 32 + 32 = 74 |
| Nordamerika | NAPL | Academy-Liga | Amateurliga | 8 + 8 + 8 = 24 |
| Brasilien und Lateinamerika | LBR | LBR Academy (CD), LRS | Je eine Amateurliga | 8 + 16 + 16 = 40 |
| China | CEL | Academy-Liga | Amateurliga | 14 + 18 + 16 = 48 (Einstellung „CEL mit 16 Teams“: 16 + 16 + 16) |
| APAC | PPC | PCS, VCS, LJL | Je eine Amateurliga | 8 + 22 + 24 = 54 |
| Korea | KEL | KEL CL | KEL Academy | 10 + 10 + 10 = 30 |
| Ozeanien | – (Weg über die PPC-Promotion) | Regionale Liga (Vorbild FLASH Oceania) | Amateurliga | 8 + 8 = 16 |

Das ergibt rund 290 Teams mit etwa 2.000 Spielern und 290 Coaches. Dazu kommen rund 150 vereinslose Spieler pro Region in der SoloQ, insgesamt also etwa 3.000 Spieler im System.

### 11.2 Simulationstiefe

Eine volle Match-Simulation kostet nur ein paar hundert Zufallszahlen. Bei rund 290 Teams fallen pro Woche etwa 300 bis 600 Spiele an, in Playoff-Wochen etwas mehr. Das schafft auch ein Browser in unter einer Sekunde. Ziel ist daher: alle Ligen bis Tier 3 voll simulieren, damit jede Statistik echt ist.

**Statistiken und Speicher:** Ein Match erzeugt 10 Picks, 10 Bans und pro Spieler K, D, A, CS, Gold und Bewertung. Das sind rund 100 Zahlen, weniger als 1 KB. Eine Saison hat etwa 20.000 Matches, also rund 15–20 MB, wenn man alles einzeln speichert. Deshalb gilt:

- **Laufende Saison:** Jedes Match bleibt vollständig gespeichert.
- **Laufende Zähler:** Pick-, Ban- und Winrate pro Champion, Patch und Liga sowie die Saisonwerte pro Spieler werden nach jedem Match hochgezählt. Das kostet praktisch nichts.
- **Nach der Saison:** Einzelne Matches werden zu Schnappschüssen pro Spieler, Team und Champion zusammengefasst (siehe Historie). Vollständig bleiben nur Finals, internationale Turniere und die Spiele des eigenen Teams.

So bleibt ein Spielstand auch nach zehn Saisons bei wenigen MB.

Der Schnellmodus ist nur eine Reserve, falls es auf schwächeren Geräten zu langsam wird. Dann wird ein Spiel ohne Phasen mit einer einzigen Formel entschieden:

```latex
P_A = \sigma\!\left(\frac{Power_A - Power_B}{6}\right), \quad Power = OVR_{\varnothing,eff} + FormMod + \frac{Chem - 50}{10} + \frac{TAC - 50}{10}
```

KDA und Bewertungen werden im Schnellmodus aus den OVR-Werten geschätzt. Ob er gebraucht wird, zeigt die Zeitmessung im Prototyp.

### 11.3 Spielstände und lange Vorgänge

**Spielstände:** JSON, mit gzip gepackt (`user://saves/<name>.json.gz`), daneben eine kleine Infodatei `<name>.meta.json` für die Liste. JSON statt Godot-Resource, weil es robust gegen Umbenennungen im Code ist, beim Laden keinen Code ausführen kann und außerhalb von Godot lesbar bleibt. Jeder Spielstand trägt eine Versionsnummer; ältere Formate werden beim Laden migriert, neuere abgelehnt. Kommazahlen werden bitgenau gespeichert und Zufallsgeneratoren mit ihrem Zustand, daher spielt eine geladene Welt exakt gleich weiter. Autosave am Ende jeder Phase ist eine Einstellung, standardmäßig an.

**Lange Vorgänge:** Weiterspielen, Speichern, Laden und Neue Welt laufen in einem Hintergrund-Thread. Ein Overlay zeigt den Fortschritt und, wo sinnvoll, „Abbrechen“ (hält nach der laufenden Woche an). Solange ein Vorgang läuft, gehört die Welt allein dem Thread; Buttons und Navigation sind gesperrt. Die Rechnung läuft in derselben Reihenfolge, die Ergebnisse sind also dieselben wie ohne Thread.

### 11.4 SoloQ-Ladder und Scouting

Jede Region hat eine eigene SoloQ-Ladder. Alle Spieler im System spielen dort: Profis, Academy-Spieler und vereinslose Talente. So wird die Ladder zur Scouting-Quelle und zum Einstieg für den Career-Modus.

**Spiele pro Woche:** Solo-Queue-Fokus 30, normaler Wochenplan 15, Pause 0. Grinder spielen 25 % mehr. Die Spiele zählen für Champion-Mastery und für das MEC/LAN-Training.

**Rechenweg:** SoloQ-Spiele werden nicht voll simuliert, sondern als Serie von Münzwürfen. Jeder Spieler hat eine SoloQ-Stärke, in der Teamwork kaum zählt:

```latex
Skill_{SQ} = 0{,}40 \cdot MEC + 0{,}35 \cdot LAN + 0{,}15 \cdot MAC + 0{,}10 \cdot MEN
```

```latex
MMR_{Ziel} = 1000 + 30 \cdot Skill_{SQ}, \qquad P(Sieg) = \sigma\!\left(\frac{MMR_{Ziel} - MMR}{200}\right)
```

Nach jedem Spiel ändert sich der MMR um ±20. Ein Spieler pendelt sich also mit der Zeit bei seinem Zielwert ein. Hot-Headed bekommt nach zwei Niederlagen in Folge Tilt: −10 % Siegchance für den Rest der Woche. Etwa 3.000 Spieler × 20 Spiele sind rund 60.000 Münzwürfe pro Woche, das ist vernachlässigbar.

**Anzeige:** Aus dem MMR werden Rang und LP. Die besten 300 einer Region sind Challenger.

**Scouting:**

- Auf der Ladder sieht jeder Rang, LP, Winrate und die meistgespielten Champions.
- Die Werte eines ungescouteten Spielers sind nur als Spanne sichtbar, zum Beispiel MEC 60–80. Ein Scout oder der Coach engt sie über einige Wochen ein. Potential und Charisma bleiben bis zum Ende ungenau.
- Vereinslose Spieler aus den Top 100 der Ladder können zu Tryouts eingeladen werden. So entdeckt man ein SoloQ-Wunderkind.

**Career-Start:** Dein Spieler beginnt vereinslos auf der Ladder seiner Region. Unter den Top 200 kommen Tryout-Angebote von Tier-3-Teams, später auch von höheren Ligen.

### 11.5 Weltentwicklung und KI-Manager

Die Welt verändert sich für alle Teams nach denselben Regeln wie für dein eigenes. Training, Alterung, Traits, Verträge, Konflikte und SoloQ laufen jede Woche für alle rund 3.000 Spieler. Das kostet kaum Rechenzeit, weil es derselbe Code ist. Der eigentliche Designaufwand liegt bei den KI-Managern, die Transfers machen.

Wie Teams Spieler bewerten, verlängern und verpflichten, steht im Kapitel Markt, Verträge und Transfers.

**Rücktritte und Rookies:** Ab 27 Jahren hat jeder Spieler pro Offseason eine Rücktrittschance von 4 % pro Jahr über 26 (Offseason-Woche 1). Jede Region erzeugt pro Jahr neue 16- bis 17-jährige SoloQ-Talente (Offseason-Woche 1, nach den Rücktritten).

**Rookie-Regler (Entscheidung 12.12.2026, V7c, ersetzt „Rücktritte plus 5 %“):** Rookies je Region = Rücktritte aus Kadern + round(k × (Ziel-Pool − Pool der Region)), seit V8a begrenzt durch Mindest- und Höchstzahl je Region (siehe unten; vorher mindestens die Rücktritte aus Kadern, höchstens das Doppelte). Ziel-Pool = `pool_ziel_je_team` × Teams der Region (Start 1,0), k = `pool_ausgleich`. Gestartet mit k = 0,5, nach dem ersten Lauf einmal auf 1,0 nachgestellt, weil der Pool zu langsam aufholte (Daten in `generator.csv`). Der Pool wird nach den Rücktritten und vor den Vertragsenden gezählt. Feinkalibrierung in V8.

**Rookie-Grenzen je Region (Entscheidung 12.12.2026, V8a):** Die Grenze „höchstens doppelt so viele Rookies wie Rücktritte aus Kadern“ bremste kleine Regionen mit wenigen Rücktritten; ihr Pool blieb bei 4–5 Spielern. Jetzt gelten je Region eine Mindest- und eine Höchstzahl Rookies pro Offseason (`rookie_min`, `rookie_max` in `regions.csv`): Korea 4–12, China 5–16, EMEA 4–12, Nordamerika, Brasilien und APAC je 3–10 (etwa ein Drittel der Teams als Minimum, gut die Teamzahl als Maximum). `pool_ziel_je_team` bleibt 1,0, `pool_ausgleich` 1,0.

**Rookie-Stärke je Region (Entscheidung 12.12.2026, V8a):** Alle Regionen erzeugten gleich starke Talente (OVR um 64, Potential 74–82). In Ligen mit niedrigerem Niveau sind das überdurchschnittliche Talente, LBR und PPC holten deshalb über die Jahre um +2,5 bis +2,7 OVR auf. Jetzt bekommt jede Region einen Zuschlag bzw. Abschlag auf Ziel-Overall und Potential der Rookies (`rookie_ovr_delta`, `rookie_pot_delta` in `regions.csv`), gleich dem Abstand ihrer Liga zum Startniveau von KEL/CEL (rund 76,5): Korea und China 0, EMEA −1,5 (EPL rund 75), Nordamerika −3 (NAPL rund 73,5), Brasilien und APAC −6 (LBR/PPC rund 70,7). Begründung: Das Potential bestimmt, wo ein Spieler am Ende landet; verschiebt man Potential und Startwert um den Liga-Abstand, entwickeln sich die Talente einer Region im Mittel zum Niveau ihrer Liga statt zur Weltspitze. *Die Werte von damals gelten nicht mehr, seit 01.01.2027 gilt die Tabelle in 9.4 („Regionale Entwicklung“).*

**Nachwuchs nur für Rücktritte aus Kadern (Entscheidung 12.12.2026, V7b):** Rücktritte aus dem Pool der Vereinslosen (nach Alter in Woche 1 und alle Zuschläge in Woche 6) erzeugen keinen Nachwuchs, weil in keinem Team ein Platz frei wird. Vorher wuchs der Pool nach V7 über 10 Jahre von 44 auf 141 Spieler (100 davon unter 22). Schalter `rookie_aus_pool` in `generator.csv` (0 = nein, 1 = wie vorher).

**Rücktritts-Zuschläge (Schritt V7, Entscheidung 12.12.2026):** Rücktritte aus Zuschlägen gibt es erst, wenn das Fenster schließt (Offseason-Woche 6, vor der Notfallregel), nicht mitten im Fenster. Jeder Vereinslose würfelt dann einmal mit der Summe seiner Zuschläge × Professionalitäts-Faktor:

- +20 %, wenn er im ganzen Hauptfenster kein Angebot hatte, ab 20 Jahren (jüngere spielen weiter SoloQ; ohne diese Grenze träfe der Zuschlag die Rookies desselben Jahres). Die Altersgrenze ist eine Ergänzung beim Bau (12.12.2026).
- +15 % für frühere Tier-1-Stammspieler (Starter vor der Offseason) oder Spieler ab REP 60, die nur Ersatz- bzw. Bankangebote bekommen haben. Voll wirksam erst mit Tier 2/3; in der reinen Tier-1-Welt fast ohne Fälle.
- Vereinslose ab 2 Jahren ohne Vertrag: +10 % je Jahr ab dem zweiten (2 Jahre +10 %, 3 Jahre +20 % …).

Seit V7b (12.12.2026) gibt es für diese Rücktritte keinen Nachwuchs, es sind nur Vereinslose. Die Chronik vermerkt den Grund (Alter, kein Angebot, nur Bankangebote, lange vereinslos; bei mehreren Zuschlägen der größte). Alle Werte als Daten in `generator.csv` (`rt_*`).

**Messung Rücktritte von Stars (12.12.2026, 5 Welt-Seeds × 10 Jahre, nur Info, nichts geändert):** 1403 Rücktritte. Grund „kein Angebot“: 468 unter OVR 80, 72 mit OVR 80–85, 55 ab OVR 85, also rund 2,5 Spieler ab OVR 80 pro Welt-Jahr. Diese Stars sind fast alle jung (20–22 Jahre: 39, 23–26: 78, 27–29: 9, 30+: 1), 48 von 127 haben große Titel, 101 wurden in Woche 1 frei (Vertrag nicht verlängert). Bei 106 von 127 gab es in der Region ein Tier-1-Team, dessen Starter mindestens 2 OVR schwächer war und dessen Gehaltsrahmen die Forderung gedeckt hätte; der Gehaltsrahmen schien also meist nicht der Grund (grobe Schätzung mit dem größten freien Rahmen der Region; die genaue Diagnose in V8d zeigt dagegen Rahmen und Preis/Wert-Bewertung als Hauptgründe). Rücktritte aus Altersgründen ab OVR 80: 320, davon 127 mit 27–29 Jahren (4 % je Jahr ab 27, wie entschieden; dass beide Zahlen 127 sind, ist Zufall).

**Grenze für „kein Angebot“ (Schritt V8d, Entscheidung 12.12.2026):** Der Zuschlag „kein Angebot“ gilt nur, wenn OVR unter 78 **und** Reputation unter 70 liegen (`rt_kein_angebot_ovr_max`, `rt_kein_angebot_rep_max` in `generator.csv`). Stars bleiben vereinslos, ihre Forderung sinkt mit den Jahren ohne Vertrag, „lange vereinslos“ greift weiter ab 2 Jahren. Wirkung und Diagnose der Ursachen: Prototyp-Stand, Abschnitt Weltentwicklung (V8d).

**Rücktrittsquote 5–10 % (Entscheidung 12.12.2026, V8e):** Das Prüfband der Rücktritte pro Jahr wird von 6–10 % auf 5–10 % gesenkt; `rt_kein_angebot` bleibt bei 0,20. Begründung: Die mit V8d weggefallenen Rücktritte (rund 2,5 Spieler ab OVR 80 pro Welt-Jahr) waren unrealistische Rücktritte junger Stars ohne Angebot; sie durch mehr Rücktritte schwächerer Spieler auszugleichen, hätte nur die Zahl getroffen, nicht die Welt. Rookies, Pool und Kaderalter werden nur gemessen und nicht nachgestellt; die Nachwuchs-Logik ersetzen später die Ligen unter Tier 1 (Tier 2, Academy).

**Comebacks (Schritt V8e, Entscheidung 12.12.2026):** Zurückgetretene Spieler kehren selten zurück.
- Berechtigt: Rücktritt höchstens 2 Jahre her, Alter beim Comeback höchstens 29, OVR beim Rücktritt mindestens 75, noch kein Comeback (nach erneutem Rücktritt ist Schluss).
- Gewürfelt einmal pro Offseason in Woche 1, nach den Rookies und vor den Vertragsenden: Grundchance 20 % (Startwert 4 % ergab in Seed 1 nur 0,4 Comebacks je Welt-Jahr, deshalb auf die Zielgröße 1–3 eingestellt), ×1,5 ab REP 70, ×0,5 im zweiten Jahr nach dem Rücktritt.
- Bei Rückkehr: Formverlust 2–4 OVR auf alle fünf Werte; er kommt zu Beginn der drei Splits zu je einem Drittel zurück. Das normale Training reichte nicht: Rückkehrer sind 27–29 Jahre alt, dort trainiert man kaum noch, und sie lagen nach einem Jahr ohne diese Regel im Schnitt 0,25 OVR tiefer. Form auf die Mitte; vereinslos in seiner Region mit Forderung ×0,9 im ersten Jahr; wird er neuer Starter, sinkt die Team-Chemistry um 4 zusätzlich zu den 8 je neuem Starter (Chemistry je Spieler gibt es noch nicht).
- Titel, Reputation und Statistiken laufen in der Karriere weiter (derselbe Spieler). Chronik: Comebacks des Jahres; sichtbar in der Spielerakte (Kopf und Karriere), in der Historie und in den Neuigkeiten der Woche; Lexikon „Comeback“.
- Dafür merkt sich die Welt berechtigte Zurückgetretene vollständig („Ruhestand“, im Schnitt etwa 10 Spieler, nach 2 Jahren gelöscht); Speicherformat 18. Alte Stände laden mit leerem Ruhestand: Wer vor dem Laden zurückgetreten ist, kommt nicht zurück.
- Alle Werte in `generator.csv` (`rt_comeback_*`).

**Rücktritt nach Abstieg (Entscheidung vom 27.11.2026):** Ein Spieler, der Tier-1-Stammspieler war oder hohe Reputation hat und nur Angebote aus Tier 2 oder 3 bekommt, hat eine erhöhte Rücktrittschance. Kommt mit den Verträgen; die Höhe wird dann festgelegt.

**Prüfung im Prototyp:** Zehn Saisons laufen ohne menschlichen Spieler durch. Ziele sind: Der Liga-Schnitt bleibt innerhalb von ±2 OVR stabil. Jedes Team wechselt pro Jahr 1–2 Starter. Rund 8 % der Spieler treten pro Jahr zurück. Titelserien (neu gefasst am 12.12.2026, vorher „kein Team gewinnt mehr als 3 Titel in Folge häufiger als in 1 von 10 Durchläufen“; bei drei Splits pro Jahr war das zu streng): Die längste Serie je Liga liegt meist bei höchstens 4–5 Splits, und kein Team holt mehr als etwa 40 % der Titel einer Liga in 10 Jahren. **Neu eingeordnet am 13.12.2026 (V9d):** Ein Ø höchster Titelanteil je Liga von 31–43 % (Mittel über 20 Seeds) ist im Ziel (etwa 40 %). Dynastien sind erlaubt; Ziel ist, extreme Serien über 8 Splits seltener zu machen, nicht jede Dynastie zu verhindern.

### 11.6 Historie

Am Ende jedes Splits, Turniers und jeder Saison speichert das Spiel einen Schnappschuss. Die echten Werte zu speichern ist billiger und genauer, als sie später aus Teamergebnissen abzuleiten.

| Ebene | Was gespeichert wird |
| --- | --- |
| Spieler | Team, Rolle, OVR, alle Werte, Traits, Form, Spiele, K/D/A, Bewertung im Schnitt, MVPs, Top-3-Champions, Auszeichnungen |
| Team | Line-up, OVR im Schnitt, Chemistry, Coach, Platzierung, Siege und Niederlagen, Titel |
| Liga und Turnier | Tabelle, Bracket, Finals, Pick- und Banraten pro Champion, Meta-Tiers des Patches |

Das sind rund 7 Schnappschüsse pro Saison mit je etwa 30 Werten pro Spieler, zusammen 1–3 MB pro Saison. Daraus entstehen Karriereverläufe, All-Time-Statistiken, eine Hall of Fame und Auszeichnungen wie Split-MVP, All-Pro-Teams und Rookie des Splits.

## 12. Markt, Verträge und Transfers

Geld, Verträge und Transfers laufen für alle Teams nach denselben Regeln. Die KI-Manager entscheiden nach ihrem Vorstandsprofil, die Spieler nach ihrem Nutzen U. Alle Zahlen stehen als Daten in `market.csv` und `boards.csv`.

### 12.1 Marktwert und Gehaltsforderung

```latex
Wert = 10\,000\ \text{€} \cdot 1{,}12^{\,OVR - 50} \cdot AltersMult \cdot \left(0{,}8 + 0{,}4 \cdot \frac{REP}{100}\right)
```

```latex
Gehalt_{Forderung} = 0{,}25 \cdot Wert \ \text{pro Jahr}
```

Ein Spieler mit OVR 80 liegt damit bei rund 300.000 €, mit OVR 90 bei rund 930.000 € (vor Alters- und Reputationsfaktor). Der AltersMult ist 1,3 bis 21 Jahre, 1,0 bis 25, danach −0,1 pro Jahr (mindestens 0,3).

**Forderung im Markt:** Spieler mit Reputation über 60 fordern mehr (linear bis +25 % bei REP 100). Die Saisonleistung verschiebt die Forderung um bis zu ±15 % (starke Saison mehr, schwache weniger). Vereinslose senken ihre Forderung je Transferrunde ohne Vertrag um 8 % und je Jahr ohne Vertrag um 20 %, nicht unter 40 %. Stars ab OVR 85 mit Reputation ab 50 fordern bei Spitzenteams 15 % weniger (**Ambitions-Rabatt**; Spitzenteam = Vorstand Titeljagd oder Platz 1–2 im letzten Split der Liga). Seit V9 (13.12.2026) steigt die Forderung nach Erfolgen der letzten Saison (Gehaltsanstieg) und liegt nie unter dem Mindestgehalt der Region, siehe Gehaltsregeln.

**Marktfaktor je Region (Entscheidung 13.12.2026, V9d, Vorschlag V9c-2):** Forderung und Buyout werden mit dem Marktfaktor der Region multipliziert (Spalte `marktfaktor` in `regions.csv`): Korea, China und EMEA 1,0, Nordamerika 0,9, Brasilien und Lateinamerika sowie APAC 0,85. Maßgeblich ist die Region des Teams, für das der Spieler spielt oder zu dem er wechseln würde; wechselt er die Region, gilt der Faktor der neuen. Die Akte zeigt die Forderung im Markt des eigenen Teams und nennt den Faktor.

Begründung: In Regionen ohne Cap lagen die Star-Forderungen nahe am oder über dem Gehaltsrahmen der reichsten Teams (Median Forderung / Rahmen Top-3: Korea 26 %, EMEA 38 %, NA 57 %, BR 70 %, APAC 91 %; 45 % der auslaufenden APAC-Stars blieben vereinslos). Vorgeschlagen waren EMEA 0,9, NA 0,75, BR und APAC 0,5 (bringt den Median auf 34–46 %). Gemessen (20 Seeds) machen diese Werte Stars in kleinen Regionen so billig, dass deren Ligen stark aufholen (größte Abweichung des Liga-Schnitts 5,9 statt 3,0 OVR) und die Serien über 8 Splits zunehmen (13 statt 8 von 120). Die milderen Werte halbieren die vereinslosen Stars in BR und APAC (20 → 10 %, 45 → 24 %) bei Abweichung 3,6 und 7 Serien über 8. Details in 17.17.

### 12.2 Reputation

**Start:** Spieler-REP aus OVR, Liga und Erfahrung: 20 + 2 × (OVR − 60) + 10 in Tier 1 (Vereinslose −10) + 1 je Jahr über 17 (höchstens 8) ± 5, begrenzt 1–99. Team-REP: 50 + 3 × (Team-OVR − Liga-Schnitt) + 10 in Tier 1. Coach-REP bleibt vorerst fest.

**Jedes Jahr** nähern sich Spieler um 30 % ihrer Leistungs-REP: die Startformel ohne Zufall plus Erfolge des Jahres (höchstens +25): Split-Titel +6, Split-Finale +2, Split-MVP +6, All-Pro +3, Rookie des Splits +3, je internationales Turnier +1, Season-Opener-Sieg +5, Mid-Year-Masters-Sieg +8, Mid-Year-Masters-Finale +4, Weltmeister +15, World-Championship-Finale +8, World-Championship-Halbfinale +4. Titel, Finale und internationale Platzierungen bringen den REP-Bonus nur Spielern mit Einsatz (mindestens ein Spiel im Wettbewerb); wer zum Kader gehörte, aber nicht gespielt hat, bekommt den Titel in der Akte mit dem Zusatz „ohne Einsatz“, aber keinen Bonus, und er zählt nicht für den Legendenstatus (Entscheidung 06.12.2026). Fan Favorite wächst 50 % schneller. Vereinslose nähern sich der Leistungs-REP ohne Liga-Zuschlag. Teams nähern sich um 30 % ihrer Leistungs-REP: 50 + 10 in Tier 1 + Mittel der Split-Platzierungen (Platz 1 +20, 2 +12, 3–4 +6, 5–6 +2, ab 7 −6) + dieselben internationalen Zuschläge.

**Legendenstatus:** Spieler mit mindestens 3 großen Titeln (Split-Titel, Season Opener, Mid-Year Masters, World Championship; World Championship zählt doppelt) verlieren Reputation nur halb so schnell.

### 12.3 Finanzen

Einnahmen und Ausgaben werden einmal im Jahr in der ersten Offseason-Woche verbucht:

- **Sponsoren** = Sponsor-Basis der Liga × (0,6 + 0,8 × Team-REP/100), × 1,05 je Fan Favorite im Kader. Startbudget und Sponsor-Basis stehen je Liga in den Daten (Startbudgets KEL 900, CEL 950, EPL 800, NAPL 650, LBR 420, PPC 400 Tsd. €; Sponsor-Basis KEL 490, CEL 440, EPL 360, NAPL 290, LBR 210, PPC 190 Tsd. €).
- **Preisgeld** aus einer Tabelle je Wettbewerb und Platz; Liga-Preisgeld skaliert mit der Sponsor-Basis, Season Opener, Mid-Year Masters und World Championship für alle gleich.
- **Ausgaben:** Gehälter aller Spieler im Kader und Staff-Kosten (Head Coach 20.000 € × 1,08^(Schnitt der Coach-Werte − 50)).
- **Defizit:** Fällt das Budget unter 0, gleicht der Vorstand bis 0 aus (Zuschuss, in der Bilanz vermerkt). Ein Team mit Zuschuss muss im nächsten Jahr sparen (Gehaltsrahmen × 0,85).
- **Rücklage-Obergrenze:** Nach der Buchung darf das Budget höchstens Rücklage-Faktor × Jahresausgaben betragen (Talentschmiede 2,0, Titeljagd und Heimatverein 1,5, Sparkurs 1,2); den Rest entnimmt der Vorstand als Gewinn.
- **Ablösen** gehen sofort vom Kontostand des Käufers auf den des Verkäufers.
- **Luxussteuer und Umverteilung** (seit V9, 13.12.2026): In Regionen mit Salary Cap geht die Steuer ab und die Umverteilung kommt dazu, siehe Gehaltsregeln.
- **Bilanz** je Team und Jahr in der Chronik: Budget vorher, Sponsoren, Preisgeld, Gehälter, Staff, Zuschuss, Entnahme, Budget nachher; in Cap-Regionen zusätzlich Steuer, Umverteilung und Cap-Summe.

**Gehaltsrahmen fürs nächste Jahr** = (Einnahmen des Jahres − Staff-Kosten) × 0,8 (Einnahmen seit V9: Sponsoren + Preisgeld + Umverteilung − Luxussteuer) + Budget × 0,15, nach einem Zuschuss × 0,85. Verlängerungen und Verpflichtungen sind nur im freien Rahmen möglich (Rahmen minus Gehälter aus Verträgen, die übers Jahr hinaus laufen). Ausnahme sind Star-Angebote (siehe Transferfenster).

### 12.4 Kader, Aufstellung und Importe

**Kader:** Jedes Team hat mindestens 6 Spieler (5 Starter und mindestens 1 Ersatz), höchstens 8. Vor jeder Serie stellt die KI je Rolle den Spieler mit der besten Spielstärke auf (OVR + Spielerform-Anteil der Saisonform). Ersatzspieler trainieren mit; Statistik und Spielbonus bekommen nur Spieler, die spielen.

**Eigene Aufstellung (30.12.2026):** Im GM-Modus stellt der Spieler selbst auf (Autopilot Aufstellung standardmäßig aus). Die Aufstellung gilt bis zur Änderung. Ist sie vor einer Serie ungültig (Rolle unbesetzt, Spieler nicht mehr im Kader, zu viele Importe), stellt die KI für diese Serie auf, und eine Nachricht erklärt warum.

**Importregel:** Je Liga steht `import_max` in den Daten (Standard 2). In der Aufstellung stehen höchstens so viele Nicht-Residenten; sonst wird der Import ersetzt, dessen bester residenter Ersatz am wenigsten Spielstärke kostet. Ein Nicht-Resident wird als Starter nur verpflichtet, wenn im Line-up ein Importplatz frei ist, als Ersatzspieler immer. Internationale Turniere haben keine Importregel.

**Residenz:** Nach 4 Jahren in einer Region gilt ein Spieler dort als Resident. Muttersprachler der Region sind sofort Resident. Importe der Standarddatenbank starten mit 2 Jahren Residenz. Bei einem Wechsel in eine neue Region beginnen die Jahre dort bei 0.

### 12.5 Verträge und Buyout

Verträge laufen 1–3 Jahre (Rookies 2) und enden immer in der Offseason. In der Standarddatenbank sind die Enden gestaffelt. Laufzeit bei Verlängerung und Verpflichtung nach Alter: bis 22 Jahre 3, ab 28 Jahre 1, sonst 2 Jahre.

Jeder Vertrag hat einen festen **Buyout**, beim Abschluss aus Marktwert und Laufzeit berechnet (Marktwert × 1,0 / 1,5 / 2,0 bei 1 / 2 / 3 Jahren). Zahlt ein Team den Buyout, muss das abgebende Team annehmen; der Spieler wechselt, wenn er will (Nutzen U). Darunter wird verhandelt (siehe Wechsel zwischen Teams). Die Ablöse fließt in die Finanzen (Zeile „Ablösen ein/aus“) und zählt in Cap-Regionen nicht zum Gehalt; das neue Gehalt zählt sofort.

### 12.6 Vorstandsprofile und Bewertung

Jedes Team hat ein **Vorstandsprofil**, das seine Entscheidungen färbt. Es steht in teams.csv (Spalte `vorstand`); fehlt es, wird es gewichtet zufällig verteilt: Titeljagd häufiger bei hoher Team-REP, Sparkurs bei kleinem Budget, Heimatverein bei einheitlicher Teamsprache.

| Profil | Charakter | Spielerwert OVR/Leistung/REP/Zukunft | Preisgewicht | Angebot | Höchstgebot | Ablöse-Gebot | unter Buyout annehmen |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Titeljagd | kauft fertige Stars | 0,40 / 0,35 / 0,15 / 0,10 | 0,03 | × 1,05 | × 1,4 | × 1,0 | 0,1 |
| Talentschmiede | setzt auf junge Spieler mit hohem Potential, hält einen Talentplatz frei | 0,30 / 0,20 / 0,10 / 0,40 | 0,06 | × 0,95 | × 1,15 | × 0,75 | 0,4 |
| Sparkurs | hält das Budget, verkauft eher | 0,40 / 0,25 / 0,10 / 0,25 | 0,15 | × 0,9 | × 1,05 | × 0,65 | 0,7 |
| Heimatverein | bevorzugt Spieler der eigenen Sprache | 0,40 / 0,25 / 0,20 / 0,15 | 0,06 | × 1,0 | × 1,2 | × 0,85 | 0,3 |

**Saisonleistung** (0–1, 0,5 = so gut wie für den OVR erwartet) aus den Ligaspielen des Jahres: 60 % Notenschnitt gegen die erwartete Note (Notenschnitt der Liga + 0,28 × (OVR − Liga-Ø-OVR)), 20 % MVP-Quote, 20 % Ø-Form. Unter 6 Spielen neutral 0,5.

**Spielerwert** (0–1) aus Sicht des Vorstands: OVR ((OVR − 50)/40), Saisonleistung, Reputation (REP/100) und Zukunft ((Potential − OVR)/15, ab 27 Jahren −0,1 je Jahr), gewichtet je Profil.

**Bewertung** (Preis-Leistung) = Spielerwert − Preisgewicht × (Gehalt + Ablöse / Laufzeit) / Preis-Maßstab − Sprachabzug (+ Talentbonus des Vorstands für Talente). Der Preis-Maßstab ist ein Sechstel des eigenen Gehaltsrahmens, ein teurer Spieler ist für ein armes Team also wirklich teuer. Der **Sprachabzug** ist 0,15 × (1 − K/100) mit dem Kommunikationswert K in der Teamsprache; er sinkt je Jahr, das der Spieler in der Region verbracht hat, um 25 % (nach 4 Jahren 0).

### 12.7 Nutzen U: wie Spieler entscheiden

Jeder Spieler bewertet ein Angebot mit einem Nutzen von 0 bis etwa 1:

```latex
U = 0{,}35 \cdot Gehalt + 0{,}30 \cdot Teamst\ddot{a}rke + 0{,}20 \cdot Spielzeit + 0{,}25 \cdot Heimat
```

- **Gehalt** = Angebot / Forderung, höchstens 1,3 (im Bieterwettbewerb zählt mehr Geld noch).
- **Teamstärke** = (Team-OVR − 60)/30, begrenzt 0–1.
- **Spielzeit** 1 als Starter, 0,3 auf der Bank.
- **Heimat** 1 (Region und Teamsprache passen zur Muttersprache), 0,5 (Region passt), 0 sonst. Heimat zählt seit 05.12.2026 0,25 statt 0,15, damit gute Spieler nicht so leicht in die stärkste Region abwandern.
- Die Gewichte werden auf 1 normiert. Spieler bis 21 gewichten Spielzeit doppelt, Spieler ab 28 Heimat und Gehalt × 1,5. Das aktuelle Team bekommt +0,05 Treue-Bonus (auch das frühere Team, das seinen Ex-Spieler zurückholen will).

**Unzufriedenheit** senkt das U im aktuellen Team: Wer im Jahr weniger als die Hälfte der Spiele des meisteingesetzten Mitspielers gemacht hat, bis zu 0,15 (Bank); wer deutlich unter seiner Forderung verdient, 0,2 × (Forderung / Gehalt − 1). Ab 0,05 gilt ein Spieler als wechselwillig.

### 12.8 Vertragsende und Verlängerung

In der ersten Offseason-Woche laufen alle Verträge mit Endjahr = laufendes Jahr aus. Das Team entscheidet je Spieler, zuerst über die Starter, dann über die Ersatzspieler (Talente zuerst):

1. **Will es ihn halten?** Starter grundsätzlich ja; Ersatzspieler ab 31 nie; Talente (bis 21 Jahre, Potential mindestens 8 über OVR) immer; andere Ersatzspieler nur, wenn der Kader sonst unter 6 fiele.
2. **Gibt es Besseres im Pool?** Ist ein bezahlbarer Vereinsloser derselben Rolle in der Region in der Bewertung um mindestens 0,08 besser, wird nicht verlängert, und das Team bietet in Runde 1 zuerst um ihn. So kann ein Starter mit gutem OVR, aber schwacher Saison abgegeben werden.
3. **Pokern:** Vor der Verlängerung eines Starters prüft das Team die Stars im Pool aller Regionen (ab OVR 85 und Reputation 65, mindestens 3 OVR über dem eigenen Starter, Importplatz frei, bezahlbar ohne das Gehalt des eigenen Spielers). Ist einer da, wartet das Team mit der Verlängerung und bietet zuerst um den Star. Ist er woanders unterschrieben oder die letzte Runde erreicht, holt es den eigenen Ex-Spieler zurück, wenn der will. Kein Pokern, wenn der eigene Starter selbst stark ist (ab OVR 88) oder eine gute Saison hatte (Saisonleistung ab 0,55). Höchstens ein Pokern je Team und Jahr, höchstens 2 Teams je Star (die mit dem besten U für ihn). Stars mit schlechtem Ruf (REP unter 50 bzw. 65) bleiben dadurch gewollt länger vereinslos.
4. **Angebot:** Grundforderung × Angebotsfaktor des Vorstands, nur wenn es in den freien Gehaltsrahmen passt. Der Spieler nimmt an, wenn sein U (minus Bank-Unzufriedenheit) mindestens 0,6 ist.

Wer nicht verlängert wird, ist vereinslos (Pool seiner Region) und hinterlässt eine Lücke; ein Ersatz aus dem eigenen Kader rückt in die Aufstellung.

**Eigene Stars halten (Schritt V8e, Entscheidung 12.12.2026):** Ein eigener Starter ab OVR 80 (`star_halten_ovr`) gilt beim Verlängern als Star.
- Bei Schritt 2 ersetzt ihn ein Vereinsloser nur, wenn er zusätzlich zur besseren Bewertung mindestens 3 OVR besser ist (`star_halten_abstand`). Vorher reichte die Bewertung, also oft einfach der billigere Spieler.
- Bei Schritt 4 darf das Team ihn über den Gehaltsrahmen hinaus verlängern, wie bei Star-Angeboten im Transferfenster: Spielraum = Anteil des Vorstands am Kontostand (`ueber_rahmen_anteil`: Titeljagd 25 %, Heimatverein 10 %, Talentschmiede 5 %, Sparkurs 0), **höchstens 25 % des eigenen Gehaltsrahmens** (`verl_ueber_rahmen_max`). Gewählt, weil die Diagnose (V8d) im Schnitt 156 Tsd. € Angebot gegen 80 Tsd. € freien Rahmen zeigte: Ein Viertel des Rahmens schließt diese Lücke bei typischen Rahmen von 300–600 Tsd. €, ohne dass ein Team dauerhaft weit über seinen Einnahmen bezahlt; ein Sparkurs-Vorstand verlängert weiterhin nur im Rahmen.
- Die gebundenen Gehälter zählen danach voll gegen den Rahmen, das Team hat dann im Transferfenster entsprechend weniger Platz.

### 12.9 Transferfenster

Das **Hauptfenster** liegt in den Offseason-Wochen 2–5, eine Runde pro Woche. In jeder Runde bieten alle Teams gleichzeitig:

1. **Bedarf je Team** in dieser Reihenfolge: Wunsch-Spieler aus Verlängerung und Pokern, unbesetzte Rollen, Kader unter 6, Talentplatz (Talentschmiede), ein Star-Angebot, ein Upgrade. Jedes Angebot braucht einen freien Kaderplatz (höchstens 8) und Platz im Gehaltsrahmen; reserviert wird das Höchstgebot.
2. **Kandidaten** sind alle Vereinslosen (auch Rookies) und alle Spieler anderer Teams mit Vertrag. Seit V9d (13.12.2026) auch bei Teams mit nur 6 Spielern, wenn das Team einen zweiten Spieler derselben Rolle hat oder in einer späteren Runde noch einen finden kann (in der letzten Runde nur mit Ersatz); vorher nur, wenn das Team danach noch 6 Spieler hatte. Fehlt danach ein Spieler, füllt die Notfallregel auf. Gewählt wird je Bedarf der Kandidat mit der besten Bewertung.
3. **Gehalt:** Grundangebot = Forderung × Angebotsfaktor, Höchstgebot = Forderung × Höchstgebot-Faktor des Vorstands. Bieten mehrere Teams, erhöht jedes bis zum zweithöchsten Höchstgebot (höchstens bis zum eigenen): Gute Spieler werden teurer.
4. **Entscheidung:** Ein Vereinsloser nimmt das Angebot mit dem besten U, wenn es die Schwelle der Runde erreicht (0,55 in Runde 1, je Runde 0,1 weniger); sonst wartet er. Ein Spieler unter Vertrag wechselt, wenn das beste U mindestens 0,03 über seinem U im aktuellen Team liegt.

**Upgrade:** Ein Team darf einen Spieler holen, obwohl sein Starter noch Vertrag hat, wenn der Neue den Starter um mindestens 3 OVR und in der Bewertung um die Upgrade-Schwelle des Vorstands übertrifft (Titeljagd 0,06, Talentschmiede und Heimatverein 0,10, Sparkurs 0,15). Der bisherige Starter rückt auf die Bank und wird über die Unzufriedenheit wechselwillig.

**Star-Angebot:** Für einen klar überlegenen Spieler (mindestens 6 OVR über dem Starter) darf ein Team über den freien Rahmen bieten, um einen Anteil seines Kontostands (Titeljagd 25 %, Heimatverein 10 %, Talentschmiede 5 %, Sparkurs 0). Ist der Kader voll, wird der verdrängte Starter verkauft: an das Team, bei dem er am meisten verbessert und Starter wäre (Vertrag passt in dessen Rahmen, Ablöse = Buyout × 0,5, Importplatz frei, U ≥ 0,4). Findet sich keiner, wird sein Vertrag aufgelöst.

**Notfallregel (Woche 6):** Fehlt einem Team eine Rolle, verpflichtet es den besten bezahlbaren Vereinslosen der Region (sonst den günstigsten, gibt es keinen, ein neues Talent) und füllt den Kader auf 6 auf. Danach wird die Aufstellung gesetzt.

**Kleine Fenster:** je eine Runde in der letzten Woche vom Season Opener (vor Split 2) und Mid-Year Masters (vor Split 3). Nur Vereinslose und Ersatzspieler; Teams im laufenden Turnier machen nicht mit; Bedarf nur Lücken, Kader unter 6 und ein Upgrade. Zusätzliche Gehälter eines Jahres höchstens 10 % des Kontostands. Verträge beginnen im laufenden Jahr. Vereinslose nehmen ab U 0,45 an.

### 12.10 Wechsel zwischen Teams

**Ablösen (Entscheidung 13.12.2026, V9d, Vorschlag V9c-3a, Grundlage für den GM-Modus):** Das kaufende Team bietet den Buyout aus dem Vertrag; Ablösen einer Runde zusammen höchstens 50 % des Kontostands. Ab dem Buyout muss das abgebende Team annehmen. Reicht das Geld nicht, bietet es Buyout × Ablöse-Gebot seines Vorstands, aber nur einem Team in **Geldnot** (Kontostand unter 100.000 € oder Zuschuss des Vorstands in der letzten Bilanz; `geldnot_kontostand` in market.csv); sonst gibt es kein Angebot. Jedes Team kauft höchstens 1 Spieler gegen Ablöse je Fenster (`abloese_kaeufe_max`), auch beim Verkauf verdrängter Starter. Der Spieler muss zustimmen (Nutzen U, 12.7: mehr Gehalt, sportlich besseres Team, passende Region und Sprache); ein Wechselwunsch (6.3) senkt seine Hürde. Chronik und Transferseite zeigen die Ablöse.

Ein Team in Geldnot nimmt ein Gebot unter dem Buyout mit einer Chance an: Annahme-Wert des Vorstands + 0,2, wenn es einen Ersatz derselben Rolle hat (höchstens 3 OVR schwächer), + 0,2 für einen Ersatzspieler bzw. − 0,2 für einen Starter. Der Spieler entscheidet danach per U. Ein Spieler wechselt höchstens einmal je Fenster. (Vor V9d bot das kaufende Team immer Buyout × Ablöse-Gebot, und jedes abgebende Team nahm mit dieser Chance an.)

**Chemistry bei Wechseln** (gebaut mit V7, 12.12.2026): Wenn das Fenster schließt, sinkt die Team-Chemistry um 8 je neuem Starter (Vergleich mit den Startern vor der Offseason, nicht unter 0; `chem_neuer_starter` in market.csv), bis es Chemistry pro Spielerpaar gibt.

### 12.11 KI-Bedarf langfristig

Die heutige KI arbeitet mit dem Bedarf aus Lücken, Kaderminimum, Talentplatz, Upgrades und Stars. Langfristig soll sie zusätzlich eine Ziel-Stärke je Rolle verfolgen:

```latex
Bedarf_r = \max(0,\ OVR_{Ziel} - OVR_{eff,r}) + 5 \cdot [Alter \geq 28] + 5 \cdot [Vertrag\ endet]
```

OVR\_Ziel hängt an Liga und Vorstandsprofil. Die Rolle mit dem höchsten Bedarf wird zuerst bearbeitet.

### 12.12 Gehaltsregeln: Mindestgehalt, Salary Cap, Gehaltsanstieg

**Entscheidung 13.12.2026 (Schritt V9):** Jede Region hat Gehaltsregeln, angelehnt an die echten Regeln 2026. Ziel: Dauersieger brechen (höchster Titelanteil eines Teams in einer Liga lag bei rund 80 %). Die Werte stehen in `data/default/salary_rules.csv` (eine Zeile je Region), die Erfolgs- und Stufenwerte in `market.csv`, die Grenze je Vorstand in `boards.csv` (`cap_ueberschreitung`).

**Gehaltsskala und Faktor 0,3:** Unsere Gehälter liegen bei etwa 30 % der echten (V8e, Seed 1, 2026: EPL Ø 65 Tsd. € gegen real rund 240 Tsd. €, Median 59 Tsd. € gegen real rund 165 Tsd. €). Damit Caps im Spiel dieselbe Wirkung haben wie in echt, waren alle Geldwerte der echten Regeln mit **0,3** skaliert. Ausnahme China (siehe unten). Ob die Wirtschaft später auf echte Werte hochskaliert wird, ist offen (Backlog, GM-Modus).

**Entscheidung 19.12.2026 (GM-Plan F1): Geldfaktor 3,3.** Alle Geldwerte werden beim Laden mit `geld_faktor` (market.csv, 3,3) multipliziert: Marktwert-Basis, Rundungsschritte, Startbudgets, Sponsor-Basis, Preisgeld, Staff-Kosten, Mindestgehälter, Cap-Schwellen und Untergrenzen, Geldnot-Grenze. Die Zahlen in den CSV-Dateien und in diesem Dokument bleiben die Grundwerte; im Spiel erscheinen sie × 3,3 (z. B. KEL-Schwelle 600 Tsd. € → 1,98 Mio. €, Marktwert-Basis 10.000 € → 33.000 €). Anteile, Faktoren und Prozente ändern sich nicht. Umgesetzt in GM0, damit alle GM-Phasen mit echten Zahlen getestet werden; Prüfung „Welt gleich bis auf Geld × Faktor“ (17.22).

**Entscheidung 13.12.2026 (Schritt V9b):** Die Cap-Schwellen werden mit **0,24** statt 0,3 skaliert (Mindestgehälter bleiben bei 0,3), weil der Cap mit 0,3 kaum griff (0,4–1,3 Teams mit Steuer je Liga und Jahr). Die Untergrenze bleibt 50 % der Schwelle. Die Grenze für Titeljagd sinkt von 30 % auf **15 %** über der Schwelle. Die Einzel-Obergrenzen in China bleiben in Euro gleich (245 / 154 / 84 Tsd. €; als Anteil der neuen Schwelle 43,75 / 27,5 / 15 %). Der REP-Zuwachs zählt für den Gehaltsanstieg erst ab **+3 REP** in der Saison (`erfolg_rep_ab`), damit nicht fast jeder junge Spieler einen Aufschlag bekommt. Die Tabelle zeigt die Werte seit V9b.

| Region (Liga) | Cap | Schwelle | Untergrenze | Toleranz | Mindestgehalt | Besonderheit | Quelle real 2026 / Hinweis |
|---|---|---|---|---|---|---|---|
| Korea (KEL) | weich | 600 000 € | 300 000 € | 0 | 11 000 € | Star-Rabatt 50 % für bis zu 2 Spieler | 4 Mrd. KRW (ca. 2,5 Mio. €) Top 5, Mindestgehalt 60 Mio. KRW (ca. 38 Tsd. €); Star-Rabatt-Kriterium geschätzt |
| EMEA (EPL) | weich | 480 000 € | 240 000 € | 5 % | 18 000 € | – | 2,0 Mio. €, Toleranz 5 %, Mindestgehalt 60 Tsd. €; Stufen wie Korea geschätzt |
| China (CEL) | weich | 560 000 € | 280 000 € | 0 | 12 000 € | Einzel-Obergrenze nach Stufe | ca. 7 Mio. RMB (ca. 0,9 Mio. €); Schwelle **Spielwert**, Mindestgehalt und Stufen geschätzt |
| Nordamerika (NAPL) | keiner | – | – | – | 20 000 € | – | Mindestgehalt 75 Tsd. $ (ca. 65 Tsd. €) |
| Brasilien und Lateinamerika (LBR) | keiner | – | – | – | 6 000 € | – | keine öffentlichen Regeln; Mindestgehalt geschätzt |
| APAC (PPC) | keiner | – | – | – | 6 000 € | – | keine öffentlichen Regeln; Mindestgehalt geschätzt |

Die echten Werte sind öffentlich berichtete Zahlen der Ligen für 2026 (Pressemeldungen und Berichte zu den Regelwerken), umgerechnet mit gerundeten Kursen; sie sind Richtwerte, keine geprüften Regeltexte. **China:** 7 Mio. RMB × 0,3 wären 270 Tsd. € und lägen unter der Top-5-Summe fast aller CEL-Teams (Ø 489 Tsd. €), fast jedes Team zahlte Steuer. Der Spielwert (V9 700 Tsd. €, seit V9b 560 Tsd. €) setzt die Schwelle relativ zur Liga ähnlich wie in Korea.

**Regeln:**
- **Mindestgehalt:** Kein Vertrag unter dem Mindestgehalt der Region (Anfangsverträge, Verlängerungen, Wechsel, Notfall-Verpflichtungen); jeder Vertrag läuft mindestens eine Saison.
- **Cap-Summe** = Summe der 5 höchsten Gehälter des Kaders (`top_n`). Star-Rabatt: Bis zu `star_rabatt_max` Spieler, die das Star-Kriterium erfüllen, zählen mit (1 − `star_rabatt`); es gilt für die bestbezahlten Stars.
- **Luxussteuer** am Saisonende (Bilanz in Offseason-Woche 1, mit den Verträgen der gespielten Saison), progressiv auf den Teil der Cap-Summe in jeder Stufe, Stufen in Prozent der Schwelle: 100–150 % 25 %, 150–200 % 35 %, 200–250 % 50 %, darüber 60 %. Mit Toleranz beginnt die erste Stufe erst bei Schwelle × (1 + Toleranz).
- **Umverteilung:** Die Steuer einer Liga geht zu gleichen Teilen an die Teams, deren Cap-Summe zwischen Untergrenze und Schwelle liegt. Teams unter der Untergrenze bekommen nichts.
- **China, Einzel-Obergrenze:** Gehalt höchstens S 245, A 154, B 84 Tsd. € (Anteil der Schwelle in `salary_rules.csv`). Stufe S ab REP 85 oder OVR 88, A ab REP 70 oder OVR 82, sonst B (Vorschlag, `stufe_*` in market.csv). Der Spieler misst ein Angebot dann an der Obergrenze, nicht an seiner höheren Forderung.
- **Star-Kriterium (Korea):** mindestens 6 Titelpunkte in den letzten 3 Jahren, nur Titel mit Einsatz. Punkte: Split-Titel 2, Season Opener 3, Mid-Year Masters 4, World Championship 6 (`titelpunkte_*`). Begründung: Ein Spieler braucht drei Split-Titel oder Titel plus internationalen Erfolg, ein World-Championship-Sieg allein reicht.
- **KI je Vorstand:** Ein Team darf mit einem neuen Vertrag oder einer Verlängerung die Cap-Summe höchstens bis Schwelle × (1 + `cap_ueberschreitung`) treiben: Titeljagd 15 % (V9: 30 %), Heimatverein 5 %, Talentschmiede und Sparkurs 0 (mindestens bis zum Beginn der Steuer, also in EMEA bis zur Toleranz). Liegt es schon darüber, darf die Cap-Summe nicht weiter steigen. Die zusätzliche Steuer zählt zu den Kosten des Angebots (Bewertung und freier Rahmen), auch bei der Verlängerung eigener Stars über den Rahmen (V8e).
- **Gehaltsrahmen:** Steuer zählt als Ausgabe, Umverteilung als Einnahme.

**Gehaltsanstieg nach Erfolgen (wichtigster Hebel):** Die Forderung (und damit jede Verlängerung und jedes Angebot) wird mit einem Erfolgsfaktor multipliziert: 1 + Aufschläge für die letzte gebuchte Saison, nur mit Einsatz, höchstens +50 % (`erfolg_*` in market.csv).

| Erfolg der letzten Saison | Aufschlag |
|---|---|
| Split-Titel (je Stück) | +8 % |
| Season-Opener-Sieg | +6 % |
| Mid-Year-Masters-Sieg | +10 % |
| World-Championship-Sieg | +15 % |
| Split-MVP (je Stück) | +6 % |
| All-Pro (je Stück) | +2 % |
| Reputationszuwachs | +1 % je Punkt, erst ab +3 REP in der Saison (seit V9b) |

Begründung: Titel und MVP sind die Erfolge, für die echte Teams nachzahlen müssen; die Reputation fängt Leistung ab, die keinen Titel bringt. Ein Meister mit drei Split-Titeln und Mid-Year-Masters-Sieg kommt auf etwa +34 % plus REP-Zuwachs (meist +5 bis +10), also nahe an der Obergrenze. Das macht einen kompletten Meisterkader rund 40 % teurer und bringt ihn in Cap-Regionen über die Schwelle, in Regionen ohne Cap an den Gehaltsrahmen. Die Obergrenze verhindert, dass einzelne Stars unbezahlbar werden. Dass auch ein großer REP-Zuwachs ohne Titel die Forderung hebt (junge Aufsteiger), ist gewollt; kleine Zuwächse unter +3 zählen seit V9b nicht (vorher hatten rund 70 % aller Spieler einen Aufschlag, danach rund 55 %).

## 13. Standarddatenbank

Die Standarddatenbank (Teams, Kader, Werte, Traits, Coaches) liegt im Godot-Projekt unter `data/default/*.csv` (derzeit `teams.csv` mit Coach und Start-Chemistry, `players.csv` mit allen Rohwerten inklusive Charisma und Potential), nicht in diesem Dokument. Dort wird sie gepflegt. Der [Simulator](https://claude.ai/artifact/XvmGdYHrTw5KKyvjQdMkFw) und seine `data.js` sind nur noch Referenz und werden nicht mehr angepasst. Hier stehen nur die Regeln, nach denen die Datenbank aufgebaut ist.

**Aufbau der Welt:**

- Alle Teams und Spieler sind fiktiv. Realnamen sind optional und können per CSV ergänzt werden.
- Tier-1-Ligen: EPL, NAPL, LBR (mit argentinischen Teams und einzelnen Venezolanern), CEL, PPC und KEL. Spieler und Teamnamen folgen der Kultur der Region; koreanische Importspieler gibt es in allen Ligen, in der EPL nur wenige.
- In Korea tragen Teams Namen fiktiver Konzerne mit augenzwinkernden Firmennamen. Byeol Nebula und DT Signal sind die großen Rivalen.
- Spanische und französische Spieler sitzen vor allem in Tier 2 (LES, LFL).
- Tier 3 enthält die Community-Teams aus dem Discord und das Seniorenteam Silberrücken.
- Rund 95 % der Spieler in EMEA sprechen Englisch.
- Spielerinnen sind über eine Einstellung optional, auch ein komplettes Frauenteam ist möglich.

**Doppelrolle:** Eine Person kann zugleich Spieler und Staff sein. caedral hat Coaching-Erfahrung in Tier 1 und 2 und steht deshalb auch auf dem Mitarbeitermarkt: DRA 74, DEV 70, MOT 72, TAC 80, MAN 68, REP 82, Trait Spieler-Versteher. Wird er als Coach angeheuert, beendet er seine aktive Karriere. Das gilt allgemein für ältere Spieler mit hohem Macro und Charisma.

**Spielerinnen:** Geschlecht ist ein Datenfeld ohne Einfluss auf die Werte. Ziel ist, dass ein komplettes Frauenteam möglich ist; eine feste Quote gibt es nicht. Der Generator macht rund 8 % der neuen Spieler zu Spielerinnen. Als sanfte Regel achtet er beim Anlegen der Welt und bei den Rookies eines Jahres darauf, dass jede Rolle in jeder Region auf etwa 3 Spielerinnen kommt (Teams oder vereinslos in der SoloQ): Beim Anlegen kommen dafür Spielerinnen als Talente in den Pool, bei den Rookies wird ein Talent dieser Rolle eine Spielerin, ohne zusätzliche Talente. Nach Transfers wird nicht nachgefüllt; wechseln Spielerinnen auf natürliche Weise in andere Regionen, ist das in Ordnung. Spielerinnen sind eine Einstellung, standardmäßig an. Ist sie aus, erzeugt der Generator keine Spielerinnen und Trainerinnen. Die Spielerinnen der Standarddatenbank werden dann mit gleichen Werten und Gamertags als Spieler geführt, ihre Realnamen werden neu erzeugt.

### 13.1 Coaches und Staff

Nicht jedes Team hat einen vollen Staff. Titeljäger leisten sich bis zu fünf Mitarbeiter, Sparkurs-Teams nur einen Head Coach. Marshmallowfunk hat in Tier 3 gar keinen. Ohne Head Coach gelten alle Coachwerte als 30. Die naheliegende Verstärkung wäre caedral.

### 13.2 Namenspool

| Art | Noch freie Namen |
| --- | --- |
| Koreanische Kultur | Mugunghwa |
| Aus dem Chinesischen | Longjing |
| Vom Realnamen abgeleitet | TaeTae, MinJ, Haobro, KaiKai, Yutongg, Dohyunn |
| Aus dem Englischen | Ashfall, Lowtide, Sundial, Overcast |

Die übrigen Pool-Namen sind in den Tier-1-Kadern vergeben.

Der Generator nutzt dieselben vier Muster für neue Spieler: Kulturbegriffe der Herkunftsregion, Lehnwörter, Spielereien mit dem Realnamen (Verdopplung, Kürzel, angehängte Buchstaben) und englische Wörter.

Vor einer Veröffentlichung werden alle Namen mit Leaguepedia abgeglichen, damit kein fiktiver Spieler oder Coach wie ein echter heißt. Kurze englische Wörter wie Apex oder Echo sind dabei am anfälligsten.

### 13.3 Namensabgleich mit Leaguepedia

Alle Gamertags, Staff-Namen, Teamnamen und der Namenspool wurden am 15.11.2026 mit den Tabellen Players und PlayerRedirects von [Leaguepedia](https://lol.fandom.com) abgeglichen. Amateure ohne Leaguepedia-Seite sind darin nicht erfasst.

**Ersetzt (generierte Namen und Pool):** 48 Treffer: 31 Spieler, 8 Staff-Namen und 9 Pool-Namen. Tatu und Crown waren schon vorher ersetzt. Alle Ersatznamen wurden erneut geprüft und sind frei. Die Teamnamen hatten keine Treffer.

**Offen (deine eigenen Spieler):** Diese Namen gibt es schon. Die Entscheidung, ob sie bleiben, liegt bei dir.

| Name | Team | Treffer auf Leaguepedia |
| --- | --- | --- |
| Joker | Cloud 7 | Coach aus Korea, Top aus Vietnam |
| Lotus | Longteng Dragonforge | 5 Treffer in Europa, Asien und Kanada |
| Tempest | Longteng Dragonforge | Mid aus den USA, Bot aus Mexiko |
| Thanos | Cloud 7 | Bot aus den USA |
| Cipher | DT Signal | Mid aus dem Libanon |
| Reign | Byeol Nebula | Coach aus Chile (ReigN) |
| Zeph | Byeol Nebula | Coach aus Frankreich |
| Crest | Byeol Nebula | Coach aus Italien |

Vier Namen mit Treffern in derselben Region oder bei bekannten Spielern sind umbenannt: hype heißt jetzt HypeTrain, Eclipse Yueshi („Mondfinsternis“), Raven Wuya („Rabe“) und Titan Taishan (der heilige Berg Tai). Die übrigen acht bleiben, weil die Treffer unbekannte Amateure aus anderen Regionen sind.

Ohne Treffer: yawn, CrownGG, Gumigo, Shyraa, caedral, Drift, Onyx. Die Namen von Marshmallowfunk sind eure eigenen Handles und bleiben unabhängig von Treffern.

## 14. CSV-Import

Die gesamte Welt wird aus sieben CSV-Dateien geladen. Die Standarddatenbank mit fiktiven Teams nutzt dasselbe Format. Wer echte Teams will, ersetzt oder ergänzt die Dateien.

**Regeln:**

- Trennzeichen ist das Komma, Listen innerhalb eines Feldes werden mit Semikolon getrennt.
- Die `id` verknüpft die Dateien. Gleiche `id` wie in der Standarddatenbank überschreibt, neue `id` fügt hinzu.
- Fehlende Werte werden generiert. Fehlen zum Beispiel `charisma` oder `potential`, würfelt das Spiel passend zu Alter und OVR.
- Rollen sind `TOP`, `JGL`, `MID`, `ADC`, `SUP`. Jedes Team braucht mindestens einen Spieler pro Rolle und höchstens 8 Spieler.
- Beim Import prüft das Spiel alles und zeigt eine Fehlerliste mit Zeilennummern, statt abzustürzen.

**teams.csv**

```csv
id,name,short,league_id,language,budget,reputation,fans,coach_id
T01,Nordlicht Esports,NLE,L01,en,2500000,72,180000,C01
T02,Iron Wolves,IWV,L02,de,600000,61,45000,C02
```

**players.csv** (champ\_pool als Champion:Mastery, traits als Liste)

```csv
id,name,nickname,team_id,role,age,gender,language,english,mechanics,laning,macro,teamwork,mental,reputation,charisma,potential,traits,champ_pool
P001,Jonas Berg,Frostbite,T01,MID,22,m,de,85,85,80,75,60,70,68,55,88,Clutch Player;Lane Bully;Carry,Azir:92;Orianna:88;Sylas:80
P002,,Shyraa,,MID,23,f,de,85,72,70,60,62,66,70,90,78,Fan Favorite;Medienprofi,Akali:85;LeBlanc:82;Qiyana:78
```

`name` (Realname) und `team_id` dürfen leer sein. Leere `team_id` bedeutet vereinslos in der SoloQ der Region, die aus der Sprache abgeleitet wird.

**staff.csv** (Coaches, Analysts, Scouts und Psychologen; Werte, die eine Rolle nicht hat, bleiben leer; language als Liste)

```csv
id,name,team_id,role,age,language,drafting,development,motivation,tactics,man_management,analysis,data,judgement,network,psychology,talk,reputation,traits
C01,Elena Haas,T01,head_coach,34,en,82,64,70,77,68,,,,,,,71,Meta-Leser
S01,Mateo Ruiz,T01,scout,41,es;en,,,,,,,,78,65,,,52,
```

**champions.csv** (role\_tags als Liste, archetypes als Archetyp:Gewicht)

```csv
id,name,role_tags,archetypes,meta_tier
CH01,Orianna,MID,Control:3;Teamfight:3;Scaling:2,A
CH02,Sejuani,JGL;TOP,Engage:3;Teamfight:2,S
```

**traits.csv** (Effekte als Bausteine mit Schlüssel=Wert-Parametern, damit neue Traits ohne Code entstehen; Bausteine siehe Traits)

```csv
name,art,effekte,tooltip
Clutch Player,positiv,stat_bonus|stat=mec|wert=5|kontext=druck;schwankung|faktor=0.5|kontext=druck,"In Playoffs und Entscheidungsspielen +5 Mechanics und nur halb so große Schwankung."
Lane Bully,positiv,stat_bonus|stat=lan|wert=5|phase=laning;gank_anteil|wer=killer|wert=-0.08,"+5 Laning in der Lane-Phase."
```

**leagues.csv** (teams = Teamzahl im Standard, teams\_einstellung = Teamzahl, wenn eine Einstellung sie ändert; format\_split1–3 = Format-Preset je Split im originalgetreuen Modus (`LeagueFormats`; für die CEL mit 16 Teams gilt die Variante `<id>_16`), noch nicht gebaute Formate als `geplant:name`; first\_stand, mym, worlds = feste Plätze ohne Zusatzplätze aus Turnieren; tier1\_modell = Verhalten im Modell „Wie 2026“: `franchise` (geschlossen) oder `gast` (Gastplätze werden in der Offseason verteidigt); gastplaetze = Zahl der Gastplätze; parent = Liga, in die Talente aufsteigen)

```csv
id,name,region,tier,teams,teams_einstellung,format_split1,format_split2,format_split3,opener,mym,worlds,tier1_modell,gastplaetze,parent
KEL,KEL,Korea,1,10,,geplant:kel_cup,kel,geplant:kel_legend_rise,2,2,3,franchise,0,
CEL,CEL,China,1,14,16,geplant:cel_gruppen3,geplant:cel_gruppen2,geplant:cel_ascend_nirvana,2,2,3,franchise,0,
```

Die Spalte `league` in teams.csv enthält die `id` der Liga. Beim Laden meldet das Spiel unbekannte Ligen, abweichende Tiers, falsche Teamzahlen, unbekannte Formate und ein unbekanntes `parent` als Warnung.

**chemistry.csv** (optional; Start-Chemistry einzelner Paare, alle anderen starten nach den normalen Regeln)

```csv
player_a,player_b,chemistry
P101,P102,80
P102,P103,80
```

In players.csv darf `language` eine Liste sein, zum Beispiel `en;ko`.

Die Champions in champions.csv sind eigene Figuren (Entscheidung 02.01.2027, Kapitel 1).

## 15. Oberfläche

Die Oberfläche zeigt die Welt, verändert aber nichts an der Simulation. Sie liest nur; Weiterspielen, Neues Spiel, Laden und Speichern laufen im Hintergrund-Thread mit Overlay. Ergebnisse und Prüfwerte bleiben dadurch gleich. Vorbilder sind Football Manager (Oberleiste, Spielerprofil, Form der letzten 5 Spiele), Teamfight Manager 2 (Werte-Balken mit Liga-Mitte, Taktik) und Crusader Kings 3 (Charakterseite, Tooltips mit Links). Der Bauplan steht in `docs/PLAN_UI.md` (Schritte UI1–UI4, vor V7; Entscheidung 05.12.2026).

### 15.1 Hauptmenü

- **Neues Spiel:** Modus wählen (GM; Career ausgegraut „kommt später“), dann Liga wählen (Reiter je Tier-1-Liga mit Region) und Team wählen. Die Team-Karten zeigen Wappen, Kader-OVR mit Rang in der Liga, Vorstandsprofil, Budget, Teamsprache und die Erwartung des Vorstands (Titelkandidat, Playoffs, Mittelfeld); der Tooltip nennt die Saisonziele. Seed optional (vorbelegt mit einem Zufallswert), GM-Name optional. Ab GM1 (19.12.2026) wird die Welt zum Seed schon beim Öffnen angelegt, damit Vorstand und Budget auf den Karten genau die des Spiels sind. Danach die Seite **Spiel-Einstellungen**: je Gruppe (Welt, Vorstand und Entlassung, Autopiloten, Ablauf, Anzeige) jede Einstellung als Zeile mit Feld, Standard und Kennzeichnung „nur beim Start“ bzw. „auch später änderbar“; was noch nicht wirkt, ist ausgegraut mit „kommt später“ und Tooltip. Der Seed steht dort nur zur Ansicht (er wird auf der Teamwahl gesetzt, weil die Karten davon abhängen). „Standard wiederherstellen“, „Zurück zur Teamwahl“, „Spiel starten“.
- **Spiel-Einstellungen im laufenden Spiel** (Menü › Einstellungen): dieselbe Liste; „laufend“ änderbar und sofort wirksam, „nur Start“ zur Ansicht. Das Hauptmenü › Einstellungen enthält nur noch die Oberfläche (Skalierung, Tooltip-Zeiten).
- **Modale Dialoge** (Speicher-Abfrage, Rückfragen, Speichern) haben einen dunklen, halbtransparenten Hintergrund (`UiPalette.MODAL_SHADE`, 19.12.2026).
- **Speicher-Abfrage** (GM1): Beim Beenden, Schließen des Fensters, Laden oder neuen Spiel fragt das Spiel „Speichern / Nicht speichern / Abbrechen“, wenn sich seit dem letzten Speichern, Laden oder Autosave etwas geändert hat. Die Liste der Spielstände zeigt den GM-Namen und markiert Spiele mit sichtbaren verdeckten Werten (◉).
- **Laden** (Liste der Spielstände; ältere Spielstände ohne „dein Team“ fragen nach dem Team), **Einstellungen** (Spieleinstellungen wie Tier-1-Modell, Formate, Burnout, Spielerinnen, Autosave; noch wirkungslose ausgegraut; dazu UI-Skalierung, später Tooltip-Zeiten), **Beenden**.
- **Weiterspielen** erscheint, sobald ein Spiel geladen ist (zurück aus dem Spielrahmen).
- **Entwicklung** (nur im Debug-Build): die bisherigen Bildschirme Match, Saison und Welt. Die Debug-Szenen bleiben unverändert erreichbar (F6).
- Entscheidung 05.12.2026: UI-Einstellungen (Skalierung, später Tooltip-Zeiten) stehen in `user://ui.cfg`, nicht im Spielstand.

### 15.2 Spielrahmen

Eine Oberleiste wie im Football Manager mit Bereichen und Unterseiten:

| Bereich | Unterseiten |
| --- | --- |
| Portal | Übersicht, Nachrichten, Kalender |
| Kader | Kader, Aufstellung, Training, Taktik (Platzhalter) |
| Markt | Vereinslose, Transfers, Verträge |
| Wettbewerbe | Übersicht (Kachel je Liga und Turnier), Liga-Seite mit Reitern, Season Opener / Mid-Year Masters / World Championship |
| Verein | Finanzen, Vorstand, Coach |
| Welt | Ligen, Statistiken, Historie, Lexikon |

Rechts stehen Datum, Woche und Phase und ein großer **Weiter**-Knopf (eine Woche oder bis Phasenende). Zurück und Vor funktionieren wie im Browser. Spätere Seiten (Scouting, Angebote) stehen ausgegraut im Menü. Das gewählte Team ist „dein Team“: Es bestimmt Startseite und Hervorhebung; Entscheidungen trifft vorerst weiter die KI. „Dein Team“ steht im Spielstand (Entscheidung 05.12.2026, Speicherformat 16).

- **Tasten** (Entscheidung 05.12.2026): Leertaste = Weiter (eine Woche), Alt+Pfeil links/rechts und Maustasten 4/5 = Zurück/Vor. F-Tasten für Bereiche kommen, wenn die Seiten feststehen.
- **Kalender** (Entscheidung 05.12.2026): eine Liste mit einer Zeile je Woche (Phase, Spiele deines Teams), die aktuelle Woche hervorgehoben.
- **Match- und Saison-Bildschirm** werden in Wettbewerbe weiterverwendet und ans Theme angepasst (Entscheidung 05.12.2026).
- **Wettbewerbe** (Entscheidung 06.12.2026, UI2b): Die Übersicht zeigt je Liga (nach Tier) und je internationalem Turnier eine Kachel statt aller Tabellen untereinander. Die Liga-Seite hat die Reiter Übersicht (Meister, Bilanz des Meisters, Tabellenerster, Split-MVP, Spiele, Ø Spieldauer, Kills pro Spiel, kürzestes und längstes Spiel, meiste Kills in einem Spiel, je mit Link aufs Match), Tabelle, Playoffs und Statistiken (Spieler: Spiele, MVPs, KDA, Kills pro Spiel, Kill-Beteiligung, Gold pro Minute, Ø Note; Teams: Siegquote, Kills pro Spiel, Gold pro Minute, Drachen pro Spiel, Ø Spieldauer), dazu die Split-Auswahl 1–3 des laufenden Jahres. Vorbild: Liga-Seiten von Games of Legends. Gezeigt wird nur, was die Simulation erfasst; fehlende Werte stehen im Backlog.
- **Match-Seite aus Links** (Entscheidung 06.12.2026, UI2b, überarbeitet mit UI2c): Spiele des laufenden Jahres öffnen eine Match-Seite im Spielrahmen mit dem angeklickten Spiel aufgeklappt. Kopf mit dem echten Wettbewerb (z. B. „World Championship · Swiss Stage · Runde 2 · 1-0 · Bo1“), Teams als Links und Serienstand; je Spiel Kennzahlen, Goldverlauf pro Minute (Golddifferenz, Markierung bei Minute 14), Spielverlauf und Bewertungen mit Spieler-Links. Zurück über den Rahmen, kein eigener Zurück-Knopf. Spiele früherer Jahre sind nicht gespeichert (Speicherregeln) und deshalb nicht klickbar. Der alte Match-Bildschirm bleibt unter „Entwicklung“.
- **Turnierbaum oder Liste** (Entscheidung 06.12.2026, UI2c): Liga-Playoffs und Season Opener, Mid-Year Masters, World Championship stehen standardmäßig als Turnierbaum (vorhandene Bausteine), umschaltbar auf eine Liste („Baum / Liste“ oben rechts). Die Wahl merkt sich das Spiel in `user://ui.cfg`, nicht im Spielstand. Die Swiss Stage steht je Runde nach Bilanz vor dem Spiel gruppiert. Jede gespielte Serie im Baum öffnet das Match.
- **Liga-Statistiken** (Entscheidung 06.12.2026, UI2c): oben Bestenlisten (Top 5: MVPs, KDA, Kill-Beteiligung, Gold pro Minute, Ø Note), darunter die volle Tabelle; beide mit dem Filter „mindestens X Spiele“, Standard die halbe Spielzahl des Splits (Team mit den meisten Spielen). Teams als Wappen und Kürzel mit Link.

### 15.3 Spielerakte und Teamseite

Jeder Spielername ist ein Link auf die Spielerakte:

- **Kopf:** Name, Gamertag, Alter, Herkunft und Sprachen, Team, Rolle, Status (Starter, Ersatz, vereinslos), OVR groß, Potential als Sterne, Reputation. Das Potential steht für alle Spieler als Sterne mit dem Hinweis „Schätzung, Scouting kommt später“ (Entscheidung 05.12.2026).
- **Werte** als Balken mit der Liga-Mitte (mittlere 50 % der Starter derselben Rolle) als grauem Band. Die Schlüsselwerte der Rolle (die zwei wichtigsten im OVR, bei Gleichstand alle gleich gewichteten, also 2–3) stehen fett mit einem kleinen Punkt davor wie im Football Manager; die genauen Gewichte zeigt die Seite nicht mehr, nur der Tooltip unter „So wird gerechnet“ (Entscheidung 12.12.2026, vorher „×0,35“ neben jedem Wert). Der Overall-Balken steht bündig darunter.
- **Traits** zeigen ihre Art an Farbe und Symbol: ▲ positiv (grün), ◆ gemischt (gelb), ▼ negativ (rot), mit kleiner Legende (Entscheidung 06.12.2026).
- **Form der letzten 5 Spiele** nach Serie gruppiert („KEL Split 3 · Playoffs · Finale vs GFB 1:3 Bo5“), Gegner als Team-Link, jedes Spiel öffnet das Match; Liga- und Turnierspiele. Kurve und Liste in derselben Reihenfolge, ältestes Spiel zuerst (Entscheidung 06.12.2026).
- **Traits** mit Tooltip, **Saisonform** (Spielerform, Team-Moral, Zuschlag), **Form der letzten 5 Spiele** als Kurve, **Saisonstatistik**, **Vertrag** (Gehalt, Ende, Buyout, Marktwert), **Karriereverlauf** je Jahr.
- **Erfolge** zeigen Titel des laufenden Jahres sofort, sobald der Wettbewerb entschieden ist (Split-Titel, Finale, MVP, All-Pro, Turnierplatzierungen), aus den gespeicherten Ergebnissen des Jahres plus Chronik (Entscheidung 06.12.2026, vorher erschienen Titel erst am Jahresende). Akte und Chronik zählen Titel für den ganzen Kader zum Zeitpunkt des Titels; Spieler ohne Einsatz im Wettbewerb bekommen den Zusatz „ohne Einsatz“ (z. B. „1× Liga-Titel (ohne Einsatz)“). Den Reputations-Bonus gibt es nur mit Einsatz (Entscheidung 06.12.2026, siehe 12.2).
- Verdeckte Werte (Professionalität, Charisma, Potential als genaue Zahl) nur als Debug-Info mit dem Hinweis „Debug“; später über Scouting als Spanne.
- **Porträts und Wappen:** vorerst Platzhalter, Initialen auf der Teamfarbe (Entscheidung 05.12.2026). **Entscheidung 19.12.2026 (GM-Plan F2):** SVG-Wappen für alle Teams und ein Wappen-Baukasten im Spiel, beide aus denselben Bausteinen (Form, Muster, Symbol, Teamfarben). Stil und Musterreihe entwirft der Designer extern; Umsetzung danach in GM7. Bis dahin wird daran nichts gebaut. **Nachtrag 19.12.2026:** Die SVG-Wappen der 60 Tier-1-Teams liegen vor (Generator `tools/crests/`, Vorschau `docs/wappen/`) und werden angezeigt. Die Teamfarbe in teams.csv kommt aus dem Wappen: Hauptfarbe, wenn sie auf dem dunklen Hintergrund lesbar ist, sonst Zweitfarbe oder Symbolfarbe. Der Baukasten im Spiel bleibt für GM7. Die Teamfarbe steht in teams.csv (Spalte `farbe`, Hex wie `#C8102E`); fehlt sie, wird sie aus dem Teamnamen erzeugt (gleicher Name, gleiche Farbe).

Die Teamseite ist analog aufgebaut: Kopf mit Liga, Teamsprache, Vorstand, Reputation, Budget, Team-OVR, Chemistry und Moral; dazu Aufstellung, Kader, letzte Serien, Finanzen und Titel.

### 15.4 Bedienung

- **Einheitliches Theme:** dunkel, eine Akzentfarbe, dazu Signalfarben für Werte und Ergebnisse. Entscheidung 05.12.2026: Akzent vorerst Blau (#5B93FF) als ein zentraler Wert, aus dem alle Akzent-Töne abgeleitet werden.
- **Schrift:** Inter (SIL Open Font License 1.1), Lizenzdatei im Repo; Ziffern gleich breit (Entscheidung 05.12.2026).
- **Knöpfe** leuchten beim Hover auf und geben beim Klick kurzes Feedback (Tweens).
- **Tabellen** sind sortierbar; Namen und Teams sind Links. Werte stehen genau unter ihrem Kopf: Zahlen rechtsbündig, Text linksbündig, Bausteine (Sterne, Sprachen, Rollen) zentriert; keine internen Nummern (Entscheidung 06.12.2026). Wie im Football Manager hat die Namensspalte eine feste Breite und die Datenspalten stehen direkt daneben; eine Tabelle darf schmaler als die Seite sein, zu lange Namen werden abgeschnitten (Entscheidung 06.12.2026, UI2c).
- **Hervorhebungen** (z. B. die Kachel deiner Liga) ergänzen nur einen Rand in der Akzentfarbe am Stil aus dem Theme; Farbe und Innenabstand bleiben (Entscheidung 06.12.2026).
- **Geld** (Entscheidung 06.12.2026): ein Formatierer für das ganze Spiel (`scripts/ui/ui_format.gd`). In Tabellen kurz („116k €“, „1,29 Mio. €“), in Akte und Teamkopf ausgeschrieben („116.000 €“).
- **Rollen** als kleines Badge mit fester Farbe je Rolle, zentral in `UiPalette.ROLE_COLORS` (Entscheidung 06.12.2026).
- **Potential** auch in Tabellen als Sterne mit halben Sternen; Sterne mit geglätteten Kanten (Entscheidung 06.12.2026).
- **Form** vor dem ersten Spiel als „–“ statt 0.0 (Entscheidung 06.12.2026).
- **Sprachen** (Entscheidung 06.12.2026): kleine Flagge der Herkunft, Kürzel der Muttersprache und Englisch als Zahl. Die Zuordnung Muttersprache (und, wo nötig, Region) → Flagge steht als Daten in `data/default/flags.csv` (z. B. Englisch in Nordamerika → USA, sonst Großbritannien). Fehlt eine Flagge, steht ein neutraler grauer Platzhalter. Die Flaggen stammen aus flag-icons (MIT-Lizenz, `assets/flags/LICENSE.txt`).
- **Skalierung** für 1080p und 1440p, zusätzlich als Einstellung.

### 15.5 Tooltips und Lexikon

Tooltips verhalten sich wie in Crusader Kings 3:

1. Sie erscheinen nach einer kurzen Pause (etwa 0,4 s).
2. Bleibt die Maus länger (etwa 1,5 s), läuft unten rechts ein kleiner Ladebalken; danach ist der Tooltip fixiert.
3. Im fixierten Tooltip sind Begriffe Links: Hover öffnet einen verschachtelten Tooltip mit demselben Verhalten, beliebig tief; Klick öffnet den Eintrag im Lexikon.
4. Verlässt die Maus den Tooltip, schließt er nach einer kurzen Gnadenzeit; verschachtelte schließen von innen nach außen.

Die Texte sind Daten (`data/default/lexikon.csv` mit id, kategorie, titel, kurz, details; Links als `[[id]]` oder `[[id|Text]]`). Traits, Werte, Vorstandsprofile und Ligen erzeugen ihre Einträge automatisch aus den vorhandenen CSV-Dateien. Die handgeschriebenen Einträge werden aus diesem Dokument kurz und spielerfreundlich vorformuliert und dann vom Designer gelesen (Entscheidung 05.12.2026).

**Festlegungen beim Bau (Entscheidung 06.12.2026):**

- Zeiten sind Einstellungen im Hauptmenü (Verzögerung, Standard 0,4 s; Fixieren nach weiteren 1,5 s), gespeichert mit den UI-Einstellungen, nicht im Spielstand.
- Ein verschachtelter Tooltip wird wie der erste fixiert: Die Maus bleibt auf dem Link, bis der Balken voll ist; erst dann darf sie hinein. Gnadenzeit 0,1 s bei losen, 0,35 s bei fixierten Tooltips. Esc oder ein Klick daneben schließt alle.
- Fixierte Tooltips haben einen Rand in der Akzentfarbe; Links sind an der Akzentfarbe erkennbar.
- ~~Wo eine Zahl berechnet ist, zeigt der Tooltip vor dem Lexikontext die Rechnung mit den echten Werten.~~ Ersetzt durch die Richtungsentscheidung vom 06.12.2026 (unten).

**Richtungsentscheidung Tooltips (06.12.2026):**

- Tooltips erklären in Worten, ohne Formeln: Titel, höchstens 2–3 kurze Sätze, was der Wert hier für diesen Spieler oder dieses Team bedeutet (z. B. „liegt über der Liga-Mitte der Tops“, „einer der wichtigsten Werte für Top“), keine Rechenwege und keine Gewichte wie ×0,25. Am Ende steht der Link „Mehr im Lexikon“.
- Verschachtelte Links bleiben (das CK3-Gefühl), aber nur auf Begriffe, nicht auf Formeln.
- Rechenwege mit den aktuellen Zahlen (z. B. Zuschlag, OVR, Chemistry, Coach-Werte) stehen in einem aufklappbaren Teil „So wird gerechnet“: Im fixierten Tooltip klappt ein Klick darauf den Rechenweg auf und zu; darunter folgen die allgemeinen Formeln aus dem Lexikon.
- Beispiel Saisonform-Zuschlag: „Crest spielt gerade etwas besser als der eigene OVR. Die eigene Form ist über dem Schnitt, und die Team-Moral ist ausgeglichen. Gegen Saisonende wird dieser Effekt größer.“ Die Texte vermeiden Pronomen (Spielerinnen und Spieler).
- Lexikon-Einträge sind zweistufig: oben „Kurz“ (wie der Tooltip, für Spieler), darunter aufklappbar „So wird gerechnet“ mit Formeln, Zahlen und Rechenweg. In `lexikon.csv` als zwei Spalten `kurz` und `details`. Automatische Einträge legen ihre Zahlen aus den Daten (OVR-Gewichte, Vorstandsgewichte, Importe, Budget) unter die Details.
- Lexikon-Kategorien: Werte, Traits, Teamwerte, Match, Markt, Wettbewerbe. Automatische ids: `wert:<Kürzel>` (mit den OVR-Gewichten je Rolle), `rolle:<Rolle>`, `trait:<Name>`, `vorstand:<id>`, `liga:<id>`. Steht eine automatische id auch in lexikon.csv, ersetzt der CSV-Kurztext die Beschreibung; die Zahlen aus den Daten kommen unter die Details.
- Die Lexikon-Seite liegt unter Welt › Lexikon (Adresse `welt/lexikon/<id>`) mit Suche, Kategorien, Liste und „Verweise hierher“; Zurück/Vor über den Spielrahmen.
- Teamnamen im Turnierbaum sind Links auf die Teamseite; Klick auf das Kästchen öffnet weiter das Match. Bei neu gesetzten Liga-Playoffs (Viertelfinale noch offen) steht an den offenen Linien ein Hinweis „?“, der den Setzplatz erklärt.

### 15.6 Seiten für den GM-Modus (UI4)

Die Seiten zeigen vorerst nur an; Aktionen kommen mit dem GM-Modus (Aufstellen und Training seit 30.12.2026, Verlängern mit GM3, Angebote mit GM4).

**Festlegungen beim Bau (Entscheidung 12.12.2026):**

- Verein › Finanzen zeigt die Bilanz des letzten gebuchten Jahres (Offseason-Woche 1) und den Verlauf aller Jahre als Liniendiagramm (Budget nach der Bilanz, Einnahmen, Ausgaben). Der Gehaltsrahmen ist derselbe, mit dem die KI auf dem Markt rechnet; „belegt“ sind die Verträge, die über die laufende Saison hinaus gelten.
- Verein › Vorstand beschreibt das Profil in Sätzen, die aus `boards.csv` entstehen (keine Zahlen außer Prozent und Faktor der Rücklage). Ziele und Zufriedenheit sind Platzhalter bis zum GM-Modus; der Coach-Vertrag bis zum Mitarbeitermarkt (V9).
- Markt › Verträge: „wechselwillig“ ist dieselbe Unzufriedenheit, mit der die Simulation entscheidet, ob ein Spieler auf den Markt kommt (Schwelle `wechselwillig_ab`); die Forderung ist die aktuelle mit Reputation und Saisonleistung.
- Markt › Transfers liest eine Wechselliste aus der Chronik: Jeder Wechsel (Fenster Season Opener, Mid-Year Masters, Hauptfenster, Notfall in Offseason-Woche 6) wird mit Spieler, Rolle, von, nach, Ablöse, Gehalt, Fenster und OVR beim Wechsel aufgezeichnet. Ein Transferjahr umfasst die kleinen Fenster der Saison und das Hauptfenster danach. Nur Aufzeichnung, die Simulation ändert sich nicht.
- Portal › Kalender zeigt das Jahr nach Phasen und Wochen mit den Transferfenstern; kommende Spiele nur aus dem Liga-Spielplan, weil Playoff- und Turniergegner erst nach dem letzten Spieltag bzw. der Auslosung feststehen.
- Teamwappen: zuerst `assets/logos/<Kürzel>.svg` (ab 19.12.2026, alle 60 Tier-1-Teams; Import-Skalierung 3 = 360 px, Mipmaps), dann `<Kürzel>.png` (quadratisch, ab 256 px, transparent); ohne Datei zeigt das Wappen die Initialen auf der Teamfarbe (z. B. Tier-3-Teams MMF, SBR). Anleitung `assets/logos/LIESMICH.txt`.
- Nachbesserung (12.12.2026): Finanzen sagen „für nächste Saison gebunden“ statt „belegt“; der Verlauf ist erst ab zwei Bilanzen ein Diagramm. Transfers starten im letzten Fenster mit Wechseln, chronologisch (neueste oben), mit Woche und Alter beim Wechsel. Der Kalender zeigt den restlichen Spielplan und alle Ergebnisse des Jahres mit Match-Link.
- Teil B (12.12.2026): Welt › Historie zeigt je Jahr Turniersieger, Meister aller Ligen, Auszeichnungen, Rücktritte bekannter Spieler (OVR ab 75, ein großer Titel oder Reputation ab 60) und die größten Transfers. Welt › Statistiken zeigt ewige Bestenlisten (Titel von Spielern und Teams, MVPs, Ligaspiele als Maps). Portal › Übersicht hat „Neuigkeiten der Woche“ als Vorstufe zum Postfach. Dafür behält die Chronik die Erfolge und die Reputation zurückgetretener Spieler und die Ligaspiele je Spieler und Jahr.
- Hall of Fame: noch nicht entschieden. Die Seite zeigt als Entwurf die Kandidaten nach Legendenstatus (mindestens 3 große Titel mit Einsatz, World Championship doppelt), aktive und zurückgetretene. Offen: Aufnahme erst nach dem Rücktritt, weitere Kriterien (MVPs, All-Pro, Spiele, Reputation), eigene Hall of Fame je Region.

**Wochenablauf (Entscheidung 30.12.2026, GM2):**

- **Vor-Spiel-Bildschirm:** Mit „Vor eigenen Spielen anhalten“ (Standard an) hält Weiter vor jeder eigenen Serie, in Liga, Playoffs und Turnieren. Der Bildschirm zeigt Gegner mit Wappen, Wettbewerb, Stufe und Bo-Format, beide Aufstellungen mit OVR und Form, die eigene Chemistry und Warnungen (Formtief, Wechselwunsch, niedrige Zufriedenheit, ungültige Aufstellung). Die Aufstellung ist dort änderbar. „Spielen“ läuft bis zum nächsten Halt weiter; „Rest der Woche ohne Halt“ spielt die Woche zu Ende.
- Andere Seiten bleiben beim Halt erreichbar; der Weiter-Knopf heißt dann „Zum Spiel“. Speichern geht auch mitten in der angehaltenen Woche.
- **Taktik** ist eine ausgegraute Seite mit Hinweis und ohne Einfluss.
- **Nachrichten je Woche:** eine Nachricht mit allen Ergebnissen der eigenen Serien; dazu neue Wechselwünsche, Spieler, deren Zufriedenheit unter 45 fällt, und Umschwünge der Team-Moral (Grenzen in `morale.csv`). Nachrichten, die älter als ein Jahr sind, verschwinden zum Jahreswechsel.

## 16. Ausblick: Was noch kommt

Dieses Kapitel fasst zusammen, was als Nächstes gebaut wird und welche Systeme aus diesem Dokument noch fehlen. Die Einzelpunkte stehen als Checkliste im Kapitel Backlog.

### 16.1 Nächste Schritte

**Als Nächstes (Entscheidung 01.01.2027): Match-Erlebnis** vor GM3, Plan mit Phasen M0–M6 und den Entscheidungen vom 02.01.2027 in `docs/PLAN_MATCH.md`.

1. **Oberfläche UI3–UI4** (eingeschoben vor V7, siehe Kapitel Oberfläche und `docs/PLAN_UI.md`; UI1 Theme, Hauptmenü und Spielrahmen sowie UI2–UI2c Spielerakte, Teamseite, Links, Liga- und Turnierseiten sind gebaut): Tooltips und Lexikon (UI3) und das Befüllen der Seiten (UI4 Teil A und B, 12.12.2026) sind gebaut; offen sind Welt › Ligen und die Entscheidung zur Hall of Fame.
2. **V7 Rücktritte und Professionalität:** gebaut am 12.12.2026 (siehe Prototyp-Stand). Offen bleibt der Burnout-Teil der Professionalität (mit Burnout).
3. **Match-Kalibrierung:** gebaut am 12.12.2026 (fightDiv 90, Prüfung über viele Paare, neue Sollwerte; siehe Prototyp-Stand).
4. **V8 Kalibrierung der Weltentwicklung** über mehrere Seeds (Ziele siehe Weltentwicklung):
   - Gehaltskurve (1,12^OVR) und Budgets so abstimmen, dass ein Topteam einen Superstar regulär bezahlen kann (Richtwert 30–40 % seiner Gehaltssumme).
   - Startbudgets, Sponsor-Basis, Rücklage-Faktoren und Staff-Kosten gemeinsam abstimmen; Teams sollen nicht dauerhaft weit über ihren Einnahmen verpflichten.
   - Starterwechsel (Ø 1,42 im Lauf nach V6e, Richtwert höchstens 1,3) über die Schwelle „abgegeben für einen besseren Vereinslosen“ (wechsel\_schwelle) und die Pokern-Werte einstellen.
   - Spielbonus und Training prüfen (CEL-Vorteil +12 % ist noch nicht sichtbar).
   - Echte Importregeln je Liga, Salary Cap und Mindestverträge recherchieren und als Liga-Daten eintragen.
   - Sprachenlernen je Sprache unterschiedlich schnell (Englisch schnell, Koreanisch und Chinesisch langsamer), im Markt und im Spiel gleich; Teamsprachen außer Englisch im Spiel lernbar.
   - Rookie-Stärke je Region als Anker für den Liga-Schnitt: gebaut mit V8a (12.12.2026).
   - Dynastien eindämmen: Chemistry-Hebel gebaut mit V8b (12.12.2026); weitere Hebel offen (siehe Backlog), dann Finanzen.
   - **Entscheidung 12.12.2026 (V8c):** Finanzen und Gegendruck nach Titeln wurden gemessen (Prototyp-Stand, Abschnitt Weltentwicklung), die Vorschläge werden vorerst nicht umgesetzt; der Stand nach V8b gilt. Die Vorschläge stehen mit erwarteter Wirkung im Backlog (V8, zurückgestellt).
   - Ablösen als eigene Zeile in der Jahresbilanz.
5. **V9 Mitarbeitermarkt:** Coach- und Staff-Verträge, Wechsel, Rente; Assistant Coach, Analyst, Scout, Sportpsychologe.

### 16.2 Weltbau

- Originalgetreue Ligaformate je Region (KEL Cup, CEL-Gruppen, EPL Versus, NAPL Lock-In mit Swiss, Double-Elimination-Playoffs, Championship Points) auf den Turnier-Bausteinen.
- Tier-2- und Tier-3-Ligen, Auf- und Abstieg, Promotion-Turniere, CEL mit 14 Teams und Academy-Liga; danach Weltentwicklung und Vereinslosen-Pool neu kalibrieren.
- Ligen parallel in Threads (reproduzierbar), damit rund 290 Teams in Echtzeit laufen.
- Voller Welt-Bildschirm.

### 16.3 Spielsysteme

- **Champions, Meta und Draft:** Champion Pool mit Mastery, champions.csv, Meta-Patch pro Monat, Draft mit 5 Bans und 5 Picks, Comp-Identität und Comp-Score.
- **Wochenplan und Burnout:** Scrims, Solo Queue, VOD-Review, Pause; Trainingsfokus je Spieler; alle Teams trainieren jede Woche; Burnout als Einstellung.
- **Teamwerte:** Chemistry pro Spielerpaar mit Duo-Gewichten, Rollenvertrautheit, Konflikte mit Reaktionen.
- **SoloQ und Scouting:** Ladder je Region, Wertespannen, Scout-Berichte, Tryouts.
- **Traits:** Traits aus Ereignissen und Entscheidungen, Obergrenze 5, Mentor entfernt negative Traits; Traits, die auf fehlende Systeme warten (Burnout, Champions, Interviews).

### 16.4 Spielmodi und Darstellung

- **GM-Modus:** eigenes Team, Kader, Verträge, Coach, Trainingsplan, Vorstandsziele, Entlassung. Plan: `docs/PLAN_GM.md` (Entwurf 13.12.2026).
- **Career-Modus:** eigener Spieler, Wochenentscheidungen, Interviews, Vertragsangebote, Wechselwünsche.
- **Wochenloop** mit Ereignissen (Mails, Angebote, Konflikte, Medien).
- **Darstellung:** Gold-Graph pro Spiel, Formeln über Tooltips, Form und Chemistry je Saisonspiel. Live-Match mit Ticker, Anzeigetafel und Sound, später eine Karte (Plan: `docs/PLAN_MATCH.md`).
- **Daten:** CSV-Format mit sieben Dateien und `id`-Verknüpfung, Fehlerliste beim Import.

### 16.5 Später und Ideen

- „Probleme“ und Skandale, die die Reputation senken (Stars mit Ruf-Problemen finden schwerer ein Team).
- Sonderereignisse, die das Potential erhöhen; Gesundheitswert mit Verletzungen.
- Manche Teams spielen bewusst mit größerem Kader und rotieren; mit Tier 2 holen Teams Ersatzspieler aus ihrer Academy.
- Titelserien-Prüfung als eigene Langzeit-Szene (10 Durchläufe × 10 Jahre).
- Ein eigenes MOBA-Universum mit eigenen Champions (nur die Daten werden getauscht).
- Spielerentwicklung wie in Crusader Kings: viele Traits und Skilltrees, über die sich Spieler gezielt entwickeln.
- Taktik-Bildschirm wie in Teamfight Manager 2 (Lane-Fokus, Jungle-Stil, Objectives, Siege, Closing Out), sobald der Draft und die Match-Pläne es tragen.

## 17. Prototyp-Stand: Umsetzung im Code

Dieses Kapitel beschreibt, was vom Design oben im Code schon steckt und wo der Prototyp bewusst vereinfacht. Wird ein Punkt gebaut, wird der Hinweis hier angepasst und im Backlog abgehakt.

### 17.1 Spieler: Werte

Spieler-Reputation und Professionalität gibt es seit 27.11.2026 als Werte (Schritt V1), Professionalität noch ohne Wirkung; Reputation entwickelt sich seit Schritt V2 jährlich (siehe Kapitel 12) und wirkt auf Marktwert und Sponsoren, Professionalität ist im Spielerprofil vorerst als Debug-Info sichtbar. Coach-Reputation fehlt. Charisma und Potential sind exakte Werte ohne Scouting-Spanne. Ein Gesundheitswert mit Verletzungen ist optional für später.

### 17.2 Spieler: Overall pro Rolle

Keine Rollenvertrautheit. Jeder Spieler hat genau eine Rolle und spielt nur diese.

### 17.3 Spieler: Champion Pool

Kein Champion Pool und keine Meta-Patches. Alle Spieler spielen mit einer festen Mastery von 85 (ChampMod 0,9775), MetaMod ist 0.

### 17.4 Spieler: Sprache

Gelernt wird nur Englisch: Ist die Teamsprache Englisch, steigt der Englischwert um 1,5 pro Woche (≤ 21: 2,5, Sprachtalent doppelt). Bei einer anderen fremden Teamsprache bleibt K dauerhaft bei 10.

### 17.5 Traits

Seit dem Trait-Abgleich am 27.11.2026 wirken die Traits wie in den Tabellen oben, Art und Tooltips stammen aus diesem Dokument. Noch ohne Wirkung, weil die Mechanik fehlt: Invader „Kills und Tode in Phase 2 doppelt so häufig“ (Jungler sterben in der Laning-Phase nie), Risikoarm „−3 MEC bei Outplays“ (es gibt keine Outplays), der Kontext international (wirkt seit 27.11.2026 beim Season Opener, Mid-Year Masters und World Championship) sowie alle Traits oder Teileffekte, die Burnout, Champions, Reputation, Interviews oder Alterung brauchen (Grinder-Burnout, Ironman, der Burnout-Teil von Langlebig, Champion Ocean, Meta-Chaser, Meta-Macher, One-Trick, Medienprofi). Die Tooltips sagen das jeweils dazu. Nur für einen Trait gebaut sind bisher die Bausteine roam, weak\_side, shotcaller, spaetstarter und niederlage\_form (Tilt-Proof, Perfektionist); fokus\_lane\_kills nutzt derzeit kein Trait. Langlebig wirkt seit 27.11.2026 auf die Alterung (Baustein alterung). Fan Favorite wirkt seit Schritt V2 auf Sponsoren (+5 %) und Reputationswachstum (+50 %) über die Bausteine sponsor und reputation.

### 17.6 Teamwerte: Chemistry

Chemistry ist noch ein einziger Teamwert (Startwert pro Team aus teams.csv, Spalte `chem`). Paare werden nicht gespeichert, Duos nicht doppelt gewichtet, es gibt keine Startwerte 20/40 und keinen Scrim-Faktor S. Die Formeln unten beschreiben den kalibrierten Teamwert, so wie er im Code läuft. Ziel bleibt die Chemistry pro Spielerpaar.

### 17.7 Match-Simulation: Phase 1: Draft

Keine Picks und Bans. Per Zufall wird bestimmt, welches Team zuerst seinen Archetyp festlegt; es bekommt einen zufälligen Archetyp. Das andere Team wählt mit Chance p (DRA) den besten Counter, sonst ebenfalls einen zufälligen. Der Comp-Score ist round(Zufall × 3 + 2 × DRA/100), begrenzt auf 0 bis 5.

### 17.8 Training und Entwicklung: Training

Für das eigene Team gibt es seit 30.12.2026 einen Wochenfokus (17.25); KI-Teams haben keinen Wochenplan. Der Trainingsfokus ist pro Rolle fest: Top LAN, Jungle MAC, Mid und ADC MEC, Support TEA. Zusätzlich gilt B × (1 + (Form − 71)/60), gute Form trainiert also besser, und jeder Wert schwankt pro Woche um N(0; 0,9). Der Altersfaktor A ist im Code 1,3 / 1,0 / 0,6 bis 25 Jahre, 0,2 von 26 bis 28 und 0,1 ab 29. Burnout fehlt noch. Die Alterung läuft seit 27.11.2026 in der Offseason nach der Tabelle oben (siehe Offseason); der Trainingsfaktor A im Code ist dabei noch der alte.

### 17.9 Saison und Jahresablauf: Ligen und Weltkalender

Ligen stehen als Daten in `data/default/leagues.csv` (Region, Tier, Teamzahl, Format je Split, Plätze beim Season Opener, Mid-Year Masters und World Championship, Tier-1-Modell, Gastplätze). Die Einstellungen (Tier-1-Modell, Formate, CEL mit 16 Teams, Burnout, Draft, Spielerinnen) liegen als `GameSettings` mit Standardwerten in `data/default/game_settings.tres`; außer bei der Erzeugung der Welt werden sie noch nicht ausgewertet. Formate, die es noch nicht gibt, stehen in leagues.csv als `geplant:…`.

**Weltkalender (Teil 2):** `World` (`scripts/sim/world.gd`) spielt das Jahr mit den Phasen und Wochenzahlen aus Kapitel 10 (43 Wochen, Start 2026). Nur die sechs Tier-1-Ligen spielen, alle parallel. Standard seit 20.12.2026: originalgetreue Formate aus leagues.csv für alle sechs Ligen (siehe 17.24). Mit der Einstellung „Einheitlich“ spielen alle Ligen das Preset „Einheitlich“ (Split 1 `single1` Bo1, Split 2 und 3 `single3` Bo3, Top 6 in Bo5-Playoffs). Die CEL spielt mit 14 Teams (Einstellung 16). Season Opener, Mid-Year Masters und World Championship werden gespielt (siehe Internationale Turniere). Eine Liga spielt pro Woche aufgerundet „offene Schritte / offene Wochen der Phase“ (Schritt = Spielwoche oder Playoff-Runde); reicht die Phase, ist sie vor Phasenende fertig und wartet (die CEL mit 16 Teams spielt in Split 1 in einigen Wochen zwei Schritte). Werte, Form und Chemistry tragen sich von Split zu Split und ins nächste Jahr weiter. Seeds: je Liga, Split und Jahr ein fester Unter-Seed aus dem Welt-Seed (FNV-1a über „Weltseed|Jahr|Liga|Split“). Pro Liga und Split werden Meister, Finalist, Tabelle und Auszeichnungen gespeichert; die vollständige Saison bleibt für das laufende und das letzte Jahr erhalten. Bildschirm: einfacher Tab „Welt“ mit Karten je Liga; Klick zeigt die Saison im Saison-Bildschirm (nur ansehen).

### 17.10 Saison und Jahresablauf: CEL-Format

Standard 14 Teams (19.12.2026): DDY und GKG spielen nicht, ihre Spieler starten vereinslos. Originalgetreu spielt die CEL das Format 2026 (mit 16 Teams Ascend 8 / Nirvana 8, Formate `cel_split*_16`); das alte Preset `cel` in Season.PRESETS wird in der Welt nicht genutzt. Siehe 17.24.

### 17.11 Welt: Simulationstiefe

Spielstände gibt es (`scripts/sim/world_save.gd`, Format siehe Abschnitt Spielstände und lange Vorgänge). Vereinfachung gegenüber den Regeln oben: Alle Splits des laufenden Jahres bleiben mit jedem Match vollständig gespeichert, beim Jahreswechsel werden sie bis auf die eigenen Serien und die Split-Finals (17.28) zur Zusammenfassung (Meister, Finalist, Tabelle, Auszeichnungen je Liga und Split). Internationale Turniere bleiben dauerhaft vollständig (seit Teil 4a). Finals der Ligen und Spiele des eigenen Teams noch nicht; das kommt mit dem eigenen Team bzw. einer Finals-Regel (Entscheidung vom 27.11.2026); laufende Zähler pro Champion gibt es noch nicht. Größe (geschätzt mit dem Python-Spiegel, Tier 1): am Jahresende rund 8–9 MB JSON, gepackt unter 1 MB; danach wenige KB pro Jahr für die Zusammenfassungen.

### 17.12 Standarddatenbank: Namenspool

Die Wörter und Namen dafür stehen in `data/default/names.csv` (je Sprache Vornamen, Nachnamen und Kulturbegriffe; Lehnwörter und englische Wörter für alle), die Gewichte der Muster in `generator.csv`. Begriffe, die schon Gamertags der Standarddatenbank sind, sind aus der Liste genommen; doppelte Gamertags verhindert der Generator zusätzlich. Ist die Einstellung Spielerinnen aus, erzeugt der Generator keine Spielerinnen; die Umwandlung der Spielerinnen der Standarddatenbank fehlt noch.

### 17.13 CSV-Import

Geladen werden nur `data/default/teams.csv` und `players.csv` im Exportformat des Web-Simulators: Teams über das Kürzel `short` verknüpft (`team_short` in players.csv), Coach-Werte als Spalten in teams.csv, Start-Chemistry `chem`, dazu `ovr` und `ovr_avg` nur zur Prüfung. Fehlende oder ungültige Zahlen werden als 0 übernommen und als Warnung gemeldet, nicht generiert. Jedes Team braucht genau 5 Spieler, einen pro Rolle; Abweichungen werden gemeldet. Dazu kommen `data/default/traits.csv` im Format unten (ohne `id`, Traits über den Namen verknüpft) und `data/default/leagues.csv` (seit 27.11.2026, Ligen über ihr Kürzel als `id` verknüpft; bisher nur die 6 Tier-1-Ligen und die Platzhalter-Liga `EMEA T3` für die zwei Tier-3-Teams der Standarddaten). staff.csv, champions.csv und chemistry.csv gibt es noch nicht. Seit 27.11.2026 (Schritt V1) gibt es optionale Spalten: teams.csv `budget`, `reputation`, `vorstand`; players.csv `reputation`, `professionalism`, `contract_end`, `salary`, `buyout`. Fehlen sie, erzeugt die Welt die Werte. Seit 05.12.2026 (UI1) hat teams.csv die Spalte `farbe` (Teamfarbe für die Oberfläche, leer = aus dem Namen erzeugt).

### 17.14 Saison und Jahresablauf: Offseason

Die Offseason läuft in `World._run_offseason` (Woche 1), `_transfer_round` (Wochen 2–5) und `_close_window` (Woche 6); Regeln in `scripts/sim/player_generator.gd` und `scripts/sim/market_rules.gd`, Daten in `generator.csv`, `aging.csv`, `regions.csv`, `names.csv`, `rookie_traits.csv`, `market.csv`, `boards.csv`. Vereinslose leben in einem Pool je Region (`World.free_agents`). Promotion-Turniere fehlen noch. Rücktritte mit den Zuschlägen aus V7 in Woche 6 (`_late_retirements`); „nur Bankangebote“ wirkt erst richtig mit Tier 2/3.

### 17.15 Markt, Verträge und Transfers

Gebaut in den Schritten V1 bis V6e (27.11. bis 05.12.2026, Plan in `docs/PLAN_VERTRAEGE.md`), Speicherformat bis Version 15. Vereinfachungen und offene Punkte:

- Fans (Spalte `fans`) wirken noch nicht auf Sponsoren; Sponsoren hängen an Team-REP und Fan Favorites.
- Ablösen fließen direkt aufs Konto, nicht in die Jahresbilanz.
- Die Gehälter aus den kleinen Fenstern zählen für das ganze Jahr, nicht anteilig.
- Der verdrängte Starter wird bei einem Star-Angebot ohne Abfindung aufgelöst, wenn sich kein Käufer findet.
- `import_max` ist für alle Ligen 2 (Recherche offen).
- Coaches bleiben bis zum Mitarbeitermarkt fest bei ihren Teams; Staff-Kosten nur für den Head Coach.
- Die Saisonleistung zählt nur Ligaspiele, keine internationalen Turniere.
- V9d (13.12.2026): Die Stimmung ist nur Anzeige und wird nicht gespeichert; sie wirkt noch nicht auf die Form. MVP-Auszeichnungen fehlen in der Stimmung. Die alte Unzufriedenheit im Markt (Bank und Gehalt) läuft neben der Zufriedenheit weiter. Spieler entscheiden über Ablöse-Wechsel mit dem bestehenden Nutzen U; es gibt keine eigene Zustimmungsregel. Den Ersatz für einen verkauften Starter sucht das Team über den normalen Bedarf „unbesetzte Rolle“ und die Notfallregel.
- Info-Ausgaben der vollen Debug-Prüfung je Jahr: Verträge, Transfers, Ablösen, Wechsel-Matrix, Talente, Stars (Pokern, Vereinslose 88+/90+), Diagnose für starke Vereinslose (warum kein Team bietet).

**Messwerte (Läufe vom 05.12.2026, Welt Seed 1, 10 Jahre):** Starterwechsel je Team und Jahr Ø 1,42 im Lauf nach V6e (Ziel 1–2, Richtwert höchstens 1,3); Pokern nach der Eingrenzung 0–3 Fälle pro Jahr; Vereinslose ab OVR 88 meist 0–4. Die Diagnose bestätigte die Gehaltskurve gegen den Gehaltsrahmen als Hauptursache für unverpflichtete Stars (30–58 von 60 Teams konnten sie nicht bezahlen); mit dem Wertverlust Vereinsloser finden Stars nach 2–3 Jahren einen Verein. Budget-Warnungen (CEL ×0,49, PPC ×0,46 bzw. ×0,49 nach V6e) und einzelne Teams mit 3 Defizit-Jahren (TQP, C7, HLB) sind für V8 vermerkt.

### 17.16 Training, Entwicklung und Saisonform

- Trainingsnormierung, Spielbonus und Saisonform gelten nur in der Welt. Einzelne Saisons und Turniere außerhalb der Welt (z. B. die Prüfungen mit Seed 42) rechnen wie früher: Form nach der reinen Note, Formwirkung (Form − 71)/12 bis ±4, Moral als ±2 Form nach jeder Serie.
- **Messwerte Saisonform (Lauf nach V6e, 05.12.2026):** Zuschlag der Starter am Split-Ende im Mittel nahe 0 (+0,01 bis +0,10), Spanne Split 1 etwa −0,6 bis +0,8, Split 2 etwa −1,5 bis +1,7, Split 3 etwa −2,3 bis +2,6; je Jahr rund 100–140 Peaks und 100–120 Crashouts; das Team mit der besten Saisonform am Split-Ende wurde in 12–14 von 18 Splits Meister (gemessen nach den Playoffs, also mit Titel-Moral; seit 05.12.2026 misst die Info am Ende der regulären Saison). Der Form-Faktor junger Spieler bleibt stabil (1,02 → 0,99 statt vorher 1,03 → 0,89); die Rückkopplung über schwache Noten ist damit behoben. Die Saisonform-Werte gelten vorerst als passend.
- **Messwerte Entwicklung (05.12.2026):** Entwicklung junger Starter in Prozent des Abstands zum Potential: CEL 25,4 %, NAPL 26,5 %, PPC 29,1 %, Ersatzspieler 22,4 %. Der CEL-Vorteil aus dem Spielbonus ist noch nicht sichtbar (Prüfung in V8).
- **Messwerte Nachwuchs:** Vor dem Reife-Schub wuchsen Jahrgänge nur etwa halb so schnell wie gerechnet (Jahrgang 2027: 64,0 → 66,7 nach 5 Jahren), weil Ligen mit wenigen Teams nur 12–15 Trainingswochen hatten und Vereinslose gar nicht trainierten. Mit Reife-Schub und normiertem Training: Summe aller Ligen bis 2035 +5,7 statt −9,6; Jahrgang 2027 durchgehend im Team nach 5 Jahren 76,2.
- **Welt nach V6e:** größte Abweichung des Liga-Schnitts 3,58 OVR, Rücktritte 3,9 %, Starterwechsel Ø 1,42. Die Welt-Sollwerte für Jahr 1 stammen aus diesem Lauf.
- **V7 Rücktritte und Professionalität (12.12.2026):** PRO wirkt in `PlayerGenerator` (`pro_aging_factor`, `pro_retire_factor`, `pro_language_factor`; Sprachabzug in `MarketRules.language_penalty`, Englisch in `Season`). Das Hauptfenster merkt sich die Vereinslosen mit Angebot (`fa_angebot`, `fa_angebot_start` in den Transfer-Zahlen der Chronik); `World._late_retirements` würfelt in Woche 6 die Zuschläge (`PlayerGenerator.retire_surcharges`) und erzeugt Talente dafür; der Chemistry-Abzug steht in `_close_window`. Rücktritte der Chronik haben `grund` und `pro`; Speicherformat 17. Info-Zeile „Rücktritte-Info“ in der vollen Prüfung.
- **Schätzung vor dem Bau (12.12.2026, Welt Seed 1, 10 Jahre, Basis 4,1 %):** kein Angebot +3,9 Punkte ohne Altersgrenze, +3,1 ab 20 Jahren, +2,3 ab 22; nur Bankangebote ≈ 0 (in Tier 1 fast keine Fälle); lange vereinslos +0,3 (steigend auf etwa +0,6 im 10. Jahr); PRO im Mittel neutral. Erwartet etwa 7,5 %.
- **Welt nach V7 (12.12.2026):** Rücktritte im Schnitt 6,6 % (Jahr 1–3 1,7–4,9 %, weil die Datenbank jung ist; ab Jahr 4 6,3–9,2 %), größte Abweichung des Liga-Schnitts 2,89 OVR (vorher 4,06), Starterwechsel Ø 1,36, Chemistry-Abzug rund 500–730 Punkte je Jahr über alle Teams. Gründe je Jahr etwa: Alter 7–24, kein Angebot 4–26, nur Bankangebote 0, lange vereinslos 0–3. Ø PRO aller Spieler 50, der Zurückgetretenen 46–53. Der Pool der Vereinslosen wächst über 10 Jahre von 44 auf 141 (wuchs schon vorher, Prüfung in V8).
- **V7b Nachwuchs nur aus Kadern (12.12.2026):** Die Rücktritte-Info zeigt Rücktritte mit Team und aus dem Pool. Vorher (Lauf nach V7) kam ab Jahr 3 die Hälfte oder mehr aus dem Pool (z. B. 2033: 18 mit Team, 27 aus dem Pool, 57 Rookies); das war die Ursache des wachsenden Pools. Vergleich vorher → nachher (Welt Seed 1, 10 Jahre):

| Messwert | nach V7 | nach V7b |
|---|---|---|
| Pool am Ende (2035) | 141 | 34 (Tiefstand 19 in 2030–31) |
| Vereinslose unter 22 (2035) | 100 | 18 |
| Anteil Jahre ohne Team je Jahrgang | 18–39 % | 0–16 % |
| Ø OVR Starter unter 30 (2035) | 75,3 | 76,2 |
| Ø OVR Starter ab 30 (2035) | 81,4 (43 Starter) | 79,6 (53 Starter) |
| Rookies je Jahr | 16–57 | 9–36 |
| Rücktrittsquote im Schnitt | 6,6 % | 6,3 % |
| größte Abweichung Liga-Schnitt | 2,89 | 4,18 |
| Notfall-Verpflichtungen je Jahr | 6–18 | 6–31 |
| KEL Gehalt Ø / Spieler-REP Ø (2035, Start 71 Tsd. € / 63,8) | 54 Tsd. € / 58,5 | 58 Tsd. € / 66,6 |

Der Pool ist jetzt klein, die Liga-Schnitte steigen dafür (LBR 70,7 → bis 74,9, NAPL 73,4 → bis 77,2): weniger schwache Talente, mehr Notfall-Verpflichtungen, Starter werden älter (Ø 24,4). Die Jahr-1-Sollwerte bleiben unverändert (schnelle Prüfung 46 OK).
- **V7c Rookie-Regler (12.12.2026):** `World._rookie_count`. Vergleich (Welt Seed 1, 10 Jahre; Pool = Vereinslose am Jahresende):

| Messwert | V7 | V7b | V7c k 0,5 | V7c k 1,0 (gilt) |
|---|---|---|---|---|
| Pool weltweit je Jahr | 44 → 141 | 37 → 34 (Tief 19) | 30–45 | 26–52 (ab 2032: 45–52) |
| Pool je Region (Spanne) | – | – | 1–14 | 1–16 (Nordamerika oft 1–4) |
| Vereinslose unter 22 (2035) | 100 | 18 | 19 | 31 |
| Anteil Jahre ohne Team je Jahrgang | 18–39 % | 0–16 % | 2–12 % | 0–18 % |
| Notfall-Verpflichtungen je Jahr | 6–18 | 6–31 | 6–30 | 6–23 |
| Ø OVR Starter unter / ab 30 (2035) | 75,3 / 81,4 | 76,2 / 79,6 | 75,8 / 80,6 | 75,9 / 80,9 |
| Rookies je Jahr | 16–57 | 9–36 | 6–36 | 6–44 |
| Rücktrittsquote | 6,6 % | 6,3 % | 6,3 % | 6,2 % |
| größte Abweichung Liga-Schnitt | 2,89 | 4,18 | 3,85 | 4,13 (KEL bis 80,6) |
| Gehalt Ø KEL / NAPL (2035) | 54 / – | 58 / 48 Tsd. € | 56 / 53 Tsd. € | 59 / 40 Tsd. € |
| Spieler-REP Ø KEL / PPC (2035) | 58,5 / – | 66,6 / 53,6 | 66,7 / 55,5 | 65,3 / 50,2 |

Liga-Schnitt 2035 mit k 1,0: KEL 77,6, CEL 75,6, EPL 76,2, NAPL 74,4, LBR 73,6, PPC 72,8 (Start 76,4 / 76,6 / 75,3 / 73,4 / 70,7 / 70,7). Die groben Ziele (Pool 50–70 stabil, Notfall ≤ 15, Abweichung ≤ 2,9) sind noch nicht erreicht: In den ersten Jahren bremst die Obergrenze „höchstens das Doppelte“ (wenige Rücktritte aus Kadern), und der Markt holt jedes Jahr viele aus dem Pool. Jahr-1-Sollwerte unverändert (schnelle Prüfung 46 OK).

### 17.17 Welt: Weltentwicklung

Die volle Debug-Prüfung spielt 10 Jahre mit Welt Seed 1 (nur Tier 1) und prüft die Ziele. Stand der Läufe vom 05.12.2026: größte Abweichung des Liga-Schnitts 2,6–3,6 OVR (Ziel ±2, hängt bei einem Seed stark vom Zufall ab, daher in V8 über mehrere Seeds); Rücktritte im Schnitt 3,6–3,9 % (Ziel rund 8 %, die Datenbank ist jung und die Zuschläge aus V7 fehlten). Lauf nach V7 (12.12.2026): Rücktritte 6,6 %, größte Abweichung des Liga-Schnitts 2,89 OVR. Titelserien werden noch nicht geprüft.

**Mehr-Seed-Messung (V8, 12.12.2026):** Szene `scenes/screens/debug_world_seeds.tscn` (Option `seed_run` der Debug-Prüfung) spielt 10 Jahre für mehrere Welt-Seeds (`-- seeds=1,2,3`, Standard 1–5), ohne Sollwerte und ohne Speichern/Laden, etwa 45 s je Seed (parallel startbar). Neue Info-Zeilen auch in der vollen Prüfung: „Meister-Info“ (Meister je Split), „Star-Dauer-Info“ (Vereinslose ab OVR 88 und Jahre ohne Vertrag), „Dynastie-Info“ (je Split: OVR-Rang des Meisters, Vorsprung vor dem stärksten und zweitstärksten anderen Team, Chemistry gegenüber dem Liga-Schnitt, Starter aus dem Vorjahr, Gehaltssumme und Budget gegenüber dem Liga-Schnitt), „Titel-Info“ (längste Serie und Titelanteil je Liga) und das Info-Ziel Titelserien.

**Erste Messung vor V8a (Seeds 1–5, Mittelwert [Spanne]):** Jahr 4–10: Liga-Schnitt gegenüber dem Start KEL +1,5, CEL +0,3, EPL +1,5, NAPL +1,8, LBR +2,5, PPC +2,7; größte Abweichung je Seed 3,1–4,4; Rücktritte 7,4 %; Starterwechsel 1,42; Notfälle 20,9 (Spitze 25–33); Pool 44 (NA, Brasilien, APAC je 4–5); Budgets nach 10 Jahren KEL ×0,93, CEL/EPL/NAPL ×0,75, LBR ×0,67, PPC ×0,56; Teams mit 3+ Defizit-Jahren in 4 von 5 Seeds (fast nur LBR, PPC, NAPL); Vereinslose 88+ im Mittel 1,5, höchstens 2–3 Jahre ohne Vertrag; Entwicklung junger Starter in allen Ligen 26–30 % des Abstands (kein CEL-Vorteil). Titelserien in allen 5 Seeds über 3 Splits (längste 3–25).

**V8a vorher → nachher (Seeds 1–5, Jahr 4–10, Mittelwert [Spanne]):**

| Messwert | vorher | nach V8a |
| --- | --- | --- |
| Liga-Schnitt KEL / CEL / EPL | +1,5 / +0,3 / +1,5 | +1,2 / −0,2 / +0,8 |
| Liga-Schnitt NAPL / LBR / PPC | +1,8 / +2,5 / +2,7 | +1,1 / +0,8 / +2,2 |
| größte Abweichung Jahr 1–3 | 3,5 [2,9–4,4] | 2,4 [2,0–2,8] |
| größte Abweichung Jahr 4–10 | 3,7 [3,1–4,2] | 3,4 [2,8–4,8], je Seed eine andere Liga (NAPL, PPC, KEL) |
| Pool weltweit | 44 [41–46] | 60 [57–61] |
| Pool Korea / China / EMEA | 10 / 13 / 7 | 11 / 15 / 10 |
| Pool Nordamerika / Brasilien / APAC | 4 / 5 / 5 | 7 / 8 / 8 |
| kleinster Regions-Pool am Jahresende | 1–2 | 3–5 |
| Notfälle je Jahr (Spitze) | 20,9 (25–33) | 12,1 (15–26) |
| Anteil Jahre ohne Team (Jahrgänge) | 10 % | 16 % |
| Rücktrittsquote | 7,4 % | 7,5 % |
| Starterwechsel je Team | 1,42 | 1,41 |
| Ligen mit Serie > 5 / Titelanteil > 40 % (von 30) | 18 / 21 | 20 / 24 |

**Dynastie-Messung (nach V8a, alle Ligen und Splits, Seeds 1–5):** Der Meister ist nur in der Hälfte der Splits das OVR-stärkste Team (Ø Rang 2,1), sein Vorsprung vor dem stärksten anderen Team liegt im Mittel bei −0,2 OVR (vor dem zweitstärksten +1,6). Auffällig ist die Chemistry: Meister Ø 85 gegen Liga Ø 49, in der Hälfte der Splits 95 oder mehr. Der Meister hat im Schnitt 4,1 von 5 Startern aus dem Vorjahr, eine 1,6-fache Gehaltssumme und ein 1,4-faches Budget des Liga-Schnitts. Dynastien entstehen also vor allem über stabile Kader mit voller Chemistry, nicht über OVR-Vorsprung (Chemistry 100 statt 50 hebt Teamwork im Match um rund 20 %).

**V8b Chemistry (12.12.2026), Seeds 1–5, Jahr 4–10:** Vier Varianten verglichen: heute, nur abnehmender Nutzen (a), nur Offseason-Abbau (b), beides (a+b). Die Balance-Prüfung ändert sich nicht, weil die Datenbank-Teams mit Chemistry 60–72 starten.

| Messwert | heute | a | b | a+b (gebaut) |
| --- | --- | --- | --- | --- |
| Ligen mit Serie > 5 (von 30) | 20 | 13 | 17 | 12 |
| Ligen mit Titelanteil > 40 % (von 30) | 24 | 19 | 21 | 17 |
| längste Serie Ø / Titelanteil Top-Team Ø | 7,3 / 51 % | 6,3 / 47 % | 6,6 / 49 % | 5,5 / 46 % |
| Chemistry Meister / Liga (Meister ≥ 95) | 85 / 49 (49 %) | 82 / 49 (41 %) | 78 / 47 (24 %) | 74 / 47 (19 %) |
| Starter des Meisters aus dem Vorjahr | 4,08 | 4,06 | 4,07 | 4,01 |
| Vorsprung Meister vor stärkstem / zweitstärkstem anderen Team | −0,2 / +1,6 | −0,2 / +1,6 | 0,0 / +1,9 | −0,2 / +1,7 |
| größte Abweichung Liga-Schnitt | 3,4 | 3,0 | 3,2 | 3,0 |
| Starterwechsel je Team | 1,41 | 1,40 | 1,37 | 1,39 |

Längste Serie je Liga mit a+b (Seeds 1–5): KEL 4/3/6/7/5, CEL 11/6/4/2/4, EPL 3/3/7/5/12, NAPL 10/3/4/4/7, LBR 5/3/6/4/6, PPC 13/3/3/10/3. Eine stärkere Info-Variante (Faktor 0,25 über 70, Abbau 50 %) brachte keine weitere Verbesserung (16 Ligen mit Serie > 5, 15 mit Anteil > 40 %, Ø Serie 6,4; im Rahmen des Zufalls). Die Chemistry ist als Hebel damit ausgereizt; das Ziel (meist ≤ 4–5, kein Team > ~40 %) ist noch nicht erreicht. Die Mess-Szene kann Datenwerte für Varianten überschreiben (`-- set=chem_knie:70,chem_oben_faktor:0.5`) und mit `-- chemtest` den OVR-Wert der Chemistry messen.

**V8c Messung Finanzen und Gegendruck nach Titeln (12.12.2026, nur gemessen, Simulation unverändert):** 5 Seeds × 10 Jahre mit dem Stand nach V8b. Neue Info-Zeilen „Geldfluss-Info“ (je Liga und Jahr, Mittel je Team: Sponsoren, Preisgeld, Gehälter, Staff, Ergebnis, Zuschuss, Entnahme, Ablöse-Saldo, Budget, Rücklage-Obergrenze, Gehaltsrahmen gegen Gehaltssumme, Gehalt/Forderung, Forderung des besten Spielers gegen die höchste Gehaltssumme) und „Titel-Gegendruck-Info“ (Meister-Starter gegen andere Starter: REP und Forderung vor und nach der Offseason, Verlängerungen, Wechsel, Marktzugang, Angebote, Gründe). Dafür beobachtet der Zähler `World.watch` Spieler im Hauptfenster; er ist im Spiel leer, verbraucht keinen Zufall und wird nicht gespeichert (gleiche Ergebnisse mit und ohne Messung geprüft). Auswerter: `tools/world_seeds/agg_v8c.py`.

- **Geldflüsse (Tsd. € je Team und Jahr, Jahr 4–10):** KEL Sponsoren 551, Preisgeld 137, Gehälter 451, Staff 150, Ergebnis +87; CEL 488 / 91 / 464 / 53 / +62; EPL 410 / 97 / 396 / 43 / +67; NAPL 331 / 89 / 305 / 57 / +58; LBR 240 / 50 / 207 / 57 / +26; PPC 215 / 54 / 218 / 43 / +8. Zuschüsse fast null (≤ 2), Ablöse-Saldo ±4. Die Teams nutzen ihren Gehaltsrahmen zu etwa 81 % (KEL) bis 95 %, über dem Rahmen 1,6–2,7 Teams je Liga. Gezahlt wird im Schnitt 0,8–0,9 der Forderung (neue Verpflichtungen 1,05). Die Forderung des besten Spielers einer Liga liegt bei 40–51 % der höchsten Gehaltssumme (Richtwert Superstar 30–40 %); vereinslose Stars scheitern vor allem am freien Rahmen (Gehaltsrahmen bei 41–49 von 60 Teams).
- **Entnahme statt Defizit:** Über 10 Jahre (Summe je Team) KEL Ergebnis +915, Entnahme −1154, Budget ×0,75; CEL +565 / −1111 / ×0,50; EPL +603 / −935 / ×0,62; NAPL +540 / −773 / ×0,64; LBR +247 / −383 / ×0,69; PPC +109 / −302 / ×0,59. Die Startbudgets liegen über der Rücklage-Obergrenze (CEL 1026 gegen 844), deshalb hohe Entnahmen in Jahr 1–3 (110–170 je Jahr), danach schöpft der Vorstand die Gewinne der erfolgreichen Teams ab. Nur die PPC nähert sich einem echten Defizit (Ergebnis +8, weil ihre Gehälter steigen).
- **Rückkopplung Rücklage/Rahmen:** Weniger Gehälter senken die Rücklage-Obergrenze (Faktor × Ausgaben), damit mehr Entnahme, ein kleineres Budget und über den Budget-Anteil (0,15) ein kleinerer Rahmen. Das erklärt etwa 20–30 Tsd. € des Rahmen-Rückgangs (KEL 575 → 540); schwach, aber gleichgerichtet.
- **Kaum Gegendruck nach Titeln:** Die Forderung der Meister-Starter sinkt nach dem Titel (Jahr 4–10 131 → 123 Tsd. €), obwohl ihre REP steigt (77 → 82): Der REP-Aufschlag bringt für +5 REP nur etwa +3 %, Alterung wiegt mehr. Meister verlängern billig (Gehalt 96 → 92 bei Forderung 126, also etwa 0,73), 72 % der auslaufenden Meister-Starter bleiben (andere Starter 53 %). Nur 17 % der Meister-Starter unter Vertrag sind überhaupt Kandidaten am Markt, weil Spieler eines Teams mit kader_min (6) Spielern nicht angeboten werden; von 791 bekamen 9 ein Angebot, 4 wechselten. Ohne Angebot ist meist der Starter des anderen Teams „stark genug“ (kein Upgrade unter +3 OVR), dann Gehaltsrahmen und Bewertung. Treue oder Heimat geben kaum je den Ausschlag (0–3 Fälle).

**V8d Grenze „kein Angebot“ und Diagnose des Star-Markts (12.12.2026):** Zuschlag „kein Angebot“ nur unter OVR 78 und REP 70 (`PlayerGenerator.retire_surcharges`). Dazu eine reine Messung `World.diag_on` / `diag_log` (im Spiel aus, verbraucht keinen Zufall, wird nicht gespeichert; gleiche Ergebnisse mit und ohne geprüft): für jeden Star ab OVR 80 der Grund, warum er in Woche 1 nicht verlängert wird, und je Runde des Hauptfensters für jeden vereinslosen Star der erste Grund je Team ohne Angebot. Auswerter `tools/world_seeds/agg_v8d.py` mit der Mess-Szene `tools/world_seeds/v8d_probe.gd` und `debug_world_seeds.tscn`.

| 5 Seeds × 10 Jahre | vorher | nachher |
|---|---|---|
| Rücktritte gesamt | 1403 | 1267 |
| „kein Angebot“ unter OVR 80 / 80–85 / ab 85 | 468 / 72 / 55 | 440 / 0 / 0 |
| Alter unter OVR 80 / 80–85 / ab 85 | 451 / 208 / 112 | 468 / 205 / 125 |
| Rücktrittsquote (Seeds) | 6,2–6,6 % | 5,4–5,9 % |
| vereinslose Stars nach der Offseason, OVR ≥ 80 / ≥ 85 (Ø) | 8,1 / 3,4 | 13,6 / 5,5 |
| größte Abweichung Liga-Schnitt (Ø der Seeds) | 3,03 | 3,53 |
| längste Titelserie je Liga Ø, Ligen mit Serie > 5 (von 30) | 5,5 / 12 | 6,6 / 14 |

Die volle Prüfung zeigt damit neu „Rücktritte pro Jahr“ 5,7 % als [ABWEICHUNG] (Band 6–10 %), der Liga-Schnitt steigt von 2,76 auf 3,23 (war schon Abweichung). Die Meister-Sollwerte (erstes Jahr) bleiben gleich.

Diagnose (vor der Grenze, Stars ab OVR 80):

| Warum nicht verlängert (Woche 1) | OVR 80–85 (728) | ab 85 (400) |
|---|---|---|
| Team holt einen besseren bzw. günstigeren Vereinslosen (`_better_free_agent`) | 49 % | 43 % |
| Gehaltsrahmen zu klein (Ø Angebot 156 Tsd. €, Ø freier Rahmen 80 Tsd. €) | 34 % | 49 % |
| Angebot zu niedrig für den Spieler (Ø 83 % seiner Forderung) | 7 % | 5 % |
| Team will ihn nicht (Ersatz, Alter) | 5 % | 1 % |
| Team pokert um einen anderen Star | 3 % | 1 % |
| Spieler will weg (unzufrieden) | 3 % | 0 % |

Von den 127 Stars, die wegen „kein Angebot“ zurücktraten, wurden 63 ersetzt (ihr Team nahm einen günstigeren Vereinslosen), 33 nicht verlängert, weil der Rahmen fehlte, 26 waren schon vorher vereinslos.

Warum keine Angebote (Hauptfenster, frisch frei gewordene Stars ohne jedes Angebot, Ø Teams je Star, alle 60 Teams / eigene Region): Runde 1: kein Bedarf (Starter höchstens 3 OVR schwächer) 15,5 / 3,3; Gehaltsrahmen 27,5 / 4,8; Preis/Wert-Bewertung unter dem eigenen Starter 10,8 / 2,0; anderes Ziel gewählt 5,0 / 1,4; Importplatz 1,1 / 0; Kader voll 0. In Runde 4 kaum noch „anderes Ziel“ (0,6), dafür mehr Bewertung (11,9). Hauptgründe sind also der Rahmen und die Bewertung „Preis gegen Wert“, nicht die eine Wahl je Runde.

**V8e Markt-Korrektur für Stars, Rücktritts-Prüfband, Comebacks (12.12.2026):** Eigene Stars (Starter ab OVR 80) werden nur durch einen mindestens 3 OVR besseren Vereinslosen ersetzt und dürfen über den Rahmen verlängert werden (`World._star_extension_room`, Werte `star_halten_ovr`, `star_halten_abstand`, `verl_ueber_rahmen_max` in `market.csv`). Prüfband Rücktritte 5–10 %. Comebacks: `World.retired_pool`, `_remember_retired`, `_comebacks` (Woche 1), `_comeback_recovery` (Beginn jedes Splits), `Player.comeback_year`, `comeback_rest`, `comeback_step`; Chronik `transfers["comebacks"]`; Speicherformat 18. Oberfläche: Spielerakte, Historie, Neuigkeiten, Lexikon. Mess-Szene `tools/world_seeds/v8e_probe.gd`, Auswerter `tools/world_seeds/agg_v8e.py`; der V8d-Stand lief zum Vergleich aus dem Commit in einem eigenen Arbeitsordner.

| 5 Seeds × 10 Jahre | V8d | V8e |
|---|---|---|
| vereinslose Stars nach der Offseason, OVR ≥ 80 / ≥ 85 (Ø) | 13,6 / 5,5 | 7,5 / 3,3 |
| Rücktrittsquote (Seeds) | 5,4–5,9 % | 5,7–6,2 % |
| Rücktritte Alter / kein Angebot / lange vereinslos | 798 / 440 / 29 | 801 / 515 / 31 |
| Comebacks je Welt-Jahr (Jahr 4–10) | – | 1,16 (etwa 1,5) |
| Rookies je Jahr, Pool nach der Offseason (Ø) | 28,3 / 66,7 | 29,0 / 67,4 |
| Ø Kaderalter 2026 → 2030 → 2035 | 21,7 → 23,4 → 24,4 | 21,8 → 23,5 → 24,5 |
| größte Abweichung Liga-Schnitt (Ø) | 3,53 | 3,29 |
| längste Titelserie je Liga Ø, Ligen mit Serie > 5 (von 30) | 6,6 / 14 | 6,0 / 15 |
| höchster Titelanteil eines Teams in einer Liga, Ligen über 40 % | 83 %, 20 | 80 %, 21 |
| reichstes Team je Liga 2026 → 2035 (Tsd. €) | KEL 1379 → 1385, CEL 1259 → 1290 | KEL 1379 → 1206, CEL 1209 → 1084 |

- **Comebacks:** 58 in 50 Welt-Jahren, 50 davon mit Vertrag nach dem Fenster; Ø 27,5 Jahre, OVR beim Rücktritt 81,2, beim Comeback 78,3, ein Jahr später +3,0 (Verlust aufgeholt). Fast alle sind Alters-Rücktritte mit 27–28, die mit 28–29 zurückkommen.
- **Titelserien** verschieben sich nicht deutlich (Schwankung zwischen den Läufen ähnlich groß); Budgets der Topteams wachsen nicht.
- **Kaderalter** steigt in beiden Ständen über 10 Jahre um knapp 3 Jahre (die Datenbank startet jung); das kommt nicht von V8e und ist als Anforderung für Tier 2 vermerkt (Backlog).
- **Prüfungen:** schnell 46 [OK] (Sollwerte unverändert, Comebacks gibt es erst ab Jahr 2), voll 63 [OK] plus die bekannte Liga-Abweichung (3,08), Rücktritte 5,8 % [OK]. Speichern/Laden mit Ruhestand und Comeback-Spielern gleich (auch 30 Wochen weiter), Stand im Format 17 lädt mit leerem Ruhestand.

**V9 Gehaltsregeln (13.12.2026):** `scripts/sim/salary_rules.gd` (`SalaryRules`: Mindestgehalt, Cap-Summe mit Star-Rabatt, Steuer in Stufen, Einzel-Obergrenze, Titelpunkte), Daten `salary_rules.csv` (Laden `Database.load_salary_rules`), `boards.csv` Spalte `cap_ueberschreitung`, `market.csv` `erfolg_*`, `titelpunkte_*`, `stufe_*`. Welt: Steuer und Umverteilung in `_book_finances` (Bilanz-Schlüssel `steuer`, `umverteilung`, `cap_summe`), Erfolge je Spieler in `_update_reputation` (`Player.season_honors`, `rep_change`, `title_points`), Cap-Grenze und Steuerkosten in `_best_candidate`, `_collect_offers` und `_expire_contracts` (`_cap_entries`, `_cap_allowance`, `_cap_max_salary`, `_cap_tax_increase`), Gehaltsanstieg in `MarketRules.success_factor` (wirkt über `salary_demand`). Speicherformat 19 (alte Stände laden mit leeren Erfolgsfeldern: kein Aufschlag und kein Star-Rabatt bis zur nächsten Offseason). Oberfläche: Finanzen mit Kachel „Salary Cap“ (Balken mit Untergrenze, Schwelle und Stufen, erwartete Steuer, Steuer und Umverteilung der letzten Bilanz), Verträge mit Mindestgehalt und Spalte Star-Rabatt (nur Korea), Lexikon „Salary Cap“, „Luxussteuer“, „Mindestgehalt“, „Star-Rabatt“. Mess-Szene `tools/world_seeds/v9_probe.gd`, Auswerter `tools/world_seeds/agg_v9.py`.

| 5 Seeds × 10 Jahre | V8e | V9 |
|---|---|---|
| höchster Titelanteil eines Teams in einer Liga (alle / Cap-Regionen / ohne Cap) | 80 / 80 / 70 % | 67 / 63 / 67 % |
| Ø höchster Titelanteil je Liga (alle / Cap / ohne) | 50 / 50 / 50 % | 39 / 39 / 40 % |
| längste Titelserie Ø (alle / Cap / ohne) | 6,0 / 5,8 / 6,2 | 4,6 / 4,7 / 4,5 |
| Ligen mit Serie > 5 (alle von 30 / Cap von 15 / ohne von 15) | 15 / 6 / 9 | 9 / 6 / 3 |
| Ligen mit Titelanteil über 40 % (von 30) | 21 | 11 |
| Teams mit Steuer je Jahr (KEL / CEL / EPL) | – | 0,4 / 1,3 / 0,6 |
| Steuer = Umverteilung je Liga und Jahr Ø (KEL / CEL / EPL) | – | 10 / 29 / 17 Tsd. € |
| Gehalt Ø 2026 / 2030 / 2035 (Tsd. €), KEL | 73 / 75 / 63 | 76 / 78 / 68 |
| EPL: Ø / Median 2026 (Tsd. €; real ×0,3 ≈ 72 / 50) | 64 / 61 | 67 / 59 |
| Top-5-Summe Ø 2030 (KEL / CEL / EPL, Tsd. €) | 453 / 487 / 440 | 467 / 472 / 418 |
| niedrigstes gezahltes Gehalt 2030 (KEL / EPL / NAPL / LBR) | 5 / 5 / 3 / 3 | 11 / 17 / 20 / 6 |
| reichstes Team 2026 → 2035 (KEL / CEL, Tsd. €) | 1379 → 1206 / 1209 → 1084 | 1371 → 1150 / 1240 → 1150 |
| vereinslose Stars nach der Offseason, OVR ≥ 80 / ≥ 85 (Ø) | 7,5 / 3,3 | 10,0 / 4,2 |
| größte Abweichung Liga-Schnitt (Ø), Rücktrittsquote | 3,29, 6,0 % | 3,41, 6,2 % |

- **Wirkung:** Der höchste Titelanteil sinkt von 80 auf 67 %, der Schnitt von 50 auf 39 %, Serien über 5 Splits von 15 auf 9 Ligen. Das Ziel „deutlich unter 80 %“ ist erreicht, „Richtung 50 %“ für den Höchstwert noch nicht.
- **Woher:** Fast die ganze Wirkung kommt vom Gehaltsanstieg, nicht vom Cap. In den Regionen ohne Cap sinken Serien über 5 von 9 auf 3, in den Cap-Regionen bleiben es 6. Der Cap greift selten: 0,4–1,3 Teams je Liga und Jahr zahlen Steuer, im Schnitt 10–29 Tsd. € (2–4 % eines Top-Budgets). Die Top-5-Summen liegen meist unter der Schwelle (KEL Ø 467 Tsd. € gegen 750 Tsd. €), nur der Meister kommt in die Nähe.
- **Gehälter:** Die Skala bleibt (Ø +3–5 %); Mindestgehälter heben nur die unterste Schicht. EPL × 1/0,3 ≈ Ø 223 Tsd. € und Median 197 Tsd. €, nahe an den echten 240 / 165 Tsd. €.
- **Vereinslose Stars** steigen von 7,5 auf 10,0: Erfolgreiche Stars sind teurer und passen öfter nicht mehr in Rahmen und Cap. Das ist die gewollte Gegenseite (Meister verlieren Spieler); beobachten.
- **Prüfungen:** schnell 46 [OK] (Sollwerte unverändert: Gehälter wirken erst ab der ersten Offseason auf die Ergebnisse), voll 63 [OK] plus die bekannte Liga-Abweichung (3,38), Rücktritte 6,2 % [OK]. Speichern/Laden im Format 19 mit Steuer, Umverteilung und Titelpunkten gleich (auch bis Jahresende weiter); ein Stand im Format 18 lädt mit leeren Erfolgsfeldern und läuft weiter. Keine Verträge unter dem Mindestgehalt.

**V9b niedrigere Cap-Schwellen (13.12.2026):** Schwellen × 0,24 (KEL 600, CEL 560, EPL 480 Tsd. €), Titeljagd `cap_ueberschreitung` 0,15, `erfolg_rep_ab` 3 in market.csv (`MarketRules.success_factor`). Oberfläche: Star-Rabatt-Spalte unterscheidet „ja“ (angerechnet) und „Star, kein Platz“; Cap-Balken mit Steuersatz je Stufe. Gemessen mit derselben Mess-Szene; der V9-Stand lief zum Vergleich in einer Kopie des Projekts erneut (Ergebnisse gleich wie im ersten V9-Lauf, die Simulation ist bei gleichem Seed reproduzierbar). Zusätzlich ein Kontrolllauf V9b ohne REP-Schwelle (`erfolg_rep_ab` 0).

| 5 Seeds × 10 Jahre | V9 | V9b | Kontrolle: V9b ohne REP-Schwelle |
|---|---|---|---|
| höchster Titelanteil (alle / Cap-Regionen / ohne Cap) | 67 / 63 / 67 % | 67 / 53 / 67 % | 67 / 50 / 67 % |
| Ø höchster Titelanteil je Liga (alle / Cap / ohne) | 39 / 39 / 40 % | 38 / 36 / 40 % | 38 / 36 / 40 % |
| längste Titelserie Ø (alle / Cap / ohne) | 4,6 / 4,7 / 4,5 | 5,1 / 4,5 / 5,6 | 5,7 / 4,3 / 7,0 |
| Ligen mit Serie > 5 (alle von 30 / Cap von 15 / ohne von 15) | 9 / 6 / 3 | 12 / 5 / 7 | 12 / 3 / 9 |
| Ligen mit Titelanteil über 40 % (von 30) | 11 | 11 | 11 |
| Teams mit Steuer je Jahr (KEL / CEL / EPL) | 0,4 / 1,3 / 0,6 | 1,2 / 2,8 / 1,3 | 1,3 / 2,8 / 1,4 |
| Liga-Jahre der Cap-Ligen mit 0 / 1 / 2 / 3+ Teams mit Steuer (von 150) | 70 / 51 / 25 / 4 | 30 / 44 / 40 / 36 | 22 / 41 / 51 / 36 |
| Steuer = Umverteilung je Liga und Jahr Ø (KEL / CEL / EPL, Tsd. €) | 10 / 29 / 17 | 24 / 38 / 16 | 28 / 43 / 21 |
| Spieler mit Gehaltsaufschlag nach der Offseason (von 449), davon mit Erfolg | 316, 85 | 245, 87 | 316, 86 |
| Gehalt Ø 2026 / 2030 / 2035, KEL (Tsd. €) | 76 / 78 / 68 | 75 / 75 / 70 | 75 / 79 / 66 |
| Top-5-Summe Ø 2030 (KEL / CEL / EPL, Tsd. €) | 467 / 472 / 418 | 462 / 463 / 420 | 474 / 483 / 424 |
| reichstes Team 2026 → 2035 (KEL / CEL, Tsd. €) | 1371 → 1150 / 1240 → 1150 | 1348 → 1478 / 1179 → 1063 | – |
| vereinslose Stars nach der Offseason, OVR ≥ 80 / ≥ 85 (Ø) | 10,0 / 4,2 | 10,7 / 5,3 | 10,7 / 5,3 |
| größte Abweichung Liga-Schnitt (Ø), Rücktrittsquote | 3,41, 6,2 % | 3,26, 6,1 % | 3,31, 6,1 % |

- **Cap-Regionen:** Der Cap greift jetzt. Der höchste Titelanteil sinkt von 63 auf 53 %, Serien über 5 von 6 auf 5 (Kontrolle 3). Die CEL liegt mit 2,8 Teams mit Steuer im Ziel 2–3, KEL und EPL mit 1,2–1,3 darunter.
- **Regionen ohne Cap:** Serien über 5 steigen von 3 auf 7. Die Kontrolle ohne REP-Schwelle zeigt dort sogar 9; die REP-Schwelle ist also nicht die Ursache. In diesen Ligen hat sich an den Regeln nichts geändert. Die Unterschiede sind Streuung: Kleine Änderungen in anderen Regionen (Importe, Weltmeister) verschieben den Verlauf, und 5 Seeds reichen für sichere Aussagen über 15 Ligen nicht.
- **REP-Schwelle:** Spieler mit Aufschlag sinken von 316 auf 245; die mit Erfolgen bleiben (85–87). Auf Titel und Serien wirkt sie kaum.
- **Ziele:** Vereinslose Stars 10,7 (Ziel höchstens etwa 12: erfüllt). Höchster Titelanteil insgesamt weiter 67 % (wegen NAPL/PPC ohne Cap), in Cap-Ligen 53 %.

**V9c Messung Star-Forderungen und Regionen (13.12.2026, nur Messung, keine Regeländerung):** Stand V9b, 20 Seeds × 10 Jahre, Mess-Szene `tools/world_seeds/v9c_probe.gd`, Auswerter `agg_v9c.py`. Anlass: Im Spiel fordert ein Star (BYN, Korea) 825 Tsd. € bei 600 Tsd. € Schwelle, die vier Stars des Teams zusammen rund 1,77 Mio. €. Gezählt werden Spieler-Jahre: Stars mit OVR ≥ 85 vor der Offseason, Forderung = Forderung mit REP und Leistung nach dem Vertragsende. Bezug in Regionen ohne Cap: Gehaltsrahmen im Schnitt der drei reichsten Teams der Liga.

| Region | Forderung / Schwelle: Median, > 40 / 60 / 100 % | Forderung / Rahmen Top-3: Median, > 60 % | auslaufend: verlängert / Wechsel / vereinslos / Rücktritt | Gehalt / Forderung: Verlängerung, Wechsel |
|---|---|---|---|---|
| Korea | 35 %, 38 / 15 / 2 % | 26 %, 5 % | 75 / 7 / 6 / 12 % | 79 %, 100 % |
| China | 41 %, 53 / 24 / 6 % | 29 %, 10 % | 77 / 6 / 9 / 7 % | 77 %, 86 % |
| EMEA | 48 %, 69 / 29 / 3 % | 38 %, 14 % | 68 / 7 / 18 / 6 % | 79 %, 85 % |
| Nordamerika | – | 57 %, 45 % | 55 / 13 / 26 / 5 % | 77 %, 85 % |
| Brasilien und Lateinamerika | – | 70 %, 72 % | 60 / 14 / 20 / 6 % | 78 %, 89 % |
| APAC | – | 91 %, 83 % | 38 / 11 / 45 / 6 % | 79 %, 90 % |

- **Einzelforderungen:** Die meisten Star-Forderungen liegen deutlich unter der Schwelle (Median 35–48 %). Über der Schwelle liegen nur 2–6 %; der Star aus dem Screenshot gehört zu diesen Ausreißern (höchste Forderung Korea 821, China 1264 Tsd. €). Stars mit laufendem Vertrag verdienen 62–70 % ihrer heutigen Forderung.
- **Teams mit mehreren Stars:** Die Summe der Star-Forderungen eines Teams liegt bei 19–23 % der Star-Teams über der Schwelle, bei 4–9 % über 150 %. Der Cap zwingt also vor allem Teams mit mehreren Stars zu Entscheidungen.
- **Verlängert wird meist trotzdem:** Selbst bei Forderung über der Schwelle verlängern in Cap-Regionen 70 % (Star-Rabatt, Verlängerung über den Rahmen, das alte Gehalt fällt aus der Cap-Summe). Mit der Höhe der Forderung steigt aber der Anteil der Vereinslosen: unter 40 % der Schwelle 4 %, 40–60 % 15 %, 60–100 % 26 %, darüber 25 %.
- **Wie weit die Forderung sinkt:** Verlängert wird zu 77–79 % der Forderung (Angebot des Vorstands), Wechsler unterschreiben zu 85–100 %. Wer vereinslos bleibt, forderte im Median 62 % des Bezugs.
- **China (Einzel-Obergrenze):** 56 % der Stars fordern mehr als ihre Obergrenze (Median 110 %), weil der Spieler das Angebot dort an der Obergrenze misst. China hat die höchste Verlängerungsquote (77 %) und von den Cap-Regionen nach Korea die wenigsten vereinslosen Stars (9 %, EMEA 18 %).
- **Regionen ohne Cap:** Hier liegen die Forderungen klar über dem, was die Teams zahlen können. In APAC fordert ein Star im Median 91 % des Gehaltsrahmens der reichsten Teams, 45 % der auslaufenden Stars bleiben vereinslos. Bei Forderung über dem Rahmen Top-3 bleiben 66 % vereinslos. Ursache: Die Forderung hängt nur vom Spieler ab (Marktwert), der Rahmen der Top-Teams ist in BR/APAC aber nur gut ein Drittel des koreanischen (304 / 291 gegen 814 Tsd. €).
- **Meisterteams:** Ein Split-3-Meister verliert in der folgenden Offseason im Schnitt 0,9 Starter, 3 oder mehr nur in 4 % der Fälle (46 von 1200; KEL 7, CEL 5, EPL 7, NAPL 10, LBR 9, PPC 8 von je 200). Stars mit laufendem Vertrag wechseln nie (0 in 200 Seed-Jahren); Abgänge gibt es nur bei Vertragsende.

| 20 Seeds, je Liga | KEL | CEL | EPL | NAPL | LBR | PPC |
|---|---|---|---|---|---|---|
| höchster Titelanteil: max / Ø | 73 / 42 % | 43 / 31 % | 53 / 35 % | 67 / 40 % | 70 / 43 % | 67 / 43 % |
| Seeds mit Titelanteil über 40 % (von 20) | 11 | 3 | 4 | 6 | 11 | 10 |
| längste Titelserie: max / Ø | 13 / 5,2 | 7 / 3,8 | 12 / 4,3 | 15 / 6,0 | 10 / 5,0 | 8 / 5,0 |
| Seeds mit Serie > 5 (von 20) | 8 | 2 | 3 | 9 | 7 | 8 |
| Teams mit Steuer je Jahr, Jahre ohne Steuer (von 200) | 1,05, 72 | 2,67, 9 | 1,22, 52 | – | – | – |
| Gehaltsrahmen reichstes / Ø Top-3 (Tsd. €) | 1048 / 814 | 976 / 798 | 739 / 604 | 578 / 459 | 373 / 304 | 353 / 291 |

- **Mit 20 Seeds sieht die KEL anders aus als mit 5:** Mit 5 Seeds lagen die Cap-Ligen bei höchstens 53 %. Mit 20 liegen CEL und EPL gut (43 / 53 %, wenige Serien), die KEL aber auf dem Niveau der Ligen ohne Cap (73 %, 8 von 20 Seeds mit Serie > 5). Der Cap allein bremst also nur dort, wo mehrere Teams an der Schwelle sind (CEL 2,7 Teams mit Steuer je Jahr, KEL 1,05).
- **Regionen ohne Cap:** Die NAPL hat die längsten Serien (bis 15 Splits, 9 von 20 Seeds über 5), LBR und PPC den höchsten Ø-Titelanteil.
- **Stars wechseln eher in Cap-Regionen als aus ihnen heraus:** Stars ab OVR 85 von Cap- in Nicht-Cap-Regionen: 22 in 200 Seed-Jahren (0,11 je Jahr; vor allem EMEA → NA). Umgekehrt 68 (0,34 je Jahr; vor allem NA → Korea). Ab OVR 80: 83 gegen 216. Der Cap treibt also keine Stars ab, die reichen Cap-Ligen ziehen sie eher an.
- Vereinslose Stars nach der Offseason, OVR ≥ 80 / ≥ 85: 10,8 / 5,1 (Ziel höchstens etwa 12: erfüllt).
- **Prüfungen:** schnell 46 [OK], voll 63 [OK] plus die bekannte Liga-Abweichung (3,22), Rücktritte 6,0 % [OK].

**V9d Marktfaktor, Ablösen und Moral v1 (13.12.2026):** Umgesetzt sind der Marktfaktor je Region (12.1), Ablösen für Spieler unter Vertrag (12.10) und Moral v1 (6.3). Speicherformat 20 (Zufriedenheit, Zähler, Wechselwunsch je Spieler). Die Messung lief mit 20 Seeds × 10 Jahren, Stand V9b gegen V9d (Mess-Szene `tools/world_seeds/v9d_probe.gd`, Auswerter `agg_v9d.py`).

Zuerst wurden fünf Varianten gemessen. Die Marktfaktoren entscheiden über die Liga-Abweichung; mit dem Vorschlag aus V9c holen die kleinen Ligen zu stark auf:

| 20 Seeds, alle Ligen | V9b | V9d, Faktoren 0,9 / 0,75 / 0,5 | A: Faktoren alle 1 | B: 0,95 / 0,85 / 0,7, Hürde 0,08 | **C: 1 / 0,9 / 0,85 (gewählt)** | D: Faktoren 1, Ablöse-Budget 80 % |
|---|---|---|---|---|---|---|
| Ø höchster Titelanteil | 39 % | 41 % | 38 % | 40 % | **39 %** | 41 % |
| Liga-Seeds mit Serie > 5 / > 8 (von 120) | 37 / 8 | 43 / 13 | 38 / 9 | 30 / 11 | **41 / 7** | 35 / 6 |
| Ablöse-Wechsel je Liga und Jahr | 0,94 | 2,29 | 1,83 | 1,83 | **2,02** | 1,92 |
| davon Stars OVR ≥ 85 (in 200 Seed-Jahren) | 14 | 75 | 35 | 57 | **58** | 55 |
| vereinslose Stars OVR ≥ 80 / ≥ 85 | 10,8 / 5,1 | 4,7 / 2,5 | 10,9 / 5,2 | 7,3 / 3,7 | **9,1 / 4,3** | 11,0 / 5,3 |
| Liga-Schnitt größte Abweichung Ø (max) | 3,0 (3,8) | 5,9 (7,3) | 3,0 (4,4) | 4,3 (6,0) | **3,6 (4,2)** | 3,1 (3,7) |

(Faktoren in der Reihenfolge EMEA / Nordamerika / Brasilien und APAC; Korea und China immer 1. Die Hürde ist `wechsel_huerde` in market.csv, das Ablöse-Budget `ablose_budget_anteil`.)

Je Liga, V9b gegen V9d (Variante C):

| 20 Seeds, je Liga | KEL | CEL | EPL | NAPL | LBR | PPC |
|---|---|---|---|---|---|---|
| höchster Titelanteil max / Ø, V9b | 73 / 42 % | 43 / 31 % | 53 / 35 % | 67 / 40 % | 70 / 43 % | 67 / 43 % |
| höchster Titelanteil max / Ø, V9d | 73 / 43 % | 57 / 31 % | 53 / 32 % | 67 / 44 % | 70 / 43 % | 60 / 39 % |
| längste Serie max, V9b → V9d | 13 → 11 | 7 → 8 | 12 → 7 | 15 → 12 | 10 → 10 | 8 → 11 |
| Seeds mit Serie > 5, V9b → V9d | 8 → 5 | 2 → 3 | 3 → 4 | 9 → 12 | 7 → 10 | 8 → 7 |
| Seeds mit Serie > 8, V9b → V9d | 2 → 1 | 0 → 0 | 1 → 0 | 4 → 3 | 1 → 2 | 0 → 1 |
| Ablöse-Wechsel je Jahr, V9b → V9d | 0,84 → 1,62 | 1,83 → 3,81 | 0,82 → 1,89 | 0,61 → 1,42 | 0,72 → 1,71 | 0,84 → 1,68 |
| Ø Ablöse (Tsd. €), V9b → V9d | 107 → 127 | 101 → 117 | 81 → 97 | 80 → 101 | 55 → 65 | 64 → 84 |
| Stars OVR ≥ 85 gegen Ablöse, V9b → V9d | 7 → 23 | 5 → 19 | 2 → 5 | 0 → 3 | 0 → 4 | 0 → 4 |
| Verkäufe eines Split-Meisters, V9b → V9d | 19 → 55 | 31 → 86 | 13 → 55 | 16 → 59 | 20 → 71 | 35 → 85 |

- **Serien:** Serien über 8 Splits sinken von 8 auf 7 (von 120 Liga-Seeds), über 5 steigen sie von 37 auf 41. Beides liegt im Rauschen; die Varianten streuen zwischen 6 und 13. Das Ziel „Serien > 8 deutlich seltener“ ist **nicht erreicht**. Der Ø höchste Titelanteil bleibt mit 39 % im Ziel.
- **Warum Ablösen Dynastien kaum brechen:** Meister verkaufen jetzt etwa dreimal so oft (411 statt 134 Verkäufe), kaufen aber auch am meisten: Von 58 Star-Ablösen (OVR ≥ 85) gingen 39 an einen Meister, 35 kamen von einem. Der Abgang wird meist sofort mit einem Ablöse-Kauf ersetzt.
- **Ablöse-Wechsel:** etwa 2,0 je Liga und Jahr, also am oberen Rand des Ziels (0,5–2). Die CEL liegt mit 3,8 darüber; sie hat die meisten Teams, je Team sind es nicht mehr als anderswo. 88 % laufen im Hauptfenster, Median OVR 67. Die meisten Wechsel zwischen Ligen laufen in beide Richtungen: PPC → CEL 128, NAPL → EPL 119, EPL → NAPL 116, CEL → PPC 60.
- **Werden Verkäufer reich?** Nein. Kontostand 2035 im Schnitt: Netto-Verkäufer (mehr als 200 Tsd. € Ablöse-Saldo in 10 Jahren, 195 Teams) 593 Tsd. €, Netto-Käufer (189 Teams) 548, übrige 444 Tsd. €. Die Top-3-Budgets je Liga sinken über 10 Jahre leicht wie in V9b (z. B. KEL 1161 → 1086).
- **Vereinslose Stars:** 9,1 ab OVR 80 (V9b 10,8; Ziel höchstens etwa 12). Auslaufende Stars ab 85, die vereinslos bleiben: Korea 6 %, China 9 %, EMEA 14 %, NA 23 %, BR 10 % (V9b 20 %), APAC 24 % (V9b 45 %).
- **Liga-Schnitt:** Die größte Abweichung steigt von 3,0 auf 3,6 OVR (Ziel ±2 war schon in V9b verfehlt). Die kleineren Ligen werden durch billigere Stars etwas stärker.
- **Moral:** Die Zufriedenheit vor der Offseason liegt im Schnitt bei 55,7: unter 20 bei 2 %, 20–35 bei 6 %, 35–50 bei 22 %, 50–65 bei 44 %, 65–80 bei 25 %, ab 80 bei 1 %. Einen Wechselwunsch haben vor der Offseason 7,2 % der Kaderspieler (Ø 28 von 384). Neue Wünsche je Jahr: 39. Hauptgründe: Rolle und Spielzeit 68 %, Gehalt 30 %, Erfolg 2 %, Heimat 0 %. Wünsche treffen also fast nur Bankspieler und Unterbezahlte, kaum Meister-Starter. Kontrolle (Debug-Prüfung): Eine Niederlagenserie allein löst bei keinem Trait einen Wunsch aus, und eine schlechte Stimmung ändert die Zufriedenheit nicht.
- **Prüfungen:** schnell 49 [OK] (18,7 s), voll 66 [OK] (132 s), darunter die drei neuen Moral-Prüfungen. Dazu kommen die bekannte Liga-Abweichung (3,35 in Seed 1), die schon bekannte Warnung CEL-Budget ×0,48 (wie seit V8e) und C7 drei Jahre im Defizit. Die Sollwerte mussten nicht neu erzeugt werden. Hinweis: Die Prüf-Szenen beenden sich nach „fertig“ absichtlich nicht (die Ausgabe bleibt im Editor sichtbar); headless laufen sie deshalb weiter, bis man sie beendet.
- **Code:** `scripts/sim/morale_rules.gd` (`MoraleRules`), Daten `morale.csv` (Laden `Database.load_morale`), Trait-Bausteine `zufriedenheit` und `zufriedenheit_traegheit` in `trait_rules.gd`, `Player.satisfaction`, `satisfaction_low`, `transfer_wish`, Welt `_update_morale` (alle 4 Wochen), `satisfaction_inputs`, `satisfaction_detail`; Marktfaktor `MarketRules.region_factor` (Spalte `marktfaktor` in regions.csv), Ablösen in `_market_candidates`, `_collect_offers`, `_best_candidate`, `_decide_offers` (`_in_money_trouble`, `_has_backup`, `_buyouts_used`; `abloese_kaeufe_max`, `geldnot_kontostand` in market.csv). Oberfläche: Akte Kachel „Zufriedenheit“ (`scripts/ui/morale_text.gd`), Kader-Spalte Zufriedenheit, Verträge mit Wechselwunsch; Lexikon „Ablöse / Buyout“, „Marktfaktor“, „Zufriedenheit“, „Stimmung“, „Wechselwunsch“.
- **Nächste Hebel gegen lange Serien** (offen, Backlog 18.3): V9c-3b (stärkerer Gehaltsanstieg je Titel in Regionen ohne Cap), Ablöse-Käufe von Meistern begrenzen (kein Ablöse-Kauf im Fenster nach einem Titel) oder Erfolg in der Zufriedenheit für Ersatzspieler von Meistern stärker gewichten.

**Korrektur Kadergröße (12.12.2026):** Hatte ein Team 8 Spieler, aber auf einer Rolle keinen, verpflichtete die Notfallregel trotzdem (9 Spieler, gefunden in Seed 1 nach V8a). Jetzt wird zuerst der schwächste Ersatzspieler freigestellt. Ebenso gibt ein Star-Angebot bei vollem Kader den schwächsten Ersatzspieler ab, wenn der verdrängte Starter schon weg ist.

### 17.18 Oberfläche

Gebaut sind die Schritte UI1 (05.12.2026), UI2, UI2b, UI2c und UI3 (06.12.2026) sowie UI4 Teil A und B (12.12.2026), Plan `docs/PLAN_UI.md`:

- **Hauptszene** `scenes/main.tscn`: Hauptmenü (`scenes/menu/main_menu.gd`), Spielrahmen (`scenes/game/game_frame.gd`) und die bisherigen Bildschirme unter „Entwicklung“ (`scenes/dev/dev_screens.tscn`).
- **GameState** (`autoload/game_state.gd`): Welt, „dein Team“, Name des Spielstands; Neues Spiel, Weiter, Laden und Speichern im Hintergrund-Thread mit Overlay. Weiterspielen und Autosave laufen wie im Welt-Bildschirm, die Ergebnisse sind dieselben. Die Oberfläche greift über `App.state()` zu, damit das Spiel auch startet, solange der Autoload noch nicht im Editor eingetragen ist.
- **Theme:** Akzentfarbe zentral in `scripts/ui/ui_palette.gd`, Schrift Inter, neue Stile für Oberleiste, Reiter, Menüknöpfe und Weiter (`scripts/ui/ui_theme.gd`); Hover-Aufleuchten und Klick-Feedback für alle Knöpfe (`scripts/ui/button_fx.gd`).
- **Navigation:** `scripts/ui/router.gd` mit Adressen wie `kader/aufstellung`, Zurück/Vor wie im Browser.
- **Speicherformat 16:** Welt und Infodatei haben `user_team`. Ältere Stände laden ohne Team und fragen danach.
- **Spielerakte und Teamseite** (UI2, `scenes/pages/`): Kopf, Werte als Balken mit Liga-Mitte (Quartile der Starter derselben Rolle in der Liga, bei Vereinslosen die Liga der Region), Traits, Saisonform, Form der letzten 5, Saisonstatistik je Wettbewerb, Vertrag mit Marktwert und Forderung, Karriere aus der Chronik, verdeckte Werte als Debug-Info; Teamseite mit Vorstand, Budget, Reputation, Chemistry, Moral, Coach, Saisonbilanz, Titeln und sortierbarem Kader. Die Lese-Hilfen stehen in `scripts/util/world_query.gd`.
- **Links und Tabellen** (UI2): Spieler- und Teamnamen sind Links (Übersicht, Kader, Vereinslose, Tabellen, Turniere, Akten); Kader und Vereinslose sind sortierbare Tabellen. Potential-Sterne: 50 → 1 Stern, 90 → 5 Sterne, in halben Schritten.
- **Feinschliff UI2b:** `SortTable` baut Kopf und Zeilen gleich (feste Breiten, kein Innenabstand im Kopf, Zellarten für Rolle, Sterne, Geld, Sprachen); Geld über `UiFormat`; Rollen-Badges (`role_badge.gd`); Flaggen über `UiFlags` aus `flags.csv` (`flag_icon.gd`); Traits mit Symbol und Legende; OVR-Gewichte in der Akte; „Form der letzten 5“ nach Serie gruppiert, jetzt auch mit Gegner und Ergebnis bei Turnierspielen (`WorldQuery.recent_series`).
- **Wettbewerbe** (UI2b, `scenes/pages/competition_pages.gd`, `league_page.gd`): Übersicht mit Kacheln, Liga-Seite `wettbewerbe/liga/<id>/<reiter>/<split>` mit Übersicht, Tabelle, Playoffs (als Liste), Statistiken und Split-Auswahl. Statistiken werden aus den gespeicherten Spielen der Saison berechnet (reguläre Saison und Playoffs).
- **Match-Adresse** `match/<nr>/<spiel>`: Match-Seite `scenes/pages/match_page.gd` mit Goldverlauf (`gold_graph.gd`); GameState merkt sich die Serie bis zum nächsten Laden oder neuen Spiel (nicht im Spielstand).
- **UI2c:** Turnierbaum der Liga-Playoffs als Baustein `playoff_bracket.gd` (aus BracketMatch und BracketLines, wie im Saison-Bildschirm), Turniere über BracketView (Swiss nach Bilanz gruppiert); Umschalter Baum/Liste mit `UiSettings` (`user://ui.cfg`); Turnierseite `wettbewerbe/international/<id>` mit Reitern je Turnier; Liga-Statistiken mit Bestenlisten und Spiele-Filter; Tabellen mit fester Namensspalte (`SortTable.NAME_WIDTH`); Akzent-Rand über `UiBuild.accent_border`.

- **UI3:** eigener Tooltip-Dienst `scripts/ui/tooltips.gd` (kein Autoload; hängt sich an die Wurzel, GameState legt ihn beim Start an; übernimmt vorhandene `tooltip_text`), Lexikon `scripts/ui/lexikon.gd` mit `data/default/lexikon.csv` und automatischen Einträgen, Seite `scenes/pages/lexikon_page.gd`. Tooltips an Werten, OVR, Traits, Saisonform, Potential, Vertrag, Rollen-Badges, Tabellenköpfen, Teamseite (Vorstand, Budget, Chemistry, Moral, Coach) und Turnierstufen. Erfolge des laufenden Jahres über `WorldQuery.current_achievements`. Richtungsentscheidung (06.12.2026): Tooltip-Inhalt als Dictionary (Titel, Text in Worten, Details, Lexikon-Eintrag), Formulierungen in `scripts/ui/tip_text.gd`, „So wird gerechnet“ aufklappbar im fixierten Tooltip und auf der Lexikon-Seite; `lexikon.csv` mit Spalten `kurz` und `details`. Titel: `World._update_reputation` bucht Titel je Spieler des Kaders zum Zeitpunkt des Titels (`_add_roster_bonus`), Spieler ohne Einsatz mit Schlüssel `<titel>_ohne_einsatz` in `honors` und ohne REP-Bonus.

- **UI4 Teil A** (12.12.2026, nur Anzeige): Verein › Finanzen, Vorstand, Coach (`scenes/pages/club_pages.gd`, Liniendiagramm `scenes/components/line_chart.gd`), Markt › Verträge und Transfers (`market_pages.gd`), Kader › Aufstellung und Portal › Kalender (`squad_pages.gd`). Wechselliste in der Chronik (`World._log_transfer`, Schlüssel `wechsel_liste`, Lesen über `scripts/util/transfer_log.gd`; ohne Wirkung auf die Simulation, ohne neues Speicherformat). Teamlogos aus `assets/logos/<Kürzel>.png` mit Mipmaps, sonst Initialen. Chemistry-Tooltip der Teamseite mit dem Knie aus V8b. Nachbesserung: Wechselliste mit Woche und Alter, Transfers mit Fenster-Filter, Kalender mit Ergebnissen.
- **UI4 Teil B** (12.12.2026): Welt › Historie, Statistiken (ewige Bestenlisten) und Hall of Fame (Entwurf) in `scenes/pages/world_pages.gd`, Neuigkeiten der Woche im Portal. Chronik: Schnappschuss mit Ligaspielen (Maps) als 12. Spalte, Rücktritte mit `titel` und `rep` (Speicherformat unverändert 17, alte Stände laden).

Vereinfachungen: Die ewigen Bestenlisten beginnen für Ligaspiele und Titel zurückgetretener Spieler erst mit Spielständen ab UI4; Turnierspiele zählen nicht als Spiele, Turniere haben keinen MVP. Die Hall of Fame ist ein Entwurf ohne Entscheidung. Vorstandsziele und Coach-Vertrag sind Platzhalter (GM-Modus, V9). Der Kalender kennt nur Liga-Spiele, keine Playoff- und Turniergegner im Voraus. Spielstände von vor UI4 haben keine Wechselliste. Die Split-Auswahl gilt nur für das laufende Jahr (ältere Splits haben nur Tabelle und Auszeichnungen in der Chronik). Das Layout von Hauptmenü und Spielrahmen entsteht im Code statt in .tscn-Dateien. Die Einstellungen für Tier-1-Modell, Formate, CEL 16, Burnout und Draft sind sichtbar, aber gesperrt (noch ohne Wirkung).

### 17.19 Sollwerte und Prüfung

Seit dem Trait-Abgleich (27.11.2026) ist der Godot-Stand die Referenz für Prüfwerte, nicht mehr der Web-Simulator. Ab Vertragsende und Verlängerung kommen neue Sollwerte aus dem ersten Godot-Lauf statt aus einem Python-Nachbau, abgesichert durch die Prüfungen Speichern = ohne Speichern, wochenweise = am Stück und die Regel-Prüfungen. Die Welt-Sollwerte für Jahr 1 stammen aus dem Lauf nach V6e (05.12.2026). Weil die Saisonform schon ab Split 1 wirkt, haben sich dabei auch Meister aus Split 1 geändert (KEL, EPL, NAPL, PPC) und damit Season Opener, Mid-Year Masters und World Championship. Nach V8a (Rookie-Stärke je Region, 12.12.2026) sind die Welt-Sollwerte für Jahr 1 erneut aus dem ersten Lauf übernommen (Meister KEL, NAPL, PPC, Season Opener, Mid-Year Masters, World Championship), weil auch die Ersatzspieler beim Anlegen der Welt aus dem Rookie-Generator kommen. Nach der Match-Kalibrierung (fightDiv 90, 12.12.2026) sind alle ergebnisabhängigen Sollwerte neu aus dem ersten Lauf: Match C7 gegen BYN, Saisons KEL/EPL/CEL, Meister der Welt im Jahr 1 (CEL, EPL, NAPL, LBR; KEL und PPC gleich), Season Opener, Mid-Year Masters, World Championship, die Ein-Paar-Plausibilität und die neue Balance-Prüfung über viele Paare.

**Laufzeit der Prüfungen (13.12.2026):** Die Prüf-Szenen beenden sich headless selbst (Exit-Code 0 = OK, 1 = Abweichung oder Skriptfehler); im Editor bleiben sie offen. Verfehlte GDD-Ziele (Liga-Schnitt, Rücktrittsquote) stehen als `[ZIEL VERFEHLT]` und zählen nicht als Abweichung. Je Abschnitt wird die Laufzeit ausgegeben. Die volle Prüfung legt die Spielstände für „Speichern/Laden über zwei Jahre“ und „Spielstand Jahresende“ jetzt in den ohnehin laufenden Welten an, statt dafür eigene Welten bis zu diesen Stellen zu rechnen; die Ausgabe ist bis auf die Zeiten gleich. Gestartet wird über `tools/checks/run_godot.py` (Timeout, alte Prozesse beenden, begrenzte Parallelität, Zeitprotokoll).

| Schritt | vorher | nachher |
|---|---|---|
| schnelle Prüfung bis „fertig“ / bis Prozessende | 18,6 s / nie (lief bis zum Abbruch) | 19,4 s / 20,6 s |
| volle Prüfung bis „fertig“ / bis Prozessende | 125 s / nie | 103 s / 103 s |
| davon 10 Jahre Weltentwicklung / Speichern und Laden | 73 / 22 s | 60 / 18 s |
| Ausgabe der vollen Prüfung (Moral-Prüfung mit 350 Warnungen) | 4038 Zeilen | 539 Zeilen |
| schnelle Prüfung neben 20–40 laufenden Seed-Prozessen | 70 s | nicht mehr gleichzeitig (Sperrdatei) |
| ein Seed der Mehr-Seed-Messung: allein / 10 / 20 parallel | 60 / 68 / 115 s | Standard höchstens CPU-Kerne minus 2 parallel |

### 17.20 Bisheriger Weg

1. **Sim-Kern im Web** (15.11.2026): HTML-Seite mit JavaScript, lädt CSV, simuliert ein Match mit Gold-Graph, Event-Log und Bewertungen, Batch für die Kalibrierung.
2. **Saison-Loop** (15.11.2026): alle Tier-1-Ligen im Simulator spielbar, Top 6 in Bo5-Playoffs, Auszeichnungen, Form, Chemistry, Training, Spieleransicht.
3. **Port nach Godot 4** (20.11.2026): Match-Simulation, Saison-Loop und Playoffs 1:1 portiert und gegen Referenz-Seeds geprüft, Match- und Saison-Bildschirm. Standarddaten seitdem in `data/default/*.csv`.
4. **Traits als Daten und Trait-Abgleich** (20.11. und 27.11.2026).
5. **Weltbau** (27.11.2026): Ligen als Daten, Weltkalender, Speichern und Laden, internationale Turniere, Offseason.
6. **Verträge, Transfers, Nachwuchs, Saisonform** (27.11. bis 05.12.2026): Schritte P0, V1–V6e.
7. **Oberfläche UI1–UI3** (05.–06.12.2026): Theme mit Schrift Inter, Hauptmenü, Spielrahmen mit Oberleiste und Weiter, „dein Team“ im Spielstand; Spielerakte, Teamseite, Links und sortierbare Tabellen; Feinschliff mit Rollen-Badges, Flaggen, Geldformat, Liga-Seiten mit Statistiken, Turnierbäumen und Match-Seite.

### 17.21 Match-Simulation: Kalibrierung

Messung vom 12.12.2026 (Bo1 = 200 Spiele je Paar mit Seeds 0–199, Bo5 = 200 Serien je Paar; bis zu 100 Paare je Abstand ±0,5 OVR; Comebacks = Spiele, die das bei Minute 14 hinten liegende Team gewinnt). A = Tier-1-Teams der Datenbank ohne Saisonform (Grundlage der Kalibrierung), B = Teams der Welt (Seed 1) in Split 3, Woche 8, ohne Saisonform, C = dieselben mit Saisonform (Spanne 3,0; Zuschlag der Starter −2,0 bis +2,9, Median −0,1).

**Vorher (fightDiv 80):**

| Abstand | A Bo1 | A Bo5 | B Bo1 / Bo5 | C Bo1 / Bo5 | Dauer A | Kills A |
| --- | --- | --- | --- | --- | --- | --- |
| 0 | 50,6 % | 52,5 % | 51,5 / 53,7 % | 51,8 / 53,6 % | 34,1 | 29,1 |
| 3 | 59,9 % | 69,8 % | 61,9 / 70,1 % | 62,1 / 70,4 % | 34,1 | 29,0 |
| 5 | 68,5 % | 80,3 % | 70,9 / 83,4 % | 71,9 / 84,6 % | 34,1 | 28,8 |
| 10 | 80,8 % | 94,3 % | 84,4 / 96,7 % | 86,1 / 97,6 % | 33,6 | 27,7 |
| 15 | 90,0 % | 99,7 % | 93,8 / 99,9 % | 95,4 / 100 % | 33,0 | 26,3 |

**Varianten** (nur A, je 50 Paare, Konstanten über `opt.consts`, Bo1 bzw. Bo5 bei 3 / 5 / 10 / 15 OVR):

| Variante | Bo1 | Bo5 |
| --- | --- | --- |
| fightDiv 80 (vorher) | 59,0 / 68,4 / 80,5 / 90,0 | 68,5 / 79,8 / 94,4 / 99,7 |
| sigmaBase 9 | 59,2 / 67,4 / 79,7 / 89,5 | 68,3 / 79,4 / 94,4 / 99,3 |
| sigmaBase 10 | 59,1 / 66,9 / 79,0 / 88,8 | 68,0 / 79,0 / 94,4 / 99,5 |
| sigmaBase 9, fightGold 4 | 59,6 / 68,3 / 80,6 / 90,0 | 68,6 / 80,5 / 95,2 / 99,5 |
| sigmaBase 10, fightGold 5 | 59,9 / 68,2 / 80,7 / 90,2 | 68,5 / 80,7 / 95,8 / 99,5 |
| **fightDiv 90 (gewählt)** | 58,1 / 66,6 / 78,7 / 87,4 | 67,2 / 77,8 / 92,2 / 99,0 |
| fightDiv 95, shutdown 0,25 | 58,4 / 66,8 / 79,1 / 89,1 | 67,0 / 77,2 / 91,3 / 98,7 |
| fightDiv 100 | 57,3 / 64,9 / 77,0 / 85,5 | 65,8 / 75,8 / 90,2 / 97,8 |
| fightDiv 100, fightGold 5 | 57,8 / 66,3 / 78,2 / 87,4 | 66,8 / 77,7 / 91,8 / 98,6 |
| fightDiv 100, fightGold 6 | 58,1 / 66,9 / 78,7 / 88,3 | 67,1 / 78,4 / 92,9 / 98,8 |
| fightDiv 110, fightGold 7 | 57,7 / 66,1 / 77,6 / 86,7 | 66,3 / 77,2 / 91,8 / 98,2 |

Alle Stellschrauben verschieben die ganze Kurve: Was 3 und 5 OVR genau trifft, liegt bei 10 und 15 etwas darunter. fightDiv 90 halbiert etwa die größte Abweichung.

**Nachher (fightDiv 90):**

| Abstand | A Bo1 (Ziel) | A Bo5 (abgeleitet) | B Bo1 / Bo5 | C Bo1 / Bo5 | Dauer A | Kills A | Comebacks A |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 0 | 50,5 % (50) | 52,4 % (50) | 50,5 / 53,3 % | 51,3 / 53,4 % | 34,2 | 29,2 | 42,1 % |
| 3 | 58,6 % (58) | 68,3 % (65) | 60,1 / 68,6 % | 60,7 / 69,0 % | 34,2 | 29,1 | 39,4 % |
| 5 | 66,7 % (65) | 78,1 % (77) | 68,9 / 80,8 % | 70,3 / 81,9 % | 34,2 | 29,0 | 33,1 % |
| 10 | 78,9 % (80) | 92,3 % (94) | 82,2 / 94,9 % | 84,0 / 96,1 % | 33,8 | 28,0 | 21,9 % |
| 15 | 87,4 % (90) | 99,0 % (99) | 91,0 / 99,6 % | 91,8 / 100 % | 33,1 | 26,5 | 12,4 % |

15 OVR hat nur 5 Paare (unsicher). In der Welt (C gegen A) gewinnt der Favorit 2,1 / 3,6 / 5,1 / 4,4 Punkte öfter (bei 3 / 5 / 10 / 15 OVR); Chemistry erklärt davon etwa 1,5–3,3 Punkte (B gegen A), die Saisonform 0,6–1,8 Punkte (C gegen B). Die Saisonform macht Favoriten also stärker, sie bringt keine zusätzliche Streuung.

**Comebacks nach Rückstand bei Minute 14** (A, gleich starke Teams, nachher): 0–1000 Gold 48 %, 1000–2000 42 %, 2000–3000 39 %, 3000–4000 30 %, 4000–5000 29 % (Ziel 30), 5000–6000 32 % (Ziel 25), 6000–7000 16 % (Ziel 20, nur 51 Spiele). Die Comeback-Quote über alle Spiele (30–42 % bei kleinen Abständen) ist mit „etwa 20 %“ nicht direkt vergleichbar, weil die meisten Rückstände bei Minute 14 klein sind.

**Spieldauer:** 34,2 Minuten bei kleinen Abständen (vorher 34,1), damit knapp über dem Ziel 30–34; noch nicht gegengesteuert.

**Plausibilitäts-Prüfung:** Die alte Prüfung misst ein einziges Paar (NRD gegen ONC, vorher 60,6 %, jetzt 59,7 %). Über alle 170 Paare mit 5 OVR Abstand streut die Siegchance mit 5,4 Punkten (bei 200 Spielen ist reiner Zufall etwa 3,3 Punkte); der Rest kommt aus den Teams: auf welchen Rollen und Werten der Vorsprung liegt, Traits, Coach, Kommunikation. NRD gegen ONC liegt auf Rang 17 von 170, also am unteren Rand. Sie bleibt als reiner Regressionstest ohne Bezug zum Ziel. Neu ist die Balance-Prüfung über viele Paare (je 40 Paare bei 0 und 5 OVR, je 100 Bo1, volle Prüfung): 49,2 % bzw. 64,2 % (Ziel 50 % bzw. 65 %), Summe der Siege als Sollwert.

**Welt danach** (volle Prüfung, Seed 1, 10 Jahre): größte Abweichung des Liga-Schnitts 3,76 OVR (vorher 4,13), Rücktritte 6,3 %, Starterwechsel Ø 1,34.

### 17.22 GM-Modus: Grundlagen (GM0)

**GM0 (19.12.2026), ohne sichtbare Neuerung in der Oberfläche** (Plan `docs/PLAN_GM.md`):

- **Geldfaktor 3,3** (Entscheidung 12.1, F1): `geld_faktor` in market.csv. `Database` multipliziert beim Laden alle Geldwerte: market.csv (Marktwert-Basis, Rundungsschritte, Standard-Startbudget, Preisgeld-Referenz, Coach-Kosten, Geldnot-Grenze), leagues.csv (Startbudget, Sponsor-Basis), prize_money.csv (Beträge), salary_rules.csv (Schwelle, Untergrenze, Mindestgehalt). Die Liste der Geldwerte steht in `Database.MONEY_*`. Die Suche nach dem höchsten Gehalt unter dem Cap läuft weiter über Grundwerte (bis 4 Mio. €, auf 1.000 € genau) und prüft den Betrag × Geldfaktor; bei Faktor 1 rechnet sie genau wie vorher.
- **Prüfung „Welt gleich bis auf Geld × Faktor“:** Dieselbe Welt (Seed 1) mit Faktor 1 und mit 3,3 ist nach einem Jahr (schnelle Prüfung) und nach drei Jahren (volle Prüfung) gleich: gleiche Ergebnisse, Kader, Werte und Wechsel, jeder Geldbetrag × 3,3. Abweichungen gibt es nur durch die Rundung auf ganze € (größte 8 €), und eine Kommazahl der Zufriedenheit (Gehalt / Forderung) weicht um weniger als 0,001 % ab. Die Sollwerte bleiben unverändert.
- **Spielstand Format 21:** Die Welt speichert `gm_settings`, `orders`, `inbox` und `money_factor`. Alte Stände (Format ≤ 20) werden beim Laden auf den aktuellen Geldfaktor umgerechnet (`WorldSave.scale_money`: Verträge, Budgets, Liga-Finanzen, Bilanzen, Geld in den Transfer-Zahlen, Ablöse und Gehalt der Wechselliste) und bekommen alle Autopiloten an. Geprüft: Ein Stand mit Faktor 1 als Format 20 geladen ergibt bis auf Rundung dieselbe Welt.
- **Spiel-Einstellungen** (`data/default/gm_settings.csv`, `GmRules`): zehn Einstellungen mit Art, Standard, „start“ oder „laufend“ und Tooltip (Liste in PLAN_GM 7.2). Die Seite dazu kommt in GM1. Bis dahin legt „Neues Spiel“ die Welt mit allen Autopiloten an, das Spiel verhält sich also wie vorher.
- **Aufträge und Autopilot:** `World.user_controls(bereich)` ist wahr, wenn „dein Team“ gewählt und der Autopilot des Bereichs aus ist. Gebaut ist der Bereich Aufstellung: Auftrag `{"typ": "aufstellung", "team", "aufstellung": {Rolle: Gamertag}}`, gilt bis zur Änderung; ohne Auftrag gilt die aktuelle Aufstellung als Vorgabe. Die Welt gibt ihn vor jeder Spielwoche an die laufende Saison bzw. das Turnier (`Season.manual_lineups`).
- **Rückfallregel** (Leitlinie 3): Ist die Vorgabe ungültig (Spieler fehlt, falsche Rolle, zu viele Importspieler), stellt die KI für die Serie auf. Ihre Aufstellung wird die neue Vorgabe, und eine Nachricht (Typ `rueckfall`) im Posteingang nennt Grund und Aufstellung.
- **Posteingang:** Nachrichten mit Typ, Jahr, Woche, Titel, Text, Links, Pflicht, Frist, Antworten und gelesen (`GmRules.message`). In GM0 erzeugt nur die Rückfallregel Nachrichten.
- **Prüfungen:** Die Referenzwelt der Prüfung hat jetzt „dein Team“ (DTS) mit Autopilot überall, und alle Sollwerte sind unverändert. Ein Aufstellungs-Auftrag (Ersatzspieler als Starter) gilt in der Serie: Die eigene Liga verläuft anders, die anderen Ligen gleich. Ein ungültiger Auftrag löst genau eine Rückfall-Nachricht aus. Einstellungen, Aufträge und Posteingang überstehen Speichern/Laden und spielen gleich weiter. Ergebnis: schnelle Prüfung 54 [OK] (24,6 s), volle Prüfung 72 [OK] (116 s; neu Geldfaktor 4,5 s, GM-Grundlagen 0,9 s), wie bisher nur das verfehlte Ziel Liga-Schnitt (3,35). Die Welt mit Faktor 3,3 entwickelt sich über 10 Jahre genau wie vorher, bis auf die Beträge.

### 17.23 GM-Modus: Spielstart und Rahmen (GM1)

**GM1 (19.12.2026)**, Plan `docs/PLAN_GM.md`. Vollständig gebaut, mit Einstellungs-Seite nach der Prüfung der Liste (PLAN_GM 7.2).

- **Einstellungs-Seite** (`scenes/components/settings_form.gd`): liest `GmRules.page_definitions()` (world_settings.csv + gm_settings.csv mit Spalten `gruppe`, `werte_namen`, `kommt_spaeter`; Art `info` für „Nachrichten je Typ“ ohne Wert). Im Hauptmenü nach der Teamwahl (Modus „start“) und im Spiel unter Menü › Einstellungen (Modus „laufend“, Änderung über `GameState.set_game_setting`, Umwandlung `GmRules.convert_page_value`). Ändert man Welt-Einstellungen, entsteht die Vorschau-Welt beim Start mit demselben Seed neu. Wirksam sind heute: Spielerinnen, Seed, Autosave, Weiter hält bei Pflicht-Entscheidungen, Frist, Vor eigenen Spielen anhalten (wirkt ab GM2); ausgegraut 15 Einstellungen. Noch nicht bedienbare Autopiloten zeigen ihren Standard (aus), im Spiel entscheidet dort bis zur jeweiligen Phase die KI.
- **GameSettings** hat neu `verletzungen` (Standard aus, ohne Wirkung; im Spielstand unter den Einstellungen, fehlt es, aus) und `GameSettings.defaults()`.
- **Dialoge:** `UiBuild.shade_modal(dialog)` legt hinter Speicher-Abfrage, Rückfragen und Speichern-Dialog einen dunklen Hintergrund.

- **Teamwahl** (`scenes/components/team_picker.gd`, Hauptmenü › Neues Spiel): `GameState.prepare_new_world(seed)` legt die Welt im Hintergrund an (bei gleichem Seed und gleichen Einstellungen nur einmal), die Karten lesen Vorstand und Budget daraus; `start_prepared_game(team, gm_name)` macht sie zum Spiel. Bis die Bereiche bedienbar sind, startet ein neues Spiel mit allen Autopiloten an (Aufstellung GM2, Verträge und Gespräche GM3, Transfers GM4, Training später); die übrigen Einstellungen haben ihren Standard.
- **Saisonziele des Vorstands** (`data/default/board_goals.csv`, `GmRules.season_goals`): Rang des Kaders (Team-OVR) in der Liga → Erwartung und Liga-Ziel (Rang 1–2 Titelkandidat: Liga-Finale; 3–5 Playoffs; sonst Mittelfeld: nicht unter den letzten zwei), dazu Finanzen (kein Zuschuss) und ein Ziel je Vorstandsprofil (Titeljagd international, Talentschmiede ein Starter ≤ 21, Sparkurs Gehaltsrahmen, Heimatverein drei Starter mit Teamsprache). Gesetzt beim Spielstart und zu Beginn jedes Jahres (`World.board_goals`), mit Nachricht im Posteingang. Nur Anzeige (Portal › Übersicht, Verein › Vorstand); die Bewertung kommt mit GM5. Bei Seed 1: 12 Titelkandidaten, 18 Playoff-Teams, 30 Mittelfeld unter den 60 Tier-1-Teams.
- **Posteingang** (Portal › Nachrichten, `scenes/pages/inbox_page.gd`): offene Pflicht-Entscheidungen oben (umrandet, mit Frist), darunter die übrigen, neueste zuerst; Filter Alle, Ungelesen, Pflicht und je Typ; Klick klappt auf und markiert gelesen (`GameState.mark_read`), „Alle als gelesen“; Links auf Team, Spieler und Seiten (`seite:<Adresse>`). Ungelesene als Zahl am Unterreiter und Punkt am Reiter Portal. Neue Nachrichtentypen: `willkommen` (Spielstart), `vorstand` (Saisonziele).
- **Weiter:** „Bis Phasenende“ hält vor der nächsten Woche an, wenn `weiter_stopp` an ist und eine Pflicht-Entscheidung offen ist (Pflicht, keine Antwort, Frist nicht abgelaufen; `World.should_stop_for_decisions`). „Eine Woche“ geht immer. Pflicht-Entscheidungen entstehen ab GM3/GM4.
- **Speicher-Abfrage** (`scenes/components/leave_prompt.gd`, `GameState.unsaved`): beim Beenden (Menü und Fenster), Laden und neuen Spiel. Gespeichert wird unter dem Namen des Spielstands, sonst unter „GM-Name · Team · Jahr · Woche“. Gelesen/ungelesen zählt als Änderung; nach einem Autosave in der letzten gespielten Woche gilt das Spiel als gespeichert.
- **Einstellungen:** neu `vor_spielen_anhalten` (wirkt ab GM2); `frist_wochen` laufend änderbar.
- **Spielstand Format 22:** Die Welt speichert `gm_name` und `board_goals`, die Infodatei `gm_name` und `verdeckte_werte`. Alte Stände bekommen die Saisonziele beim Laden aus dem aktuellen Kader (ohne Nachricht).
- **Trait Loyal und Versprechen (F5):** drei neue Bausteine (`versprechen_bruch`, `versprechen_sperre`, `wechselwunsch_updates`), Werte in traits.csv, Grundwerte in morale.csv, Regel `MoraleRules.promise_break` (angewendet ab GM3). Loyal wirkt schon jetzt im Markt (Wechselwunsch erst nach drei Updates unter der Schwelle) und steht mit Gewicht 2 im Rookie-Generator. Das verschiebt den Zufall des Generators: Sollwerte für KEL, EPL, NAPL, Season Opener, Mid-Year Masters und World Championship 2026 neu (ohne Loyal im Generator waren alle alten Sollwerte unverändert).
- **Prüfungen GM1:** Spielstart (zwei Nachrichten, Ziele), Saisonziele aller Tier-1-Teams (Erwartung passt zum Rang, genau ein Liga-Ziel), Anhalten bei Pflicht-Entscheidung (ohne, offen, Einstellung aus, in der Frist, abgelaufen, beantwortet), GM-Name und Saisonziele im Spielstand. Prüfung der Einstellungs-Seite (Gruppen, Tooltips, Werte-Namen, Welt-Werte setzen und zurücklesen). Schnelle Prüfung 59 [OK] (25 s), volle Prüfung 77 [OK] (117 s); wie bisher nur das Ziel Liga-Schnitt verfehlt, durch den verschobenen Zufall jetzt 3,75 statt 3,35 (Schwankung von Seed zu Seed, keine Regeländerung). Screenshots in `docs/gm1/`.
- **Kleinigkeiten:** Wappen in Tabellen und Listen 22 px (Zeilenhöhe 26 px reicht); Lexikon-Kategorie „Spieler“ für Zufriedenheit, Stimmung, Wechselwunsch und den neuen Eintrag Versprechen.

### 17.24 Welt-Standards: CEL-Größe und originalgetreue Formate

**Schritt A (19./20.12.2026)**, Design in 10.3.

- **CEL 14/16:** `GameSettings.cel_16_teams` (Standard aus = 14) wirkt beim Anlegen der Welt. leagues.csv hat die neue Spalte `teams_nur_einstellung` (CEL: `DDY;GKG`); diese Teams bleiben in den Daten, spielen ohne Einstellung nicht mit, und ihre Spieler kommen mit Markt-Werten, ohne Vertrag in den Pool Chinas (`World._bench_players`, eigener Zufall). Database prüft die Spalte.
- **Formate als Daten:** `LeagueFormats.PRESETS` (`scripts/sim/league_formats.gd`): reguläre Saison (`round_robin`, `groups`, `carry_groups`, `none`) und Stufen als Turnier-Bausteine mit `from_table` (Tabellenplätze, Gruppenplätze, alle) und `take` (die besten n der vorigen Stufe). leagues.csv: KEL `kel_cup`, `kel_road_to_mym`, `kel_legend_rise`; EPL `epl_versus`, `epl_split`; NAPL `napl_lock_in`, `napl_split`; LBR `lbr_cup`, `lbr_split`; CEL und PPC weiter `geplant:…`.
- **Saison:** `Season` bekommt mit `opt["format"]` den Spielplan des Formats und nach der regulären Saison `Season.bracket`, ein Turnier auf der Saison als Serien-Engine (`Tournament.create_on`, keine Kopien, kein Kontext international). Neu: `champion()`, `runner_up()`, `bracket_ranking()`, `remaining_steps()`. `BracketStage` kennt `best_of_early`/`early_rounds` (EPL Versus), `Tournament` die Option `take`.
- **Welt:** `World._format_for` wählt bei „Originalgetreu“ das Format aus leagues.csv (unbekannte oder geplante Ids: einheitlich). KEL Runden 3–4 übernehmen die Tabelle des vorigen Splits (`_carry_table`). In der letzten Phasenwoche spielt eine Liga alle offenen Schritte. Wochenentwicklung einmal je Phasenwoche über die Welt (`Season.develop_world_week`, `trainScale` = Trainingsfaktor). Platzierung und Qualifikation aus den Stufen (10.3).
- **Spielstand Format 23:** Saisons speichern `bracket` (ohne eigene Engine) und `dev_count`, das Format in `opt`. Ältere Stände laufen mit „Einheitlich“ und 16 CEL-Teams weiter wie bisher.
- **Oberfläche:** Liga-Seite › Playoffs zeigt je Stufe den Turnierbaum (BracketView wie beim Season Opener, Mid-Year Masters und World Championship) oder die Liste, Übersicht mit Format und Beschreibung, Tabelle mit Spalte Gruppe. Liga-Karte zeigt die laufende Stufe. Einstellungen: „kommt später“ bei Turnierformaten und CEL-Größe entfernt; Seed-Zeile: „bei der Teamwahl gesetzt“.
- **Prüfungen:** CEL-Größe (14/16, Spieler von DDY und GKG vereinslos), „Einheitlich mit 16 CEL-Teams“ ergab genau die Sollwerte vor den Welt-Standards (`UNIFORM_WANT`, seit 01.01.2027 mit neuen Werten), Formate (alle Stufen fertig, Meister = Sieger der letzten Stufe = Platz 1, Teamzahl je Stufe, Bo je Serie, KEL-Bilanz läuft weiter), alter Spielstand Format 20 bekommt „Einheitlich“ und 16 Teams. Neue Sollwerte für alle Ligen und Turniere 2026 (sie werden nach Schritt B mit dem Mehr-Seed-Lauf noch einmal gesetzt). Schnelle Prüfung 62 [OK] (29 s), volle Prüfung 80 [OK] (124 s); wie bisher nur das Ziel Liga-Schnitt verfehlt (3,70). Screenshots in `docs/formate/`.

**Anzeige-Korrekturen (20.12.2026):** Tabellen mit Gruppen (KEL Cup, CEL) zeigen je Gruppe eine eigene Tabelle, der Platz wird je Gruppe gezählt. Die Playoff-Seite zeigt die Stufen in zeitlicher Reihenfolge (Play-In, Swiss, Knight's Road vor den Playoffs, Regional Finals danach).

**Schritt B (20.12.2026)**, Design in 10.3:

- **CEL und PPC originalgetreu:** leagues.csv nennt `cel_split1`, `cel_split2`, `cel_split3` und `ppc_split1`, `ppc_split2`, `ppc_swiss`. Neue Bausteine in `LeagueFormats`: reguläre Saison `ranked_groups` (Gruppen fester Größe nach der Platzierung des vorigen Splits, `World._carry_table`), `from_table.places_list` (mehrere Platzbereiche, z. B. Ascend 5–6, Perseverance 1–2, Nirvana 1–2), `from_points` (die Besten nach Championship Points ohne Meister und Punktbesten), `title_stage` (Stufe, deren Sieger Meister ist; die Regional Finals zählen nicht für den Platz im Split) und `qualification` (Reihenfolge der internationalen Plätze: `platz<k>`, `cp`, `stufe<k>`). CEL mit 16 Teams: Varianten `cel_split*_16`, die `World._format_for` bei der Einstellung wählt.
- **Championship Points:** `data/default/championship_points.csv` (Arten `platz`, `tabelle`, `maps`, `swiss`, `minimum`), geladen von Database, gerechnet in `ChampionshipPoints` (`scripts/sim/championship_points.gd`). `Season.split_points()`, `points_totals()` (mit `Season.points_before` aus den vorigen Splits), `points_seeds(n)`, `qualification_order()`. `SplitRecord` speichert `points`, `points_total` und `qualification`; `World._ranking` nimmt für Season Opener, Mid-Year Masters und World Championship die Qualifikationsreihenfolge, wo es eine gibt (Preisgeld und Moral weiter nach Platzierung).
- **Spielstand Format 24:** neue Felder in Split-Ergebnis und Saison, `opt["split"]`. Ältere Welten behalten ihre gespeicherten Formate (CEL und PPC dort einheitlich).
- **Oberfläche:** Liga-Seite mit neuem Reiter „Championship Points“ (nur CEL und PPC): Punkte je Split, Gesamt, World-Championship-Seed mit Weg (Meister, Punkte, Regional Finals, Mid-Year-Masters-Zusatzplatz).
- **Prüfungen:** Format-Prüfung für alle 18 Splits (Gruppengrößen, Teams je Stufe inkl. Punkte-Setzliste, Punkte-Gesamtstand, Qualifikation nach Regel), „Speichern/Laden mitten in Playoffs“ greift auch bei den Stufen (lief seit Schritt A nicht mehr, weil keine Liga mehr die alten Playoffs spielt). Sollwerte für CEL, PPC, Season Opener, Mid-Year Masters und World Championship 2026 endgültig gesetzt. Geldfaktor-Prüfung: Rundungsrest bei Kommazahlen aus Geld-Verhältnissen (Zufriedenheit) bis 1e-4 statt 1e-5, weil er sich über drei Jahre bis 1,5e-5 ansammelt. Schnelle Prüfung 62 [OK] (33 s), volle Prüfung 80 [OK] (138 s), Ziel Liga-Schnitt weiter verfehlt (3,32).
- **Mehr-Seed-Lauf (20 Seeds × 10 Jahre, vorher = einheitlich mit 16 CEL-Teams, bitgleich zum gesicherten Lauf; `tools/world_seeds/logs_fmt_nachher/auswertung.txt`):** Titelanteil des besten Teams KEL 0,39 → 0,44, CEL 0,27 → 0,34, EPL 0,31 → 0,36, NAPL 0,43 → 0,42, LBR 0,37 → 0,43, PPC 0,45 → 0,45; längste Serie Ø KEL 4,2 → 5,2, LBR 4,3 → 5,5. Spiele je Team und Jahr KEL 32 → 57, CEL 48 → 55, EPL 33 → 39, NAPL 28 → 37, LBR 28 → 36, PPC 28 → 30. Liga-Schnitt 2035: größte Abweichung 3,40 → 3,29 (Ziel ±2 weiter verfehlt). World-Championship-Sieger (200 Turniere): Korea 69 → 84, China 82 → 62, EMEA 19 → 32, Nordamerika 28 → 20, Brasilien 0 → 0, APAC 2 → 2. World-Championship-Plätze je Jahr im Schnitt: Korea 3,75 → 3,80, China 3,62 → 3,54, EMEA 3,30 → 3,29, Nordamerika 3,23 → 3,27, Brasilien 2,04 → 2,04, APAC 3,04 → 3,06.
- **Screenshots:** `docs/formate/formate_12` bis `formate_19` (CEL Tabelle mit Gruppen, Championship Points, Playoffs, Regional Finals, Knight's Road; PPC Swiss, Playoffs, Punkte).

### 17.25 GM-Modus: Wochenablauf in der Saison (GM2)

Gebaut am 30.12.2026, Plan in `docs/PLAN_GM.md`.

- **Anhalten:** `World.advance_week(true)` hält vor jeder Serie von „dein Team“ und gibt false zurück; der nächste Aufruf spielt sie und macht genau dort weiter. Die Frage stellt an allen Stellen dieselbe Funktion, `Season.pause_before` (Liga-Woche, alte Top-6-Playoffs, Turnierbaum, Swiss, Gruppen). Reihenfolge und Zufallszahlen ändern sich nicht: Ein Jahr mit 62 Halten ergibt Zeichen für Zeichen dieselbe Welt wie ohne.
- **Aufstellung:** Kader › Aufstellung und Vor-Spiel-Bildschirm schreiben denselben Auftrag (`GameState.set_lineup_player`, `World.set_user_lineup`). Geprüft wird mit `GmRules.lineup_problem`, auch in der Simulation. Bei internationalen Turnieren gilt keine Importregel. Wird der Autopilot eingeschaltet, verfällt der Auftrag.
- **Training:** `TrainingRules` und `training.csv`, Auftrag vom Typ „training“. Die Wahl eines Fokus schaltet den Autopiloten Training aus (`World.choose_training_focus`, 01.01.2027, mit eigener Prüfung). Nach 8 Wochen gegen „Ausgewogen“ (Prüfteam DTS): Scrims Chemistry +1,3; Solo Queue MEC +0,09; VOD-Review MAC +0,05; Pause Chemistry −2,3 und MEC −0,17.
- **Nachrichten:** Typen „Ergebnisse“, „Wechselwünsche“, „Stimmung“ (`World._weekly_messages`, `_update_morale`).
- **Spielstand Format 25:** angehaltene Woche (`open_week`), Wochenergebnisse, wartende Serie, offene Playoff-Runde und Turnierstufe. Ältere Spielstände laden ohne Umbau; ihr Autopilot Aufstellung und Training bleibt so, wie er gespeichert ist (in GM1 immer an).
- **Neue Spiele:** Autopilot Aufstellung aus, Training an; Verlängerungen, Transfers und Gespräche bleiben bei der KI, bis GM3 und GM4 gebaut sind.
- **Vereinfachungen:** Der Fokus wirkt nur in Wochen mit Wettbewerb. Der Vor-Spiel-Bildschirm zeigt die Aufstellung des Gegners genau so, wie er gleich spielt. Einstellungen für einzelne Nachrichtentypen fehlen noch.
- **Prüfungen (schnelle Prüfung):** Jahr mit Anhalten = ohne Anhalten, Speichern/Laden mit offener Vor-Spiel-Entscheidung in 7 Wettbewerbsstufen und mitten in einer Runde der alten Top-6-Playoffs, Aufstellung gilt in genau dieser Serie und nur im eigenen Team, feste Test-Aufträge reproduzierbar, Rückfall, Nachrichten, Wirkung des Wochenfokus. Alle bisherigen Sollwerte sind unverändert.
- **Screenshots:** `docs/gm2/`.

### 17.26 Regionale Entwicklung

Gebaut am 01.01.2027. „Realistisch“ nutzt die Werte aus 9.4, die weiche Obergrenze gilt immer.

- **Einstellung:** `GameSettings.regionale_entwicklung` (realistisch / gleich), Zeile in `world_settings.csv`, im Spielstand gespeichert. Ältere Spielstände gelten als „realistisch“. Keine neue Formatnummer.
- **Werte in `regions.csv`:** `rookie_ovr_delta` und `rookie_pot_delta` (wie bisher), neu `start_pot_delta` (Zuschlag auf das Potential aller Spieler in den Startkadern der Region, nie unter den OVR) und `entwicklung` (Faktor auf Training und Spielbonus; überall 1). Halbe Punkte werden beim Potential gerundet. Bei „gleich“ gelten 0 und 1 für alle Regionen (`PlayerGenerator.region_value`, `World.region_value`).
- **Entwicklungsumfeld:** `World._set_region_scale` schreibt den Faktor je Team in die Saison- und Turnier-Optionen (`regionScale`), auch bei internationalen Turnieren nach der Region des Teams.
- **Weiche Obergrenze (9.1):** `pot_ueber_faktor` und `pot_ueber_grenze` in `generator.csv` (`PlayerGenerator.over_potential_factor`, angewendet in `Season._weekly_development`, nur in der Welt). Werte 0,2 und 3; Faktor 1 schaltet sie aus. Eigene Prüfung.
- **Neue Sollwerte (01.01.2027):** Meister je Split, Season Opener, Mid-Year Masters und World Championship 2026, auch für „Einheitlich“ mit 16 CEL-Teams; alle anderen Prüfungen blieben unverändert.
- **Ältere Spielstände** laufen mit dem gespeicherten Potential weiter; neuer Nachwuchs und die Obergrenze gelten auch dort.
- **Vereinfachung:** `start_pot_delta` richtet sich nach der Liga, in der ein Spieler 2026 spielt, nicht nach seiner Herkunft. Ersatzspieler, mit denen kleine Kader beim Start aufgefüllt werden, sind schon Nachwuchs und haben deshalb die Nachwuchs-Werte ihrer Region.
- **Prüfungen (schnelle Prüfung):** gleiche Startstärke in beiden Einstellungen, Potential und Nachwuchs nur bei „realistisch“ verschieden, Faktor nach Region in Liga und Season Opener, Speichern/Laden gleich.

### 17.27 Eigenes Universum: Namen und Logos

Seit 02.01.2027 stehen alle Eigennamen in `data/default/begriffe.csv` (Kennung, Art, Name, Kurzname, Akkusativ, voller Name, Logo-Datei). Der Code kennt nur Kennungen (`opener`, `mym`, `worlds`, `titan`, `base` …) und holt die Namen über `Terms` (`scripts/util/terms.gd`); Texte enthalten Platzhalter wie `{worlds}`. Ligen stehen zusätzlich in `leagues.csv`, beide Dateien müssen übereinstimmen.

- **Logos:** `assets/leagues/<Logo>.svg`, erzeugt von `tools/crests/league_gen.py`, angezeigt über die Komponente `LeagueLogo`: Wettbewerbe-Übersicht, Liga- und Turnierseiten, Kalender, Teamwahl, Nachrichten.
- **Gleiche Welten:** Die Zufallsschlüssel der Turniere und Ligen sind in `World.SEED_KEYS` eingefroren. Ein Seed ergibt deshalb dieselbe Welt wie vor der Umbenennung, die Sollwerte ändern sich nur in den Namen.
- **Alte Spielstände** (bis Format 25) stellt `LegacyNames` (`scripts/sim/legacy_names.gd`) beim Laden auf die neuen Namen um, auch in Nachrichten und Spielverläufen. Nur in dieser Datei dürfen die alten Namen noch stehen.
- **Prüfung:** Die schnelle Prüfung sucht die alten Namen in allen Texten, CSVs und Dateinamen von Projekt, `docs/` und `tools/`. Ausgenommen sind Weblinks in Quellenangaben, Mess-Protokolle, `web-sim/`, Bildinhalte und die alte Projektkopie `rift-manager-(4.7)/`.

### 17.28 Match-Ereignisse (M0)

Seit 02.01.2027 schreibt die Simulation jedes Spiel als Liste von Ereignissen mit (`MatchEvent`): Minute, Art, Seite, Killer, Opfer und Assists als Rolle, Objective, Ort, Goldstand, Nummer des Fights und Marken (First Blood, Gank, Throw, Comeback mit Rückstand, Führungswechsel). Auch Kills in Teamfights und Scharmützeln sind jetzt einzeln erfasst. Am Zufall und an den Ergebnissen ändert das nichts, die Sollwerte sind dieselben.

- **Orte:** 19 Kartenbereiche mit Namen, Kommentar-Text und Position in `data/default/map_areas.csv`. Lane, Grube und Base kommen aus der Simulation. Die Lane eines Turms und die genaue Stelle eines Kills sind abgeleitet, fest je Spiel.
- **Textverlauf:** entsteht aus den Ereignissen und sieht aus wie vorher.
- **Dauerhaft gespeichert:** alle Liga-Serien des eigenen Teams und das Finale jedes Splits (`World.match_archive`), rund 50 KB je Jahr. Übrige Liga-Spiele entfallen weiter beim Jahreswechsel, internationale Turniere bleiben vollständig. Das Archiv ist noch nicht über die Oberfläche erreichbar.
- **Seed je Spiel:** wird gespeichert, damit sich ein Spiel mit denselben Teams nachspielen lässt.
- **Spielstand Format 26:** Spiele haben `events` (kurzer Code) und `seed` statt `log`. Spiele aus älteren Spielständen behalten ihren fertigen Text und haben keine Ereignisse.
- **Prüfung:** Für alle Spiele eines Jahres ergeben die gezählten Ereignisse genau die Endstatistik (K/D/A, Drachen, Gold, Sieger).

### 17.29 Ablaufplan und Kommentare (M1)

Seit 02.01.2027 macht `MatchShow` aus den Ereignissen eines Spiels eine Übertragung: eine Liste von Momenten mit Sekunde, Spieluhr, Kommentarzeile, Anzeigetafel, Effekt und Sound-Kennung. Zu sehen ist das noch nicht, der Bildschirm kommt mit M2. Die Übertragung spielt nur ab und ändert kein Ergebnis.

- **Länge:** 3 bis 4 Minuten je Map bei einfacher Geschwindigkeit, 45 bis 60 Zeilen, Highlights 60 bis 90 Sekunden. Ruhige Minuten laufen schnell, Teamfights langsam.
- **Teamfights:** Aufbau, Kills einzeln und gemischt (die Simulation liefert erst alle Kills des Siegers), Mehrfachkills, Ace nur bei fünf verschiedenen Gefallenen, Objective, Einordnung. In vollen Maps werden die unwichtigsten Kämpfe in einem Satz erzählt.
- **Gold** springt erst mit dem Ereignis. Im Laning wächst der Abstand aus den Lanes gleichmäßig.
- **Türme** sind aus dem Base-Druck abgeleitet (Titan 2, Drachenmutter 3, beim Sturm auf die Base mindestens 5), nur Anzeige ohne zusätzliches Gold.
- **Kommentare** stehen in `data/default/commentary.csv`: Anlass, Bedingung, Sprecher (Kommentator oder Experte), Gewicht, Text. Zeilen mit erfüllter Bedingung kommen häufiger dran (je Bedingung Gewicht +3). Keine Zeile kommt in einer Serie zweimal, auch im Bo5 nicht. Die Auswahl hängt am gespeicherten Seed, dasselbe Match klingt also immer gleich.
- **Stand der Texte:** 534 Zeilen für 39 Anlässe, Ton freigegeben. Kommentare sagen nie etwas über die Zukunft oder den Ausgang; eine Liste verbotener Wendungen wird geprüft.
- **Zwei Stimmen:** laut und emotional (Kommentator), trocken und analytisch (Experte). Namen in `data/default/casters.csv`, vorläufig Toni Falk und Vera Stein.
- **Hintergrundwissen** aus der Welt, Stand vor der Serie: letztes Duell, Tabelle, Serien, Duell der Stars, Rookies, Routiniers, Traits.
- **Spieluhr:** Die Simulation kennt nur Minuten, die Sekunden sind gestreut und fest je Spiel.
- **Tode (Änderung der Simulation, 02.01.2027):** Im Teamfight fällt jeder Spieler höchstens einmal. Vorher fiel in 61,5 % der Teamfights jemand doppelt. Im Laning liegen zwischen zwei Toden desselben Spielers mindestens 60 Sekunden, dafür rückt ein Kill auf eine freie Minute. Sieger, Kills und Gold eines einzelnen Spiels bleiben bei gleichem Seed gleich; Tode, Noten und MVPs ändern sich, über die Form auch Saisons. Deshalb neue Sollwerte für drei Saisons, das Welt-Jahr, die Turniere und „Einheitlich“.
- **Prüfungen:** gleiches Match = gleiche Übertragung, letzter Stand = Ergebnis, Gold und Kills nie vor dem Ereignis, Dauer und Zeilenzahl im Zielbereich, alle Platzhalter bekannt, keine Zeile doppelt in einer Serie (auch 120 zusätzliche Bo5, voll 400), keine Wendungen über die Zukunft, Ganks nur mit Jungler, kein doppelter Tod im Teamfight, Sekunden gestreut, Ansehen lässt die Welt unverändert. Die schnelle Prüfung nimmt jede vierte Serie eines Jahres, die volle alle.

## 18. Backlog

Offene Punkte zwischen dem Godot-Stand und dem Design in diesem Dokument, gruppiert nach System. Erledigte Punkte werden abgehakt und das Kapitel Prototyp-Stand angepasst.

### 18.1 Roadmap Weltbau

- [x] 1. Ligen und Einstellungen als Daten (`leagues.csv`, `GameSettings`) – 27.11.2026
- [x] 2. Weltkalender: alle Tier-1-Ligen parallel durch 3 Splits (vorerst einheitliches Format), einfacher Tab „Welt“ – 27.11.2026
- [x] 3. Speichern und Laden (JSON mit gzip, Versionen mit Migration, Autosave am Phasenende) – 27.11.2026
- [x] 4. Internationale Turniere – 27.11.2026
  - [x] 4a. Turnier-Engine (Single/Double Elimination, Swiss, Gruppen, mehrstufig) und Season Opener
  - [x] 4b. Mid-Year Masters (Play-In, Bracket Stage, Bonus der Season-Opener-Siegerregion) und World Championship (Play-In, Swiss Stage, K.-o.)
  - [ ] Turnier-Oberfläche: Feinschliff (Swiss-Bilanzen in der Ansicht, Play-In und Hauptturnier übersichtlicher, Turnierhistorie früherer Jahre)
- [x] 5. Offseason (Alterung, Rücktritte, Rookie-Generator) – 27.11.2026
- [ ] 6. Verträge und Transfers mit KI-Managern (Plan `docs/PLAN_VERTRAEGE.md`): P0 und V1–V6e erledigt, offen V7–V9 (siehe Verträge und Weltentwicklung im Backlog)
  - [x] P0 Laufzeit messen und senken – 27.11.2026
  - [ ] P1 Ligen parallel in Threads (reproduzierbar, vor Tier 2/3)
- [ ] 7. Originalgetreue Formate je Liga
- [ ] 8. Tier 2/3, Auf- und Abstieg, CEL 14 (dann auch die Platzhalter-Liga `EMEA T3` ersetzen; danach Weltentwicklung neu kalibrieren)
  - [ ] Vereinslosen-Pool neu bewerten: Er wächst mit nur Tier 1 auf ca. 137 Spieler, weil mehr Spieler erzeugt werden, als Tier 1 braucht; mit Tier 2/3 als Abnehmer Rookie-Zahl und Pool-Größe neu einschätzen
  - [ ] Rookies wechseln mit Tier 2/3 zuerst dorthin statt auf Bankplätze von Tier-1-Teams
  - [ ] Teams mit Academy holen Ersatzspieler aus der Academy
- [ ] 9. Voller Welt-Bildschirm

### 18.2 Oberfläche (UI1–UI4, vor V7)

Plan: `docs/PLAN_UI.md`.

- [x] UI1 Theme, Hauptmenü, Spielrahmen: Autoload GameState, eine Akzentfarbe, Schrift Inter, Knopf-Verhalten, Neues Spiel (Modus, Team, Seed), Laden, Einstellungen, Oberleiste mit Bereichen und Unterseiten, Zurück/Vor, Weiter mit Overlay, „dein Team“ im Spielstand (Speicherformat 16), Teamfarbe in teams.csv – 05.12.2026
  - [ ] Autoload `GameState` im Editor eintragen (`res://autoload/game_state.gd`)
  - [ ] Teamfarben in teams.csv eintragen (Spalte `farbe`; bis dahin aus dem Namen erzeugt)
- [x] UI2 Spielerakte, Teamseite, Links: Werte mit Liga-Mitte, Form der letzten 5, Vertrag, Karriere; sortierbare Tabellen (Kader, Vereinslose), Tabellen je Liga und Turnier-Platzierungen mit Links – 06.12.2026
  - [x] Form der letzten 5: Gegner und Ergebnis auch bei Turnierspielen – 06.12.2026 (mit UI2b)
- [x] UI2b Feinschliff: Tabellen ausgerichtet ohne interne Nummern, ein Geldformat, Potential als Sterne (geglättet), Rollen-Badges, Form „–“ vor dem ersten Spiel, Sprachen mit Flagge (`flags.csv`); Spielerakte mit Trait-Arten und Legende, OVR-Gewichten, letzten Spielen nach Serie mit Match-Links; Wettbewerbe-Übersicht mit Kacheln, Liga-Seite mit Reitern und Split-Auswahl – 06.12.2026
  - [x] Turnierbaum für Liga-Playoffs – 06.12.2026 (mit UI2c)
- [x] UI2c: Akzent-Rand ohne Stilverlust, Turnierbaum mit Umschalter Baum/Liste (Liga-Playoffs, Season Opener, Mid-Year Masters, World Championship, Swiss nach Bilanz), Tabellen mit fester Namensspalte, Liga-Statistiken mit Bestenlisten und Spiele-Filter, Match-Seite im Rahmen mit Goldverlauf und Links, Spielerakte (Overall bündig, gleiche Reihenfolge) – 06.12.2026
  - [x] Teamnamen im Turnierbaum als Links – 06.12.2026 (mit UI3)
  - [ ] Liga-Seite für frühere Jahre (Tabelle und Auszeichnungen aus der Chronik)
- [ ] Statistiken, die die Simulation noch nicht erfasst (für Liga-Statistiken wie bei Games of Legends; erst erfassen, dann zeigen): CS bzw. CS pro Minute, Vision/Wards, Schaden, Türme und Inhibitoren als Zahl (bisher nur Text im Spielverlauf), Wächter und Titanen als Zahl (ebenso nur Text; Drachen sind erfasst), Blue/Red-Side, Champions mit Picks und Bans (bisher nur Comp-Archetyp), First Blood als Wert (bisher nur Text im Spielverlauf)
- [x] UI3 Tooltips wie in Crusader Kings 3 (Verzögerung, Festhalten, verschachtelt, Links ins Lexikon) und Lexikon (`lexikon.csv`, automatische Einträge aus den CSV-Daten), Tooltips mit Rechenweg an Akte, Teamseite, Tabellenköpfen und Turnierstufen, Hinweis an neu gesetzten Playoffs – 06.12.2026
  - [x] Fehler: Erfolge in der Spielerakte erst am Jahresende – 06.12.2026 (jetzt sofort aus den Ergebnissen des Jahres)
  - [ ] Lexikon-Texte lesen (Designer) und bei Bedarf in `lexikon.csv` anpassen
  - [x] Richtungsentscheidung Tooltips: Worte statt Formeln, „Mehr im Lexikon“, Rechenweg aufklappbar; Lexikon zweistufig (`kurz`, `details`) – 06.12.2026
  - [x] Titel für den ganzen Kader zum Zeitpunkt des Titels, „ohne Einsatz“, REP-Bonus nur mit Einsatz – 06.12.2026
  - [ ] Weitere Rechenwege unter „So wird gerechnet“: Marktwert und Forderung mit den echten Faktoren, Saisonleistung, Gehaltsrahmen auf der Teamseite (sobald dort gezeigt)
  - Prüfung nach der Titel-Regel (06.12.2026): schnelle Prüfung 46 OK, volle Prüfung 60 OK; die zwei bekannten Abweichungen verschieben sich leicht (Liga-Schnitt 3,58 → 4,06, Rücktritte 3,9 → 4,1 %), weil Ersatzspieler keinen Titel-REP mehr bekommen und sich dadurch der Markt ändert. Keine Sollwerte betroffen.
  - [x] Wertebalken: Schlüsselwerte der Rolle fett mit Punkt statt Gewichte „×0,25“; Gewichte nur unter „So wird gerechnet“ – 12.12.2026
- [x] UI4 Seiten befüllen: Portal, Kader, Markt, Wettbewerbe, Verein, Welt – 12.12.2026 (offen: Welt › Ligen als Karten)
- [ ] Welt › Ligen als Karten mit Wappen (nach dem GM-Pfad; 19.12.2026)
  - [x] Teil A: Verein › Finanzen (Bilanz, Verlauf, Gehaltsliste), Vorstand (Profil in Worten), Coach (Werte mit Tooltips); Markt › Verträge und Transfers (Wechselliste in der Chronik, Filter); Kader › Aufstellung (Importplätze, Chemistry); Portal › Kalender; Teamlogos aus `assets/logos/` – 12.12.2026
  - [x] Nachbesserung Teil A: „für nächste Saison gebunden“, Verlauf ab 2 Jahren, Transfers mit Fenster-Filter, Woche, Alter und chronologischer Sortierung, Kalender mit Spielplan und Ergebnissen – 12.12.2026
  - [x] Teil B: Welt › Historie, Welt › Statistiken (ewige Bestenlisten), Portal › Übersicht mit Neuigkeiten der Woche, Hall of Fame (Entwurf mit Kriterien) – 12.12.2026
  - [ ] Hall of Fame entscheiden (Designer): Aufnahme nach Rücktritt?, Kriterien, je Region?
  - [ ] Turnierspiele in den Spielzahlen und ein Turnier-MVP (für Bestenlisten)
  - [ ] Vorstand: Ziele und Zufriedenheit (mit dem GM-Modus)
  - [ ] Coach: Vertrag (mit dem Mitarbeitermarkt, V9)
  - [x] Teamwappen eintragen: SVG-Wappen der 60 Tier-1-Teams aus dem Generator `tools/crests/`, Teamfarben in teams.csv daraus (19.12.2026)
  - [ ] Wappen für Tier-2/3-Teams und Wappen-Baukasten im Spiel (GM7)
  - [x] Feinschliff: Kalender kürzt lange Namen mit „…“ und zeigt sie im Tooltip, Statistiken „vereinslos“ statt leer, Hall of Fame mit allen Erfolgen im Tooltip; Test-Logo DTS entfernt – 12.12.2026

### 18.3 Verträge und Weltentwicklung

**Laufende Prüfung**

- [x] Welt-Sollwerte für Jahr 1 aus dem V6e-Lauf eingetragen – 05.12.2026

#### V7 Rücktritte und Professionalität

- [x] Rücktritts-Zuschlag +20 %, wenn ein Vereinsloser im ganzen Hauptfenster kein Angebot hatte (ab 20 Jahren, Rücktritt in Woche 6) – 12.12.2026
- [x] Erhöhte Rücktrittschance (+15 %) für ehemalige Tier-1-Stammspieler und Spieler ab REP 60, die nur Bankangebote bekommen (voll wirksam mit Tier 2/3) – 12.12.2026
- [x] Vereinslose ab 2 Jahren ohne Vertrag treten häufiger zurück (+10 % je Jahr) – 12.12.2026
- [x] Professionalität wirkt: Alterungsverluste × (1,25 − 0,5 × PRO/100), Rücktrittschance × (1,3 − 0,6 × PRO/100), Sprachenlernen schneller bei hoher PRO (Markt und Spiel) – 12.12.2026
- [x] Startwert Professionalität N(50; 15) statt N(60; 15): `pro_mittel` in generator.csv von 60 auf 50 – 12.12.2026
- [ ] Burnout-Teil vormerken: PRO senkt den Burnout-Zuwachs, sobald es Burnout gibt
- [x] V8d: Zuschlag „kein Angebot“ nur unter OVR 78 und REP 70 (Vorschlag a) – 12.12.2026
- [x] Vorschlag (Messung 12.12.2026) umgesetzt als V8d: (a) und Diagnose (c), Markt-Korrektur offen im Backlog V8 – 12.12.2026. Ursprünglicher Text: Junge Stars treten wegen „kein Angebot“ zurück (rund 2,5 ab OVR 80 pro Welt-Jahr, meist 20–26 Jahre, oft mit Titeln), obwohl meist ein Team mit Bedarf und Rahmen da war.
  - (a) Schnelle Lösung als Daten: Zuschlag „kein Angebot“ nur unter einer Grenze, z. B. OVR unter 78 oder REP unter 70 (`rt_kein_angebot_ovr_max`, `rt_kein_angebot_rep_max`). Stars bleiben vereinslos, ihre Forderung sinkt mit den Jahren ohne Vertrag, die kleinen Fenster und das nächste Jahr geben neue Chancen; „lange vereinslos“ greift weiter ab 2 Jahren.
  - (b) Alternativ abhängig von der Forderungssenkung: Zuschlag erst, wenn die Forderung schon um mindestens x % gesunken ist (also frühestens im zweiten Jahr ohne Vertrag).
  - (c) Ursache im Markt: Warum bietet kein Team mit Bedarf und Rahmen? Die vorhandene Diagnose (`_diagnose_free_agent`, bisher nur ab einem Jahr ohne Vertrag) auch für frisch frei gewordene Stars messen, dann über Auswahl der Teams (ein Angebot je Runde, Preisgewicht) entscheiden.
  - Empfehlung: (c) zuerst messen, (a) als Absicherung. Prüfen in der Mehr-Seed-Messung.
- [x] Chemistry-Abzug bei Wechseln (−8 Team-Chemistry je neuem Starter) – 12.12.2026
- [x] Info-Ausgaben: Rücktritte nach Grund, Quote, Ø Alter der Starter, Ø PRO, ältester Spieler, Starter ab 30; Rücktritte im Schnitt 6,6 % (Ziel rund 8 %, Prüfung 6–10 % OK; seit V8e Prüfband 5–10 %) – 12.12.2026
- [x] V7b: Nachwuchs nur für Rücktritte aus Kadern (`rookie_aus_pool` 0); Rücktritte-Info mit „mit Team / aus dem Pool“ – 12.12.2026
- [x] V7c: Rookie-Regler statt fester Prozente (`pool_ziel_je_team`, `pool_ausgleich`), grob eingestellt – 12.12.2026

#### Match-Kalibrierung

- [x] Match-Kalibrierung über viele Paare: fightDiv 80 → 90, Bo1 als Grundziel, Bo5 abgeleitet, Balance-Prüfung über viele Paare, alle Sollwerte neu – 12.12.2026
- [ ] Spieldauer 34,2 Minuten bei kleinen Abständen, knapp über dem Ziel 30–34 (nach fightDiv 90 leicht gestiegen); prüfen, ob gegensteuern
- [ ] Comebacks bei 5000–6000 Gold Rückstand 32 % (Ziel 25 %) beobachten
- [ ] Engine-Konstanten (`RiftSim.DEFAULTS`, z. B. fightDiv) als Daten in eine CSV verlegen (heute im Code, über `opt.consts` überschreibbar)

#### V8 Kalibrierung der Weltentwicklung

- [ ] Gehälter und Spieler-REP fielen nach V7 über 10 Jahre in allen Ligen (KEL Gehalt Ø 71 → 54 Tsd. €, Spieler-REP 63,8 → 58,5); nach V7b (58 Tsd. €, REP 66,6) neu bewerten (vorgemerkt 12.12.2026)
- [x] Rookie-Regler: Mindest- und Höchstzahl je Region statt „höchstens das Doppelte“ (V8a): Pool 60, jede Region im Mittel ≥ 7, Notfälle 12 je Jahr – 12.12.2026
- [x] Rookie-Stärke je Region (`rookie_ovr_delta`, `rookie_pot_delta` in regions.csv, V8a): LBR-Drift von +2,5 auf +0,8 – 12.12.2026
- [x] Dynastie-Messung (Info-Zeilen Dynastie, Titel, Meister) und GDD-Ziel Titelserien neu gefasst – 12.12.2026
- [x] Chemistry gegen Dynastien (V8b): abnehmender Nutzen ab 70 (halb so stark), Offseason-Abbau 25 % Richtung 50; Ligen mit Serie > 5 von 20 auf 12, mit Titelanteil > 40 % von 24 auf 17 (von 30) – 12.12.2026
- [x] V8d: Grenze für den Zuschlag „kein Angebot“ (OVR 78, REP 70) und Diagnose des Star-Markts (Gründe für Nicht-Verlängerung und fehlende Angebote) – 12.12.2026
- [x] Rücktrittsquote nach V8d: Prüfband auf 5–10 % gesenkt, `rt_kein_angebot` bleibt (V8e) – 12.12.2026
- [x] V8e: Markt-Korrektur für eigene Stars (Ersatz nur mit 3 OVR Vorsprung, Verlängerung über den Rahmen bis 25 % des Rahmens): vereinslose Stars ab OVR 80 von 13,6 auf 7,5 – 12.12.2026
- [x] V8e: Comebacks zurückgetretener Spieler (1–2 Jahre, bis 29, OVR ab 75, Grundchance 20 %, Aufholen über drei Splits), Speicherformat 18 – 12.12.2026
- [ ] Anforderung an Tier 2 / Academy (V8e-Messung): Ø Kaderalter steigt über 10 Jahre von 21,7 auf 24,5 (in V8d und V8e gleich), Rookies (29 je Jahr) und Pool (67) bleiben stabil. Das Nachwuchssystem soll das Kaderalter etwa stabil halten (Richtwert 22–24) und den Pool aus den unteren Ligen speisen statt aus dem Rookie-Regler.
- [x] V9: Gehaltsregeln je Region (`salary_rules.csv`): Mindestgehalt, weicher Salary Cap mit progressiver Luxussteuer und Umverteilung (Korea, China, EMEA), Star-Rabatt (Korea), Einzel-Obergrenze (China), Grenze je Vorstand (`cap_ueberschreitung`), Gehaltsanstieg nach Erfolgen (`erfolg_*`), Speicherformat 19, Anzeige Finanzen/Verträge/Lexikon; höchster Titelanteil 80 → 67 %, Serien > 5 in 15 → 9 Ligen – 13.12.2026
- [x] ~~Vorschlag V9b~~ umgesetzt 13.12.2026 (Schwellen × 0,24, Titeljagd 15 %, REP-Aufschlag ab +3). Ursprünglicher Text: Der Cap selbst wirkt kaum (Steuer 10–29 Tsd. € je Liga und Jahr, Serien in Cap-Regionen unverändert). Hebel: (1) Schwellen näher an die Top-5-Summe der Spitzenteams legen (z. B. KEL 600, CEL 560, EPL 480 Tsd. €, also Faktor 0,24 statt 0,3), (2) Untergrenze bleibt 50 %, (3) Titeljagd-Grenze `cap_ueberschreitung` 0,3 → 0,15. Erwartet: 2–3 Teams je Cap-Liga zahlen Steuer, Meisterkader müssen nach Erfolgen einen Starter abgeben. Ziel weiter: höchster Titelanteil Richtung 50 %.
- [x] V9c Messung (20 Seeds): Star-Forderungen je Region, Offseason-Wege der Stars, Abgänge der Meister, Titel und Serien je Liga, Star-Wechsel zwischen Cap- und Nicht-Cap-Regionen; Ergebnisse in 17.17 – 13.12.2026
- [ ] **Vorschlag V9c-1, Forderungen in Cap-Regionen (offen, nicht umgesetzt):** Die Einzelforderungen liegen meist klar unter der Schwelle (Median 35–48 %, über 100 % nur 2–6 %); das Problem sind Teams mit mehreren Stars. Eine Anpassung ist deshalb nicht dringend. Möglich wäre eine weiche Deckelung wie in China, nur als Erwartung und ohne harte Grenze: Der Spieler misst ein Angebot höchstens an einem Anteil der Schwelle (z. B. 45 % für Stufe S, 30 % für Stufe A, wie `_cap_demand_factor`). Erwartet: weniger vereinslose Stars in EMEA (heute 18 % der auslaufenden), aber auch mehr Verlängerungen bei Meistern, also eher mehr Serien. Nur angehen, wenn vereinslose Stars über 12 steigen oder für die Anzeige im GM-Modus (Verhandlung).
- [x] V9d Marktfaktor je Region (V9c-2), mildere Werte als vorgeschlagen: EMEA 1,0, NA 0,9, BR und APAC 0,85 (12.1, Messung 17.17) – 13.12.2026
- [x] V9d Ablösen für Spieler unter Vertrag (V9c-3a): Gebot = Buyout, unter Buyout nur bei Geldnot, 1 Ablöse-Kauf je Team und Fenster, auch bei 6er-Kader mit Ersatz (12.10) – 13.12.2026
- [x] V9d Moral v1: Stimmung, Zufriedenheit mit fünf Teilen, Wechselwunsch, Traits, Anzeige in Akte und Kader, Lexikon (6.3) – 13.12.2026
- [ ] **V9d offen, Serien über 8 Splits:** mit V9d nicht seltener (8 → 7 von 120, im Rauschen). Hebel: V9c-3b, kein Ablöse-Kauf für Meister im Fenster nach dem Titel, Erfolg für Ersatzspieler von Meistern stärker gewichten. Erst einen Hebel messen, dann entscheiden.
- [x] Entscheidung 13.12.2026 nach V9d: Simulationsphase vorerst abgeschlossen. Restliche Dynastie-Serien (über 8 Splits in etwa 6 % der Liga-Läufe) werden akzeptiert; nachjustiert wird erst nach Spieltests im GM-Modus (Plan `docs/PLAN_GM.md`).
- [ ] Meister kaufen nach einem Verkauf Stars zurück: Von 58 Star-Ablösen (OVR ≥ 85, 20 Seeds) gingen 39 an einen Split-Meister, 35 kamen von einem. Ein Abgang wird meist sofort durch einen Ablöse-Kauf ersetzt. Möglicher Hebel: kein Ablöse-Kauf eines Meisters im Fenster nach dem Titel, oder Ablöse-Budget des Meisters kleiner. Erst nach Spieltests.
- [ ] Moral: Teil „Erfolg gegen Anspruch“ ggf. stärker gewichten. Er ist nur bei 2 % der Wechselwünsche der Hauptgrund (Rolle 68 %, Gehalt 30 %), weil er auf −20 begrenzt ist (Schutzregel: eine Niederlagenserie allein löst keinen Wunsch aus). Erst nach Spieltests.
- [ ] Moral v2: MVP in der Stimmung, leichte Wirkung der Stimmung auf die Form, Unzufriedenheit im Markt (`_discontent`) in die Zufriedenheit überführen, Konflikte (Kapitel 7) als weiterer Teil.
- [ ] **Vorschlag V9c-2, Forderung an den regionalen Markt koppeln (umgesetzt mit V9d, siehe oben):** In Regionen ohne Cap liegen die Forderungen über dem, was die Top-Teams zahlen können (APAC: Forderung im Median 91 % des Rahmens der drei reichsten Teams, 45 % der auslaufenden Stars bleiben vereinslos). Vorschlag: Marktfaktor je Region in `salary_rules.csv` auf die Forderung (Richtwert Rahmen Top-3 der Liga gegen KEL: NA etwa 0,75, BR und APAC etwa 0,5; Cap-Regionen 1,0). Wechselt ein Spieler die Region, gilt der Faktor der Zielregion. Erwartet: weniger vereinslose Stars in NA/BR/APAC, mehr Verlängerungen. Allein umgesetzt stärkt das eher die Meister; deshalb nur zusammen mit V9c-3.
- [ ] **Vorschlag V9c-3, Gegendruck in Regionen ohne Cap und in der KEL ((a) umgesetzt mit V9d, (b) und (c) offen):** Meister verlieren im Schnitt 0,9 Starter, 3 oder mehr nur in 4 % der Fälle, und Stars unter Vertrag wechseln nie (0 in 200 Seed-Jahren). Geld allein erzwingt in Regionen ohne Cap keine Abgänge. Hebel, nach erwarteter Wirkung: (a) Wechsel von Stars unter Vertrag gegen Ablöse (Buyout), auch wenn das abgebende Team nur 6 Spieler hat (der zurückgestellte V8c-Punkt „Marktzugang bei 6er-Kader“). Reiche Teams anderer Ligen werben dann Meister-Starter ab; wirkt in allen Ligen, auch in der KEL. (b) Stärkerer Gehaltsanstieg je Titel nur in Regionen ohne Cap (Faktor je Region auf `erfolg_*`, z. B. × 2), wirkt erst zusammen mit V9c-2, weil der Rahmen sonst nicht bindet. (c) Unterbezahlte Meister-Starter wechselwilliger (aus V8c). Empfehlung: zuerst (a) mit V9c-2 messen, (b) nur, wenn die Serien danach noch zu lang sind. Ziel: höchster Titelanteil je Liga Richtung 50 %, Seeds mit Serie > 5 unter 5 von 20.
- [ ] Comebacks später: Chemistry je Spieler statt Team-Abzug; Comeback auch aus Tier 2/3 und als Coach (mit Mitarbeitermarkt).
- [x] ~~Vorschlag Markt-Korrektur (V8d)~~ umgesetzt in V8e. Ursprünglicher Text: Austausch Star gegen Billigeren bremsen. In `_better_free_agent` vergleicht das Team die Bewertung seines Stars mit dessen neuer Forderung gegen einen Vereinslosen mit Abschlag; fast die Hälfte der nicht verlängerten Stars wird so ersetzt und findet danach keinen Rahmen. Vorschlag: (1) für eigene Starter ab OVR 80 mindestens upgrade_ovr_min OVR Vorsprung des Vereinslosen verlangen (nicht nur bessere Bewertung), (2) Verlängerung über den Rahmen hinaus erlauben wie beim Star-Bedarf (`ueber_rahmen_anteil` × Kontostand, gilt bisher nur für neue Stars). Erwartet: weniger vereinslose Stars, Stars bleiben bei ihren Teams (mehr Kontinuität, Titelserien prüfen).
- [ ] **Zurückgestellt (V8c, Entscheidung 12.12.2026), Gegendruck nach Titeln** (erwartete Wirkung aus der Messung):
  - Marktzugang bei 6er-Kader: Spieler unter Vertrag werden auch bei Teams mit kader_min Spielern Kandidat, das abgebende Team füllt per Notfallregel auf (ggf. nur ab Unzufriedenheit oder bei bezahltem Buyout). Erwartet: alle Meister-Starter erreichbar statt 17 %, grob ein Starter-Abgang je Meister und Jahr mehr, Notfälle +5–10 je Jahr.
  - Verlängerung zum fairen Preis (mindestens Forderung mit REP) plus Titelaufschlag (z. B. +8 % je Ligatitel, +8 % für MVP, als Daten). Erwartet: Meister-Gehälter +25–35 %, Gehaltssumme des Meisters ×1,9 statt ×1,6 des Liga-Schnitts, der Rahmen erzwingt öfter Abgänge.
  - Unterbezahlte Meister-Starter wechselwilliger (bei Gehalt < 0,85 × Forderung mehr Unzufriedenheit, kleinere Wechselhürde); wirkt nur zusammen mit dem Marktzugang.
  - Upgrade-Angebote ab +1 statt +3 OVR für Spieler mit Titel oder All-Pro im Jahr. Erwartet: mehr Angebote, vor allem von Topteams anderer Ligen.
- [ ] **Zurückgestellt (V8c), Budget:** Startbudget auf die Rücklage-Obergrenze begrenzen (erwartet: Budgets nach 10 Jahren ×0,85–0,95 statt ×0,5–0,75, Rahmen +20–40 Tsd. €); Rücklage-Obergrenze an die Einnahmen statt an die Ausgaben koppeln (schaltet die Rückkopplung ab, Entnahme nur aus echtem Überschuss); PPC-Sponsor-Basis +10 % (+21 Tsd. € je Jahr, PPC weg vom Break-even).
- [ ] **Zurückgestellt (V8c), Gehaltskurve nur falls nötig:** `wert_faktor` 1,12 → 1,11 mit angehobener `wert_basis` (OVR 75 unverändert); ein 90er fordert dann etwa 13 % weniger, Anteil am Topteam etwa 35–44 % statt 40–51 %. Für vereinslose Stars ist der freie Rahmen wichtiger (Budget-Punkt).
- [ ] Sättigung: Spieler, die nach mehreren Jahren oder Titeln im selben Team „etwas Neues“ wollen (Wechselwunsch, im GM-Modus als Ereignis mit Reaktionen); nur falls Dynastien sich im Spiel noch zu stark anfühlen (vorgemerkt 12.12.2026)
- [ ] Dynastien weiter eindämmen: nach V8b noch 12 von 30 Ligen mit Serie > 5 und 17 mit Titelanteil > 40 %; Chemistry ausgereizt. Hebel prüfen: Moral und Saisonform nach Siegen (Schwung des Meisters), Gehaltsforderungen und Abwerbung nach Titeln, Playoff-Format (Bo5 verstärkt kleine Vorteile)
- [ ] Restdrift Liga-Schnitt: nach V8a alle Ligen +0 bis +2 (PPC +2,2), größte Abweichung je Seed 2,8–4,8 in wechselnden Ligen; Ursache vermutlich Entwicklung der jungen Startdatenbank zum Potential
- [ ] Anteil Jahre ohne Team stieg mit dem größeren Pool von 10 % auf 16 % beobachten
- [ ] Spitzen bei Notfällen (bis 26 in einem Jahr) trotz Ø 12
- [x] Liga-Schnitt über mehrere Seeds messen: Mess-Szene `debug_world_seeds.tscn`, 5 Seeds – 12.12.2026
- [ ] Starterwechsel Ø 1,42 nach V6e (Richtwert höchstens 1,3): Schwelle „abgegeben für einen besseren Vereinslosen“ (`wechsel_schwelle`, 30–52 Starter pro Jahr im V6b-Lauf) und Pokern-Werte einstellen
- [ ] Gehaltskurve (1,12^OVR) gegen Gehaltsrahmen abstimmen, sodass ein Topteam einen Superstar regulär bezahlen kann (Richtwert 30–40 % seiner Gehaltssumme). Die Diagnose bestätigte das als Hauptursache für unverpflichtete Stars; Vereinslose 88+ stiegen mit stärkerer Welt auf bis zu 13 pro Jahr Stand V8c (12.12.2026): gemessen, Vorschläge zurückgestellt (siehe oben).
- [ ] Budgets abstimmen: Startbudgets, Sponsor-Basis, Rücklage-Faktoren und Staff-Kosten gemeinsam. Warnungen CEL ×0,49 und PPC ×0,46–0,49 (die Rücklage-Obergrenze zieht Budgets auf das 1,2- bis 2-Fache der Ausgaben; die CEL startet im Verhältnis zur Sponsor-Basis am höchsten). Defizit-Serien einzelner Teams (TQP, C7 mit Staff-Kosten 157 Tsd. €, HLB, TUK mit doppelt so viel Gehalt wie Einnahmen): Teams sollen nicht dauerhaft weit über ihren Einnahmen verpflichten (Rahmen, Notfall- und Star-Regeln, Spar-Regel nach Zuschuss prüfen) Stand V8c (12.12.2026): gemessen, Vorschläge zurückgestellt (siehe oben).
- [ ] Spielbonus prüfen (01.01.2027: kein Entwicklungsfaktor je Region, 9.4; der Vorteil der CEL kommt über Nachwuchs und Spielbonus): Designziel CEL-Starter +12 % gegenüber NAPL-Startern ist noch nicht sichtbar (10-Jahres-Schnitt in % des Abstands: CEL 25,4 %, NAPL 26,5 %, PPC 29,1 %, Ersatz 22,4 %, Lauf 05.12.2026). Analyse: Der Spielbonus wirkt (CEL 8,2 % gegen 5,6–6,3 % in den anderen Ligen), aber das Training bringt der CEL weniger (17,2 % gegen 20–23,5 %). Die Trainingsnormierung ist richtig: Es wird je regulärer Spielwoche einmal trainiert, auch wenn eine Kalenderwoche zwei Schritte hat, und geteilt wird durch genau diese Spielwochen (CEL 3 × 8, KEL 3 × 5). Vermutete Gründe: junge CEL-Starter sind eher älter (Trainingsfaktor 1,0 statt 1,3 bis 19 Jahre), weniger Turnierwochen je CEL-Team (Ø 1,3–1,9 statt 2,0–3,1), und der Spielbonus verkleinert den Abstand schon während des Jahres, woran das Training hängt. Einzeljahre schwanken stark (CEL-Training 7,4–26,6 %). Zur Prüfung Ø Alter und Turnierwochen in die Entwicklungs-Info aufnehmen
- [ ] Regionen-Drift weiter beobachten (Gegenmittel Sprachabzug, Heimat 0,25 und Preis-Maßstab seit 05.12.2026; Rookie-Stärke je Region seit V8a)
- [ ] Sprachenlernen je Sprache unterschiedlich schnell (Englisch schnell, Koreanisch und Chinesisch langsamer), evtl. abhängig von der Muttersprache; im Spiel alle Teamsprachen lernbar wie im GDD (heute nur Englisch, andere bleiben bei K 10)
- [ ] Recherche: Importregeln je Liga 2026 (EPL/NAPL vermutlich höchstens 2 Nicht-Residenten, CEL höchstens 2 Ausländer, KEL/LBR/PPC unklar) und Residenzregeln je Region; danach `import_max` und Residenzjahre in leagues.csv. Dazu Salary Cap und Mindestverträge (z. B. EPL) zusammen mit Markt und Gehältern im GM-Modus besprechen und als Liga-Daten einplanen (erweitert 12.12.2026)
- [ ] Absolute Geldbeträge ggf. per Faktor hochskalieren (Topspieler in KEL/CEL real siebenstellig; die Verhältnisse passen)
- [ ] Ablösen als eigene Zeile in der Jahresbilanz
- [ ] Saisonleistung auch aus internationalen Turnieren
- [ ] Team-Fans (`fans`) wirken auf Sponsoren

#### V9 Mitarbeitermarkt

- [ ] Mitarbeitermarkt mit Verträgen, Gehältern, Wechseln und Rente; `staff.csv`
- [ ] Coach-Reputation (REP)
- [ ] Assistant Coach mit Bereichszuteilung
- [ ] Coach-Traits (Meta-Leser, Talent-Schmied, Disziplinarisch, Spieler-Versteher)
- [ ] Analyst, Scout, Sportpsychologe mit ihren Effekten
- [ ] Doppelrolle Spieler/Staff (z. B. caedral)

#### Erledigt

- [x] P0 Laufzeit: Messung nur Simulation, Log-Texte erst beim Anzeigen, Trait-Effekte zwischengespeichert – 27.11.2026
- [x] V1 Datenmodell (Reputation, Professionalität, Verträge mit Buyout, Residenz, Budget, Vorstand; Speicherformat 5) – 27.11.2026
- [x] V2 Finanzen, Bilanz, Defizit-Regel, Rücklage-Obergrenze, Reputation pro Jahr, Legendenstatus; Speicherformat 6 – 27.11.2026
- [x] V3 Kader 6–8 mit Aufstellung vor jeder Serie, Ersatz trainiert mit; Speicherformat 7 – 27.11.2026
- [x] V4 Vertragsende und Verlängerung im Gehaltsrahmen, Spielerwert und Saisonleistung, Vergleich mit Vereinslosen; Speicherformat 8 – 29.11.2026
- [x] V5 Transferfenster mit Runden, Bieterwettbewerb, Upgrades, Importen, Notfallregel; Speicherformat 9 – 05.12.2026
- [x] V5 Feinschliff: Sprachabzug in der KI-Bewertung, Heimat 0,25, Preis-Maßstab Gehaltsrahmen, Forderung Vereinsloser sinkt, Star-Angebote; Speicherformat 10 – 05.12.2026
- [x] Spielerinnen ohne Quote (sanfte Regel beim Anlegen und bei Rookies) – 05.12.2026
- [x] V6 Wechsel zwischen Teams (Ablöse, Buyout, Unzufriedenheit), verdrängte Starter verkaufen, kleine Fenster, Importregel im Line-up; Speicherformat 11 – 05.12.2026
- [x] Vereinslose verlieren an Wert; Diagnose für starke Vereinslose ausgewertet (Ursache Gehaltsrahmen) – 05.12.2026
- [x] V6b Stars finden einen Verein: Sprachabzug lernt sich ab, Pokern (eingegrenzt), Ambitions-Rabatt – 05.12.2026
- [x] V6c Nachwuchs: Reife-Schub, SoloQ für junge Vereinslose, Training je Liga normiert, Form-Reset in der Offseason; Speicherformat 12 – 05.12.2026
- [x] V6d Spielbonus, Basistraining × 0,8, Rookie-Potential 74–82 ± 6, Startwelt-Potential gedämpft; Speicherformat 13 – 05.12.2026
- [x] V6e Saisonform (Spielerform relativ zur Erwartung, Team-Moral, Spanne über das Jahr, Peaks und Crashouts); Speicherformat 14 – 05.12.2026

### 18.4 Traits

- [x] `traits.csv`: Traits als Daten aus Effekt-Bausteinen – 20.11.2026
- [x] Kontext „international“, aktiv seit Season Opener – 27.11.2026
- [x] Trait-Abgleich mit der GDD-Tabelle (Rollenbedingungen, Bühnenangst, Early-Game-Spezialist, Invader, Weak-Side-Spezialist, Late-Game-Monster, Tilt-Proof, Perfektionist, Hot-Headed, Shotcaller, Risikoarm, Roamer, Tooltips) – 27.11.2026
- [ ] Invader: „Kills und Tode in Phase 2 doppelt so häufig“ – braucht eine Mechanik, in der Jungler in der Laning-Phase sterben können
- [ ] Risikoarm: „−3 MEC bei Outplays“ – braucht eine Outplay-Mechanik
- [ ] Traits mit Abhängigkeit zu fehlenden Systemen: Grinder (Burnout), Ironman, Langlebig (Burnout-Teil), Champion Ocean, Meta-Chaser, Meta-Macher, One-Trick, Medienprofi
- [ ] Herkunft von Traits: Traits durch Ereignisse und Entscheidungen, Obergrenze 5, Mentor entfernt negative Traits

### 18.5 Spielerwerte

- [ ] Rollenvertrautheit (FAM) pro Rolle, OVR\_eff auf fremder Rolle
- [ ] Charisma und Potential verdeckt, per Scouting als Spanne bzw. Sterne
- [ ] Optional: Gesundheitswert mit Verletzungen
- [ ] Sonderereignisse, die das Potential eines Spielers später erhöhen (Durchbruch-Saison, Mentor, Wechsel in eine stärkere Liga)

### 18.6 Champions, Meta und Draft

- [ ] Champion Pool mit Mastery pro Spieler und Champion (ChampMod statt fester Mastery 85)
- [ ] `champions.csv` mit Rollen, Archetypen und Gewichten
- [ ] Meta-Tiers pro Patch, ein Patch pro Monat, MetaMod im Spiel
- [ ] Lernen und Verfall der Mastery
- [ ] Draft mit 5 Bans und 5 Picks, PickWert, Comp-Identität und Comp-Score aus Archetyp-Summen
- [ ] Draft-Einstellung: selbst draften mit Coach-Notizen oder Coach draftet

### 18.7 Teamwerte und Konflikte

- [ ] Chemistry pro Spielerpaar, Duos Jungle–Mid und ADC–Support doppelt gewichtet; Startwerte 20/40; `chemistry.csv`
- [ ] Scrim-Faktor S aus dem Wochenplan für alle Teams (für das eigene Team über den Wochenfokus seit 30.12.2026, 17.25)
- [ ] Aufstellung genauer: Chemistry pro Paar, Rollenvertrautheit, Meta/Champion Pool, Rotation bei Burnout; Starter-Status im Nutzen U aus der Aufstellung ableiten
- [ ] Manche Teams spielen bewusst mit größerem Kader und rotieren oder probieren Spieler aus
- [ ] Konflikte: Typen, Entstehung, Schwere, Folgen, Reaktionen (Gespräch, Strafe, Bank, Ignorieren), Wechselwunsch

### 18.8 Training und Entwicklung

- [x] Wochenfokus für das eigene Team (Scrims, Solo Queue, VOD-Review, Pause, Ausgewogen) mit kleiner Wirkung – 30.12.2026 (17.25)
- [ ] Wochenplan auch für KI-Teams und Trainingsfokus pro Spieler statt fest pro Rolle
- [ ] Alle Teams trainieren jede Woche, auch in Turnier- und Offseason-Wochen ohne eigenes Spiel (kommt mit dem Wochenplan; bis dahin gleicht die Trainingsnormierung die Spielwochen aus)
- [ ] Altersfaktor A wie im GDD (26–27: 0,2; 28–30: 0,15; 31+: 0,1)
- [ ] Burnout als Einstellung (Zuwachs, Wirkung ab 70, Alterszuschlag; Ironman und Langlebig halbieren den Zuschlag)

### 18.9 Saison, Formate und Jahresablauf

- [x] Jahresablauf mit drei Splits, Season Opener, Mid-Year Masters, World Championship und Offseason im Weltkalender – 27.11.2026
- [ ] Alle Ligen aller Stufen parallel im selben Wochentakt (Tier 1 seit 27.11.2026, Tier 2/3 fehlen)
- [x] KEL: KEL Cup (Split 1), Road to Mid-Year Masters (Split 2), Runden 3–4 mit Play-In (Legend 5 und Rise 1–3) – 20.12.2026 (17.24)
- [x] CEL: Format 2026 mit Ascend/Perseverance/Nirvana 6/4/4 und Knight's Road, Regional Finals – 20.12.2026; Standard 14 Teams mit DDY und GKG im Pool 19.12.2026; 16 Teams mit Ascend 8 / Nirvana 8 (17.24)
- [x] EPL Versus: einfache Runde im Bo1, Top 8 in Double Elimination – 20.12.2026, vorerst mit den 10 EPL-Teams
- [ ] EPL Versus mit 12 Teams (2 Gäste aus Tier 2), sobald es Tier 2 gibt
- [x] NAPL Lock-In: Swiss Stage im Bo3, Top 6 in Double Elimination – 20.12.2026
- [x] LBR Cup und LBR-Splits mit Double-Elimination-Playoffs – 20.12.2026
- [x] PPC-Formate: Split 1–2 mit einfachem K.-o., Split 3 Swiss Stage – 20.12.2026
- [x] Ligaformate auf die Turnier-Bausteine umstellen (Double-Elimination-Playoffs, Swiss), mit der Druck-Regel aus dem GDD – 20.12.2026
- [ ] Turniere: Grand Final mit Bracket-Reset als Option
- [ ] Turniere: Ausgeschiedene und Späteinsteiger bekommen jede Turnierwoche die Wochenentwicklung
- [x] Qualifikation: echte Platzierungen je Ligaformat statt „Meister, Finalist, besserer Halbfinal-Verlierer“ – 20.12.2026 (Platzierung der Stufen, 10.3)
- [x] Championship Points (CEL, PPC) mit Punktetabellen in eigener CSV, CEL Regional Finals – 20.12.2026
- [ ] PPC Championship Points: Entscheidungsspiel der Swiss Stage (+5) und Gleichstandsregeln
- [ ] PPC: Championship Points entscheiden, welche Gastteams ihren Platz verteidigen (mit dem Tier-1-Modell)
- [x] Turnierformate standardmäßig **originalgetreu**, „Einheitlich“ als Einstellung – 20.12.2026 (17.24)
- [x] CEL standardmäßig mit **14 Teams**, 16 Teams als Einstellung „CEL-Größe“ – 19.12.2026 (17.24)
- [ ] Tier-1-Modell als Einstellung wirksam machen (Geschlossen, Wie 2026, Offen)
- [ ] Auf- und Abstieg zwischen Tier 2 und Tier 3 je Region; Tier-2/3-Ligen in `leagues.csv`
- [ ] Offseason: Promotion- und Relegationsturniere

### 18.10 Welt

- [x] **Regionsstärke – 01.01.2027** (Obergrenze und „A Mittelweg“ eingebaut, 9.1, 9.4, 17.26; aufgenommen 30.12.2026)**:** Der Westen (EMEA und NA) gewinnt in der Messung 26 % aller World Championships, in echt fast nie. Ziel: Korea und China zusammen etwa 85–90 % der World-Championship-Titel, EMEA selten (etwa 5–10 %), NA sehr selten (unter 5 %). Zuerst die Ursache messen, dann den Hebel wählen (20 Seeds × 10 Jahre):
  - OVR-Abstand: OVR der besten 1, 2 und 3 Teams je Region zu Beginn der World Championship, je Jahr. Zeigt, ob der Abstand schon beim Start zu klein ist oder über die Jahre schrumpft (Importe, Nachwuchs, Geld).
  - Bo5-Varianz: Siegquote des Favoriten im Bo5 nach OVR-Abstand (0–2, 2–4, 4–6, über 6) und daraus die erwartete Titelchance über drei K.-o.-Runden. Vergleich mit der gemessenen Quote.
  - Form: Form- und Moralbonus je Region zu Beginn und im Verlauf der internationalen Turniere. Zeigt, ob westliche Teams mit besserer Form anreisen, weil sie ihre Liga klarer dominieren.
  - Auswertung: Welcher Anteil der 26 % bleibt, wenn Form ausgeschaltet ist oder der Startabstand festgehalten wird.
  - **Gemessen 01.01.2027** (20 Seeds × 10 Jahre, `tools/world_seeds/region_probe.gd`, Auswertung in `logs_region/auswertung.txt` und `logs_region_b/auswertung.txt`; jede World Championship dazu 6-mal mit denselben Teams nachgespielt):
    - *World-Championship-Titel:* Korea 42 %, China 31 %, EMEA 16 %, NA 10 %, APAC 1 %. Im Nachspiel (weniger Zufall) Korea + China 75 %, EMEA 12 %, NA 10,5 %.
    - *Abstand:* Bestes Team je Region zu Beginn der World Championship gegen das Mittel aus Korea und China: EMEA 2026 −4,1, 2030 −2,1, 2035 −1,8; NA −5,0, −1,9, −1,8. Der Abstand halbiert sich in zwei Jahren und bleibt dann etwa gleich. Nachspiel: Korea + China 96 % in 2026, 80 % in 2027, ab 2028 etwa 63–80 %.
    - *Ursache:* Die Standarddaten geben EPL-Spielern dasselbe Potential wie KEL-Spielern (Ø 85,9 gegen 86,1) bei jüngerem Alter (21,5 gegen 23,8), sie holen also auf. Danach hält der Nachwuchs den Abstand etwa bei `rookie_ovr_delta`/`rookie_pot_delta` (EMEA −1,5, NA −3, BR/APAC −6).
    - *Varianz:* Korea/China gewinnen gegen EMEA 56 % (Bo1), 59 % (Bo3), 61 % (Bo5), gegen NA 57/61/63 %. Der Favorit gewinnt ein Bo5 bei 2–4 OVR Abstand zu 66 %, bei 4–6 zu 75 %. Swiss im Bo3 ändert nichts.
    - *Form und Importe:* Form und Moral sind in allen Regionen ähnlich, das Nachspiel ohne Form ergibt dasselbe (74 %). Stars (ab 80 OVR) wandern kaum von Ost nach West (0,24 je Jahr), öfter von West nach Ost (1,1).
    - *Westliche Titel:* EMEA gewinnt meist als Außenseiter (23 von 32 Siegern auf OVR-Rang 6 oder tiefer). NA hat öfter wirklich das beste Team (9 von 20 auf Rang 1).
  - **Entscheidung 01.01.2027:** Hebel 1 (Potential und Nachwuchs), in zwei Varianten gemessen: A nur Potential und Nachwuchs, B dazu Entwicklungsumfeld je Region. Der frühere Punkt „CEL-Entwicklungsvorteil“ (Spielbonus, 18.3) ist hier aufgenommen. Verworfen: weniger Match-Varianz (macht auch die Ligen vorhersehbarer); internationale Erfahrung bleibt als Feinschliff möglich.
  - **Messung der Varianten** (10 Jahre je Seed, Auswertung `tools/world_seeds/logs_region_ab/auswertung.txt`, Skripte `region_probe.gd` und `agg_region_ab.py`). Werte je Region: Start-Potential / Nachwuchs / Entwicklung.

    | Variante | Korea, China | EMEA | NA | BR, APAC |
    | --- | --- | --- | --- | --- |
    | Heute | 0 / 0 / 1 | 0 / −1,5 / 1 | 0 / −3 / 1 | 0 / −6 / 1 |
    | A Startwerte | 0 / +1 / 1 | −2,5 / −2,5 / 1 | −5 / −5 / 1 | 0 / −6 / 1 |
    | B Startwerte | 0 / +0,5 / 1,07 | −2 / −2 / 1 | −4 / −4,5 / 0,95 | 0 / −6 / 0,95 |
    | A stark | +1 / +3 / 1 | −5,5 / −5,5 / 1 | −10 / −10 / 1 | −4 / −9 / 1 |
    | B stark | 0 / +2 / 1,4 | −3,5 / −3,5 / 0,85 | −8 / −9 / 0,5 | −2 / −7 / 0,5 |

    | Messwert | Heute | A Startwerte | B Startwerte | A stark | B stark | Gleich |
    | --- | --- | --- | --- | --- | --- | --- |
    | Seeds | 20 | 20 | 20 | 20 | 20 | 10 |
    | World-Championship-Titel gemessen: KR+CN / EMEA / NA in % | 73 / 16 / 10 | 77,5 / 12,5 / 7,5 | 76 / 9,5 / 12,5 | 80,5 / 8,5 / 10,5 | 84,5 / 10 / 4,5 | 73 / 13 / 11 |
    | Nachgespielt: KR+CN / EMEA / NA in % | 75 / 12 / 10,5 | 80 / 9 / 9 | 78 / 9 / 12 | 84 / 8 / 7 | 84 / 9 / 6 | 70 / 13,5 / 15 |
    | Nachgespielt 2031–2035: KR+CN in % | 72 | 75 | 71 | 79 | 80 | 61 |
    | Top-3-Abstand EMEA 2026 / 2030 / 2035 | −3,3 / −2,5 / −2,1 | −3,8 / −3,2 / −2,0 | −3,9 / −2,8 / −2,0 | −4,6 / −3,4 / −3,0 | −4,5 / −3,4 / −2,4 | −3,2 / −2,0 / −1,6 |
    | Top-3-Abstand NA 2026 / 2030 / 2035 | −5,0 / −2,9 / −3,2 | −6,1 / −3,3 / −3,3 | −6,1 / −3,0 / −3,6 | −7,1 / −4,3 / −3,6 | −7,3 / −4,7 / −4,7 | −4,8 / −2,1 / −2,7 |
    | Liga-Schnitt, größte Abweichung im Mittel | PPC +2,2 | PPC +1,9 | PPC +1,8 | KEL, PPC +1,8 | NAPL −2,5 | PPC +3,4 |
    | Titelanteil bestes Team KEL / CEL / EPL / NAPL | 0,44 / 0,34 / 0,36 / 0,42 | 0,41 / 0,30 / 0,31 / 0,45 | 0,39 / 0,28 / 0,33 / 0,50 | 0,37 / 0,29 / 0,33 / 0,47 | 0,43 / 0,32 / 0,32 / 0,48 | 0,47 / 0,33 / 0,35 / 0,49 |
    | Vereinslose ab 80 / ab 85 OVR (Jahresbeginn) | 11,3 / 5,5 | 9,4 / 4,2 | 9,6 / 4,1 | 9,0 / 3,8 | 9,6 / 4,3 | 14,8 / 6,7 |
    | Importe je Team EPL / NAPL | 0,4 / 1,9 | 0,5 / 2,1 | 0,5 / 2,1 | 0,85 / 2,4 | 0,6 / 2,3 | 0,4 / 1,8 |

  - **Befunde:** (1) Der Standardfehler im Nachspiel liegt bei etwa ±1,5 Punkten; die Startwerte von A und B reichen nicht. (2) Nachwuchs wirkt langsam: 2030 stammen etwa 10 %, 2035 etwa 20–35 % der Starter in Topteams nicht aus den Startkadern. (3) Bei „B stark“ holt der Westen nicht mehr auf (EMEA-Topteams 81,1 und 81,0, NA 78,3 und 78,7 in 2026 und 2035); der Abstand schrumpft nur noch, weil die Topteams in Korea und China von 85,6 auf 83,4 fallen. (4) Die Wochenschwankung im Training kennt das Potential nicht. In der heutigen Welt liegen dadurch in allen Regionen 26–33 % der Starter der Topteams über ihrem Potential, in den Varianten mit gesenktem Potential in NA 40–50 %; das hebt die Abzüge zum Teil auf.
  - **Entscheidung 01.01.2027:** „B stark“ wird nicht eingebaut, Entwicklung 1,4 gegen 0,5 ist für den GM-Modus zu extrem. Zuerst das Potential als weiche Obergrenze, dann mildere Regionswerte; der Faktor Entwicklung bleibt zwischen 0,8 und 1,2.
  - **Obergrenze allein gemessen** (10 Seeds × 10 Jahre, `tools/world_seeds/logs_region_pot/auswertung.txt`):

    | Messwert | Heute | × 0,2, ab +3 kein Gewinn | × 0,5, ab +5 kein Gewinn |
    | --- | --- | --- | --- |
    | Starter über Potential 2030–2035, alle / Topteams | 18–21 % / 26–33 % | 3–4 % / 4–6 % | 5 % / 6–8 % |
    | OVR aller Spieler nach 10 Jahren: Mittel / P90 (Start 74,0 / 82,5) | 74,5 / 85,1 | 73,8 / 83,5 | 73,9 / 83,7 |
    | Spieler ab 85 / ab 90 OVR nach 10 Jahren (Start 9 / 1) | 38,6 / 7,7 | 24,1 / 3,6 | 25,4 / 3,4 |
    | Größte Abweichung Liga-Schnitt je Welt (Ziel ±2) | 3,04 | 2,67 | 2,80 |
    | Vereinslose ab 80 OVR | 11,2 | 6,7 | 7,4 |
    | Top-3-Abstand 2035: EMEA / NA | −1,9 / −2,8 | −1,5 / −3,3 | −1,7 / −2,5 |

    Die Obergrenze wirkt, hält den Abstand allein aber nicht stabil: Die Topteams in Korea und China fallen nach 10 Jahren weiter, weil der Nachwuchs schwächer ist als die Startgeneration.
  - **Regionswerte mit Obergrenze × 0,2 / +3 gemessen** (Werte: Start-Potential / Nachwuchs / Entwicklung):

    | Variante | Korea, China | EMEA | NA | BR, APAC | Seeds |
    | --- | --- | --- | --- | --- | --- |
    | A mild | 0 / +1 / 1 | −2,5 / −2,5 / 1 | −5 / −5 / 1 | 0 / −6 / 1 | 20 |
    | B mild | 0 / +1 / 1,1 | −2,5 / −2,5 / 1 | −5 / −5 / 0,9 | 0 / −6 / 0,9 | 20 |
    | B Stufe 2 | 0 / +2 / 1,15 | −3,5 / −3,5 / 0,95 | −6,5 / −7 / 0,85 | −2 / −7 / 0,85 | 10 |
    | B Stufe 3 | 0 / +3 / 1,2 | −4,5 / −4,5 / 0,9 | −8 / −9 / 0,8 | −3 / −8 / 0,8 | 10 |
    | B Mittelweg | 0 / +3 / 1,15 | −3,5 / −3,5 / 0,95 | −7 / −8 / 0,85 | −2 / −7 / 0,85 | 20 |
    | **A Mittelweg** | 0 / +3,5 / 1 | −3,5 / −4 / 1 | −7 / −8,5 / 1 | −2 / −7 / 1 | 20 |
    | Gleich | 0 / 0 / 1 | 0 / 0 / 1 | 0 / 0 / 1 | 0 / 0 / 1 | 10 |

    | Messwert | A mild | B mild | B Stufe 2 | B Stufe 3 | B Mittelweg | **A Mittelweg** | Gleich |
    | --- | --- | --- | --- | --- | --- | --- | --- |
    | World Championship gemessen: KR+CN / EMEA / NA in % | 84 / 9,5 / 5 | 83 / 5,5 / 10,5 | 79 / 10 / 7 | 93 / 6 / 1 | 87,5 / 10 / 2 | 86,5 / 8 / 4 | 65 / 14 / 17 |
    | Nachgespielt: KR+CN / EMEA / NA in % | 82 / 9,5 / 7 | 83 / 7 / 8 | 85 / 7,5 / 5 | 93 / 4 / 2 | 87 / 7,5 / 4 | 89 / 6 / 3 | 67 / 15,5 / 14 |
    | Nachgespielt 2031–2035: KR+CN in % | 75 | 76 | 78 | 91 | 82,5 | 87 | 59 |
    | Abstand EMEA 2026 / 2030 / 2035 | −4,1 / −3,1 / −2,2 | −4,2 / −3,0 / −2,5 | −4,6 / −3,5 / −2,3 | −5,0 / −4,1 / −3,7 | −4,6 / −3,4 / −3,2 | −4,4 / −3,5 / −2,7 | −3,4 / −2,4 / −0,9 |
    | Abstand NA 2026 / 2030 / 2035 | −6,8 / −4,0 / −3,4 | −7,0 / −4,1 / −4,0 | −7,2 / −4,4 / −4,3 | −7,8 / −5,3 / −5,5 | −7,5 / −5,1 / −5,0 | −7,3 / −5,2 / −4,7 | −4,8 / −2,2 / −1,8 |
    | Liga-Schnitt, größte Abweichung im Mittel | EPL −1,6 | EPL −1,9 | EPL −2,3 | NAPL −2,8 | NAPL −2,3 | PPC +1,6 | PPC +3,1 |
    | OVR aller Spieler nach 10 Jahren: Mittel / P90 | 73,7 / 82,9 | 73,7 / 83,0 | 73,5 / 83,1 | 73,3 / 83,2 | 73,8 / 83,4 | 74,3 / 83,7 | 75,2 / 83,7 |
    | Ab 85 OVR 2035: KR / CN / EMEA / NA | 5 / 12 / 3 / 1 | 6 / 11 / 2 / 1 | 6 / 12 / 3 / 1 | 8 / 11 / 2 / 2 | 6 / 13 / 3 / 2 | 7 / 12 / 3 / 1 | 7 / 10 / 5 / 4 |
    | Titelanteil bestes Team KEL / CEL / EPL / NAPL | 0,39 / 0,31 / 0,33 / 0,45 | 0,40 / 0,33 / 0,29 / 0,48 | 0,49 / 0,33 / 0,36 / 0,49 | 0,43 / 0,37 / 0,37 / 0,43 | 0,37 / 0,34 / 0,33 / 0,50 | 0,44 / 0,29 / 0,35 / 0,47 | 0,43 / 0,29 / 0,34 / 0,46 |
    | Vereinslose ab 80 OVR | 4,8 | 4,9 | 4,8 | 4,7 | 5,5 | 6,3 | 9,4 |

  - **Entscheidung und Einbau 01.01.2027:** Obergrenze × 0,2 / +3 und „A Mittelweg“, ohne Entwicklungsfaktor. Alle Titelziele erreicht, Liga-Schnitte im Mittel in ±2, Weltniveau wie beim Start, „Gleich viel Training in allen Regionen“ (9.2) bleibt gültig. Der Faktor Entwicklung bringt daneben keinen messbaren Vorteil und bleibt bei 1 (Mechanik vorhanden). Grenzen: Der Abstand schrumpft in den ersten Jahren weiter, danach langsam; einzelne Welten verfehlen ±2 weiterhin (im Mittel 2,86, heute 3,04).
- [ ] Sieben Regionen mit bis zu drei Ligastufen (rund 290 Teams, etwa 3.000 Spieler)
- [x] Generator für neue Spieler (Namensmuster, Sprache nach Herkunft, Spielerinnen als Einstellung) – 27.11.2026
- [x] Einstellung Spielerinnen aus: wirkt nur im Generator (es entstehen keine neuen Spielerinnen); Spielerinnen aus den Standarddaten bleiben. Entscheidung 19.12.2026, kein Umbau der Standarddaten.
- [ ] Start-Traits auch durch Ereignisse und Entscheidungen
- [ ] KI-Bedarf mit Ziel-Stärke je Rolle (OVR\_Ziel nach Liga und Vorstandsprofil)
- [ ] Prüfung Titelserien: eigene Langzeit-Szene (10 Durchläufe × 10 Jahre)
- [ ] Später: „Probleme“ und Skandale, die die Reputation senken; Stars mit Ruf-Problemen finden schwerer ein Team

### 18.11 SoloQ und Scouting

- [ ] SoloQ-Ladder pro Region mit MMR, Rang und LP (heute nur das pauschale SoloQ-Wachstum junger Vereinsloser)
- [ ] Scouting mit Wertespannen, Scout-Berichte, Tryouts

### 18.12 Spielmodi

- [ ] Wochenloop mit Ereignissen (Mails, Angebote, Konflikte, Medien)
- [ ] GM-Modus: Kader, Verträge, Coach, Trainingsplan, Vorstandsziele, Entlassung (Plan `docs/PLAN_GM.md`, Phasen GM0–GM7, Entscheidungen F1–F13 am 19.12.2026)
  - [x] GM0 Grundlagen: Geldfaktor 3,3, Spielstand Format 21 mit Einstellungen, Aufträgen und Posteingang, Aufstellungs-Auftrag mit Rückfallregel (19.12.2026, 17.22)
  - [x] GM1 Spielstart: Teamwahl mit Karten, Saisonziele, Posteingang-Seite, Weiter-Stopp, Speicher-Abfrage, GM-Name (19.12.2026, 17.23)
  - [x] GM1 Einstellungs-Seite nach der Teamwahl und im Spiel (Menü › Einstellungen), dunkler Hintergrund hinter Dialogen (19.12.2026, 17.23)
  - [x] GM2 Wochenablauf: Aufstellung setzen, Vor-Spiel-Bildschirm, Wochenfokus, Taktik-Platzhalter, wöchentliche Nachrichten; Speicherformat 25 (30.12.2026, 17.25)
- [ ] GM-Karriere: Teamwechsel nach Entlassung, GM-Reputation, Jobangebote (Brücke zum Career-Modus; 19.12.2026)
- [x] Trait „Loyal“ und Trait-Wirkung bei gebrochenen Versprechen (entschieden und gebaut 19.12.2026; Anwendung der Brüche mit den Versprechen in GM3)
- [ ] Salary Caps als Welt-Einstellung (an/aus); nach Spieltests entscheiden (19.12.2026)
- [x] Entscheidung für den GM-Plan: Gehaltsskala (19.12.2026: hochskalieren mit geld_faktor 3,3, umgesetzt in GM0). Die Wirtschaft (Gehälter, Budgets, Sponsoren, Preisgeld) liegt bei etwa 30 % der echten Werte; Gehaltsregeln sind darauf skaliert (Mindestgehalt × 0,3, Cap-Schwellen × 0,24). Entweder alles auf echte Werte hochskalieren (Faktor etwa 3,3: Marktwert-Formel, Budgets, Sponsor-Basis, Preisgeld, Staff, salary_rules.csv) oder Spielwerte behalten und im Spiel als solche kennzeichnen. Betrifft Anzeige, Lexikon und Vergleichbarkeit mit echten Zahlen, nicht das Verhalten (vorgemerkt 13.12.2026; offene Frage F1 in `docs/PLAN_GM.md`)
- [ ] Career-Modus: eigener Spieler, Wochenentscheidungen, Interviews, Vertragsangebote, Wechselwünsche

### 18.13 Daten und Import

- [ ] CSV-Format wie im GDD: sieben Dateien mit `id`-Verknüpfung (teams, players, staff, champions, traits, leagues, chemistry); vorhanden sind traits.csv und leagues.csv
- [ ] Import-Regeln: fehlende Werte generieren statt 0, bis zu 8 Spieler pro Team, Fehlerliste mit Zeilennummern in der Oberfläche
- [ ] Gleiche `id` überschreibt, neue `id` ergänzt

### 18.14 Historie und Statistik

- [x] Speicherstände mit Tab „Welt“, Speichern, Laden, Löschen und Autosave – 27.11.2026
- [x] Lange Vorgänge im Hintergrund mit Overlay, Fortschritt und Abbrechen – 27.11.2026
- [ ] Schnappschüsse nach jedem Split, Turnier und jeder Saison; Hall of Fame, All-Time-Statistiken
- [x] Speicherregeln: Finals der Ligen und Spiele des eigenen Teams dauerhaft voll speichern (02.01.2027, 17.28)
- [ ] Speicherregeln: laufende Zähler pro Champion
- [ ] Spielstände: Laden prüft keine Querbezüge zwischen Liga-Teams und Saison-Teams
- [ ] Schnellmodus nur, falls die Zeitmessung ihn nötig macht
- [ ] Hintergrund-Vorgänge: Fortschritt beim Speichern und Laden nur als unbestimmter Balken; erste Welt beim Start noch synchron

### 18.15 Darstellung

- [ ] **Match-Erlebnis (vor GM3, aufgenommen 01.01.2027):** Plan `docs/PLAN_MATCH.md` (Entscheidungen F1–F13 vom 02.01.2027)
  - [x] Eigenes Universum: neue Namen und Logos für Ligen und Turniere (02.01.2027)
  - [x] M0 Ereignisse mit Beteiligten und Ort, eigene Spiele und Liga-Finals dauerhaft, Speicherformat 26 (02.01.2027)
  - [x] M1 Ablaufplan und Kommentare (02.01.2027, 17.29)
    - [ ] Namen der beiden Sprecher festlegen, danach eigene Wendungen je Person
    - [ ] Formtief einzelner Spieler und Tank/Frontline beim Spieler der Map in die Kommentare
  - [ ] M2 Live-Bildschirm
  - [ ] M3 Nach dem Match
  - [ ] M4 Vor dem Match
  - [ ] M5 Sounds und Effekte
  - [ ] M6 Einbindung, Einstellungen, Feinschliff
- [x] IP-Strategie (Kapitel 1): eigenes Universum ohne Riot-Inhalte (02.01.2027)
- [x] Wappen R66 und TAI: Schrift als Pfade, im Spiel geprüft; die schnelle Prüfung meldet jedes SVG mit `<text>` (02.01.2027)
- [ ] Gold-Graph pro Spiel im Match-Bildschirm
- [ ] Formeln über Tooltips einsehbar
- [ ] Form und Chemistry zum Zeitpunkt eines Saisonspiels anzeigen
- [ ] Später: einfache 2D-Minimap
