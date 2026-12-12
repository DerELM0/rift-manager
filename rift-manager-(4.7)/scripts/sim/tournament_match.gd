class_name TournamentMatch
extends RefCounted
## Eine Paarung in einem Turnier-Baustein (Bracket, Swiss). Reine Daten.
##
## In Brackets kommen die Teams aus Quellen: Setzplatz, Sieger oder Verlierer einer
## anderen Paarung. Swiss setzt die Teams direkt.

## Platzhalter für ein Freilos. Eine Paarung mit Freilos wird nicht gespielt,
## das andere Team kommt kampflos weiter.
const BYE: String = "-"

## Nummer innerhalb des Bausteins (Reihenfolge = Spielreihenfolge in einem Schritt).
var id: int = 0
## "ko" (Single Elimination), "upper", "lower", "final" (Double Elimination)
## oder "swiss".
var bracket: String = ""
## Runde innerhalb des Brackets, ab 1.
var round_number: int = 0
## Anzeigename, z. B. "Halbfinale", "Lower Runde 2", "Runde 3 · 1-1".
var label: String = ""
## Quellen der beiden Teams (nur Brackets): {"kind": "seed"|"winner"|"loser", "ref": int}.
## seed: Index in den Setzplätzen; winner/loser: id einer anderen Paarung.
var src_a: Dictionary = {}
var src_b: Dictionary = {}
var best_of: int = 1
## Der Verlierer scheidet aus. Dann gelten Druck und Playoffs (siehe Season.play_series).
var elimination: bool = false
## Kürzel der Teams: "" = noch offen, BYE = Freilos.
var team_a: String = ""
var team_b: String = ""
## Gespielte Serie, null solange offen oder bei Freilos.
var series: Season.Series = null
var winner: String = ""
var loser: String = ""
## Schritt des Bausteins, in dem gespielt wurde (ab 1), und Turnierwoche (ab 1).
var step: int = 0
var week: int = 0


## Beide Teams stehen fest, kein Freilos, noch nicht gespielt.
func is_ready() -> bool:
	return not team_a.is_empty() and not team_b.is_empty() and team_a != BYE and team_b != BYE \
			and winner.is_empty()


func is_decided() -> bool:
	return not winner.is_empty()


## Paarung mit Freilos (wird nicht angezeigt und nicht gespielt).
func is_bye() -> bool:
	return team_a == BYE or team_b == BYE
