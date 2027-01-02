# Plan: Match-Erlebnis (M0–M6)

Stand: 02.01.2027 · Entscheidungen in Abschnitt 7 · M0 fertig, M1 fertig (Namen der Sprecher offen), als Nächstes M2 · kommt vor GM3

Grundlage: GDD Kapitel 8 (Match-Simulation), 15 (Oberfläche), 11.6 (Historie) und Backlog 18.15. Vorbild für den Aufbau sind `docs/PLAN_UI.md` und `docs/PLAN_GM.md`.

**Ziel:** mitfiebern wie bei einer echten Übertragung. Ein Match hat einen Spannungsbogen: vorher wissen, worum es geht, live dabei sein, hinterher verstehen, warum es so kam.

**Grundregel (Entscheidung 01.01.2027):** Die Darstellung spielt ein vorher berechnetes Match ab und ändert nie das Ergebnis. Alle Prüfungen und Sollwerte bleiben gleich.

---

## 1. Ausgangslage im Code

### 1.1 Was die Simulation heute erzeugt

| Inhalt | Wird berechnet | Kommt beim Ergebnis an | Lücke für ein Live-Match |
| --- | --- | --- | --- |
| Kills im Laning (Minute 3–13) | Killer, Opfer, Assists, Lane, Minute | Killer, Opfer und Lane als fertiger Text | Assists fehlen im Verlauf |
| Scharmützel um Objectives (Minute 15–24) | Killer, Opfer, Assists | nur in K/D/A am Ende | erscheinen im Verlauf gar nicht |
| Teamfights (ab Minute 25) | jeder Kill mit Killer, Opfer, Assists | nur „gewinnt 3:1 und holt Titan“ | **wer wen tötet, geht verloren** |
| Wächter, Drachen | ein Wächter (15), zwei Drachen (17, 22), später Drachenmutter | Text, Drachenzahl | keine Objectives vor Minute 15 |
| Titan, Drachenmutter | ab Minute 25 bzw. 35, je Fight höchstens ein Objective | Text | – |
| Türme | zwei feste (20, 24), danach einer je Fight ohne Titan oder Drachenmutter | Text | Sieger holt im Schnitt nur 2,8 Türme, in jedem zehnten Spiel höchstens einen |
| Gold | Differenz je Ereignis, Endgold je Spieler | Differenz je Minute, Endgold je Spieler und Team | Teamgold im Verlauf fehlt; Kurve greift vor (siehe 1.3) |
| Comebacks und Throws | ja | nur als Textvorsilbe | keine auswertbare Markierung |
| Ort | nur die Lane bei Laning-Kills | im Text | fehlt sonst überall |
| Draft | Comp-Archetyp und Qualität (0–5) | ja | keine Champions, Kommentare können keine nennen |
| MVP, Noten, K/D/A, KDA | ja | ja | nach dem Match alles vorhanden |
| CS, Schaden, Vision | nein | nein | wird nicht erfunden, siehe Abschnitt 6 |

### 1.2 Was gespeichert wird

*Stand vor M0.*

- Jede Serie des laufenden Jahres steht mit allen Spielen im Spielstand: Textverlauf, Goldkurve, Noten, K/D/A, Draft, Jungle-Plan, Drachen, MVP.
- **Beim Jahreswechsel** werden Liga-Spiele gelöscht (nur die Zusammenfassung bleibt), auch die des eigenen Teams. Internationale Turniere bleiben dauerhaft vollständig.
- Nicht gespeichert werden der Seed der Serie und der Zustand der Spieler zum Zeitpunkt des Spiels.

### 1.3 Messung vom 01.01.2027

Vier Welten, je ein Jahr. Nur gemessen, nichts am Spiel geändert.

**Kann man ein Match aus Seed und Daten exakt neu abspielen?**

| Weg | Ergebnis |
| --- | --- |
| Nur Seed, mit dem Kaderstand am Jahresende | **0 von 199** Serien gleich (Werte, Form, Moral und Chemistry haben sich verändert) |
| Seed plus Schnappschuss beider Teams vor der Serie, über JSON gespeichert und geladen | **199 von 199** Serien exakt gleich |
| Wie oben, dabei jeden Kill mit Killer, Opfer und Assists mitschreiben | **199 von 199** exakt gleich, Mitschreiben ändert also nichts |

