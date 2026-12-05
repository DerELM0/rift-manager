# Rift Manager – Game Design Document

Stand: 20.11.2026

> Diese Datei (`docs/GDD.md` im Repo) ist die Hauptversion des GDD. Design-Änderungen werden hier eingetragen. Das frühere Claude-Doc ist nur noch Archiv.

## Vision & Rahmen

Rift Manager (Arbeitstitel) ist ein LoL-Esport-Managementspiel mit zwei Modi: General Manager und Spieler-Karriere. Der Kern ist, wirklich unterschiedliche Teams zu bauen: aus Spielerwerten, Traits, Champion Pools, Coaches und Chemistry.

**Ziel:** Ein kostenloses Fanprojekt. Es soll so etwas überhaupt geben. Verkauf ist vorerst kein Ziel.

**IP-Strategie:**

1. Phase 1 als nicht-kommerzielles LoL-Fanprojekt nach Riots "Legal Jibber Jabber". Keine Riot-API, weil Riots API-Regeln Spiele mit Riot-IP ausschließen.
2. Standarddatenbank mit fiktiven Teams, Spielern und Coaches. Reale Namen, Teams und Werte kommen nur per CSV-Import vom Nutzer.
3. Später optional ein eigenes MOBA-Universum mit eigenen Champions. Die Systeme bleiben gleich, nur die Daten werden getauscht.

**Design-Säulen:**

- **Teams fühlen sich verschieden an.** Zwei Teams mit gleichem Overall spielen anders, weil Traits, Pools und Chemistry anders sind.
- **Jedes Match erzählt eine Geschichte.** Gold-Graph, Event-Log und Spielerbewertungen statt nur Sieg oder Niederlage.
- **Durchschaubar, aber nicht trivial.** Formeln sind über Tooltips einsehbar. Varianz kommt aus Mental und Form, nicht aus purem Zufall.
- **Alles ist Daten.** Werte, Traits, Champions und Ligen liegen in CSV-Dateien. Nichts ist fest im Code.

**Plattform:** Zuerst ein Web-Prototyp nur für die Simulation, dann Godot 4. Der Simulationskern bleibt reine Logik ohne UI, mit festem Zufalls-Seed, damit Ergebnisse reproduzierbar und portierbar sind.

**Skala:** Alle Werte laufen von 0 bis 100. 50 ist ein solider Profi in einer Regionalliga, 75 ist Top-Liga-Stammspieler, 90+ ist Weltklasse.

## Spielmodi

Beide Modi laufen in derselben Welt, mit derselben Simulation und demselben Wochentakt. Sie unterscheiden sich nur darin, was der Spieler steuert.

|  | GM-Modus | Career-Modus |
| --- | --- | --- |
| Du bist | General Manager eines Teams | Ein einzelner Profi |
| Du steuerst | Kader, Verträge, Coach, Trainingsplan, optional Draft | Trainingsfokus, Champion Pool, Interviews, Vertragsangebote, Wechselwünsche |
| Start | Team wählen, Budget und Erwartung vom Vorstand | Eigenen Spieler erstellen: Rolle, Name, 17 Jahre, OVR 45–55, Start als Free Agent in der SoloQ oder in einem Tier-3-Team |
| Ziel | Titel, Dynastie, Budget halten | Stammplatz, Top-Liga, Worlds, Hall of Fame |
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

## Spielerwerte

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

> **Prototyp-Stand:** Spieler-Reputation und Professionalität gibt es seit 27.11.2026 als Werte (Schritt V1), beide noch ohne Wirkung auf den Sport; Reputation entwickelt sich seit Schritt V2 jährlich (siehe Markt und Geld) und wirkt auf Marktwert und Sponsoren, Professionalität ist im Spielerprofil vorerst als Debug-Info sichtbar. Coach-Reputation fehlt. Charisma und Potential sind exakte Werte ohne Scouting-Spanne. Ein Gesundheitswert mit Verletzungen ist optional für später.

### Overall pro Rolle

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

> **Prototyp-Stand:** Keine Rollenvertrautheit. Jeder Spieler hat genau eine Rolle und spielt nur diese.

### Champion Pool

Jeder Spieler hat pro Champion eine Mastery von 0 bis 100. Erst der Pool macht Draft und Meta-Wechsel spannend. In einem Match gilt für alle Leistungswerte:

```latex
s_{Champ} = s \cdot \left(0{,}85 + 0{,}15 \cdot \frac{Mastery}{100}\right)
```

Auf einem unbekannten Champion verliert ein Spieler also bis zu 15 %.

- **Pool-Tiefe** ist die Zahl der Champions mit Mastery ≥ 70. Unter 3 macht den Spieler im Draft angreifbar.
- **Meta-Tier** pro Patch: S +8, A +4, B 0, C −4, D −8 auf den PickWert im Draft. Im Spiel wirkt die Hälfte davon (MetaMod, +4 bis −4) auf die effektiven Werte des Spielers. Ein neuer Patch erscheint einmal pro Monat.
- **Lernen und Verfall:** Gespielte Champions steigen um 1–3 pro Woche. Ungespielte verlieren 0,5 pro Woche bis zu einem Boden von 50.

> **Prototyp-Stand:** Kein Champion Pool und keine Meta-Patches. Alle Spieler spielen mit einer festen Mastery von 85 (ChampMod 0,9775), MetaMod ist 0.

### Charisma

Charisma ist kein Leistungswert. Es entscheidet, wie schnell ein Team zusammenwächst (Teamwerte), wer Shotcaller sein kann (Traits) und wie Interviews und Sponsoren laufen. Ein charismatischer Spieler mit OVR 72 kann für ein junges Team mehr wert sein als ein stiller mit OVR 76.

### Sprache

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

> **Prototyp-Stand:** Gelernt wird nur Englisch: Ist die Teamsprache Englisch, steigt der Englischwert um 1,5 pro Woche (≤ 21: 2,5, Sprachtalent doppelt). Bei einer anderen fremden Teamsprache bleibt K dauerhaft bei 10.

## Traits

Jeder Spieler hat 1 bis 5 Traits. Rookies starten mit 1–2, ein etablierter Profi hat 3, und 5 Traits haben nur Elite-Spieler. Traits verändern Werte nur in bestimmten Situationen und machen so aus Zahlen einen Charakter. Negative Traits sind gewollt: Ein Hot-Headed-Superstar ist eine Managemententscheidung.

| Trait | Art | Effekt | Bedingung |
| --- | --- | --- | --- |
| Shotcaller | positiv | Team-Macro + 4 × CHA/100 | Nur der beste Shotcaller im Team zählt. Zwei Shotcaller: Chemistry −1 pro Woche |
| Clutch Player | positiv | +5 MEC, Mental-Schwankung halbiert | Playoffs, Finals, entscheidendes Spiel einer Serie |
| Mentor | positiv | Spieler ≤ 21 im Team trainieren 15 % schneller | Alter ≥ 24 |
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

### Traits als Daten: Bausteine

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

Bedingungen: `kontext=druck` (Playoffs und Entscheidungsspiel einer Serie), `kontext=playoffs` (nur Playoffs), `kontext=international` (internationales Turnier) oder `kontext=gold_vorne` (eigenes Team liegt in Gold vorn); mehrere Kontexte mit `/`, dann reicht einer. `rolle=MID/SUP` (mehrere Rollen mit `/`), `ab_minute=30`. Zahlen mit Punkt als Dezimaltrenner.

**Auslegung einzelner Traits (27.11.2026):** „Niederlage“ heißt verlorene Serie (Tilt-Proof, Perfektionist). Weak-Side-Spezialist bekommt ohne Fokus des eigenen Junglers die volle Fokus-Hilfe (0,10 × J statt 0,025 × J). Roamer hilft auf einer Nachbarlane: Mid auf der schwächeren von Top und Bot, Support nur auf Mid. Early-Game-Spezialist bekommt +4 auf alle fünf Werte bis Minute 14; im Laning wirken davon LAN, MEC, MAC (Jungler) und MEN (Tode in der Lane). Clutch Player und Choker wirken im Kontext druck, also auch im Entscheidungsspiel einer Serie der regulären Saison; Bühnentier nur in Playoffs und international.

**Neuen Trait anlegen:** Eine Zeile in traits.csv ergänzen und den Namen bei den Spielern in players.csv (Spalte traits) eintragen. Reichen die vorhandenen Bausteine nicht, braucht es einen neuen Baustein im Code (`scripts/sim/trait_rules.gd`). Beim Start prüft das Spiel alle Traits und meldet unbekannte Bausteine, fehlende oder falsche Parameter und Spieler mit unbekannten Traits als Warnung.

**Reihenfolge:** Effekte werden in der Reihenfolge der Zeilen angewendet. Weil Kommazahlen je nach Reihenfolge minimal anders gerundet werden, ändert ein Umsortieren die Ergebnisse bei gleichem Seed. Danach müssen die Prüfwerte in der Debug-Szene neu erzeugt werden.

> **Prototyp-Stand:** Seit dem Trait-Abgleich am 27.11.2026 wirken die Traits wie in den Tabellen oben, Art und Tooltips stammen aus diesem Dokument. Noch ohne Wirkung, weil die Mechanik fehlt: Invader „Kills und Tode in Phase 2 doppelt so häufig“ (Jungler sterben in der Laning-Phase nie), Risikoarm „−3 MEC bei Outplays“ (es gibt keine Outplays), der Kontext international (wirkt seit 27.11.2026 bei First Stand, MSI und Worlds) sowie alle Traits oder Teileffekte, die Burnout, Champions, Reputation, Interviews oder Alterung brauchen (Grinder-Burnout, Ironman, der Burnout-Teil von Langlebig, Champion Ocean, Meta-Chaser, Meta-Macher, One-Trick, Medienprofi). Die Tooltips sagen das jeweils dazu. Nur für einen Trait gebaut sind bisher die Bausteine roam, weak\_side, shotcaller, spaetstarter und niederlage\_form (Tilt-Proof, Perfektionist); fokus\_lane\_kills nutzt derzeit kein Trait. Langlebig wirkt seit 27.11.2026 auf die Alterung (Baustein alterung). Fan Favorite wirkt seit Schritt V2 auf Sponsoren (+5 %) und Reputationswachstum (+50 %) über die Bausteine sponsor und reputation.

## Coach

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

## Teamwerte

Das Team hat drei Werte: Form (kurzfristig), Chemistry (mittelfristig) und den Coach (langfristig). Form und Chemistry entstehen aus den Spielern und werden jede Woche neu berechnet.

### Form

Jeder Spieler hat eine Form zwischen 25 und 99. Saisonstart ist 71 (die Formmitte, sie entspricht der typischen Spielbewertung). Nach jedem Spiel zieht die Spielbewertung G (siehe Match-Simulation) die Form verstärkt mit:

```latex
Ziel = 71 + 1{,}8 \cdot (G - 71), \qquad Form_{neu} = \mathrm{clamp}\left(0{,}7 \cdot Form_{alt} + 0{,}3 \cdot Ziel,\ 25,\ 99\right)
```

Liegt das Ziel unter der aktuellen Form, mildert der Coach den Einbruch: Ziel = Form − (Form − Ziel) × (1 − 0,4 × MOT/100).

**Moral nach jeder Serie:** Der Sieger bekommt +2 Form, ab der dritten gewonnenen Serie in Folge +3. Der Verlierer bekommt −2, ab der dritten verlorenen Serie in Folge −3.

**Wochendrift:** Jede Woche schwankt die Form zufällig um N(0; 1,5), das sind kleine Krisen und Höhenflüge.

Die Team-Form ist der Durchschnitt der fünf Starter. Im Match gilt pro Spieler ein Bonus auf alle Leistungswerte:

```latex
FormMod = \mathrm{clamp}\left(\frac{Form - 71}{12},\ -4,\ +4\right)
```

So reagiert die Form deutlich auf Ergebnisse (zwischen den Teams einer Liga rund 30 Punkte Spanne), wirkt im Spiel aber nur mit einem Wertepunkt je 12 Formpunkte (Kalibrierung 15.11.2026).

### Chemistry

Chemistry wird pro Spielerpaar gespeichert. Fünf Spieler ergeben zehn Paare. Die Duos Jungle–Mid und ADC–Support zählen doppelt, weil sie im Spiel am meisten zusammen machen.

```latex
Chem_{Team} = \frac{\sum_{Paare} g_p \cdot Chem_p}{\sum_{Paare} g_p}, \quad g_p = 2 \text{ für Duos, sonst } 1
```

Neue Paare starten bei 20, Paare mit gemeinsamer Vergangenheit bei 40.

> **Prototyp-Stand:** Chemistry ist noch ein einziger Teamwert (Startwert pro Team aus teams.csv, Spalte `chem`). Paare werden nicht gespeichert, Duos nicht doppelt gewichtet, es gibt keine Startwerte 20/40 und keinen Scrim-Faktor S. Die Formeln unten beschreiben den kalibrierten Teamwert, so wie er im Code läuft. Ziel bleibt die Chemistry pro Spielerpaar.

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

Bei Chemistry 0 kommen also nur 80 % des Teamworks an, bei 50 sind es 100 %, bei 100 sind es 120 %. Ein Spieler ohne Teamsprache (K = 10) verliert zusätzlich 18 %.

## Konflikte

Konflikte sind einfache Ereignisse mit Typ, Schwere und Beteiligten. Sie verändern Chemistry, Form und Mental. Schwere Konflikte können dazu führen, dass ein Spieler auf die Bank muss oder das Team verlassen will.

### Typen

| Typ | Typischer Auslöser |
| --- | --- |
| Spielzeit | Spieler sitzt auf der Bank oder teilt sich die Rolle |
| Shotcalling | Zwei Spieler beanspruchen die Calls, oder Calls werden ignoriert |
| Öffentliche Kritik | Interview oder Stream mit Kritik an Mitspieler oder Coach |
| Disziplin | Verspätung, schwache Scrims, Burnout |
| Vertrag | Gehalt, Vertragsverlängerung, abgelehntes Wechselangebot |
| Persönlich | Privater Streit zwischen zwei Spielern, auch außerhalb des Spiels |

### Entstehung

Jede Woche hat jedes Spielerpaar eine Konfliktchance:

```latex
p_{Konflikt} = 0{,}01 \cdot M_{Traits} \cdot M_{Lage} \cdot \left(1{,}3 - 0{,}6 \cdot \frac{MAN}{100}\right)
```

- M\_Traits: Hot-Headed ×2, Arrogant ×1,5, Egoist ×1,5, Teamplayer ×0,5. Alle beteiligten Traits werden multipliziert.
- M\_Lage: Niederlagenserie ×(1 + Niederlagen/3), Burnout ≥ 70 ×2, Bankplatz ×1,5, laufender Vertragsstreit ×1,5.
- MAN ist das Man-Management des Coaches. Mit MAN 100 sinkt die Chance auf 70 %, mit MAN 0 steigt sie auf 130 %.

### Schwere und Folgen

| Schwere | Chance | Folgen | Dauer ohne Eingreifen |
| --- | --- | --- | --- |
| Leicht | 60 % | Chemistry des Paares −5 | 1–2 Wochen |
| Mittel | 30 % | Chemistry des Paares −10, Team-Chemistry −3, Form beider −5 | 2–4 Wochen |
| Schwer | 10 % | Chemistry des Paares −20, Form beider −10, MEN −5 solange offen. Spielen beide zusammen, sinkt ihr TEA\_eff um 10 %. Nach 2 Wochen ohne Lösung will einer der beiden wechseln | bleibt offen |

### Reaktionen

Der GM (oder im Career-Modus du als Beteiligter) reagiert mit einer von vier Optionen:

1. **Gespräch:** Lösungschance 30 % + MAN/2 % pro Woche. Kein Nachteil.
2. **Strafe:** Löst Disziplin-Konflikte sofort. Der bestrafte Spieler verliert 5 Form und mit 20 % Chance Chemistry zum Coach.
3. **Bank:** Einer der beiden setzt aus. Der Konflikt wirkt nicht mehr im Match, löst aber einen Spielzeit-Konflikt aus, wenn die Bank länger als 3 Wochen dauert.
4. **Ignorieren:** Der Konflikt läuft weiter. Leichte Konflikte verschwinden so oft von selbst, schwere werden schlimmer.

Will ein Spieler wechseln, sinkt seine Form um weitere 5 pro Woche, bis er verkauft wird oder ein Gespräch mit Erfolgsbedingung (MAN ≥ 60 oder hohe Chemistry mit dem Coach) ihn umstimmt.

## Match-Simulation

