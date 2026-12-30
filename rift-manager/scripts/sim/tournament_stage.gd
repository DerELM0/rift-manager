class_name TournamentStage
extends RefCounted
## Basis aller Turnier-Bausteine (eine Stufe eines Turniers). Reine Logik.
##
## Bausteine (Feld "type" in der Konfiguration):
##   "single_elim"  BracketStage, K.-o. mit beliebiger Teamzahl (Freilose für die Besten)
##   "double_elim"  BracketStage, Upper/Lower Bracket, Grand Final ("advance": 1)
##                  oder Gruppenmodus ohne Grand Final ("advance": 2)
##   "swiss"        SwissStage, Paarung nach Bilanz
##   "groups"       GroupStage, mehrere Gruppen mit je einem der Bausteine oben
##
## Ablauf: play_step() spielt alle Paarungen, die gerade spielbar sind (eine
## „Runde“). Ist die Stufe fertig, liefert advancing() die Teams für die nächste
## Stufe (in Setzreihenfolge) und placements() die Platzierung aller Teams.

## Anzeigename, z. B. "Gruppenphase", "Gruppe A", "K.-o.-Phase".
var name: String = ""
## Konfiguration aus dem Preset (siehe Tournament.PRESETS).
var config: Dictionary = {}
## Teams beim Start der Stufe, Setzplatz 1 zuerst.
var seeds: Array[String] = []
## Anzahl gespielter Schritte.
var steps_played: int = 0
## Angehaltener Schritt (GM2, Anhalten vor eigenen Serien): −1 = keiner, sonst ist der
## Schritt noch nicht fertig (bei Gruppen: Index der Gruppe, in der es weitergeht).
var open_step: int = -1


## Angelegt werden Bausteine mit Tournament.make_stage() (die Basisklasse kennt
## ihre Unterklassen nicht).


## Runden eines K.-o.-Baums für n Teams (Zweierpotenz aufgerundet).
static func rounds_for(team_count: int) -> int:
	var size: int = 1
	var rounds: int = 0
	while size < team_count:
		size *= 2
		rounds += 1
	return maxi(1, rounds)


## Geschätzte Zahl der Schritte für eine Stufe, die noch nicht angelegt ist
## (für die Verteilung auf Wochen; darf höher, aber nicht niedriger liegen).
static func estimate_steps(stage_config: Dictionary, team_count: int) -> int:
	match str(stage_config.get("type", "")):
		"single_elim":
			return rounds_for(team_count)
		"double_elim":
			var r: int = rounds_for(team_count)
			return 2 * r - 1 + (1 if int(stage_config.get("advance", 1)) == 1 else 0)
		"swiss":
			return int(stage_config.get("wins", 3)) + int(stage_config.get("losses", 3)) - 1
		"groups":
			var groups: int = maxi(1, int(stage_config.get("groups", 1)))
			return estimate_steps(stage_config.get("group", {}), ceili(float(team_count) / groups))
	return 1


## Anzahl Teams, die eine Stufe weitergibt (für die Schätzung der nächsten Stufe).
static func estimate_advancing(stage_config: Dictionary, team_count: int) -> int:
	match str(stage_config.get("type", "")):
		"single_elim":
			return 1
		"double_elim":
			return int(stage_config.get("advance", 1))
		"swiss":
			return team_count / 2
		"groups":
			return int(stage_config.get("groups", 1)) * estimate_advancing(stage_config.get("group", {}), 0)
	return 1


# --- Von den Bausteinen zu überschreiben ------------------------------------

## Wird nach dem Anlegen aufgerufen (Paarungen bauen, Auslosung).
func setup(_tournament: Tournament, _index: int) -> void:
	pass


## Spielt alle gerade spielbaren Paarungen. false, wenn nichts zu spielen war oder vor einer
## eigenen Serie gehalten wird (Season.is_waiting); der nächste Aufruf macht dort weiter.
func play_step(_tournament: Tournament) -> bool:
	return false


func is_done() -> bool:
	return true


## Noch offene Schritte (genau oder etwas zu hoch geschätzt).
func remaining_steps() -> int:
	return 0


## Teams, die weiterkommen, in Setzreihenfolge. Leer, solange die Stufe läuft.
func advancing() -> Array[String]:
	return []


## Platzierung aller Teams der Stufe (Weitergekommene zuerst, dann wer später
## ausgeschieden ist). Bei gleichem Ausscheiden entscheidet der Setzplatz.
func placements() -> Array[String]:
	return []


## Alle Paarungen in Spielreihenfolge (bei Gruppen: aller Gruppen).
func all_matches() -> Array[TournamentMatch]:
	return []


## Alle Paarungen, die ein Team gespielt hat (ohne Freilose).
func matches_of(short: String) -> Array[TournamentMatch]:
	var result: Array[TournamentMatch] = []
	for m: TournamentMatch in all_matches():
		if m.series != null and (m.team_a == short or m.team_b == short):
			result.append(m)
	return result


# --- Hilfen für die Bausteine -----------------------------------------------

## Vor dieser Paarung anhalten (GM2, siehe Season.pause_before)?
func _pause_before(tournament: Tournament, m: TournamentMatch) -> bool:
	return tournament.engine.pause_before(m.team_a, m.team_b, m.best_of,
			"%s · %s" % [name, m.label] if not m.label.is_empty() else name)


## Spielt eine Paarung über das Turnier und trägt das Ergebnis ein.
func _play_match(tournament: Tournament, m: TournamentMatch) -> void:
	m.series = tournament.play_series(m.team_a, m.team_b, m.best_of, m.elimination)
	m.winner = m.series.winner
	m.loser = m.team_b if m.winner == m.team_a else m.team_a
	m.step = steps_played
	m.week = tournament.weeks_played + 1


## Sortiert Teams nach „später ausgeschieden zuerst“, dann nach Setzplatz.
## out_step: Kürzel -> Schritt des Ausscheidens.
func _sort_by_elimination(teams: Array[String], out_step: Dictionary) -> Array[String]:
	var sorted: Array = RiftSim.stable_sort(teams, func(x: String, y: String) -> bool:
		var sx: int = int(out_step.get(x, 0))
		var sy: int = int(out_step.get(y, 0))
		if sx != sy:
			return sx > sy
		return seeds.find(x) < seeds.find(y))
	var result: Array[String] = []
	result.assign(sorted)
	return result