Geprüft wurden eigene Serien von vier Teams aus vier Ligen, einschließlich Playoffs und internationaler Turniere.

**Was kostet das im Spielstand?** Ein Jahr sind rund 1.040 Serien und 2.800 Spiele, der Spielstand hat am Jahresende 1,85 MB (gepackt).

| Weg | Größe | Zusätzlich im Jahr | Hält ein Balancing-Update aus? |
| --- | --- | --- | --- |
| A: Schnappschuss + Seed, Match neu berechnen | rund 745 Byte je Serie | rund +0,8 MB (+40 %) | **Nein.** Jede geänderte Formel, jeder Trait-Wert ergibt ein anderes Match |
| B: Ereignisse als Codes speichern, Textverlauf dafür weglassen | rund 150 statt 90 Byte je Spiel | rund +0,2 MB (+10 %) | **Ja** |

**Empfehlung: Weg B.** Er ist kleiner und sicherer. Weil das Match dann komplett im Spielstand liegt, braucht es keine Neuberechnung, auch nicht für Spiele anderer Teams. Die Zahlen für B sind eine Schätzung mit einem Probeformat; M0 misst sie am echten Format nach.

**Wie viel Drama steckt schon drin?** (Seed 1, 2.800 Spiele)

| Wert | Mittel | üblicher Bereich (10–90 %) |
| --- | --- | --- |
| Spieldauer | 34 Minuten | 31–37 |
| Kills (beide Teams) | 29 | 21–38 |
| Teamfights | 4,3 | 3–6 |
| Führungswechsel beim Gold | 2,3 | 0–5 |
| Längste Pause ohne Ereignis | 4,7 Minuten | 3–7 (höchstens 14) |
| Sieger lag irgendwann 5.000 Gold oder mehr hinten | 16–18 % der Spiele (alle vier Welten) | – |
| Throw | etwa jedes 30. Spiel | – |

Das reicht für Spannung. Es fehlt nur die Erzählung.

**Vier Stolperstellen, die der Plan löst:**

1. **Die Goldkurve verrät das Ergebnis.** Das Gold eines Fights steht in 86 % der Fälle schon mindestens eine Minute vor dem Fight in der Kurve, weil die Simulation die Lücke seit dem letzten Ereignis mit dem neuen Wert auffüllt. Live muss das Gold genau beim Ereignis springen.
2. **Zu wenige Türme.** Eine Base kann fallen, ohne dass vorher Türme gefallen sind.
3. **Doppelte Tode.** In einem Teamfight kann derselbe Spieler rechnerisch zweimal sterben, im Laning zweimal in derselben Minute. **Behoben 02.01.2027** in der Simulation (GDD 17.29).
4. **„Comeback-Fight“ ist zu häufig** (1,9 je Spiel), weil schon 1 Gold Rückstand zählt. Für Highlights braucht es eine Schwelle.

### 1.4 Was es in der Oberfläche schon gibt

Match-Seite mit Goldgraph, Verlauf und Notentabelle (`match_page.gd`), Vor-Spiel-Bildschirm mit Aufstellungen und Warnungen (`prematch_page.gd`), Links auf Matches aus Kalender, Liga- und Turnierseiten, Werte-Balken, Wappen und Teamfarben. Ton gibt es im Spiel noch keinen.

---

## 2. Leitlinien

1. **Erst rechnen, dann zeigen.** Simulation → Ereignisse → Ablaufplan → Bildschirm. Der Bildschirm würfelt nichts, was das Match betrifft.
2. **Gleiches Match, gleiche Übertragung.** Kommentare, Orte und Sekunden kommen aus einem eigenen Zufallsgenerator mit dem Seed des Spiels. Den Zufall der Simulation fasst die Darstellung nicht an.
3. **Nichts erfinden, was wie ein Fakt aussieht.** Kommentare dürfen ausschmücken („Beide Teams tasten sich ab“), aber keine Kills, Objectives oder Zahlen nennen, die es nicht gab.
4. **Keine Spoiler.** Solange ein eigenes Match läuft, verrät nichts das Ergebnis: keine Meldung, keine Tabelle, keine Nachricht, keine Restzeit-Anzeige, kein Hinweis auf die Zahl der Maps.
5. **Jederzeit überspringbar.** „Zum Ende“ steht immer bereit. Wer nur Ergebnisse will, klickt nicht mehr als heute.
6. **Alles ist Daten.** Texte, Kartenbereiche, Sounds und Tempo stehen in CSV.