Ein Spiel läuft in vier Phasen. Jede Phase nutzt andere Werte und gibt einen Vorsprung an die nächste weiter. Mental und Form wirken in jeder Phase. Die Zielvorgabe: Bei 5 Punkten OVR-Unterschied gewinnt der Favorit etwa 65 % der Spiele.

Ablauf: Draft → Laning (0–14) → Midgame (14–25) → Teamfight-Schleife, bis ein Team 4 Nexus-Druck hat.

Draft, Laning und Midgame laufen je einmal. Danach wiederholen sich Teamfights, bis ein Team 4 Nexus-Druck erreicht.

In allen Formeln ist σ die logistische Funktion:

```latex
\sigma(x) = \frac{1}{1 + e^{-x}}
```

### Tagesform und effektive Werte

Vor jedem Spiel würfelt jeder Spieler eine Tagesform d. Wie stark sie schwankt, hängt an Mental:

```latex
d \sim \mathcal{N}(0,\ \sigma_d), \quad \sigma_d = 8 \cdot \left(1{,}5 - \frac{MEN}{100}\right)
```

MEN 100 ergibt eine Schwankung von 4, MEN 50 von 8, MEN 0 von 12. Hot-Headed multipliziert σ\_d mit 1,5, Clutch Player in Drucksituationen mit 0,5. Für jeden Leistungswert gilt dann im Spiel:

```latex
s_{eff} = s \cdot ChampMod + MetaMod + FormMod + d + Trait\text{-}Boni
```

Teamwork wird zusätzlich mit dem Chemistry-Faktor multipliziert (siehe Teamwerte).

### Phase 1: Draft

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

> **Prototyp-Stand:** Keine Picks und Bans. Per Zufall wird bestimmt, welches Team zuerst seinen Archetyp festlegt; es bekommt einen zufälligen Archetyp. Das andere Team wählt mit Chance p (DRA) den besten Counter, sonst ebenfalls einen zufälligen. Der Comp-Score ist round(Zufall × 3 + 2 × DRA/100), begrenzt auf 0 bis 5.

### Phase 2: Laning (Minute 0–14)

Jede Lane hat einen Laning-Wert. Bot ist ein Duo:

```latex
L = 0{,}6 \cdot LAN_{eff} + 0{,}4 \cdot MEC_{eff}, \qquad L_{Bot} = 0{,}6 \cdot L_{ADC} + 0{,}4 \cdot L_{Sup}
```

**Jungle-Plan:** Vor dem Spiel legt der Coach oder der Spieler fest, für welche Lane der Jungler spielt: Top, Mid, Bot oder Objectives. Die KI wählt nach Comp und Lane-Matchups, zum Beispiel die stärkste Carry-Lane oder die schwächste Lane zum Absichern.

Der Jungler hat den Wert J = 0,6 × MAC + 0,4 × MEC. Seine Jungle Proximity gibt einen Bonus P auf den Laning-Wert:

```latex
P_{Fokus} = 0{,}10 \cdot J, \qquad P_{andere} = \frac{P_{Fokus}}{4}
```

Ein Jungler mit J 80 gibt seiner Fokus-Lane also +8 L und den anderen Lanes je +2. Spielen beide Jungler für dieselbe Lane, heben sich die Boni größtenteils auf. Beim Plan Objectives gibt es keinen Lane-Bonus, dafür +0,05 × J auf Macro bei den ersten zwei Drachen und dem Herold.

Die Gold-Differenz nach 14 Minuten:

```latex
\Delta Gold_{14} = \sum_{Lanes} 60 \cdot \left((L_A + P_A) - (L_B + P_B)\right) + 50 \cdot (J_A - J_B) + Events
```

Events sind First Blood, Solo-Kills und Ganks. Pro Lane gibt es im Schnitt 1,5 Kill-Ereignisse. Wer sie gewinnt, entscheidet σ((L\_A − L\_B)/10). Ein Kill bringt 400 Gold (kalibriert). Kills in der Fokus-Lane des Junglers gehen zu 20 % an ihn. Traits verschieben den Anteil: Invader +8, Early-Game-Spezialist +5, Laner mit Teamplayer +5, Laner mit Lane Bully −8, Carry −5, Egoist −8 Prozentpunkte, insgesamt zwischen 5 und 45 %.

### Phase 3: Midgame (Minute 14–25)

Der Macro-Wert des Teams ist ein gewichteter Schnitt. Jungle zählt 1,5-fach, Support 1,25-fach, alle anderen einfach:

```latex
M = \frac{\sum g_r \cdot MAC_{eff,r}}{\sum g_r} + Shotcaller + \frac{TAC - 50}{10}
```

Um jedes Objective (Drachen, Herold, Türme) wird einzeln gewürfelt. Ein Gold-Vorsprung hilft, Macro hilft mehr:

```latex
P_A(Objective) = \sigma\!\left(\frac{M_A - M_B}{10} + \frac{\Delta Gold}{3000} + \frac{\Delta Comp(t)}{10}\right)
```

Goldwerte: Turm 550, Drache 300 plus Buff-Stack, Herold 600.

### Phase 4: Teamfights (ab Minute 25)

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
- **Nexus-Druck:** Jeder gewonnene Fight gibt +1 Druck, mit Baron +2, mit Elder +3. Jeder gewonnene Fight senkt den gegnerischen Druck um 1. Bei 4 fällt der Nexus.
- **Zeitlimit:** Ab Minute 45 entscheidet der nächste Fight um den Elder Drake das Spiel.

### Spielbewertung und Ausgabe

Jeder Spieler bekommt eine Bewertung G von 0 bis 100. Sie setzt sich aus Ergebnis, Duell mit dem Gegenspieler derselben Rolle und KDA zusammen.

**KDA:** Kills, Tode und Assists entstehen aus den Events. Lane-Kills gehen an den Gewinner des Duells. In jedem Teamfight erzielt das Siegerteam im Schnitt 3,4 Kills (Poisson, mindestens 1, höchstens 5), das Verliererteam etwa ein Drittel davon (Poisson mit 3,4/3, höchstens 4). Wer den Kill macht, ist nach MEC\_eff² gewichtet. Die anderen Spieler des Teams bekommen mit der Chance TEA/100 einen Assist. Tode treffen eher Spieler mit niedrigem MEN.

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

### Kalibrierung

Die Konstanten (60, 50, 10, 15, 3000) sind Startwerte. Sie werden mit 10.000 simulierten Spielen eingestellt, bis diese Ziele stimmen:

| OVR-Differenz der Teams | Siegchance Favorit (Bo1) | Siegchance Favorit (Bo5) |
| --- | --- | --- |
| 0 | 50 % | 50 % |
| 3 | ca. 58 % | ca. 65 % |
| 5 | ca. 65 % | ca. 77 % |
| 10 | ca. 80 % | ca. 94 % |
| 15 | ca. 90 % | ca. 99 % |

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
| Teiler Fight-Stärke | 15 | 80 |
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

