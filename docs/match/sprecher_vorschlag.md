# Vorschlag: die zwei Stimmen der Übertragung (M1)

Stand: 02.01.2027. Die Namen entscheidest du. Im Spiel stehen sie in `rift-manager/data/default/casters.csv`, Spalte `aktiv`: 1 = am Mikrofon, je Rolle genau eine Person. Vorläufig ist Paar 1 aktiv.

## Rollen

| | Kommentator | Experte |
| --- | --- | --- |
| Aufgabe | erzählt, was gerade passiert | erklärt, warum es passiert ist |
| Art | laut, schnell, mit dem Herzen dabei | trocken, genau, lobt sparsam |
| Sätze | kurze Ausrufe, Namen zuerst | ein ruhiger Satz, gern mit Pointe |
| Beispiel | „Drei! Drei Kills für Cipher! Hört ihr dieses Publikum?“ | „Titan für DT Signal. Kampf gewinnen, Objective nehmen, so einfach klingt das.“ |
| Beispiel | „Immer noch kein Kill! Diese Ruhe hält doch kein Mensch aus!“ | „Kein Kill, kaum Fehler. Schönes Spiel, sagt der Kenner.“ |

Beide sprechen sich gelegentlich an: „Kurz durchatmen, Vera Stein! Mir zittern die Hände!“

## Namen

| Paar | Kommentator | Experte | Wirkung |
| --- | --- | --- | --- |
| 1 (Empfehlung) | **Toni Falk** | **Vera Stein** | Kurz und gut zu merken. Falk für das Tempo, Stein für die Ruhe |
| 2 | **Mika Donner** | **Henrik Kühl** | Die Namen sagen die Persönlichkeit, etwas comichafter |
| 3 | **Leo Brandt** | **Ida Nordmann** | Am klassischsten: Stadionstimme und ehemaliger Coach |

Die Paare lassen sich mischen. Eigene Namen gehen genauso.

## Eigene Wendungen

In `commentary.csv` steht in der Spalte `sprecher` normalerweise die Rolle. Steht dort die Kennung einer Person (z. B. `falk`), kommt die Zeile nur, wenn diese Person am Mikrofon sitzt. Solche Zeilen gibt es noch keine; sie lohnen sich, sobald die Namen feststehen.