---

## 3. Aufbau

### 3.1 Ereignisse (Simulation, `MatchEvent`)

Jedes Ereignis bekommt feste Felder statt nur Text:

| Feld | Inhalt |
| --- | --- |
| Minute, Reihenfolge | wie heute, dazu die Nummer innerhalb der Minute |
| Art | Draft, Plan, Kill, Objective, Turm, Teamfight, Phase, Ende |
| Seite | A, B oder beide |
| Beteiligte | Killer, Opfer, Assists (als Rolle) |
| Objective | Wächter, Drache, Titan, Drachenmutter, Turm |
| **Ort** | Kartenbereich (siehe 3.2) |
| Gold | Differenz nach dem Ereignis, Gold beider Teams |
| Gehört zu | Nummer des Teamfights oder Scharmützels |
| Marken | First Blood, Gank, Throw, Comeback (mit Rückstand in Gold), Führungswechsel |

Die Simulation schreibt nur mit, was sie ohnehin auswürfelt. Der heutige Textverlauf entsteht aus diesen Feldern und sieht gleich aus.

### 3.2 Orte (Vorbereitung für die spätere Karte)

Kartenbereiche in `data/default/map_areas.csv`: Top-, Mid- und Bot-Lane, Jungle je Seite oben und unten, Fluss oben und unten, Titan-Grube, Drachen-Grube, Basis blau und rot, dazu bei Lanes die Hälfte (blau, Mitte, rot). Spalten: id, Name, Text für Kommentare („in der Toplane“), Position x/y (0–1) für die spätere Karte.

- **Aus der Simulation:** Lane bei Laning-Kills, Wächter und Titan oben, Drache und Drachenmutter unten, Base in der Basis.
- **Abgeleitet** (fest je Spiel, Leitlinie 2): Lane eines Turms, genaue Stelle eines Kills oder Fights.

### 3.3 Ablaufplan (`MatchShow`, ohne Szenen, prüfbar)

Macht aus den Ereignissen eine Übertragung: eine Liste aus Zeitpunkt, Spielminute, Kommentar, Stand der Anzeigetafel, Effekt und Sound.

- **Tempo nach Spannung:** ruhige Minuten laufen schnell durch, vor Titan und Teamfights wird es langsamer, ein großer Fight bekommt 15–20 Sekunden.
- **Teamfights werden erzählt:** Aufbau → erster Kill → weitere Kills einzeln → Mehrfachkills (Double bis Penta), Ace → Objective → Goldstand. Bisher war das eine Zeile.
- **Gold springt erst beim Ereignis** (löst Stolperstelle 1). Die Kurve nach dem Match nutzt denselben Verlauf.
- **Türme aus dem Base-Druck** (löst 2): In der Simulation zählt ein Fight +1, mit Titan +2, mit Drachenmutter +3 Druck, bei 4 fällt die Base. Die Anzeige macht daraus gefallene Gebäude. Nur Darstellung, ohne zusätzliches Gold (F8).
- **Doppelte Tode** (löst 3) gibt es in einem Kampf nicht mehr. Fällt jemand in zwei Kämpfen kurz nacheinander, wird das höchstens einmal je Map erwähnt. Ace heißt nur, wenn wirklich fünf verschiedene Spieler gefallen sind.
- **Highlights** (löst 4): First Blood, Mehrfachkills ab Triple, Titan, Drachenmutter, Fights ab 4 Kills, Führungswechsel nach Minute 20, Comeback ab 3.000 Gold Rückstand, Throw, Base.

### 3.4 Kommentare (`data/default/commentary.csv`)

| Spalte | Beispiel |
| --- | --- |
| anlass | `kill_lane`, `gank`, `titan`, `throw`, `ruhe`, `map_start` (Liste in `Commentary.OCCASIONS`) |
| bedingung | `playoffs`, `rueckstand>=6000`, `serie=1:0`, `minute>=35`; mehrere mit `;` (Liste in `Commentary.CONDITIONS`) |
| sprecher | Kommentator oder Experte (F4), oder eine Person aus `casters.csv` |
| gewicht | wie oft die Zeile vorkommt |
| text | „{killer} erwischt {opfer} {ort}! First Blood für {team}!“ |