**Gold und Kills (15.11.2026):** Der Simulator führt jetzt Gold pro Spieler. Grundeinkommen pro Minute: Top 320, Jungle 290, Mid 340, ADC 360, Support 210, dazu 500 Startgold. Lane-Vorsprung geht als Farm an die Laner (Bot 70/30 auf ADC und Support), Kill-Gold zu 70 % an den Killer und zu 30 % an die Assists, Objectives und Teamfight-Gold zu gleichen Teilen ans Team. Vorher gab es nur 23 Kills pro Spiel, die LCK lag 2025 bei rund 30 ([gol.gg](https://gol.gg/tournament/tournament-stats/LCK%202025%20Rounds%203-5/)). Mit durchschnittlich 3,4 Kills des Siegers pro Teamfight, etwa einem Drittel davon für den Verlierer und Scharmützeln bei 60 % der Objectives sind es jetzt 30 Kills pro Spiel. Ein Team holt dabei etwa 2000 Gold pro Minute. Die typische KDA pro Rolle ist dadurch leicht gestiegen: Top und Mid 4,5, ADC 5, Support 5,5, Jungle 6.

## Entwicklung & Saisonstruktur

Junge Spieler wachsen schnell über Mechanics, Veteranen verlieren Mechanics und gewinnen Macro und Mental. So entsteht ein Kader-Kreislauf, der ohne feste Skripte funktioniert.

### Training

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

**Wochenplan des Teams:** Scrims (Chemistry ×1,3), Solo Queue (Fokus MEC/LAN), VOD-Review (Fokus MAC), Pause (Burnout sinkt, Chemistry ×0,5).

> **Prototyp-Stand:** Kein Wochenplan. Der Trainingsfokus ist pro Rolle fest: Top LAN, Jungle MAC, Mid und ADC MEC, Support TEA. Zusätzlich gilt B × (1 + (Form − 71)/60), gute Form trainiert also besser, und jeder Wert schwankt pro Woche um N(0; 0,9). Der Altersfaktor A ist im Code 1,3 / 1,0 / 0,6 bis 25 Jahre, 0,2 von 26 bis 28 und 0,1 ab 29. Burnout fehlt noch. Die Alterung läuft seit 27.11.2026 in der Offseason nach der Tabelle oben (siehe Offseason); der Trainingsfaktor A im Code ist dabei noch der alte.

**Burnout (0–100):** Einstellung, standardmäßig an. Steigt pro Woche ohne Pause um 3 bis 5. Ab 70 gibt es −5 auf Form und mehr Konflikte. Grinder steigt 50 % schneller. Ältere Spieler brennen schneller aus: +10 % Burnout-Zuwachs pro Lebensjahr über 27 (Ironman und Langlebig halbieren den Zuschlag).

### Jahresablauf (Stand 2026)

> **Prototyp-Stand (27.11.2026):** Ligen stehen als Daten in `data/default/leagues.csv` (Region, Tier, Teamzahl, Format je Split, Plätze bei First Stand, MSI und Worlds, Tier-1-Modell, Gastplätze). Die Einstellungen aus der Entscheidungstabelle (Tier-1-Modell, Formate, LPL mit 16 Teams, Burnout, Draft, Spielerinnen) liegen als `GameSettings` mit Standardwerten in `data/default/game_settings.tres`; außer bei der Erzeugung der Welt werden sie noch nicht ausgewertet. Formate, die es noch nicht gibt, stehen in leagues.csv als `geplant:…`.
>
> **Weltkalender (Teil 2):** `World` (`scripts/sim/world.gd`) spielt das Jahr mit den Phasen und Wochenzahlen aus der Tabelle unten (43 Wochen, Start 2026). Nur die sechs Tier-1-Ligen spielen, alle parallel und vorerst im Preset „Einheitlich“ (Split 1 `single1` Bo1, Split 2 und 3 `single3` Bo3, Top 6 in Bo5-Playoffs), unabhängig von leagues.csv und `GameSettings.formate`. Die LPL spielt mit allen 16 Teams der Datenbank. First Stand, MSI und Worlds werden gespielt (siehe Internationale Turniere), die Offseason ist leer. Eine Liga spielt pro Woche aufgerundet „offene Schritte / offene Wochen der Phase“ (Schritt = Spielwoche oder Playoff-Runde); reicht die Phase, ist sie vor Phasenende fertig und wartet (die LPL mit 16 Teams spielt in Split 1 in einigen Wochen zwei Schritte). Werte, Form und Chemistry tragen sich von Split zu Split und ins nächste Jahr weiter (ohne Alterung). Seeds: je Liga, Split und Jahr ein fester Unter-Seed aus dem Welt-Seed (FNV-1a über „Weltseed|Jahr|Liga|Split“). Pro Liga und Split werden Meister, Finalist, Tabelle und Auszeichnungen gespeichert; die vollständige Saison bleibt für das laufende und das letzte Jahr erhalten. Bildschirm: einfacher Tab „Welt“ mit Karten je Liga; Klick zeigt die Saison im Saison-Bildschirm (nur ansehen).

Ein Spieljahr folgt dem echten LoL-Esport-Kalender 2026: drei Splits pro Region, nach Split 1 First Stand, nach Split 2 MSI, nach Split 3 Worlds, danach die Offseason. Alle Ligen aller Stufen laufen parallel im selben Wochentakt. Jede Region spielt ihre Splits im eigenen Format. Die Formate liegen als Presets in den Daten.

| Phase | Zeitraum (ca.) | Wochen | Inhalt |
| --- | --- | --- | --- |
| Split 1 | Januar bis Anfang März | 8 | Regionale Cups (LCK Cup, LEC Versus, LCS Lock-In, CBLOL Cup …) |
| First Stand | März | 1 | 8 Teams: Sieger jeder Region, dazu LCK 2 und LPL 2 |
| Split 2 | Ende März bis Mitte Juni | 11 | Reguläre Saison und Playoffs, qualifiziert für MSI |
| MSI | Ende Juni bis Mitte Juli | 2 | 11 Teams |
| Split 3 | Juli bis September | 10 | Reguläre Saison und Playoffs, qualifiziert für Worlds |
| Worlds | Mitte Oktober bis Mitte November | 5 | 19 Teams |
| Offseason | Mitte November bis Dezember | 6 | Promotion-Turniere, Alterung, Verträge, Rücktritte, Rookies, Transferfenster |

Tier-2- und Tier-3-Ligen spielen in der Regel zwei Splits parallel zu Split 2 und 3. Ihre Auf- und Abstiegsspiele liegen in der Offseason.

#### Internationale Turniere

| Turnier | Teams | Format | Belohnung |
| --- | --- | --- | --- |
| First Stand | 8: je 1 aus LEC, LCS, CBLOL, LCP; je 2 aus LCK und LPL | Zwei Vierergruppen im Double Elimination (Bo5), dann K.-o. im Bo5 | Siegerregion: ihr Zweiter bei MSI direkt in die Bracket Stage |
| MSI | 11: je 2 aus LCK, LPL, LEC, LCS, LCP; 1 aus CBLOL | Play-In mit 4 Teams (Double Elimination, Bo5, 1 kommt weiter), Bracket Stage mit 8 Teams (Double Elimination, Bo5). Direkt in der Bracket Stage: alle Erstplatzierten und der Zweite der First-Stand-Siegerregion | Sieger fährt fest zu Worlds; die Region des Zweiten bekommt einen zusätzlichen Worlds-Platz |
| Worlds | 19: je 3 aus LCK, LPL, LEC, LCS, LCP; 2 aus CBLOL; MSI-Sieger; Zusatzplatz der MSI-Zweitregion | Play-In mit 4 Teams (CBLOL 2, LCS 3, LEC 3, LCP 3; Double Elimination, Bo5, 1 kommt weiter); Swiss Stage mit 16 Teams über 5 Runden (3 Siege weiter, 3 Niederlagen raus, Bo1 bis 2 Siege oder Niederlagen, dann Bo3, keine Duelle derselben Region); K.-o. mit 8 Teams im Bo5 | Weltmeister |

**Druck in Turnieren und K.-o.-Formaten:** Druck und Playoffs (Trait-Kontexte druck und playoffs) gelten in jeder Serie, deren Verlierer ausscheidet: K.-o.-Phase, Lower Bracket und Grand Final im Double Elimination, Swiss-Serien, in denen ein Team bei einer Niederlage vor dem Aus steht. Alle anderen Serien zählen wie die reguläre Saison (Druck nur im Entscheidungsspiel einer Serie). Der Kontext international gilt im ganzen internationalen Turnier. Dieselbe Regel gilt später für Ligaformate mit Double Elimination oder Swiss.

**Form, Chemistry und Training bei Turnieren:** Es gelten dieselben Regeln wie in der Liga: Form und Moral nach jeder Serie, Statistik je Spiel, nach jeder Turnierwoche einmal die Wochenentwicklung (Training, Formschwankung, Chemistry, Englisch) für die Teilnehmer. Nach dem Turnier spielen die Teams mit diesem Stand in ihrer Liga weiter.

> **Prototyp-Stand (27.11.2026):** Gebaut ist die Turnier-Engine aus Bausteinen (`scripts/sim/tournament*.gd`, `bracket_stage.gd`, `swiss_stage.gd`, `group_stage.gd`): Single Elimination mit Freilosen, Double Elimination mit Upper/Lower Bracket und Grand Final (ohne Bracket-Reset) oder im Gruppenmodus (Sieger Upper- und Lower-Finale kommen weiter), Swiss mit Paarung nach Bilanz und Regionsregel, Gruppenphase mit Auslosung (Lostöpfe nach Setzliste, Regionen möglichst getrennt) und mehrstufige Turniere. Formate stehen als Presets in `Tournament.PRESETS`. In der Welt laufen First Stand, MSI und Worlds in ihren Wochen (Teil 4a und 4b). Teams können erst in einer späteren Stufe einsteigen (z. B. direkt in die MSI-Bracket-Stage); deren Setzliste ist dann „Direkteinsteiger, dahinter die Weitergekommenen der vorigen Stufe“. Qualifikation vereinfacht, solange alle Ligen einheitlich spielen: Platz 1 = Meister, 2 = Finalist, 3 = der in der regulären Saison besser platzierte Halbfinal-Verlierer, dann die übrigen Halbfinal- und Viertelfinal-Verlierer und der Rest nach Tabelle. Setzlisten jeweils in der Reihenfolge von leagues.csv. Internationale Turniere bleiben vollständig gespeichert (seit Speicherformat Version 3; Version 4 ergänzt Vereinslose und Jahres-Chronik).
>
> - **First Stand:** Setzliste alle Ersten, dann die Zweiten.
> - **MSI:** Direkt in der Bracket Stage alle Ersten und der Zweite der First-Stand-Siegerregion; die übrigen Zweiten spielen das Play-In. Setzliste der Bracket Stage: die Ersten, dann der Bonus-Zweite, zuletzt der Play-In-Sieger (Paarungen 1-8, 4-5, 2-7, 3-6).
> - **MSI-Sonderfall (bestätigt 27.11.2026):** Hat die First-Stand-Siegerregion keinen zweiten MSI-Platz (z. B. CBLOL), geht der Bonus an die Region des First-Stand-Finalisten. Gibt es im Jahr kein First Stand (alter Spielstand), bekommt ihn die erste Liga in leagues.csv mit zwei MSI-Plätzen (LCK).
> - **Worlds:** Der MSI-Sieger ist fest dabei und steigt direkt in die Swiss Stage ein; in seiner Liga zählt er nicht mit, dort rückt der Nächste nach. Der Zusatzplatz geht an den Nächstplatzierten der Region des MSI-Finalisten und steigt ebenfalls direkt in die Swiss Stage ein. Ins Play-In geht je Liga der Platz aus dem Preset (CBLOL 2, LCS 3, LEC 3, LCP 3), gezählt ohne den MSI-Sieger. Eine Region kann so bis zu 5 Teams haben (MSI-Sieger und Zusatzplatz aus derselben Region); das ist gewollt (27.11.2026). Gibt es im Jahr kein MSI (alter Spielstand), entfallen MSI-Sieger und Zusatzplatz.
> - **Worlds Swiss Stage:** Setzliste MSI-Sieger, dann alle Ersten, Zweiten, Dritten in der Reihenfolge von leagues.csv, der Zusatzplatz, zuletzt der Play-In-Sieger. Runde 1 nach Lostöpfen: obere Hälfte gegen die gelost gemischte untere Hälfte, ohne Duell derselben Region. Danach Paarung nach Bilanz; die Regionsregel wird nur gelockert, wenn es innerhalb der Bilanzgruppe anders nicht geht (die Stufe der Lockerung wird je Runde gespeichert).
> - **Worlds K.-o.:** Die vier Besten aus der Swiss Stage (zuerst 3-0, dann 3-1) bekommen einen Gegner aus den vier anderen, möglichst nach Faltung (3-0 gegen 3-2), dann möglichst ohne Duell derselben Region; die Gegner werden reproduzierbar gelost. Die beiden 3-0-Teams stehen in verschiedenen Hälften.
> - **Gespeichert:** Sieger, Finalist und deren Regionen, bei Worlds auch die Halbfinalisten. Nur die Teilnehmer bekommen in der Turnierwoche Wochenentwicklung; dass alle Teams jede Woche trainieren, kommt mit dem Wochenplan.

#### Formate der Tier-1-Ligen (Preset „Originalgetreu“)

| Liga | Teams | Split 1 → First Stand | Split 2 → MSI | Split 3 → Worlds |
| --- | --- | --- | --- | --- |
| LCK | 10 | LCK Cup: Gruppen, Play-In, Bo5-Playoffs; beide Finalisten | Runden 1–2: doppelte Runde im Bo3; Top 6 spielen „Road to MSI“; 2 Plätze | Runden 3–4: Legend Group (Top 5) und Rise Group getrennt, Bilanz läuft weiter; Play-In (Legend 5 und Rise 1–3); Playoffs; Plätze 1–3 (+4. bei MSI-Bonus) |
| LPL | 14 (Einstellung: 16) | Drei Gruppen: Ascend (6), Perseverance (4), Nirvana (4); Play-In „Knight's Road“; Playoffs; beide Finalisten | Zwei Gruppen nach Split-1-Leistung; Playoffs; 2 Plätze | Ascend und Nirvana; Playoffs (Sieger fährt zu Worlds); restliche Plätze per Regional Finals der Top 4 nach Championship Points |
| LEC | 10 (+2 Gäste aus Tier 2 in Split 1) | LEC Versus: einfache Runde im Bo1 mit 12 Teams, Top 8 in Double-Elimination-Playoffs; Sieger | Einfache Runde im Bo3, Top 6 in Bo5-Playoffs; beide Finalisten | Wie Split 2; Plätze 1–3 |
| LCS | 8 | Lock-In: Swiss Stage im Bo3, Top 6 in Double Elimination im Bo5; Sieger | Einfache Runde im Bo3, Top-6-Playoffs; Plätze 1–2 | Wie Split 2; Plätze 1–3 |
| CBLOL | 8 (7 Partner + 1 Gast) | CBLOL Cup im Bo1; Sieger | Bo3-Saison und Playoffs; Sieger | Bo3-Saison und Playoffs; Plätze 1–2 |
| LCP | 8 (6 Partner + 2 Gäste) | Einfache Runde im Bo3, Top 6 in K.-o.-Phase im Bo5; Sieger | Wie Split 1; Plätze 1–2 | Swiss Stage, dann Playoffs mit 4 Teams; Plätze 1–3 |

**Championship Points:** LPL und LCP vergeben Punkte für Platzierungen in allen drei Splits. Sie entscheiden über Worlds-Plätze (LPL) und darüber, welche Gastteams ihren Platz verteidigen müssen (LCP). Die Punktetabellen liegen in den Daten.

**LPL mit 14 oder 16 Teams (Einstellung):** Standard sind 14 Teams im Format wie 2026 mit den Gruppen Ascend (6), Perseverance (4) und Nirvana (4). Die Standarddatenbank hat 16 LPL-Teams. Im 14er-Modus spielen die 2 überzähligen Teams in der LPL-Academy-Liga (Tier 2). Mit der Einstellung „LPL mit 16 Teams“ spielen alle 16 in der LPL, aufgeteilt in Ascend Group (8 stärkste nach OVR) und Nirvana Group (8), jede mit doppelter Runde im Bo3; die Top 6 der Ascend Group erreichen die Playoffs (wie im Web-Simulator).

> **Prototyp-Stand:** Gebaut ist nur der 16er-Modus (Preset `lpl` in Season.PRESETS).

**Preset „Einheitlich“ (Einstellung):** Alle Tier-1-Ligen spielen dasselbe Format. Split 1 als einfache Runde im Bo1, Split 2 und 3 als einfache Runde im Bo3, jeweils Top 6 in Bo5-Playoffs. Keine Championship Points. Die Plätze bei First Stand, MSI und Worlds bleiben wie oben.

#### Tier-1-Modell (Einstellung mit drei Stufen)

| Stufe | Bedeutung |
| --- | --- |
| Geschlossen | Kein Team verlässt Tier 1. Gastteams gelten als feste Partner. |
| Wie 2026 (Standard) | LCK, LPL und LEC sind geschlossene Franchise-Ligen. LCS, CBLOL und LCP haben Gastplätze, die in der Offseason in einem Promotion-Turnier verteidigt werden: LCS gegen den Sieger der Tier-2-Liga (Vorbild NACL); CBLOL gegen die Top 2 der brasilianischen und die Top 2 der südamerikanischen Tier-2-Liga (Vorbild Circuito Desafiante und LRS); LCP mit den 2 schwächsten Gastteams nach Championship Points gegen die besten Teams aus PCS, VCS, LJL und Ozeanien. |
| Offen | In jeder Region steigt der Letzte der Tier-1-Liga ab, der Sieger des regionalen Tier-2-Turniers steigt auf. |

#### Auf- und Abstieg zwischen Tier 2 und Tier 3

Immer aktiv, aber je Region verschieden geregelt. Die Regeln liegen in `leagues.csv`.

| Region | Regel (Standard) |
| --- | --- |
| EMEA | Jede Tier-2-Liga (Vorbild ERLs) hat eine zweite Division. Der Letzte steigt ab, der Erste der zweiten Division steigt auf. Die besten Tier-2-Teams treffen sich nach jedem Split beim regionalen Turnier (Vorbild EMEA Masters). |
| Nordamerika | Die zwei Letzten der Tier-2-Liga spielen gegen die besten Amateurteams um ihren Platz (Vorbild NACL mit Open Qualifier). |
| Brasilien und Lateinamerika | Promo/Relegation zwischen Tier 2 und den Amateurligen nach jedem Jahr (Vorbild Circuito Desafiante). |
| APAC | Die Letzten aus PCS, VCS und LJL spielen gegen die besten Amateurteams. |
| Korea und China | Tier 2 sind Academy-Ligen der Franchise-Teams, daher kein Abstieg. Tier 3 ist Talentpool, aus dem Academy-Teams Spieler holen. |
| Ozeanien | Keine Tier-1-Liga. Die regionale Liga (Vorbild FLASH Oceania) ist der höchste Wettbewerb; ihr Sieger spielt im LCP-Promotion-Turnier um einen Gastplatz. Darunter Auf- und Abstieg mit der Amateurliga. |

#### Offseason

1. Promotion- und Relegationsturniere (siehe oben).
2. Alterung und Saisonentwicklung (siehe Training).
3. Verträge laufen aus, Rücktritte (siehe Weltentwicklung).
4. Rookies: Jede Region erzeugt neue 16- bis 17-jährige Talente in der SoloQ. Dazu steigen starke SoloQ-Spieler über Tryouts in Tier-3-Teams auf.
5. Hauptfenster für Transfers. Kleinere Fenster liegen vor Split 2 und vor Split 3.

> **Prototyp-Stand (27.11.2026):** Die Offseason läuft in ihrer ersten Woche (`World._run_offseason`, Regeln in `scripts/sim/player_generator.gd`, Daten in `data/default/generator.csv`, `aging.csv`, `regions.csv`, `names.csv`, `rookie_traits.csv`):
>
> 1. Chronik des Jahres: Meister, Turniersieger und ein Schnappschuss aller aktiven Spieler (Team, Region, Rolle, Alter, OVR, alle Werte) vor der Alterung. Die Awards stehen weiter in den Split-Ergebnissen.
> 2. Alterung aller Spieler (Teams und Vereinslose) nach der Tabelle im Abschnitt Training, je Wert ein Zufallswert in der Spanne; die Stufe richtet sich nach dem Alter in der abgelaufenen Saison, danach Alter + 1. Langlebig über den Trait-Baustein alterung.
> 3. Rücktritte (siehe Weltentwicklung), ohne den Zuschlag „kein Vertragsangebot“ (es gibt noch keine Verträge).
> 4. Rookies je Region: so viele wie Rücktritte plus 5 % (aufgerundet); die ersten auf den Rollen der Zurückgetretenen, der Rest auf zufälligen Rollen. Werte, Potential, Charisma, Sprache, Englisch und 1–2 Start-Traits nach den Daten (Annahmen, das GDD nennt keine Startwerte: Ziel-OVR 64 ± 5, Potential als Grundwert gleichverteilt 72–80 plus gleichverteilt ± 6 (also 66–86), mit 1,5 % Chance ein Generational Talent mit Potential 88–99, Ziel-OVR mindestens 8 unter dem Potential, Charisma 55 ± 15; Start-Traits gewichtet mit Bedingungen wie Shotcaller nur bei MAC ≥ 70 und CHA ≥ 60, Langlebig mit 5 % eigener Chance). Gamertags nach den vier Mustern des Namenspools, nie doppelt; Namen haben ihren eigenen Zufall und ändern keine Werte.
> 5. **⚠ Behelf bis zu Transfers und KI-Managern:** Hört ein Spieler auf, rückt zuerst der beste Ersatz derselben Rolle aus dem eigenen Kader nach (seit Schritt V3), sonst der beste Vereinslose seiner Region auf dieser Rolle (höchster OVR). Danach wird jeder Kader auf mindestens 6 Spieler aufgefüllt (Rolle mit den wenigsten Spielern, bei Gleichstand die des ältesten Starters). Neue Spieler bekommen einen Rookie-Vertrag zur Forderung. Die Team-Chemistry bleibt dabei unverändert.
> 6. Spielerinnen (seit 05.12.2026 sanfte Regel, keine Quote): Hat eine Rolle in einer Region weniger als 3 Spielerinnen (Teams und vereinslos), wird ein Rookie dieser Rolle eine Spielerin. Es kommen keine zusätzlichen Talente dazu, nach Transfers wird nicht nachgefüllt (Einstellung Spielerinnen).
>
> Vereinslose leben in einem Pool je Region (`World.free_agents`), trainieren noch nicht und spielen noch keine SoloQ. Es gibt noch keine Promotion-Turniere, Verträge und Transfers. Die übrigen Offseason-Wochen sind leer. Seit Schritt V1 haben alle Spieler Reputation, Professionalität und Residenzjahre; die Residenz wächst jede Offseason um ein Jahr in der aktuellen Region.

Quellen (Stand November 2026): [LoL Esports Handbook 2026](https://lolesports.com/en-US/season/115547545029543948/handbook) · [MSI und Worlds 2026](https://lolesports.com/en-GB/news/msi-and-worlds-updates) · [First Stand 2026](https://lolesports.com/en-GB/season/115547545029543948/handbook/115548016979679444) · [Worlds 2026 Format](https://rft.gg/news/league-of-legends-worlds-2026-the-complete-guide) · [LCK 2026](https://www.esports.net/wiki/tournaments/lck/) · [LPL Split 1 2026](https://www.sheepesports.com/de/lol/articles/everything-to-know-about-the-lpl-split-1/en) · [LEC 2026](https://lolesports.com/en-GB/news/lec-2026-format-update) · [LCS 2026](https://lolesports.com/en-US/news/lcs-2026-updates) · [LCP 2026](https://lolesports.com/en-AU/news/lcp-2026-season-primer) · [CBLOL Promotion 2027](https://www.sheepesports.com/de/articles/cblol-2027-promotion-tournament-five-team-introduction/en) · [NACL 2025 Split 2](https://lolesports.com/news/2025-nacl-split-2-primer) · [FLASH Oceania](https://www.strafe.com/event/flash-oceania-4bf990/)

### Regionen und Ligen

Die Welt hat sieben Regionen mit bis zu drei Ligastufen. Erst diese Tiefe macht Scouting, Talentaufstieg und Importe interessant. Die Standarddatenbank nutzt fiktive Liga- und Teamnamen nach diesen Vorbildern. Echte Namen kommen per leagues.csv.

| Region | Tier 1 (Vorbild) | Tier 2 (Vorbild) | Tier 3 | Teams (Standard-DB) |
| --- | --- | --- | --- | --- |
| EMEA | LEC | Prime League, LFL, TCL, LES; dazu EMEA Masters als Turnier | Je eine zweite Division unter jeder Tier-2-Liga | 10 + 32 + 32 = 74 |
| Nordamerika | LCS | Academy-Liga | Amateurliga | 8 + 8 + 8 = 24 |
| Brasilien und Lateinamerika | CBLOL | CBLOL Academy (CD), LRS | Je eine Amateurliga | 8 + 16 + 16 = 40 |
| China | LPL | Academy-Liga | Amateurliga | 14 + 18 + 16 = 48 (Einstellung „LPL mit 16 Teams“: 16 + 16 + 16) |
| APAC | LCP | PCS, VCS, LJL | Je eine Amateurliga | 8 + 22 + 24 = 54 |
| Korea | LCK | LCK CL | LCK Academy | 10 + 10 + 10 = 30 |
| Ozeanien | – (Weg über die LCP-Promotion) | Regionale Liga (Vorbild FLASH Oceania) | Amateurliga | 8 + 8 = 16 |

Das ergibt rund 290 Teams mit etwa 2.000 Spielern und 290 Coaches. Dazu kommen rund 150 vereinslose Spieler pro Region in der SoloQ, insgesamt also etwa 3.000 Spieler im System.

### Simulationstiefe

Eine volle Match-Simulation kostet nur ein paar hundert Zufallszahlen. Bei rund 290 Teams fallen pro Woche etwa 300 bis 600 Spiele an, in Playoff-Wochen etwas mehr. Das schafft auch ein Browser in unter einer Sekunde. Ziel ist daher: alle Ligen bis Tier 3 voll simulieren, damit jede Statistik echt ist.

**Statistiken und Speicher:** Ein Match erzeugt 10 Picks, 10 Bans und pro Spieler K, D, A, CS, Gold und Bewertung. Das sind rund 100 Zahlen, weniger als 1 KB. Eine Saison hat etwa 20.000 Matches, also rund 15–20 MB, wenn man alles einzeln speichert. Deshalb gilt:

- **Laufende Saison:** Jedes Match bleibt vollständig gespeichert.
- **Laufende Zähler:** Pick-, Ban- und Winrate pro Champion, Patch und Liga sowie die Saisonwerte pro Spieler werden nach jedem Match hochgezählt. Das kostet praktisch nichts.
- **Nach der Saison:** Einzelne Matches werden zu Schnappschüssen pro Spieler, Team und Champion zusammengefasst (siehe Historie). Vollständig bleiben nur Finals, internationale Turniere und die Spiele des eigenen Teams.

So bleibt ein Spielstand auch nach zehn Saisons bei wenigen MB.

> **Prototyp-Stand (27.11.2026):** Spielstände gibt es (`scripts/sim/world_save.gd`, Format siehe Entscheidung „Spielstände“). Vereinfachung gegenüber den Regeln oben: Alle Splits des laufenden Jahres bleiben mit jedem Match vollständig gespeichert, beim Jahreswechsel werden sie komplett zur Zusammenfassung (Meister, Finalist, Tabelle, Auszeichnungen je Liga und Split). Internationale Turniere bleiben dauerhaft vollständig (seit Teil 4a). Finals der Ligen und Spiele des eigenen Teams noch nicht; das kommt mit dem eigenen Team bzw. einer Finals-Regel (Entscheidung vom 27.11.2026); laufende Zähler pro Champion gibt es noch nicht. Größe (geschätzt mit dem Python-Spiegel, Tier 1): am Jahresende rund 8–9 MB JSON, gepackt unter 1 MB; danach wenige KB pro Jahr für die Zusammenfassungen.

Der Schnellmodus ist nur eine Reserve, falls es auf schwächeren Geräten zu langsam wird. Dann wird ein Spiel ohne Phasen mit einer einzigen Formel entschieden:

```latex
P_A = \sigma\!\left(\frac{Power_A - Power_B}{6}\right), \quad Power = OVR_{\varnothing,eff} + FormMod + \frac{Chem - 50}{10} + \frac{TAC - 50}{10}
```

KDA und Bewertungen werden im Schnellmodus aus den OVR-Werten geschätzt. Ob er gebraucht wird, zeigt die Zeitmessung im Prototyp.

### SoloQ-Ladder und Scouting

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

### Markt und Geld

Marktwert und Gehaltsforderung eines Spielers:

```latex
Wert = 10\,000\ \text{€} \cdot 1{,}12^{\,OVR - 50} \cdot AltersMult \cdot \left(0{,}8 + 0{,}4 \cdot \frac{REP}{100}\right)
```

```latex
Gehalt_{Forderung} = 0{,}25 \cdot Wert \ \text{pro Jahr}
```

Ein Spieler mit OVR 80 liegt damit bei rund 300.000 €, mit OVR 90 bei rund 930.000 € (vor Alters- und Reputationsfaktor). Der AltersMult ist 1,3 bis 21 Jahre, 1,0 bis 25, danach sinkt er um 0,1 pro Jahr.

Das Teambudget kommt aus Sponsoren und Preisgeld. Sponsoreinnahmen wachsen mit Team-Reputation, Fans und Fan-Favorite-Spielern.

**Verträge und Buyout (Entscheidung vom 27.11.2026):** Verträge laufen 1–3 Jahre (Rookies 2) und enden immer in der Offseason. Jeder Vertrag hat einen festen Buyout, der beim Abschluss aus Marktwert und Laufzeit berechnet wird (Faktoren als Daten). Zahlt ein Team den Buyout, darf der Spieler wechseln, wenn er will (Nutzen U). Darunter kann verhandelt werden: Ob das abgebende Team ein niedrigeres Angebot annimmt, hängt am Vorstandsprofil (Sparkurs eher ja, Titeljagd eher nein).

**Finanzen (Entscheidung vom 27.11.2026):** Einnahmen und Ausgaben werden einmal pro Jahr in der Offseason verbucht. Startbudget und Sponsor-Basis stehen je Liga in den Daten; Sponsor = Basis × (0,6 + 0,8 × Team-REP/100); Preisgeld aus einer Tabelle je Wettbewerb und Platz. Die Gehaltssumme darf das Budget nicht überschreiten, ein Minus gibt es nicht.

**Kader (Entscheidung vom 27.11.2026):** Jedes Team hat mindestens 6 Spieler (5 Starter und mindestens 1 Ersatz), höchstens 8. Die KI stellt je Rolle den besten auf; Ersatzspieler trainieren mit.

> **Prototyp-Stand (27.11.2026, Schritt V1):** Verträge (Team, Gehalt, Start- und Endjahr, Buyout), Spieler-Reputation, Professionalität, Residenzjahre je Region, Team-Budget, Team-Reputation und Vorstandsprofil gibt es als Daten, noch ohne Wirkung auf die Simulation. Geld wird seit Schritt V2 verbucht (siehe unten). Erzeugt werden fehlende Werte beim Anlegen der Welt mit eigenem Zufall (`MarketRules`, Daten in `market.csv`, `boards.csv`, `prize_money.csv`, neue Spalten `start_budget`, `sponsor_basis`, `import_max` in leagues.csv). Annahmen für die Startwerte:
>
> **Schritt V3 (27.11.2026): Kader mit 6–8 Spielern.** Zum Start bekommt jedes Team einen Ersatzspieler: ein neues Talent aus dem Generator (der Vereinslosen-Pool ist am Start leer) auf der Rolle des ältesten Starters (wahrscheinlich der nächste Rücktritt), mit Vertrag nach den V1-Regeln. Vor jeder Serie stellt die KI je Rolle den Spieler mit der besten Spielstärke auf: OVR + Formwirkung wie im Match ((Form − 71)/12, höchstens ±4); bei Gleichstand bleibt der bisherige Starter. Ersatzspieler trainieren jede Woche mit; Form (Moral nach Serien, wöchentliche Schwankung) und Statistik bekommen nur Spieler, die spielen. Chemistry wächst über die Paare der Starter. Team-OVR = Schnitt der Starter. Speicherformat 7 speichert die Aufstellung; ältere Spielstände werden beim Laden auf 6 Spieler aufgefüllt.
>
> - **Spieler-REP:** 20 + 2 × (OVR − 60) + 10 in Tier 1 (Vereinslose −10) + 1 je Jahr über 17 (höchstens 8) ± 5, begrenzt 1–99.
> - **Team-REP:** 50 + 3 × (Team-OVR − Liga-Schnitt) + 10 in Tier 1.
> - **Startbudget:** Liga-Startbudget × (0,6 + 0,8 × Team-REP/100), gerundet auf 10.000 €; Liga-Startbudgets LCK 900, LPL 950, LEC 800, LCS 650, CBLOL 420, LCP 400 Tsd. €, Sponsor-Basis rund die Hälfte. Damit liegen die Gehälter im Schnitt bei gut 40 % des Budgets.
> - **Gehalt am Start:** Forderung × (1 ± 10 %).
> - **Buyout:** Marktwert × 1,0 / 1,5 / 2,0 bei 1 / 2 / 3 Jahren Laufzeit.
> - **Laufzeiten:** je Team einmal 1, 2 und 3 Jahre, die übrigen zufällig 1–3, gemischt. AltersMult höchstens bis 0,3 herunter.
> - **Vorstand:** gewichtet zufällig (Grundgewicht Talentschmiede 1,5, andere 1, +3 für Titeljagd ab Team-REP 70, für Sparkurs unter 80 % des Liga-Schnitts beim Budget, für Heimatverein bei einheitlicher Teamsprache).
> - **Nachrücker:** bekommen einen Rookie-Vertrag über 2 Jahre zur Forderung. Rookies und Vereinslose bekommen REP, PRO und Residenz. (Die Behelfs-Verlängerung aus V1 ist seit Schritt V4 entfallen.)
>
> **Schritt V4 (29.11.2026): Vertragsende und Verlängerung.** In der ersten Offseason-Woche, nach Finanzen, Alterung, Rücktritten und Rookies, laufen alle Verträge mit Endjahr = laufendes Jahr aus:
>
> - **Gehaltsrahmen fürs nächste Jahr** = (Einnahmen des Jahres − Staff-Kosten) × 0,8 + Budget × 0,15; hatte das Team im Jahr einen Zuschuss, × 0,85 (muss sparen). Werte in market.csv. Verplant sind alle Gehälter von Verträgen, die übers Jahr hinaus laufen.
> - **Saisonleistung** 0–1 (0,5 = so gut, wie für den OVR erwartet) aus den Ligaspielen der drei Splits (internationale Turniere zählen noch nicht): 60 % Notenschnitt gegen die Erwartung (erwartete Note = Notenschnitt der Liga im Split + 0,28 × (OVR − Liga-Ø-OVR); ±5 Punkte = 1 bzw. 0), 20 % MVP-Quote (0,1 je Spiel = normal, ±0,15 = 1 bzw. 0), 20 % Formverlauf (Ø-Form im Jahr gegen die Formmitte 71, ±10 = 1 bzw. 0). Unter 6 Spielen neutral 0,5. Werte in market.csv.
> - **Spielerwert** 0–1 aus Sicht des Vorstands: OVR ((OVR − 50)/40), Saisonleistung, Reputation (REP/100) und Zukunft ((Potential − OVR)/15, ab 27 Jahren −0,1 je Jahr), gewichtet je Profil (boards.csv): Titeljagd 0,40/0,35/0,15/0,10 (achtet auf aktuelle Leistung), Talentschmiede 0,30/0,20/0,10/0,40 (Potential), Sparkurs 0,40/0,25/0,10/0,25, Heimatverein 0,40/0,25/0,20/0,15. **Bewertung** (Preis-Leistung) = Spielerwert − Preisgewicht × Gehalt / Preis-Maßstab − 0,15 × (1 − K/100); Preisgewicht Titeljagd 0,03, Talentschmiede und Heimatverein 0,06, Sparkurs 0,15. Preis-Maßstab seit 05.12.2026: ein Sechstel des eigenen Gehaltsrahmens (vorher Ø-Gehalt der Liga; damit wirkten teure Spieler für reiche Ligen billig). K ist der Kommunikationswert in der Teamsprache (Abschnitt Sprache): Die KI rechnet die Sprachbarriere ein, ein Spieler mit K 10 verliert 0,135.
> - **Team entscheidet** je auslaufendem Spieler, zuerst die Starter (nach OVR), dann die Ersatzspieler (Talente zuerst). Starter will es grundsätzlich halten (seit 29.11.2026 nicht mehr „immer“), Ersatzspieler ab 31 nie, Talente (bis 21 Jahre, Potential mindestens 8 über OVR) immer, andere Ersatzspieler nur, wenn der Kader sonst unter 6 fiele. Will es ihn halten, vergleicht es ihn zuerst mit den bezahlbaren Vereinslosen derselben Rolle in der Region (Forderung passt in den freien Gehaltsrahmen): Ist die Bewertung eines Vereinslosen um mindestens 0,08 höher (wechsel_schwelle), wird der eigene Spieler nicht verlängert und der Vereinslose zu seiner Forderung verpflichtet (Laufzeit und Buyout wie bei einer Verlängerung; ersetzt er einen Starter, wird er Starter). So kann ein Starter mit gutem OVR, aber schwacher Saison abgegeben werden. Sonst: Angebot = Grundforderung × Angebotsfaktor des Vorstands (boards.csv: Titeljagd 1,05, Heimatverein 1,0, Talentschmiede 0,95, Sparkurs 0,9); es kommt nur, wenn es in den freien Gehaltsrahmen passt.
> - **Spieler entscheidet** per Nutzen U (GDD, Normierung Entscheidung 8): Gehalt = Angebot / Forderung (seit V5 höchstens 1,3 statt 1), wobei Spieler mit Reputation über 60 mehr fordern (bis +25 % bei REP 100) und die Saisonleistung die Forderung um bis zu ±15 % verschiebt (starke Saison mehr, schwache weniger); Teamstärke = (Team-OVR − 60)/30; Spielzeit 1 als Starter, 0,3 als Ersatz; Heimat 1/0,5/0; +0,05 Treue. Bis 21 zählt Spielzeit doppelt, ab 28 Heimat und Gehalt × 1,5 (Gewichte danach wieder auf 1). Solange es keine fremden Angebote gibt, nimmt er an, wenn U ≥ 0,6 (Annahme).
> - **Laufzeit** der Verlängerung: bis 22 Jahre 3, ab 28 Jahre 1, sonst 2 Jahre; Buyout nach den V1-Faktoren.
> - **Nicht verlängert** (kein Angebot, für einen besseren Vereinslosen abgegeben oder abgelehnt): Der Spieler wird vereinslos (Pool seiner Region) und hinterlässt eine Lücke wie ein Rücktritt. Ein Ersatz aus dem eigenen Kader rückt in die Aufstellung; verpflichtet wird seit V5 in den Transferrunden. Will das Team einen besseren Vereinslosen (siehe oben), bietet es in Runde 1 zuerst um ihn; ob er kommt, entscheidet er selbst.
> - **Chronik:** je Jahr auslaufend, verlängert, kein Angebot, durch Vereinslose ersetzt (davon Starter, davon Starter mit schwacher Saison unter 0,45), abgelehnt, neu vereinslos (Speicherformat 8).
> - **Vorgriff auf V5:** Der Vergleich mit Vereinslosen und die Nachrückregel sind die erste Form von „Angebote an Vereinslose“: Teams verpflichten Vereinslose nach Bewertung und Budget. Vereinslose nehmen dabei jedes bezahlbare Angebot an (noch ohne U), es gibt keine konkurrierenden Angebote und keinen KI-Bedarf über die Lücken hinaus.
> - **Noch nicht:** Angebote an Spieler unter Vertrag und Wechsel mit Ablöse (V6), Professionalität auf Alterung und Rücktritt (V7).
>
> **Schritt V5 (05.12.2026): Transferfenster mit Angeboten an Vereinslose.** Offseason-Woche 1 wie bisher (Finanzen, Alterung, Rücktritte, Rookies, Vertragsende), Wochen 2–5 je eine Transferrunde, Woche 6 schließt das Fenster. Werte in market.csv und boards.csv.
>
> - **Gleichzeitige Angebote:** In jeder Runde bieten alle Teams gleichzeitig. Je Team in dieser Reihenfolge: Wunsch-Vereinsloser aus V4 (nur Runde 1), unbesetzte Rollen, Kader unter 6, Talentplatz (Talentschmiede hält einen Platz für ein Talent frei), ein Upgrade. Jedes Angebot braucht einen freien Kaderplatz (höchstens 8) und Platz im Gehaltsrahmen (V4); reserviert wird das Höchstgebot. Gewählt wird je Bedarf der Kandidat mit der besten Bewertung (Spielerwert − Preis, V4) plus Talentbonus des Vorstands (Talentschmiede 0,08, Heimatverein 0,03, Sparkurs 0,02, Titeljagd 0).
> - **Rookies** sind normale Vereinslose und bekommen ebenso Angebote; Talentschmieden bevorzugen sie über Talentplatz und Talentbonus.
> - **Gehalt:** Grundangebot = Forderung (mit Reputation und Leistung) × Angebotsfaktor des Vorstands; Höchstgebot = Forderung × bieter_max (Titeljagd 1,4, Heimatverein 1,2, Talentschmiede 1,15, Sparkurs 1,05), begrenzt durch den Rahmen.
> - **Bieterwettbewerb:** Bekommt ein Spieler mehrere Angebote, erhöht jedes Team bis zum zweithöchsten Höchstgebot (höchstens bis zum eigenen). Gute Spieler werden so teurer. Damit mehr Geld zählt, ist der Gehalts-Anteil im U jetzt bis 1,3 statt bis 1 begrenzt (Änderung an Entscheidung 8).
> - **Spieler entscheidet:** Er nimmt das Angebot mit dem besten U (Starter, wenn er in diesem Team auf seiner Rolle der beste wäre), wenn U die Schwelle der Runde erreicht: 0,55 in Runde 1, je Runde 0,1 weniger (0,25 in Runde 4). Sonst wartet er auf die nächste Runde.
> - **Upgrade:** Ein Team darf einen Vereinslosen verpflichten, obwohl der eigene Starter noch Vertrag hat, wenn er den Starter um mindestens 3 OVR (GDD) und in der Bewertung um die Upgrade-Schwelle des Vorstands übertrifft (Titeljagd 0,06, Talentschmiede und Heimatverein 0,10, Sparkurs 0,15). Der bisherige Starter rückt auf die Bank. Ein Upgrade je Team und Runde.
> - **Importe:** Kandidaten sind die Vereinslosen der eigenen Region und, solange ein Importplatz frei ist, aller anderen Regionen. Gezählt werden die Nicht-Residenten im ganzen Kader (nicht nur im Line-up) gegen `import_max` der Liga, damit jede Aufstellung die Regel einhält (Annahme, strenger als real). Resident ist, wer residenz_jahre in der Region ist, oder wer neu kommt und eine Muttersprache der Region spricht. Bei einem Wechsel in eine neue Region beginnen die Residenzjahre dort bei 0.
> - **Vertrag:** Laufzeit nach Alter (3/2/1 Jahre wie bei der Verlängerung), Buyout nach V1.
> - **Notfallregel (Woche 6):** Fehlt einem Team eine Rolle, verpflichtet es den besten Vereinslosen der Region, dessen Forderung in den Rahmen passt (sonst den günstigsten, gibt es keinen, ein neues Talent); danach Kader auf 6 auffüllen. Aufstellung je Rolle: höchster OVR. Am Ende hat jedes Team je Rolle einen Starter und 6–8 Spieler.
> - **Chronik (Speicherformat 9):** Angebote, Verpflichtungen, Bieterwettbewerbe, Gehalt zu Forderung, Upgrades, Importe, Talente, gewartet, Notfall, Starterwechsel (Starter vor und nach der Offseason je Rolle verglichen), Pool am Ende und wie viele davon schon vorher vereinslos waren, Teams über dem Gehaltsrahmen.
> - **Stars im Pool (05.12.2026):** Die Forderung wächst mit 1,12^OVR, die Gehaltsrahmen nicht: Ein Spieler mit OVR 94 fordert rund 360–450 Tsd. €, so viel wie der ganze Rahmen eines LPL-Teams. Deshalb sinkt die Forderung eines Vereinslosen je Transferrunde ohne Vertrag um 8 % und je Jahr ohne Vertrag um 20 % (nicht unter 40 %; der Spieler misst Angebote im U an dieser gesenkten Forderung). Dazu darf ein Team für einen klar überlegenen Vereinslosen (mindestens 6 OVR über dem Starter seiner Rolle und Upgrade-Schwelle) über den freien Rahmen bieten, um ueber_rahmen_anteil × Kontostand (Titeljagd 0,25, Heimatverein 0,10, Talentschmiede 0,05, Sparkurs 0). Ist der Kader voll, gibt es dafür den verdrängten Starter ab (Vertrag aufgelöst, sein Gehalt zählt zum Rahmen; Abfindung oder Verkauf erst mit V6), sonst rückt er auf die Bank. Ein Star-Angebot je Team und Runde. Speicherformat 10 (je Spieler „vereinslos seit“).
> - **Noch nicht:** Rücktritts-Zuschlag „kein Angebot“ in Woche 6 (V7); Rookie-Stärke je Region und echte Werte für import_max je Liga (V8).
>
> **Schritt V6 (05.12.2026): Wechsel zwischen Teams.** Werte in market.csv und boards.csv.
>
> - **Kandidaten** in jeder Runde sind neben den Vereinslosen alle Spieler anderer Teams mit Vertrag, wenn ihr Team danach noch mindestens 6 Spieler hat und sie in diesem Fenster noch nicht gewechselt sind. Die Bewertung zählt Gehalt plus Ablöse / Laufzeit als Preis (GDD-Score).
> - **Ablöse:** Das kaufende Team bietet Buyout × Ablöse-Gebot des Vorstands (Titeljagd 1,0, Heimatverein 0,85, Talentschmiede 0,75, Sparkurs 0,65). Ab dem Buyout muss das abgebende Team annehmen. Darunter nimmt es mit einer Chance an: Annahme-Wert des Vorstands (unter_buyout_annahme: Titeljagd 0,1, Heimatverein 0,3, Talentschmiede 0,4, Sparkurs 0,7) + 0,2, wenn es einen Ersatz derselben Rolle hat (höchstens 3 OVR schwächer), + 0,2 für Ersatzspieler bzw. − 0,2 für Starter. Eigener Zufall je Runde.
> - **Geld:** Die Ablöse geht sofort vom Kontostand des Käufers auf den des Verkäufers (nicht in der Jahresbilanz, Annahme). Ablösen einer Runde zusammen höchstens 50 % des Kontostands; das Gehalt muss wie bei Vereinslosen in den Rahmen passen.
> - **Spieler entscheidet:** Er wechselt, wenn das beste U unter den angenommenen Angeboten um mindestens 0,03 über seinem U im aktuellen Team liegt (mit Treue-Bonus, minus Unzufriedenheit). Mehrere Angebote: Bieterwettbewerb wie bei Vereinslosen (aufs Gehalt).
> - **Unzufriedenheit** (senkt das U im aktuellen Team): Bank = 0,15 × (1 − Spielanteil / 0,5), wenn er im Jahr weniger als die Hälfte der Spiele des meisteingesetzten Mitspielers gemacht hat; Gehalt = 0,2 × (Forderung / Gehalt − 1), begrenzt 0–1. Ab 0,05 gilt er als wechselwillig. Die Bank-Unzufriedenheit senkt auch sein U bei der Verlängerung.
> - **Verdrängte Starter** (Star-Angebot bei vollem Kader) werden verkauft, wenn möglich: an das Team, bei dem sie am meisten verbessern (dort Starter, Vertrag passt in dessen Rahmen, Ablöse = Buyout × 0,5, Importplatz frei, U ≥ 0,4); der Käufer übernimmt den Vertrag. Sonst wird der Vertrag aufgelöst. Bei Upgrades rückt der Starter auf die Bank und wird über die Unzufriedenheit wechselwillig.
> - **Kleine Fenster:** je eine Runde in der letzten Woche von First Stand (vor Split 2) und MSI (vor Split 3). Nur Vereinslose und Ersatzspieler; Teams im laufenden Turnier machen nicht mit; Bedarf nur Lücken, Kader unter 6 und ein Upgrade. Gehaltsrahmen: zusätzliche Gehälter des Jahres höchstens 10 % des Kontostands. Verträge beginnen im laufenden Jahr. Vereinslose nehmen ab U 0,45 an.
> - **Importregel im Line-up:** Die Aufstellung (vor jeder Ligaserie und am Ende der Offseason) hat höchstens import_max Nicht-Residenten. Sonst wird der Import ersetzt, dessen bester residenter Ersatz am wenigsten Spielstärke kostet; gibt es keinen, bleibt es so. Verpflichtungen: Ein Nicht-Resident als Starter nur, wenn im Line-up noch ein Importplatz frei ist; als Ersatzspieler immer. Internationale Turniere: keine Importregel.
> - **Chronik (Speicherformat 11):** Wechsel mit Ablöse, Summe, Ablöse/Buyout, Buyout-Zahlungen, abgelehnte Angebote, trotz Angebot geblieben, Einnahmen aus Verkäufen je Liga, verkauft/aufgelöst, Wechsel und Wechselwillige in den kleinen Fenstern.
> - **Vereinslose verlieren an Wert (05.12.2026):** Ohne Team gibt es kein Training (das Wochentraining läuft nur für Spieler in einer Liga-Saison) und kaum Reife: Wer in der Offseason schon mindestens ein Jahr ohne Vertrag ist, bekommt bei der Alterung nur 25 % der Zuwächse bei Macro, Teamwork und Mental, denn diese Reife kommt durch Pro-Play. Dazu verliert er je Jahr ohne Team: Teamwork −2,0 (kein Teamspiel, keine Absprachen), Macro −1,5 (keine Scrims, keine Strategiearbeit), Mental −1,0 (keine Bühnen- und Druckerfahrung), Mechanics und Laning je −0,3 (SoloQ hält sie fast stabil; SoloQ wird später ein eigenes System). Der Verlust wächst mit der Dauer: × (1 + 0,5 × (Jahre − 1)), höchstens × 2 (Jahr 1 einfach, Jahr 2 × 1,5, ab Jahr 3 doppelt). Wer erst in dieser Offseason vereinslos wurde, verliert nichts; die ersten Wochen ohne Vertrag kosten also nichts, ein Jahr ohne Team je nach Rolle rund 1–1,5 OVR plus die fehlende Reife. Gerechnet wird einmal im Jahr bei der Alterung (ohne Zufall). Werte in generator.csv. Rookies, die ein Jahr lang niemand verpflichtet, verlieren genauso (Annahme: ohne Akademie kein Pro-Niveau). Seit V6c gilt der Verlust erst ab 22 Jahren (siehe Nachwuchs).
>
> **Schritt V6c (05.12.2026): Nachwuchs.** Analyse: Die gemessenen Jahrgänge wuchsen nur etwa halb so schnell wie gedacht (Jahrgang 2027: 64,0 → 66,7 nach 5 Jahren bei Potential 73,9). Gründe laut Code: Trainiert wird nur in den Wochen der regulären Ligasaison (einfache Runde mit 2 Spieltagen je Woche: 4–7 Wochen je Split, also etwa 12–21 Wochen im Jahr, dazu Turnierwochen für die Teilnehmer); das Training nähert sich dem Potential nur an ((Potential − OVR)/20 je Woche); die Alterstabelle bringt bis 25 nichts; Vereinslose trainieren gar nicht und verloren ab einem Jahr ohne Team Werte. Neue Regeln (Werte in generator.csv, alles in der Offseason, ohne Zufall):
>
> - **Reife-Schub:** Spieler im Team bis 23 Jahre (vor der Alterung) wachsen in der Offseason zusätzlich: alle fünf Werte um 15 % des Abstands zum Potential (Reife durch Pro-Play). Kalibriert auf: Ein Durchschnitts-Rookie (Potential 76, Start 64), durchgehend im Team, liegt mit 23–24 etwa 1–2 unter seinem Potential (Rechnung mit 15 Trainingswochen pro Jahr: 74,0 mit 23, 74,4 mit 24; ohne Schub 70,6 bzw. 70,9).
> - **SoloQ für junge Vereinslose:** Vereinslose bis 21 Jahre verlieren keine Werte, sondern wachsen über SoloQ: Mechanics um 12 % und Laning um 6 % des Abstands zum Potential; Macro, Teamwork und Mental wachsen ohne Team nicht. Ab 22 gilt der Wertverlust aus V6.
> - **Info:** Nachwuchs-Info je Jahrgang getrennt nach „durchgehend im Team“ und „mit Jahren ohne Team“ samt Anteil der Jahre ohne Team; Trainings-Info je Jahr (Trainingswochen je Liga, Ø Coach-Faktor, Trainingswochen und Ø Form-Faktor junger Spieler, Reife-Schub und SoloQ der letzten Offseason).
> - **Nachkalibriert (05.12.2026, nach dem ersten Lauf: Summe der Ligen bis 2035 +5,7 statt −9,6, aber Trainingswochen ungleich, Form junger Spieler sinkend, Überschwinger 2027–2030):**
>   - **Training normiert:** Trainiert wird weiter nur in Spielwochen, aber jede Spielwoche zählt in der Welt wie Phasenwochen / Spielwochen des Splits (z. B. LCS 4 Spielwochen in 8 Phasenwochen: × 2). Damit trainiert jede Liga so viel, als würde in jeder Woche der Split-Phase trainiert (29 Wochen im Jahr), egal wie viele Teams sie hat. Vorher LPL 24, LCK/LEC 15, LCS/CBLOL/LCP 12 Trainingswochen. Turnierwochen kommen für die Teilnehmer dazu. Einzelne Saisons außerhalb der Welt bleiben unverändert. Ändert Jahr 1 (Sollwerte neu aus dem nächsten Lauf).
>   - **Form zurück in der Offseason:** Die Form wurde über Jahre mitgenommen und folgt den Spielnoten (OVR-Abstand zum Gegner). Junge Spieler, die schwächer als ihre Gegner sind, hatten dauerhaft niedrige Form und trainierten dadurch schlechter (Form-Faktor junger Spieler 1,03 in 2026, 0,85 in 2035). Jetzt geht die Form in der Offseason zur Hälfte zurück zur Mitte 71 (form_offseason_rest 0,5).
>   - **Reife-Schub** neu kalibriert auf 5 % des Abstands zum Potential (vorher 15 %), weil das Training jetzt mehr bringt: Ø-Rookie (Pot 76) durchgehend im Team mit 23–24 etwa 74,4–74,7.
>   - **Überschwinger 2027–2030:** kommt von den jungen Spielern der Startwelt. Spieler bis 20 haben dort Ø OVR 76 bei Ø Potential 89 (Abstand 13), 21–23 Jahre Ø 76 bei 83; die Rookies haben Ø Potential 76. Der Reife-Schub hebt die Startwelt-Talente Richtung 89, danach rücken schwächere Rookies nach. Ursache ist damit das Rookie-Potential (Entscheidung offen).
> - **Training normiert bleibt** (Entscheidung 05.12.2026): Alle Regionen trainieren pro Jahr gleich viel.
>
> **Schritt V6d (05.12.2026): Spielbonus und Potential.** Werte in generator.csv. Ändert Jahr 1 (Sollwerte neu aus dem nächsten Lauf).
>
> - **Spielbonus:** Jedes gespielte Pro-Spiel gibt dem Spieler auf dem Feld zusätzlich zum Training einen Entwicklungsbonus wie 0,1 Trainingswochen (Richtung Potential, mit Alter und Coach, ohne Form und Zufall); Playoff- und internationale Spiele × 1,5. Ersatzspieler ohne Einsatz bekommen nur das Training. Das Basistraining in der Welt sinkt dafür auf 80 %. Kalibrierung (Spiele eines Stammspielers pro Jahr etwa LCS 47, LCK/LEC 60, LPL 82): Ein Starter einer mittleren Liga entwickelt sich insgesamt wie vorher (23,2 + 60 × 0,1 = 29 Trainingswochen), ein LPL-Starter etwa 12 % schneller als ein LCS-Starter, ein Ersatzspieler ohne Einsatz etwa 20 % langsamer als ein Starter. So haben Ligen mit mehr Spielen, Stammspieler und Top-Teams (Playoffs, Turniere) einen natürlichen Vorteil.
> - **Rookie-Potential** angehoben: Grundwert 74–82 ± 6 (vorher 72–80, Ø 78 statt 76); Generationstalente unverändert (1,5 %, 88–99).
> - **Startwelt-Potential gedämpft:** Junge Spieler der Standarddatenbank bis 23 bekommen ihr Potential nach der Rookie-Logik bezogen auf ihren OVR: OVR + Abstand ± 2, Abstand 13 mit 17 Jahren, je Jahr 1,5 weniger, mindestens 2 (z. B. 20 Jahre: OVR + 8,5). Nie höher als in players.csv; Generationstalente (1,5 %) behalten ihr Potential. Vorher hatten Spieler bis 20 Ø Potential 89 bei OVR 76.
> - **Geschätzte Wirkung:** Der Überschwinger 2027–2030 wird kleiner (Startwelt-Talente bis 20 wachsen Richtung ~84 statt ~89, etwa +1 statt +2 bis +3 auf den Liga-Schnitt); der Trend ab 2030 wird flacher, weil Rookies mit Ø Potential 78 und mehr Entwicklung für Stammspieler die jungen Starter um etwa 1,5–2 OVR stärker machen. Mit Unsicherheit, Prüfung im nächsten Lauf.
> - **Form junger Spieler** (1,03 in 2026, 0,89 in 2035 trotz Rücksetzung): bildet vor allem die echte Schwäche ab. Die Form folgt den Spielnoten, und die hängen am OVR-Abstand zum Gegner; junge Starter sind zunehmend Rookies, die schwächer sind als ihre Gegner, und stehen öfter in Verliererteams (Moral nach Niederlagen). Ersatzspieler behalten ihre Form. Verstärkt wird das durch eine Rückkopplung: niedrige Form → schwächeres Spiel (bis −4 OVR) → schlechtere Noten → niedrigere Form. Das greift die geplante Saisonform auf.
> - **Info:** Entwicklungs-Info je Jahr: Ø OVR-Gewinn junger Starter je Liga und junger Ersatzspieler, getrennt nach Training und Spielbonus.
> - **Noch offen:** V7 (Rücktritte und Professionalität), davor die Saisonform (geplant, siehe unten).
>
> **Schritt V6e (05.12.2026): Saisonform, gebaut** (Werte in generator.csv; nur in der Welt, einzelne Saisons und Turniere außerhalb der Welt rechnen wie bisher). Ändert Jahr 1 (Sollwerte neu aus dem nächsten Lauf).
>
> - **Zuschlag je Spieler im Match** = Spanne × (0,5 × Spielerform + 0,5 × Team-Moral), begrenzt ±Spanne; ersetzt die frühere Formwirkung (bis ±4). Spielerform = (Form − 71)/15, begrenzt ±1. Team-Moral −1 bis 1 (neuer Teamwert). Spanne: Split 1 ±1, First Stand ±1,5, Split 2 und MSI ±2, Split 3 und Worlds ±3 (harte Obergrenze). Auch die Aufstellung nutzt OVR + Spielerform-Anteil.
> - **Spielerform relativ zur Erwartung:** Nach jedem Spiel zieht die Form (30 %) Richtung 71 + 2 × Abweichung; Abweichung = Note − erwartete Note bei diesem Gegner (OVR gegen den Gegner derselben Rolle, ohne Sieg-Anteil), minus der Schnitt aller zehn Spieler. Ein schwacher Rookie, der gegen einen Favoriten ordentlich spielt, verliert keine Form. Wöchentlich 10 % Zug zur Mitte; die zufällige Wochenschwankung der Starter bleibt.
> - **Team-Moral:** Sieg + 0,06 × (1 − Moral), Niederlage − 0,06 × (1 + Moral) (abnehmend nahe ±1), in Playoffs und international × 1,5. Bei 3 Siegen in Folge einmal Peak (+0,12), bei 3 Niederlagen in Folge einmal Crashout (−0,2). Titel +0,25 (Finalist +0,125), frühes Aus (erste Playoff-Runde bzw. erste Turnierstufe) −0,15. Verluste gedämpft durch Chemistry (× (1 − 0,4 × Chemistry/100)) und Traits (Shotcaller × 0,8 über den Baustein moral_team; Tilt-Proof halbiert über niederlage_form den eigenen Anteil negativer Moral). Wöchentlich 8 % Zug zur Mitte. Reset auf 0 in der Offseason; die Form geht dann ganz auf 71 zurück.
> - **Chemistry** bleibt im Match wie bisher (Teamwork 80–120 %) und ist in der Saisonform ein Puffer gegen Moral-Einbrüche, keine dritte Quelle des Zuschlags (sonst doppelt).
> - **Training** nutzt weiter × (1 + (Form − 71)/60), jetzt mit der relativen Form. **Markt:** bewertet den echten OVR; die Ø-Form bleibt mit 20 % in der Saisonleistung (sie misst jetzt die Leistung relativ zur Erwartung, also passender als vorher).
> - **65 % bei 5 OVR Abstand:** Die Saisonform kann das nicht erreichen. Sie ist im Mittel 0 und bringt zusätzliche Streuung auf Teamebene (Moral), die Favoriten eher etwas Siegchance kostet. Die heutigen 60,6 % stammen aus der Prüfung ohne Saisonform; für 65 % muss die Zufallsstreuung im Match separat angepasst werden (z. B. sigmaBase; eigener Schritt, ändert alle Ergebnisse).
> - **Info:** Saisonform-Info je Jahr (Zuschlag je Split min/Ø/max, Peaks, Crashouts, beste Saisonform = Meister, Moral am Ende von Split 3).
>
> **Ursprüngliche Planung (vor dem Bau):** Ein temporärer OVR-Zuschlag von etwa −3 bis +3 aus Form, Moral und Chemistry, getrennt vom echten OVR. Gegen Saisonende verstärken sich die Unterschiede (Teams in Form peaken, Crashout-Teams brechen ein), nach Worlds Reset. Mit Obergrenze und Zug zur Mitte gegen Endlosspiralen. Der Markt bewertet den echten OVR. Das GDD-Ziel (etwa 65 % Siegchance bei 5 OVR Abstand) muss halten.
>
> Darauf baut sie auf (Stand 05.12.2026, nicht doppelt bauen):
>
> - **Form (Spieler, 25–99, Mitte 71):** im Match + (Form − 71)/12 auf jeden Wert, begrenzt ±4 (wirkt also schon wie ein OVR-Zuschlag bis ±4); Aufstellung nach OVR + derselben Formwirkung; Training × (1 + (Form − 71)/60). Ändert sich je Spiel (30 % Richtung 71 + 1,8 × (Note − 71), Einbrüche gedämpft durch Coach-Motivation), je Woche zufällig ±1,5 (nur Starter), nach jeder Serie durch die Moral, in der Offseason zur Hälfte zurück zur Mitte. Markt: Die Saisonleistung zählt die Ø-Form mit 20 % (Forderung, Spielerwert, Verlängerung).
> - **Moral:** kein eigener Wert. Nach jeder Serie: Sieger-Starter +2 Form (+1 bei 3+ Siegen in Folge), Verlierer-Starter −2 (Traits wie Tilt-Proof ändern das, mehr bei 3+ Niederlagen in Folge); dazu die Serie (streak) je Team in der Saison.
> - **Chemistry (Team, 0–100):** im Match Teamwork × (0,8 + 0,4 × Chemistry/100), also 80–120 %. Wächst wöchentlich über die Paare der Starter (Charisma, gemeinsame Sprache bzw. K, Coach-Management, Traits), Sieg +1, Niederlage −2 (gedämpft durch Management, stärker bei 3+ Niederlagen, unter 50 langsamer). Kein Einfluss auf den Markt; ein Chemistry-Abzug bei Wechseln ist für V7 geplant.
> - **Folgerung für die Saisonform:** Die Formwirkung im Match (±4) ist schon ein temporärer Zuschlag auf Spielerebene. Die Saisonform sollte sie ersetzen oder neu skalieren (Team-Zuschlag aus Ø-Form, Serie und Chemistry, mit Saisonverlauf), nicht zusätzlich obendrauf kommen, sonst wird die Spanne zu groß und das 65-%-Ziel kippt (heute: 60,6 % bei 5 OVR Abstand in der Plausibilitätsprüfung).
> - **Sollwerte (05.12.2026):** Die Welt-Sollwerte für Jahr 1 (Meister LEC, LCS, CBLOL, LCP sowie MSI und Worlds) stammen seit V6 aus dem Godot-Lauf vom 05.12.2026 (Entscheidung 12). Sie haben sich geändert, weil die kleinen Fenster vor Split 2 und 3 Kader verändern und die Importregel schon bei der Aufstellung in Jahr 1 greift. LCK, LPL und First Stand sind gleich geblieben.
>
> **Schritt V6b (05.12.2026): Stars finden einen Verein.** Alles in der Offseason, Werte in market.csv und boards.csv.
>
> - **Sprachabzug lernt sich ab:** Der Sprachabzug der KI (0,15 × (1 − K/100)) sinkt je Jahr, das der Spieler in der Region des Teams verbracht hat, um 25 % (nach 4 Jahren 0). Gezählt wird mit den Residenzjahren (region_years). Der Abzug wirkt nur im Markt. Im Spiel wirkt K eigenständig auf Teamwork und das Chemistry-Wachstum; dort lernt ein Spieler bisher nur Englisch (wöchentlich), andere Teamsprachen (z. B. Koreanisch, Chinesisch) lernt er noch nicht, obwohl der Abschnitt Sprache „lernt wie Englisch“ vorsieht (Abweichung, im BACKLOG).
> - **Pokern statt verlängern:** Vor der Verlängerung eines Starters prüft das Team alle Vereinslosen derselben Rolle. Ist einer klar besser (mindestens 5 OVR mehr, oder ab OVR 88 und besser), hat er mindestens Reputation 50, bekäme er einen Importplatz und passt sein Grundangebot in den freien Rahmen (ohne das Gehalt des eigenen Spielers), wartet das Team: Der eigene Spieler wird nicht verlängert (normaler Vereinsloser), das Team bietet ab Runde 1 zuerst um den Star. Ist der Star woanders unterschrieben oder die letzte Runde erreicht, bietet es (ab Runde 2) um den eigenen Ex-Spieler. Höchstens ein Pokern je Team und Jahr.
> - **Pokern eingegrenzt (05.12.2026, nach dem ersten Lauf: 13–35 Fälle pro Jahr, fast alle über die +5-Regel bei Nicht-Stars, mehrere Teams je Ziel):** Gepokert wird nur noch auf echte Stars (ab OVR 85 und Reputation 65, mindestens 3 OVR über dem eigenen Starter); die +5-Regel allein reicht nicht mehr. Kein Pokern, wenn der eigene Starter selbst stark ist (ab OVR 88) oder eine gute Saison hatte (Saisonleistung ab 0,55). Höchstens 2 Teams pokern auf denselben Star: die mit dem besten U für ihn (Vorab-Durchgang vor den Verlängerungen); die anderen verlängern normal. Bietet das Team später um den eigenen Ex-Spieler, zählt für ihn der Treue-Bonus wie beim eigenen Team. Ziele: 3–8 Fälle pro Jahr, „verloren“ höchstens ein Drittel.
> - **Kleine Fenster:** Sprachabzug mit Regionsjahren und Ambitions-Rabatt gelten auch in den kleinen Fenstern nach First Stand und MSI; deshalb ändern sich mit V6b auch Ergebnisse in Jahr 1 (Sollwerte neu aus dem nächsten Lauf).
> - **Ambitions-Rabatt:** Stars (ab OVR 85, Reputation ab 50) fordern bei Spitzenteams 15 % weniger (Vorstand mit ambition = 1, also Titeljagd, oder Platz 1–2 im letzten Split der Liga). Das gilt fürs Angebot und für das U des Spielers, auch bei Verlängerungen.
> - **Stars mit schlechtem Ruf** (Reputation unter 50) bekommen weder Pokern noch Rabatt und bleiben dadurch länger vereinslos (gewollt).
>
> **Schritt V2 (27.11.2026): Finanzen und Reputation, ohne Wirkung auf den Sport.** In der ersten Offseason-Woche, vor der Alterung, wird je Team gebucht:
>
> - **Sponsoren** = Sponsor-Basis der Liga × (0,6 + 0,8 × Team-REP/100), × 1,05 je Fan Favorite im Kader (Trait-Baustein sponsor). Die Sponsor-Basis je Liga (LCK 490, LPL 440, LEC 360, LCS 290, CBLOL 210, LCP 190 Tsd. €) ist so gesetzt, dass ein durchschnittliches Team beim Start rund 5 % Überschuss hat.
> - **Preisgeld** aus prize_money.csv: je Split der Liga-Platz (Platz 1 = Meister, 2 = Finalist, dann wie bei der Qualifikation), skaliert mit Sponsor-Basis / 480 Tsd. € (kleinere Ligen zahlen weniger, Annahme); First Stand, MSI und Worlds nach Platzierung, für alle gleich.
> - **Ausgaben:** Gehälter aller Spieler im Kader (Verträge) und der Head Coach nach der Staff-Formel 20.000 € × 1,08^(Schnitt der Coach-Werte − 50).
> - **Defizit (bestätigt 27.11.2026):** Fällt das Budget unter 0, gleicht der Vorstand bis 0 aus (Zuschuss, in der Bilanz vermerkt). Mit Transfers (V5/V6) sollen Teams mit Zuschuss sparen (keine teuren Verpflichtungen, ggf. Verkauf), mehrere Zuschuss-Jahre in Folge könnten den Vorstand auf Sparkurs stellen.
> - **Rücklage-Obergrenze (Entscheidung vom 27.11.2026):** Nach der Buchung darf das Budget höchstens ruecklage_faktor × Jahresausgaben (Gehälter + Staff) betragen; was darüber liegt, entnimmt der Vorstand als Gewinn. Faktor je Vorstandsprofil in boards.csv (Talentschmiede 2,0, Titeljagd und Heimatverein 1,5, Sparkurs 1,2). Kalibrierung in V8.
> - **Bilanz** je Team und Jahr in der Chronik: Budget vorher, Sponsoren, Preisgeld, Gehälter, Staff, Zuschuss, Entnahme, Budget nachher.
>
> **Reputation pro Jahr (Entscheidung 6):** Spieler nähern sich um 30 % ihrer Leistungs-REP. Die Leistungs-REP ist die Startformel ohne Zufall (OVR, Liga, Erfahrung) plus Erfolge des Jahres (höchstens +25): Split-Titel +6, Split-Finale +2, Split-MVP +6, All-Pro +3, Rookie des Splits +3, je internationales Turnier +1, First-Stand-Sieg +5, MSI-Sieg +8, MSI-Finale +4, Weltmeister +15, Worlds-Finale +8, Worlds-Halbfinale +4 (Annahmen in market.csv). Fan Favorite wächst 50 % schneller (Trait-Baustein reputation). Vereinslose nähern sich der Leistungs-REP ohne Liga-Zuschlag. Teams nähern sich um 30 % ihrer Leistungs-REP: 50 + 10 in Tier 1 + Mittel der Split-Platzierungen (Platz 1 +20, 2 +12, 3–4 +6, 5–6 +2, ab 7 −6) + dieselben internationalen Zuschläge wie Spieler.
> **Legendenstatus (bestätigt 27.11.2026):** Spieler mit mindestens 3 großen Titeln (Split-Titel, First Stand, MSI, Worlds; Worlds zählt doppelt) verlieren Reputation nur halb so schnell. Die Karriere-Erfolge stehen je Spieler in honors (Speicherformat 6).

### Mitarbeitermarkt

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

### Weltentwicklung und KI-Manager

Die Welt verändert sich für alle Teams nach denselben Regeln wie für dein eigenes. Training, Alterung, Traits, Verträge, Konflikte und SoloQ laufen jede Woche für alle rund 3.000 Spieler. Das kostet kaum Rechenzeit, weil es derselbe Code ist. Der eigentliche Designaufwand liegt bei den KI-Managern, die Transfers machen.

**Vorstandsprofil:** Jedes KI-Team hat ein Profil, das seine Entscheidungen färbt: Titeljagd (kauft fertige Stars), Talentschmiede (setzt auf junge Spieler mit hohem POT), Sparkurs (hält das Budget, verkauft Stars) oder Heimatverein (bevorzugt Spieler der eigenen Sprache).

**Transferfenster:** Das Hauptfenster liegt in der Offseason, ein kleines vor Spring und vor Summer.

**Bedarf pro Rolle:** Die KI prüft jede Rolle:

```latex
Bedarf_r = \max(0,\ OVR_{Ziel} - OVR_{eff,r}) + 5 \cdot [Alter \geq 28] + 5 \cdot [Vertrag\ endet]
```

OVR\_Ziel hängt an Liga und Vorstandsprofil. Die KI bietet für den Kandidaten mit dem besten Verhältnis aus OVR-Gewinn und Preis, wenn er die Rolle um mindestens 3 OVR verbessert und ins Budget passt. Import-Regeln (zum Beispiel höchstens 2 Nicht-Residenten im Line-up) stehen pro Liga in den Daten. Nach 4 Jahren in einer Region gilt ein Spieler dort als Resident.

**Entscheidung des Spielers:** Jeder Spieler bewertet ein Angebot mit einem Nutzen:

```latex
U = 0{,}35 \cdot Gehalt + 0{,}30 \cdot Teamst\ddot{a}rke + 0{,}20 \cdot Spielzeit + 0{,}25 \cdot Heimat
```

Alle Teile laufen von 0 bis 1, die Gewichte werden auf 1 normiert. Heimat zählt seit 05.12.2026 0,25 statt 0,15, damit gute Spieler nicht so leicht in die stärkste Region abwandern. Junge Spieler gewichten Spielzeit doppelt, Spieler ab 28 gewichten Heimat und Gehalt stärker. Er nimmt das Angebot mit dem höchsten U, wenn es über seinem aktuellen Team liegt. Unzufriedene Spieler (lange auf der Bank oder deutlich unter Wert bezahlt) ziehen dafür eine Unzufriedenheit von ihrem U im aktuellen Team ab und wechseln eher (Formel und Werte im Prototyp-Stand Schritt V6).

**Rücktritte und Rookies:** Ab 27 Jahren hat jeder Spieler pro Offseason eine Rücktrittschance von 4 % pro Jahr über 26, plus 20 %, wenn kein Team ihm einen Vertrag anbietet. Jede Region erzeugt pro Jahr so viele neue 16- bis 17-jährige SoloQ-Talente, wie Spieler zurückgetreten sind, plus 5 %.

**Rücktritt nach Abstieg (Entscheidung vom 27.11.2026):** Ein Spieler, der Tier-1-Stammspieler war oder hohe Reputation hat und nur Angebote aus Tier 2 oder 3 bekommt, hat eine erhöhte Rücktrittschance. Kommt mit den Verträgen; die Höhe wird dann festgelegt.

**Prüfung im Prototyp:** Zehn Saisons laufen ohne menschlichen Spieler durch. Ziele sind: Der Liga-Schnitt bleibt innerhalb von ±2 OVR stabil. Jedes Team wechselt pro Jahr 1–2 Starter. Rund 8 % der Spieler treten pro Jahr zurück. Kein Team gewinnt mehr als 3 Titel in Folge häufiger als in 1 von 10 Durchläufen.

> **Prototyp-Stand (27.11.2026, Python-Spiegel, Welt Seed 1, nur Tier 1):** Rücktritte im Schnitt 4,3 % pro Jahr (Ziel rund 8 %): Die Standarddatenbank ist jung (Schnitt rund 22 Jahre), und der Zuschlag „kein Vertragsangebot“ fehlt noch. Die Quote steigt von 1 % im ersten auf 7 % im zehnten Jahr. Der Liga-Schnitt steigt in den ersten Jahren um bis zu 3–4 OVR (junge Spieler trainieren Richtung Potential) und sinkt danach, größte Abweichung 5,2 OVR (Ziel ±2; LPL nach 10 Jahren 73,7 statt 78,9). Beide Ziele werden erst nach Verträgen und Transfers kalibriert (Entscheidung vom 27.11.2026). Ohne Transfers behalten Teams ihre Spieler bis zum Rücktritt; nach 10 Jahren sind 76 von 300 Stammspielern 30 oder älter. Die Debug-Szene prüft beide Ziele und meldet sie derzeit als [ABWEICHUNG]. Der Starterwechsel pro Team und die Titelserien werden noch nicht geprüft.

### Historie

Am Ende jedes Splits, Turniers und jeder Saison speichert das Spiel einen Schnappschuss. Die echten Werte zu speichern ist billiger und genauer, als sie später aus Teamergebnissen abzuleiten.

| Ebene | Was gespeichert wird |
| --- | --- |
| Spieler | Team, Rolle, OVR, alle Werte, Traits, Form, Spiele, K/D/A, Bewertung im Schnitt, MVPs, Top-3-Champions, Auszeichnungen |
| Team | Line-up, OVR im Schnitt, Chemistry, Coach, Platzierung, Siege und Niederlagen, Titel |
| Liga und Turnier | Tabelle, Bracket, Finals, Pick- und Banraten pro Champion, Meta-Tiers des Patches |

Das sind rund 7 Schnappschüsse pro Saison mit je etwa 30 Werten pro Spieler, zusammen 1–3 MB pro Saison. Daraus entstehen Karriereverläufe, All-Time-Statistiken, eine Hall of Fame und Auszeichnungen wie Split-MVP, All-Pro-Teams und Rookie des Splits.

## Standarddatenbank: erste Teams und Spieler

Die Standarddatenbank (Teams, Kader, Werte, Traits, Coaches) liegt im Godot-Projekt unter `data/default/*.csv` (derzeit `teams.csv` mit Coach und Start-Chemistry, `players.csv` mit allen Rohwerten inklusive Charisma und Potential), nicht in diesem Dokument. Dort wird sie gepflegt. Der [Simulator](https://claude.ai/artifact/XvmGdYHrTw5KKyvjQdMkFw) und seine `data.js` sind nur noch Referenz und werden nicht mehr angepasst. Hier stehen nur die Regeln, nach denen die Datenbank aufgebaut ist.

**Aufbau der Welt:**

- Alle Teams und Spieler sind fiktiv. Realnamen sind optional und können per CSV ergänzt werden.
- Tier-1-Ligen: LEC, LCS, CBLOL (mit argentinischen Teams und einzelnen Venezolanern), LPL, LCP und LCK. Spieler und Teamnamen folgen der Kultur der Region; koreanische Importspieler gibt es in allen Ligen, in der LEC nur wenige.
- In Korea tragen Teams Namen fiktiver Konzerne mit augenzwinkernden Firmennamen. Byeol Nebula und DT Signal sind die großen Rivalen.
- Spanische und französische Spieler sitzen vor allem in Tier 2 (LES, LFL).
- Tier 3 enthält die Community-Teams aus dem Discord und das Seniorenteam Silberrücken.
- Rund 95 % der Spieler in EMEA sprechen Englisch.
- Spielerinnen sind über eine Einstellung optional, auch ein komplettes Frauenteam ist möglich.

**Doppelrolle:** Eine Person kann zugleich Spieler und Staff sein. caedral hat Coaching-Erfahrung in Tier 1 und 2 und steht deshalb auch auf dem Mitarbeitermarkt: DRA 74, DEV 70, MOT 72, TAC 80, MAN 68, REP 82, Trait Spieler-Versteher. Wird er als Coach angeheuert, beendet er seine aktive Karriere. Das gilt allgemein für ältere Spieler mit hohem Macro und Charisma.

**Spielerinnen:** Geschlecht ist ein Datenfeld ohne Einfluss auf die Werte. Ziel ist, dass ein komplettes Frauenteam möglich ist; eine feste Quote gibt es nicht. Der Generator macht rund 8 % der neuen Spieler zu Spielerinnen. Als sanfte Regel achtet er beim Anlegen der Welt und bei den Rookies eines Jahres darauf, dass jede Rolle in jeder Region auf etwa 3 Spielerinnen kommt (Teams oder vereinslos in der SoloQ): Beim Anlegen kommen dafür Spielerinnen als Talente in den Pool, bei den Rookies wird ein Talent dieser Rolle eine Spielerin, ohne zusätzliche Talente. Nach Transfers wird nicht nachgefüllt; wechseln Spielerinnen auf natürliche Weise in andere Regionen, ist das in Ordnung. Spielerinnen sind eine Einstellung, standardmäßig an. Ist sie aus, erzeugt der Generator keine Spielerinnen und Trainerinnen. Die Spielerinnen der Standarddatenbank werden dann mit gleichen Werten und Gamertags als Spieler geführt, ihre Realnamen werden neu erzeugt.

### Coaches und Staff

Nicht jedes Team hat einen vollen Staff. Titeljäger leisten sich bis zu fünf Mitarbeiter, Sparkurs-Teams nur einen Head Coach. Marshmallowfunk hat in Tier 3 gar keinen. Ohne Head Coach gelten alle Coachwerte als 30. Die naheliegende Verstärkung wäre caedral.

### Namenspool

| Art | Noch freie Namen |
| --- | --- |
| Koreanische Kultur | Mugunghwa |
| Aus dem Chinesischen | Longjing |
| Vom Realnamen abgeleitet | TaeTae, MinJ, Haobro, KaiKai, Yutongg, Dohyunn |
| Aus dem Englischen | Ashfall, Lowtide, Sundial, Overcast |

Die übrigen Pool-Namen sind in den Tier-1-Kadern vergeben.

Der Generator nutzt dieselben vier Muster für neue Spieler: Kulturbegriffe der Herkunftsregion, Lehnwörter, Spielereien mit dem Realnamen (Verdopplung, Kürzel, angehängte Buchstaben) und englische Wörter.

> **Prototyp-Stand (27.11.2026):** Die Wörter und Namen dafür stehen in `data/default/names.csv` (je Sprache Vornamen, Nachnamen und Kulturbegriffe; Lehnwörter und englische Wörter für alle), die Gewichte der Muster in `generator.csv`. Begriffe, die schon Gamertags der Standarddatenbank sind, sind aus der Liste genommen; doppelte Gamertags verhindert der Generator zusätzlich. Ist die Einstellung Spielerinnen aus, erzeugt der Generator keine Spielerinnen; die Umwandlung der Spielerinnen der Standarddatenbank fehlt noch.

Vor einer Veröffentlichung werden alle Namen mit Leaguepedia abgeglichen, damit kein fiktiver Spieler oder Coach wie ein echter heißt. Kurze englische Wörter wie Apex oder Echo sind dabei am anfälligsten.

### Namensabgleich mit Leaguepedia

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

## CSV-Import

Die gesamte Welt wird aus sieben CSV-Dateien geladen. Die Standarddatenbank mit fiktiven Teams nutzt dasselbe Format. Wer echte Teams will, ersetzt oder ergänzt die Dateien.

**Regeln:**

- Trennzeichen ist das Komma, Listen innerhalb eines Feldes werden mit Semikolon getrennt.
- Die `id` verknüpft die Dateien. Gleiche `id` wie in der Standarddatenbank überschreibt, neue `id` fügt hinzu.
- Fehlende Werte werden generiert. Fehlen zum Beispiel `charisma` oder `potential`, würfelt das Spiel passend zu Alter und OVR.
- Rollen sind `TOP`, `JGL`, `MID`, `ADC`, `SUP`. Jedes Team braucht mindestens einen Spieler pro Rolle und höchstens 8 Spieler.
- Beim Import prüft das Spiel alles und zeigt eine Fehlerliste mit Zeilennummern, statt abzustürzen.

> **Prototyp-Stand:** Geladen werden nur `data/default/teams.csv` und `players.csv` im Exportformat des Web-Simulators: Teams über das Kürzel `short` verknüpft (`team_short` in players.csv), Coach-Werte als Spalten in teams.csv, Start-Chemistry `chem`, dazu `ovr` und `ovr_avg` nur zur Prüfung. Fehlende oder ungültige Zahlen werden als 0 übernommen und als Warnung gemeldet, nicht generiert. Jedes Team braucht genau 5 Spieler, einen pro Rolle; Abweichungen werden gemeldet. Dazu kommen `data/default/traits.csv` im Format unten (ohne `id`, Traits über den Namen verknüpft) und `data/default/leagues.csv` (seit 27.11.2026, Ligen über ihr Kürzel als `id` verknüpft; bisher nur die 6 Tier-1-Ligen und die Platzhalter-Liga `EMEA T3` für die zwei Tier-3-Teams der Standarddaten). staff.csv, champions.csv und chemistry.csv gibt es noch nicht. Seit 27.11.2026 (Schritt V1) gibt es optionale Spalten: teams.csv `budget`, `reputation`, `vorstand`; players.csv `reputation`, `professionalism`, `contract_end`, `salary`, `buyout`. Fehlen sie, erzeugt die Welt die Werte.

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

**leagues.csv** (teams = Teamzahl im Standard, teams\_einstellung = Teamzahl, wenn eine Einstellung sie ändert; format\_split1–3 = Format-Preset je Split im originalgetreuen Modus, noch nicht gebaute Formate als `geplant:name`; first\_stand, msi, worlds = feste Plätze ohne Zusatzplätze aus Turnieren; tier1\_modell = Verhalten im Modell „Wie 2026“: `franchise` (geschlossen) oder `gast` (Gastplätze werden in der Offseason verteidigt); gastplaetze = Zahl der Gastplätze; parent = Liga, in die Talente aufsteigen)

```csv
id,name,region,tier,teams,teams_einstellung,format_split1,format_split2,format_split3,first_stand,msi,worlds,tier1_modell,gastplaetze,parent
LCK,LCK,Korea,1,10,,geplant:lck_cup,lck,geplant:lck_legend_rise,2,2,3,franchise,0,
LPL,LPL,China,1,14,16,geplant:lpl_gruppen3,geplant:lpl_gruppen2,geplant:lpl_ascend_nirvana,2,2,3,franchise,0,
```

Die Spalte `league` in teams.csv enthält die `id` der Liga. Beim Laden meldet das Spiel unbekannte Ligen, abweichende Tiers, falsche Teamzahlen, unbekannte Formate und ein unbekanntes `parent` als Warnung.

**chemistry.csv** (optional; Start-Chemistry einzelner Paare, alle anderen starten nach den normalen Regeln)

```csv
player_a,player_b,chemistry
P101,P102,80
P102,P103,80
```

In players.csv darf `language` eine Liste sein, zum Beispiel `en;ko`.

Im LoL-Fanprojekt liefert die Standarddatenbank echte Champion-Namen. In der späteren eigenen Version wird nur champions.csv ausgetauscht.

## Prototyp-Plan & offene Fragen

Der erste Meilenstein ist kein Spiel, sondern ein Simulator: Zwei Teams aus CSV laden, ein Match simulieren und 10.000 Matches für die Kalibrierung laufen lassen. Erst wenn die Zahlen stimmen, lohnen sich Menüs.

1. **Sim-Kern im Web:** Eine HTML-Seite mit JavaScript. Sie lädt die CSV-Dateien, simuliert ein Match und zeigt Gold-Graph, Event-Log und Bewertungen. Ein Batch-Knopf rechnet die Kalibrierungstabelle. Erledigt am 15.11.2026.
2. **Saison-Loop:** Liga mit 10 Teams, Wochentakt, Form, Chemistry, Training und Playoffs. Noch ohne Transfers. Erster Stand am 15.11.2026 im Simulator: alle Tier-1-Ligen spielbar, Formate nach den echten Ligen 2026: LCK mit Runden 1–2 (doppelte Runde aller Teams) und Runden 3–4 in Legend und Rise Group, LPL mit Ascend und Nirvana Group, LEC, LCS, CBLOL und LCP mit einfacher Runde im Bo3 (LEC Versus und CBLOL Cup im Bo1). Top 6 in Bo5-Playoffs, Auszeichnungen für Split-MVP, All-Pro-Team, Rookie und größte Steigerung. Form reagiert verstärkt auf Bewertungen, Siege und Serien (Spanne zwischen Teams rund 30 Punkte), wirkt aber nur mit 1 Wertepunkt je 12 Formpunkte. Chemistry sinkt nach verlorenen Serien (Man-Management dämpft das, unter 50 bröckelt sie langsamer). Werte schwanken wöchentlich leicht. Bewertungen sind nach oben gestaucht (Sieger rund 77, Verlierer 65). Spieleransicht mit Werteverlauf und Trait-Tooltips. Noch nicht enthalten: Burnout, Konflikte, Meta-Patches, Wochenplan pro Spieler.
3. **GM-Modus:** Kader, Verträge, Coach, Transfermarkt und Vorstandsziele.
4. **Career-Modus:** Eigener Spieler, Wochenentscheidungen, Interviews, Vertragsangebote.
5. **Port nach Godot 4:** Der Sim-Kern wird 1:1 in GDScript übertragen. Die CSV-Dateien bleiben unverändert. Danach kommen UI, Speicherstände und Feinschliff. Erledigt am 20.11.2026: Match-Simulation, Saison-Loop und Playoffs 1:1 portiert und gegen Referenz-Seeds geprüft, dazu Match- und Saison-Bildschirm mit Turnierbaum. Die Standarddaten werden seitdem in `data/default/*.csv` gepflegt. Seit dem Trait-Abgleich am 27.11.2026 ist der Godot-Stand die Referenz für Prüfwerte, nicht mehr der Web-Simulator: Die Sollwerte in der Debug-Szene gelten ab diesem Stand. Offene Punkte stehen in `docs/BACKLOG.md`.
6. **Welt und Jahresablauf:** Alle Ligen parallel im Wochenkalender, drei Splits, First Stand, MSI, Worlds, Offseason mit Alterung, Rücktritten und Rookies, Auf- und Abstieg, Speicherstände.

**Entscheidungen:**

| Thema | Entscheidung |
| --- | --- |
| Name | Rift Manager bleibt |
| Draft | Einstellung: selbst draften mit Coach-Notizen oder der Coach draftet |
| Match-Darstellung | Zuerst Gold-Graph und Event-Log, später eine einfache 2D-Minimap |
| Meta-Patches | Ein Patch pro Monat |
| Burnout | Einstellung, standardmäßig an |
| Tier-1-Modell | Einstellung mit drei Stufen: Geschlossen, Wie 2026 (Standard), Offen. Tier 2 und 3 haben immer Auf- und Abstieg, je nach Region geregelt (siehe Jahresablauf) |
| Formate | Einstellung: Originalgetreu wie 2026 (Standard) oder Einheitlich, als Presets in den Daten |
| Alterung | Ab Ende 20 sinkt zuerst MEC, LAN schwächer; MAC, TEA, MEN wachsen; Trait Langlebig für Ausnahmekarrieren |
| Nachwuchs | Rookies regelmäßig generiert, zusätzlich Aufstieg aus der SoloQ |
| Spielerinnen | Einstellung, standardmäßig an |
| Spielerinnen ohne Quote | Ziel: ein komplettes Frauenteam ist möglich, keine feste Quote. Rund 8 % der Rookies; Mindestzahl 3 je Rolle und Region nur als sanfte Regel beim Anlegen der Welt und bei den Rookies eines Jahres, kein Nachfüllen nach Transfers; Prüfung nur als Info (05.12.2026) |
| Regionen | Sieben Regionen mit bis zu drei Stufen, rund 290 Teams (siehe Regionen und Ligen) |
| Konflikte | Einfache Ereignisse mit Folgen für Werte, im schlimmsten Fall Bank oder Wechselwunsch (siehe Konflikte) |
| Career-Start | Vereinslos in der SoloQ, Tryouts bei Tier-3-Teams |
| SoloQ | Eigene Ladder pro Region mit allen Spielern, Grundlage fürs Scouting |
| Scouting | Ungescoutete Werte als Spanne, eigener Scout im Staff |
| Staff | Markt für Head Coach, Assistant Coach, Analyst, Scout und Sportpsychologe; nicht jedes Team hat vollen Staff |
| Weltentwicklung | Alle Teams entwickeln sich nach denselben Regeln, KI-Manager machen Transfers |
| Historie | Schnappschüsse nach jedem Split, Turnier und jeder Saison |
| Traits als Daten | Traits werden in traits.csv gepflegt, aufgebaut aus programmierten Effekt-Bausteinen. Neue Traits aus vorhandenen Bausteinen brauchen keinen Code (20.11.2026) |
| Trait-Regeln | Traits folgen diesem Dokument (Rollenbedingungen, Bühnenangst nur international usw.), nicht mehr dem Web-Simulator (20.11.2026) |
| Late-Game-Monster | Wirkt ab Minute 30 (20.11.2026) |
| LPL-Größe | Standard 14 Teams (Ascend/Perseverance/Nirvana 6/4/4 wie 2026), die 2 überzähligen Teams spielen in der LPL-Academy-Liga. Einstellung „LPL mit 16 Teams“ mit Ascend/Nirvana 8/8 wie im Web-Simulator (20.11.2026) |
| Datenquelle | Standarddaten werden in data/default/*.csv gepflegt; der Web-Simulator ist nur noch Referenz für Formeln (20.11.2026) |
| Prüfwerte | Ab dem Trait-Abgleich (27.11.2026) ist der Godot-Stand die Referenz für Prüfwerte, nicht mehr der Web-Simulator |
| Trait-Abgleich | Traits wirken wie in diesem Dokument; Auslegung: Niederlage = verlorene Serie, Weak-Side-Spezialist volle Fokus-Hilfe, Roamer nur Nachbarlane (27.11.2026) |
| Druck in Turnieren | Druck und Playoffs in jeder Serie, deren Verlierer ausscheidet (K.-o., Lower Bracket, Grand Final, Swiss bei drohendem Aus); sonst wie reguläre Saison. Kontext international im ganzen internationalen Turnier. Gilt auch für künftige Ligaformate (27.11.2026) |
| Training in Turnierwochen | Teilnehmer bekommen je Turnierwoche einmal die Wochenentwicklung wie nach einer Ligawoche; Form, Chemistry und Statistik laufen nach Liga-Regeln (27.11.2026) |
| Turnierformate | Turniere aus wiederverwendbaren Bausteinen (Single/Double Elimination, Swiss, Gruppen, mehrstufig) als Daten-Presets; dieselben Bausteine später für Ligaformate (27.11.2026) |
| MSI-Bonus ohne zweiten Platz | Hat die First-Stand-Siegerregion keinen zweiten MSI-Platz (z. B. CBLOL), geht der Bonus an die Region des First-Stand-Finalisten (27.11.2026) |
| Worlds-Teams je Region | Bis zu 5 Teams einer Region sind gewollt, wenn MSI-Sieger und Zusatzplatz an dieselbe Region gehen (27.11.2026) |
| Roadmap | Offseason vor den originalgetreuen Ligaformaten (27.11.2026) |
| Kaderregel (Behelf) | Bis es Transfers und KI-Manager gibt: Für einen zurückgetretenen Stammspieler rückt der beste Vereinslose seiner Region auf dieser Rolle nach (27.11.2026) |
| Rookie-Startwerte | Annahme in generator.csv: Ziel-OVR 64 ± 5, Charisma 55 ± 15, 1–2 Start-Traits nach rookie_traits.csv (27.11.2026) |
| Rookie-Potential | Grundwert gleichverteilt 72–80 plus gleichverteilt ± 6 (realistisch 66–86); 1–2 % Generational Talents mit Potential 88–99 (in generator.csv: 1,5 %). Sonderereignisse, die das Potential später erhöhen, kommen später (27.11.2026) |
| Professionalität | Neuer verdeckter Spielerwert PRO (0–100): bremst Alterung, senkt Burnout-Zuwachs und Rücktrittschance, per Scouting als Spanne. Gesundheitswert mit Verletzungen optional für später (27.11.2026) |
| Rücktritt nach Abstieg | Ehemalige Tier-1-Stammspieler oder Spieler mit hoher Reputation, die nur Angebote aus Tier 2/3 bekommen, treten häufiger zurück; kommt mit den Verträgen (27.11.2026) |
| Kader | Mindestens 6 Spieler (5 Starter + mindestens 1 Ersatz), höchstens 8; die KI stellt je Rolle den besten auf (27.11.2026) |
| Verträge | 1–3 Jahre (Rookies 2), Ende immer in der Offseason, gestaffelte Enden in der Standarddatenbank (27.11.2026) |
| Buyout | Fester Buyout je Vertrag aus Marktwert und Laufzeit (Daten); mit Buyout darf der Spieler wechseln, wenn er will; darunter Verhandlung, Vorstandsprofil entscheidet mit (27.11.2026) |
| Transferfenster | Kleine Fenster vor Split 2 und 3 nur für Vereinslose und Bankspieler, nicht für Teams im laufenden Turnier (27.11.2026) |
| Finanzen | Jährliche Buchung in der Offseason; Startbudget und Sponsor-Basis je Liga als Daten, Sponsor = Basis × (0,6 + 0,8 × Team-REP/100), Preisgeld-Tabelle, kein Minus (27.11.2026) |
| Reputation | Spieler-REP am Start aus OVR, Alter und Liga; jährlich 30 % Annäherung an die Leistungs-REP (OVR, Titel, Awards, internationale Erfolge); Team-REP aus den letzten Platzierungen; Coach-REP vorerst fest (27.11.2026) |
| Professionalität (Formeln) | Start N(60; 15), begrenzt 10–95; Alterungsverluste × (1,25 − 0,5 × PRO/100); Rücktrittschance × (1,3 − 0,6 × PRO/100) (27.11.2026) |
| Nutzen U (Normierung) | Gehalt = min(1, Angebot/Forderung), seit 05.12.2026 bis 1,3 (Bieterwettbewerb); Teamstärke = (Team-OVR − 60)/30 begrenzt 0–1; Spielzeit 1 als Starter, 0,3 auf der Bank; Heimat 1/0,5/0; aktuelles Team +0,05 Treue-Bonus (27.11.2026); Heimat-Gewicht 0,25 statt 0,15 (05.12.2026) |
| KI-Bewertung gegen Regionen-Drift | Sprachbarriere: Bewertung − 0,15 × (1 − K/100); Preis-Maßstab = ein Sechstel des eigenen Gehaltsrahmens statt Ø-Gehalt der Liga (05.12.2026) |
| Wechsel zwischen Teams | Ablöse-Gebot je Vorstand (Buyout × 0,65–1,0); ab Buyout muss das Team annehmen, darunter Chance aus Vorstand, Ersatz und Starter/Ersatz; Ablöse direkt aufs Konto; Spieler wechselt bei U ≥ U im Team − Unzufriedenheit + 0,03; verdrängte Starter verkaufen statt auflösen; kleine Fenster vor Split 2 und 3; Importregel im Line-up (05.12.2026) |
| Sprachabzug und Stars (V6b) | Sprachabzug der KI −25 % je Jahr in der Region; Pokern vor der Verlängerung nur auf Stars (OVR 85+, REP 65+, mindestens +3 OVR, bezahlbar ohne den eigenen), nicht bei starkem eigenen Starter (88+) oder guter Saison (0,55+), höchstens 2 Teams je Star (bestes U), höchstens einmal je Team und Jahr, Rückkehr mit Treue-Bonus; Ambitions-Rabatt 15 % für Stars (OVR 85+, REP 50+) bei Titeljagd oder Platz 1–2 (05.12.2026) |
| Spielbonus | Je gespieltem Spiel 0,1 Trainingswochen Entwicklung (Playoffs/international × 1,5), Basistraining in der Welt × 0,8; Ziel: Starter mittlere Liga wie vorher, LPL-Starter ca. 12 % schneller als LCS-Starter, Ersatz ohne Einsatz ca. 20 % langsamer (05.12.2026) |
| Potential angenähert | Rookie-Potential 74–82 ± 6; junge Startwelt-Spieler bis 23 bekommen Potential = OVR + Abstand nach Alter (13 mit 17, −1,5 je Jahr, mindestens 2) ± 2, nie höher als in players.csv, Generationstalente ausgenommen (05.12.2026) |
| Saisonform (V6e, gebaut) | Zuschlag = Spanne (Split 1 ±1 bis Split 3/Worlds ±3) × (0,5 Spielerform + 0,5 Team-Moral); Form relativ zur erwarteten Note; Team-Moral aus Serien, Peaks, Crashouts, Titeln und frühem Aus, Chemistry und Traits dämpfen Verluste; Zug zur Mitte, Reset in der Offseason (05.12.2026). Ursprünglich geplant: temporärer OVR-Zuschlag −3 bis +3 aus Form, Moral und Chemistry, Verstärkung gegen Saisonende, Reset nach Worlds, Obergrenze und Zug zur Mitte; Markt bewertet den echten OVR; ersetzt bzw. skaliert die heutige Formwirkung im Match (05.12.2026) |
| Training normiert | In der Welt zählt jede Spielwoche wie Phasenwochen / Spielwochen des Splits (jede Liga trainiert wie 29 Wochen im Jahr); Form in der Offseason zur Hälfte zurück zur Mitte (05.12.2026) |
| Nachwuchs (V6c) | Reife-Schub in der Offseason für Spieler im Team bis 23: alle Werte + 5 % des Abstands zum Potential (zuerst 15 %, nach der Trainings-Normierung neu kalibriert); Vereinslose bis 21 ohne Wertverlust, SoloQ-Wachstum (MEC 12 %, LAN 6 % des Abstands) (05.12.2026) |
| Vereinslose verlieren an Wert | Ab einem Jahr ohne Vertrag nur 25 % der Reife (MAC/TEA/MEN) und je Jahr TEA −2,0, MAC −1,5, MEN −1,0, MEC/LAN −0,3, mit der Dauer bis × 2; kein Training ohne Team (05.12.2026) |
| Unzufriedenheit | Bank: 0,15 × (1 − Spielanteil/0,5) unter halbem Spielanteil; Gehalt: 0,2 × (Forderung/Gehalt − 1), begrenzt; senkt das U im aktuellen Team (05.12.2026) |
| Stars im Pool | Forderung Vereinsloser −8 % je Runde und −20 % je Jahr ohne Vertrag, mindestens 40 %; Star-Angebot über den Rahmen (ueber_rahmen_anteil × Kontostand je Vorstand) für mindestens 6 OVR über dem Starter, bei vollem Kader wird der verdrängte Starter abgegeben (05.12.2026) |
| Importe | `import_max` je Liga in leagues.csv (Standard 2 im Line-up); Muttersprache passend zur Region = Resident; Importe der Standarddatenbank starten mit 2 Jahren Residenz (27.11.2026) |
| Chemistry bei Wechseln | −8 Team-Chemistry je neuem Starter, bis Paar-Chemistry kommt (27.11.2026) |
| Coaches | Bleiben bis zum Mitarbeitermarkt (eigener Schritt) fest bei ihren Teams (27.11.2026) |
| Sollwerte bei neuen Systemen | Ab Vertragsende/Verlängerung kommen neue Sollwerte aus dem ersten Godot-Lauf statt aus dem Python-Spiegel, abgesichert durch Speichern = ohne Speichern, wochenweise = am Stück und Regel-Prüfungen (27.11.2026) |
| Titelserien-Prüfung | Eigene Langzeit-Szene (10 Durchläufe × 10 Jahre), nur bei Bedarf (27.11.2026) |
| Rookies ohne Tier 2/3 | Wechseln auf Bankplätze von Tier-1-Teams, vor allem Talentschmieden; mit Tier 2/3 zuerst dorthin (27.11.2026) |
| Vorstandsprofile verteilen | Spalte `vorstand` in teams.csv; fehlt sie: Titeljagd häufiger bei hoher Team-REP, Sparkurs bei kleinem Budget, Heimatverein bei einheitlicher Teamsprache (27.11.2026) |
| Weltentwicklung kalibrieren | Liga-Schnitt und Rücktrittsquote werden erst nach Verträgen und Transfers kalibriert; bis dahin meldet die Prüfung [ABWEICHUNG] (27.11.2026) |
| Defizit | Fällt ein Budget unter 0, gleicht der Vorstand bis 0 aus (Zuschuss in der Bilanz) (27.11.2026) |
| Rücklage-Obergrenze | Budget höchstens ruecklage_faktor × Jahresausgaben (je Vorstandsprofil in boards.csv, Standard 1,5); der Rest wird als Gewinn entnommen (27.11.2026) |
| Legendenstatus | Ab 3 großen Titeln (Split, First Stand, MSI, Worlds doppelt) verliert ein Spieler Reputation nur halb so schnell (27.11.2026) |
| Gehaltsrahmen | Verlängerungen und Verpflichtungen nur im Rahmen (Einnahmen − Staff) × 0,8 + Budget × 0,15, nach Zuschuss × 0,85 (Daten in market.csv) (29.11.2026) |
| Verlängerung | Team bietet nach Bedarf (Starter, Talente, Kaderminimum) zum Angebotsfaktor des Vorstands; Spieler nimmt an, wenn sein Nutzen U ≥ 0,6 ist (bis V5); Laufzeit nach Alter 3/2/1 Jahre (29.11.2026) |
| Transferrunden | Offseason-Wochen 2–5 je eine Runde, alle Teams bieten gleichzeitig; Vereinsloser nimmt das beste U ab 0,55, je Runde 0,1 weniger, sonst wartet er; Bieterwettbewerb bis zum zweithöchsten Höchstgebot; U-Gehalt bis 1,3; Upgrades ab 3 OVR und Upgrade-Schwelle je Vorstand; Importe gegen import_max im ganzen Kader; Notfallregel in Woche 6 (05.12.2026) |
| Spielerwert und Vereinslose | Starter werden nicht mehr immer gehalten: Spielerwert aus OVR, Saisonleistung, Reputation und Zukunft, gewichtet je Vorstandsprofil; ein bezahlbarer Vereinsloser mit um 0,08 höherer Bewertung (Spielerwert − Preis) ersetzt den eigenen Spieler; die Saisonleistung verschiebt die Forderung um bis zu ±15 % (29.11.2026) |
| Spielstände | JSON, mit gzip gepackt (`user://saves/<name>.json.gz`), daneben eine kleine Infodatei `<name>.meta.json` für die Liste. JSON statt Godot-Resource: robust gegen Umbenennungen im Code, kann beim Laden keinen Code ausführen, außerhalb von Godot lesbar. Versionsnummer im Spielstand; ältere Formate werden beim Laden migriert, neuere abgelehnt. Kommazahlen bitgenau, Zufallsgeneratoren mit Zustand, daher spielt eine geladene Welt exakt gleich weiter. Autosave am Ende jeder Phase als Einstellung, standardmäßig an (27.11.2026) |
| Lange Vorgänge | Weiterspielen, Speichern, Laden und Neue Welt laufen in einem Hintergrund-Thread (WorkerThreadPool), nicht schrittweise pro Frame: Speichern und Laden sind je ein großer Block, der sich nicht aufteilen lässt. Ein Overlay zeigt Fortschritt und, wo sinnvoll, „Abbrechen“ (hält nach der laufenden Woche an). Während ein Vorgang läuft, gehört die Welt allein dem Thread; alle Buttons und die Navigation sind gesperrt. Gleiche Rechnung in gleicher Reihenfolge, daher gleiche Ergebnisse wie synchron (27.11.2026) |
| Kalibrierte Formeln | Form, Chemistry als Teamwert, Notenstauchung 0,7, Teamfight-Kills und Fight-Takt wie im Simulator kalibriert; Ziele wie Chemistry pro Paar bleiben bestehen (20.11.2026) |

**Noch offen:**

- [x] Teams für LPL, LEC und die anderen Regionen: welche du selbst gestalten willst und welche der Generator übernimmt.
- [x] Namensabgleich mit Leaguepedia vor der ersten öffentlichen Version.