- Passende Zeile mit den meisten erfüllten Bedingungen bevorzugt; dieselbe Zeile kommt in einer Serie nicht zweimal, solange es andere gibt.
- Geplant waren rund 300 Zeilen für etwa 30 Anlässe, es sind 534 für 39 (Abschnitt 8, M1). Grund: Ein Topteam spielt rund 170–200 Maps im Jahr, Wiederholungen fallen schnell auf.
- **Kontext aus der Welt** macht es persönlich: Siegesserie, letztes Duell, Formtief, Matchball, Rivalen in der Tabelle, Traits wie Clutch Player, Rookie.
- Sätze ohne Pronomen und ohne Artikel vor Teamnamen, damit sie für alle Spielerinnen, Spieler und Teams stimmen.

### 3.5 Ablauf im Spiel

„Spielen“ rechnet wie heute bis zum nächsten Halt weiter. Die Welt ist dann schon weiter, als der Spieler weiß. Deshalb liegt die Übertragung als eigener Vollbild-Bildschirm über dem Spielrahmen, und Ergebnis-Meldung, Posteingang und Tabelle werden erst nach dem Match sichtbar. Danach geht es zur Nachbetrachtung und weiter zum nächsten Halt. An Simulation und Spielstand ändert der Ablauf nichts.

**Folge:** Alle Maps einer Serie stehen vor Map 1 fest. Eingriffe zwischen den Maps (Auswechslung, Taktik) gehen damit nicht. Sollen sie später kommen, muss die Simulation zwischen Maps anhalten können, ähnlich wie heute vor einer Serie (F10).

---

## 4. Bildschirme

### 4.1 Vor dem Match („Tale of the Tape“)

Ausbau des Vor-Spiel-Bildschirms; die Aufstellung bleibt dort änderbar.

- **Rolle gegen Rolle:** pro Rolle beide Spieler mit Flagge, OVR, Form und Traits. Aufgeklappt gegenüberliegende Balken, die von der Mitte nach außen wachsen: fünf Leistungswerte, dann Saison-Stats (KDA, Ø Note, Kill-Beteiligung, Gold pro Minute, MVPs). Der bessere Wert ist hervorgehoben. Zu Splitbeginn gelten die Zahlen des vorigen Splits, mit Hinweis.
- **Team-Vergleich:** OVR, Chemistry, Coach-Werte, Moral in Worten, Formkurve der letzten fünf Serien, Tabellenplatz, Saisonbilanz.
- **Direkte Duelle:** Serien des laufenden Jahres und internationale Turniere. Ältere Liga-Duelle sind nicht gespeichert (Frage F9).
- **Siegchance:** rund 200-mal mit Kopien beider Teams durchgespielt, mit anderen Seeds als das echte Match. Ein Spiel dauert rund 1,3 ms, ein Bo3 braucht also unter einer Sekunde im Hintergrund. Sie berücksichtigt Form, Chemistry und Traits und ändert sich mit der Aufstellung.
- **Schlüsselduell:** die Rolle mit dem engsten oder dem größten Unterschied, ein Satz dazu.
- Verdeckte Werte (Potential, Charisma) bleiben verdeckt.
- Knöpfe: **Live ansehen**, **Nur Ergebnis**, darunter „Rest der Woche ohne Halt“.

### 4.2 Live-Match

```text
┌──────────────────────────────────────────────────────────────────┐
│ [Wappen] DTS   Map 2 · 1:0   ⏱ 27:14   Best of 3   HPT [Wappen] │
│  Kills 12 · Türme 3 · Drachen 1 · 48,2k   45,1k · 1 · 1 · 9      │
├──────────────┬────────────────────────────────┬──────────────────┤
│ TOP  3/1/4   │ 27:02 Beide Teams am Titan …    │   TOP  1/3/2    │
│ JGL  2/2/7   │ 27:09 Crest erwischt Hotkey!    │   JGL  2/2/5    │
│ MID  4/1/3   │ 27:14 TITAN für DTS!            │   MID  3/2/2    │
│ ADC  3/2/5   │                                 │   ADC  3/3/3    │
│ SUP  0/3/9   │ (große Momente größer, Farbe)   │   SUP  0/2/6    │
├──────────────┴────────────────────────────────┴──────────────────┤
│ Goldgraph, wächst mit der Zeit                                    │
├──────────────────────────────────────────────────────────────────┤
│ ⏸  1x  2x  4x  Highlights  Zum Ende                        🔊    │
└──────────────────────────────────────────────────────────────────┘
```

- K/D/A und Anzeigetafel laufen live mit. Noten erscheinen erst nach dem Match.
- Der Goldgraph zeigt nur die bisherige Zeit; die Achse reicht fest bis 30 Minuten und wächst dann mit, damit sie die Spieldauer nicht verrät.
- Tastatur: Leertaste = Pause, 1/2/4 = Tempo, Ende = zum Ende.
- **Effekte** (unter 1 Sekunde): Aufleuchten in Teamfarbe, Einblendung „TITAN“, „PENTAKILL“, leichtes Zittern der Anzeigetafel. Schalter „Effekte reduzieren“.
- **Zwischen den Maps:** Serienstand, bester Spieler der Map, Goldkurve klein, ein Kommentar („Matchball DTS“), dann „Nächste Map“.

### 4.3 Nach dem Match

- **MVP** groß mit Statistik und Begründung in einem Satz. Bei Bo3 und Bo5 zusätzlich **MVP der Serie** (beste Durchschnittsnote im Siegerteam, neu, nur Anzeige).
- **Noten** aller zehn Spieler. Die Noten gibt es schon (0–100); geteilt durch 10 ergeben sie fast genau die FM-Skala: Sieger im Schnitt rund 7,7, Verlierer rund 6,5 (Frage F5).
- **Endstatistik** je Map und Serie: K/D/A, KDA, Kill-Beteiligung, Gold, Türme, Drachen, Titan, Dauer.
- **Kompletter Goldgraph** mit Markierungen; Klick auf eine Markierung springt zur Stelle im Verlauf.
- **Schlüsselmoment:** das Ereignis mit dem größten Umschwung, in Worten.
- Die heutige Match-Seite wird dafür ausgebaut und bleibt über Kalender und Ergebnisse erreichbar.

### 4.4 Matches anderer Teams

Auf jeder Match-Seite gibt es „Live ansehen“, also auch aus Kalender, Liga- und Turnierseiten. Möglich für alle Spiele des laufenden Jahres und alle internationalen Turniere ab dem neuen Speicherformat. Spiele aus älteren Spielständen zeigen weiter den Textverlauf, weil die Kills der Teamfights dort fehlen.

### 4.5 Einstellungen

| Einstellung | Werte | Standard (Vorschlag) |
| --- | --- | --- |
| Match-Darstellung | Live / Highlights / Nur Ergebnis | Live |
| Geschwindigkeit | 1x / 2x / 4x | 1x |
| Sound | an / aus, dazu Lautstärke für Publikum und Effekte | an, 60 % |
| Effekte reduzieren | an / aus | aus |

Alle vier ändern nur die Darstellung. Sie stehen deshalb in `user://ui.cfg` wie die UI-Skalierung, nicht im Spielstand. Die Match-Darstellung bestimmt, welcher Knopf im Vor-Spiel-Bildschirm vorausgewählt ist.

---

## 5. Sounds

**Regel:** nur CC0. Jede Datei steht in `assets/sounds/LIZENZEN.csv` mit Dateiname, Titel, Urheber, Quelle (URL), Lizenz und Abrufdatum. Eine Prüfung meldet Sounds ohne Eintrag. Keine Sounds aus League of Legends und keine nachgemachten Ansager-Stimmen.

| Sound | Wann | Varianten |
| --- | --- | --- |
| Hallen-Grundrauschen (Schleife) | das ganze Match, leiser im Hintergrund | 1 |
| Raunen | vor Titan, Drachenmutter und Teamfights | 2 |
| Jubel klein | Kill, Turm, Drache | 3 |
| Jubel groß | Titan, Ace, Comeback, Pentakill | 3 |
| Aufstöhnen | Throw, verlorener Titan | 2 |
| Schlussjubel | Base, Seriensieg | 2 |
| Schwertklirren, Einschläge | Kills und Teamfights | 5 |
| Magie, Explosion | Teamfights, Base | 4 |
| Tiefer Schlag | Titan und Drachenmutter | 2 |
| Kurze Fanfare | Matchbeginn, MVP | 2 |
| Klick, Umschalten | Bedienung im Live-Bildschirm | 2 |

Zusammen rund 28 kurze Dateien (OGG), Ziel unter 10 MB.

**Kandidaten.** Die Lizenzangaben stammen aus einer Websuche, nicht aus den heruntergeladenen Dateien. Vor dem Einbau wird jede Lizenzseite einzeln geprüft:

| Quelle | Wofür | Lizenz laut Suche |
| --- | --- | --- |
| [Kenney Interface Sounds](https://kenney.nl/assets/interface-sounds), [UI Audio](https://kenney.nl/assets/ui-audio) | Bedienung | CC0 |
| [Kenney Music Jingles](https://kenney.nl/assets/music-jingles) | Fanfaren | CC0 |
| [Crowd Cheer, FoolBoyMedia](https://freesound.org/s/397434) | Jubel groß | CC0 |
| [Sportpublikum, FlatHill](https://freesound.org/people/FlatHill/sounds/324756/) | Grundrauschen, Aufstöhnen (rund 5 Minuten, zum Schneiden) | CC0 |
| [Kleine Menge, freesound 324892](https://freesound.org/s/324892) | Jubel klein | CC0 |
| [20 Sword Sound Effects, StarNinjas](https://opengameart.org/content/20-sword-sound-effects-attacks-and-clashes) | Schwertklirren | CC0 |
| [RPG Sound Pack, artisticdude](https://opengameart.org/content/rpg-sound-pack) | Schwerter, Zauber | CC0 |

Nicht geeignet trotz passendem Namen: „Spell Sounds Starter Pack“ (CC-BY-SA/GPL) und „8 Magic Attacks“ (CC-BY) auf OpenGameArt.

---

## 6. Später und bewusst nicht jetzt

- **Karte:** spielt dieselben Ereignisse mit Ort, Beteiligten und Zeitpunkt ab. Wegen der Felder in 3.1 und 3.2 ist dafür kein neues Speicherformat nötig. Laufwege zwischen Ereignissen müsste die Karte selbst ergänzen.
- **Keine Riot-Inhalte (F11):** Riots Fan-Regeln ([Legal Jibber Jabber](https://www.riotgames.com/en/legal), Abschnitt 3, abgerufen am 01.01.2027) untersagen Riots Inhalte in Spielen und Apps, auch in kostenlosen. Deshalb hat das Spiel ein eigenes Universum (GDD 1): eigene Karte mit drei Lanes, Wappen und Rollen-Symbolen, später eigene Champions. Das ist keine Rechtsberatung.
- **Champions, CS, Schaden:** erst, wenn die Simulation sie berechnet (GDD 18.6).
- **Mehr Objectives im frühen Spiel** (Drache ab Minute 5, Türme im Laning): würde das Laning lebendiger machen, ändert aber die Simulation und alle Sollwerte. Nach dem ersten Testen entscheiden.
- Eingriffe während der Serie, Sprachausgabe, Interviews, Zuschauerzahlen.

---

## 7. Entscheidungen (02.01.2027)

| Nr. | Frage | Entscheidung |
| --- | --- | --- |
| F1 | Dauer einer Map bei 1x | Rund 3–4 Minuten. Ein Bo3 mit drei Maps dauert etwa 9–12, ein volles Bo5 etwa 15–20 Minuten |
| F2 | Länge der Highlights | 60–90 Sekunden je Map |
| F3 | Kommentarzeilen je Map | 45–60, bei 1x also etwa alle 4–5 Sekunden eine |
| F4 | Wer kommentiert | Zwei: Kommentator und Experte, mit Namen und Persönlichkeit (`casters.csv`, Namen noch offen) |
| F5 | Noten | 1–10 mit einer Nachkommastelle, überall in der Oberfläche. Intern bleibt 0–100 |
| F6 | Eigene Spiele | „Live“ ist vorausgewählt, „Nur Ergebnis“ steht daneben |
| F7 | Siegchance | Zeigen, auf 5 % gerundet, mit Tooltip. Während des Matches keine laufende Siegchance |
| F8 | Türme | Aus dem Base-Druck abgeleitet, nur Anzeige (3.3) |
| F9 | Spiele behalten | Eigene Spiele und Liga-Finals bleiben dauerhaft gespeichert |
| F10 | Eingriffe zwischen den Maps | Später, jetzt nicht bauen |
| F11 | Karte | Eigene Karte nach dem Drei-Lane-Prinzip, später eigene Champions (entwirft der User extern). Keine Riot-Inhalte |
| F12 | Ton der Kommentare | Begeistert, aber sachlich verständlich. 20 Beispielzeilen gelesen und freigegeben (02.01.2027). Kommentator laut und emotional, Experte trocken und analytisch. Nichts über die Zukunft oder den Ausgang |
| F13 | Sounds | Claude legt eine geprüfte Liste vor, der User gibt sie frei und lädt Freesound-Dateien selbst |

Dazu: **eigenes Universum** mit eigenen Namen für Ligen, Turniere und Spielbegriffe (GDD 1). Ereignisse speichern nur Kennungen (`titan`, `drake`, `drake_mother`, `guardian`, `tower`, `base`), die Anzeigenamen stehen in `data/default/begriffe.csv`.

---

## 8. Phasen

### M0 Ereignisse (ohne sichtbare Neuerung) – fertig 02.01.2027

Ereignisse mit Beteiligten, Ort, Gold und Marken (3.1, 3.2), Seed je Spiel, neues Speicherformat 26, ältere Spielstände laden weiter. Eigene Spiele und Liga-Finals bleiben dauerhaft (F9). Größe und Rechenzeit nachmessen: Ziel höchstens +10 % Spielstand und +5 % Zeit je Welt-Jahr.

**Gebaut:** `MatchEvent` (`scripts/sim/match_event.gd`), Orte in `data/default/map_areas.csv`, Archiv `World.match_archive`. Messung (Seed 1, ein Jahr, eigenes Team BYN):

| | vorher | mit M0 |
| --- | --- | --- |
| Spielstand am Jahresende (2.800 Spiele) | 1.785 KB | 1.879 KB (+5 %) |
| Spielstand nach dem Jahreswechsel | 266 KB | 363 KB, davon rund 50 KB Archiv je Jahr |
| 37 Wochen rechnen | 3,3 s | 3,3 s |
| Ein Spiel | 0,77 ms | 0,80 ms |
| Erstes Speichern / Laden am Jahresende | 0,61 / 0,93 s | 0,68 / 0,71 s |

Dafür liegt jedes Spiel als kurzer Code im Spielstand. Der Textverlauf wird nicht mehr gespeichert, sondern aus den Ereignissen gebaut; Ableitbares (Gold einzelner Fight-Kills, Führungswechsel, genaue Stelle) entsteht beim Lesen.

**Für M1 wichtig:** Kills eines Fights stehen in der Reihenfolge der Simulation (erst alle des Siegers, dann die des Verlierers). Der Ablaufplan muss sie mischen. Ansehen kann man das Archiv noch nicht, das kommt mit M4 und M6.

### M1 Ablaufplan und Kommentare

`MatchShow` und `commentary.csv`. Als Zwischenergebnis lasse ich ein Beispiel-Match als Text ausgeben, damit du Tempo und Ton beurteilen kannst, bevor ein Bildschirm entsteht.

**Stand 02.01.2027: gebaut, Ton freigegeben. Offen sind nur die Namen der beiden Sprecher.**

- **Code:** `scripts/sim/match_show.gd` (Ablaufplan) und `scripts/sim/commentary.gd` (Zeilen laden, prüfen, auswählen). `MatchShow.for_series(series, MatchShow.context_for(world, series))` liefert die Übertragungen aller Maps.
- **Zum Lesen:** `docs/match/beispiel_bo3_eng.md`, `docs/match/beispiel_2zu0_klar.md` und `docs/match/sprecher_vorschlag.md`.
- **Sammlung:** 534 Zeilen für 39 Anlässe. Geplant waren rund 300; für ein Bo5 ohne Wiederholung reicht das nicht, weil dort z. B. bis zu 31 Lane-Kills, 28 Gegenschläge und 22 ruhige Momente im Laning eine eigene Zeile brauchen.
- **Keine Wiederholung in einer Serie:** Ist ein Anlass verbraucht, hilft ein verwandter. Sonst entfällt der Moment, ein Kill steht dann nur auf der Anzeigetafel (unter 0,1 je Map im Bo5).
- **Keine Zukunft:** Zeilen kennen nur, was bisher geschah. Eine Liste verbotener Wendungen (`Commentary.FORBIDDEN`) wird geprüft; „das war es“ geht erst, wenn die Base gefallen ist. Die Liste findet nur bekannte Wendungen, neue Zeilen also trotzdem gegenlesen.
- **Ganks** nennen immer den Jungler: als Killer (`gank`) oder als Vorbereiter (`gank_hilfe`). Roamende Mid-Laner und Supports gibt es in der Simulation nur als Wert, nicht als Kill, deshalb kommen sie nicht vor.
- **Hintergrundwissen** (`hintergrund`): letztes Duell, Bilanz und Spitzenreiter, Spitzenspiel, Sieges- und Pleitenserien, Duell der Stars, häufig Spieler der Map, Rookie (bis 19), Routinier (ab 29), Traits, bester Spieler der vorigen Map. Jeder Fakt einmal je Serie, nur mit dem Stand vor der Serie.
- **Spieler der Map** nach Art der Leistung: ohne Tod, viele Kills (ab 6), Teamplayer (ab 8 Assists und dreimal so viele wie Kills), sonst rundum. Tank und Frontline später.
- **Spieluhr:** Sekunden sind gestreut und fest je Spiel. Die Simulation kennt weiter nur Minuten.
- **Volle Maps:** Hat eine Map zu viele Kämpfe für 60 Zeilen, werden die unwichtigsten in einem Satz erzählt.
- **Offen:** Formtief einzelner Spieler, Tank/Frontline beim Spieler der Map, eigene Wendungen je Person.
- **Alte Spiele** (Spielstände bis Format 25) haben keine Ereignisse und damit keine Übertragung.

### M2 Live-Bildschirm

Anzeigetafel, Ticker, wachsender Goldgraph, Tempo, Highlights, Zum Ende, Serienstand zwischen Maps. Start über „Live ansehen“, ohne Spoiler (3.5). **Ab hier kannst du testen;** danach Tempo nachstellen, bevor es weitergeht.

### M3 Nach dem Match

Nachbetrachtung mit MVP, Noten, Endstatistik, Schlüsselmoment; Match-Seite ausbauen.

### M4 Vor dem Match

Tale of the Tape, Team-Vergleich, direkte Duelle, Siegchance.

### M5 Atmosphäre

Sounds mit Lizenzliste, Effekte in Teamfarben, Lautstärke, „Effekte reduzieren“.

### M6 Einbindung und Feinschliff

Alle Einstellungen (4.5), „Live ansehen“ für Matches anderer Teams überall, Tooltips und Lexikon-Einträge, Kommentare auffüllen. Danach geht es mit GM3 weiter.

---

## 9. Prüfungen

- Alle bisherigen Sollwerte unverändert (`python tools/checks/run_godot.py quick` / `full`), in jeder Phase.
- **Ereignisse stimmen mit dem Ergebnis überein:** Kills, Tode und Assists je Spieler, Drachen, Goldstand und Sieger aus den Ereignissen gezählt = Endstatistik, für alle Spiele eines Jahres.
- **Nachspielen:** Schnappschuss + Seed ergibt dasselbe Match (die Messung aus 1.3 als feste Prüfung).
- **Ablaufplan:** gleiches Match = gleiche Übertragung; letzter Stand der Anzeigetafel = Ergebnis; keine Zeile vor ihrem Ereignis, Gold nie früher als das Ereignis; Dauer im Zielbereich.
- **Kommentare:** jeder Anlass hat mindestens eine Zeile ohne Bedingung, alle Platzhalter sind bekannt.
- **Spielstand:** Speichern und Laden ergibt dieselben Ereignisse; alte Spielstände laden.
- **Ansehen ändert nichts:** Welt vor und nach dem Ansehen identisch, auch nach Siegchance und „Zum Ende“.
- **Lizenzen:** jede Sounddatei steht in `LIZENZEN.csv`.
