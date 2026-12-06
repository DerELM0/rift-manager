class_name WorldQuery
extends RefCounted
## Lese-Hilfen für die Oberfläche (Plan UI, Abschnitt 2.1): Spieler und Teams finden,
## Liga-Mitte je Wert, Saisonstatistik, letzte Spiele, Karriere und Titel. Ohne Nodes,
## ändert nichts an der Welt (nur lesen).
##
## Wo der aktuelle Stand eines Teams steht: Läuft ein Split, spielt die Liga mit Kopien
## in der Saison (WorldLeague.season); läuft ein Turnier, spielen die Teilnehmer mit
## Kopien im Turnier. Sonst gilt WorldLeague.teams. current_team() wählt die richtige Kopie.

## Werte in der Reihenfolge von Player.stats(), mit Kürzel und Namen für die Anzeige.
const STAT_KEYS: Array[String] = ["MEC", "LAN", "MAC", "TEA", "MEN"]
const STAT_NAMES: Array[String] = ["Mechanics", "Laning", "Macro", "Teamwork", "Mental"]
const ROLE_NAMES: Dictionary[String, String] = {
	"TOP": "Top", "JGL": "Jungle", "MID": "Mid", "ADC": "ADC", "SUP": "Support",
}


# --- Teams --------------------------------------------------------------------

## Das laufende Turnier der aktuellen Phase (noch nicht fertig), sonst null.
static func running_tournament(world: World) -> Tournament:
	var phase: Dictionary = world.current_phase()
	if not phase.has("tournament"):
		return null
	var t: Tournament = world.get_tournament(world.year, phase["tournament"])
	return t if t != null and not t.done else null


## Aktueller Stand eines Teams (siehe oben), oder null.
static func current_team(world: World, short: String) -> Team:
	var wl: World.WorldLeague = league_of(world, short)
	if wl == null:
		return null
	if wl.season != null and wl.season.get_team(short) != null:
		return wl.season.get_team(short).team
	var t: Tournament = running_tournament(world)
	if t != null and t.engine != null and t.engine.get_team(short) != null:
		return t.engine.get_team(short).team
	for team: Team in wl.teams:
		if team.short == short:
			return team
	return null


## Alle Teams einer Liga im aktuellen Stand, in der Reihenfolge der Liga.
static func current_teams(world: World, wl: World.WorldLeague) -> Array[Team]:
	var result: Array[Team] = []
	for team: Team in wl.teams:
		var current: Team = current_team(world, team.short)
		result.append(current if current != null else team)
	return result


## Liga eines Teams, oder null.
static func league_of(world: World, short: String) -> World.WorldLeague:
	for wl: World.WorldLeague in world.leagues:
		for team: Team in wl.teams:
			if team.short == short:
				return wl
	return null


## Liga einer Region (für Vereinslose), oder null.
static func league_of_region(world: World, region: String) -> World.WorldLeague:
	for wl: World.WorldLeague in world.leagues:
		if wl.league.region == region:
			return wl
	return null


## Saison-Eintrag des Teams in der laufenden bzw. letzten Liga-Saison, oder null.
static func season_team(world: World, short: String) -> SeasonTeam:
	var wl: World.WorldLeague = league_of(world, short)
	if wl == null:
		return null
	var s: Season = wl.latest_season()
	return s.get_team(short) if s != null else null


## Tabellenplatz in der laufenden bzw. letzten Liga-Saison (ab 1), 0 = unbekannt.
static func table_place(world: World, short: String) -> int:
	var wl: World.WorldLeague = league_of(world, short)
	if wl == null or wl.latest_season() == null:
		return 0
	var table: Array[SeasonTeam] = wl.latest_season().standings()
	for i: int in table.size():
		if table[i].short() == short:
			return i + 1
	return 0


# --- Spieler --------------------------------------------------------------------

## Sucht einen Spieler über den Gamertag in allen Teams (aktueller Stand) und bei den
## Vereinslosen. Ergebnis: {"player": Player, "team": Team oder null, "region": String,
## "league": World.WorldLeague oder null}; leer, wenn es ihn nicht gibt.
static func find_player(world: World, tag: String) -> Dictionary:
	for wl: World.WorldLeague in world.leagues:
		for team: Team in current_teams(world, wl):
			for p: Player in team.players:
				if p.display_name() == tag:
					return {"player": p, "team": team, "region": wl.league.region, "league": wl}
	for region: String in world.regions():
		for p: Player in world.free_agents_in(region):
			if p.display_name() == tag:
				return {"player": p, "team": null, "region": region, "league": league_of_region(world, region)}
	return {}


## Status für die Anzeige: "Starter", "Ersatz" oder "vereinslos seit 2027".
static func status(player: Player, team: Team) -> String:
	if team == null:
		return "vereinslos seit %d" % player.free_since if player.free_since > 0 else "vereinslos"
	return "Starter" if team.is_starter(player) else "Ersatz"


## Liga-Mitte: für jeden Wert (STAT_KEYS, dazu "OVR") das untere und obere Quartil der
## Starter derselben Rolle in der Liga: {"MEC": [q25, q75], …}. Leer ohne Daten.
static func league_band(world: World, wl: World.WorldLeague, role: String) -> Dictionary:
	if wl == null:
		return {}
	var columns: Array = [[], [], [], [], [], []]
	for team: Team in current_teams(world, wl):
		var p: Player = team.get_player(role)
		if p == null:
			continue
		var stats: Array[float] = p.stats()
		for i: int in 5:
			columns[i].append(stats[i])
		columns[5].append(p.overall())
	if columns[0].is_empty():
		return {}
	var result: Dictionary = {}
	for i: int in 6:
		var values: Array = columns[i]
		values.sort()
		var key: String = STAT_KEYS[i] if i < 5 else "OVR"
		result[key] = [_quantile(values, 0.25), _quantile(values, 0.75)]
	return result


static func _quantile(sorted_values: Array, q: float) -> float:
	if sorted_values.size() == 1:
		return float(sorted_values[0])
	var pos: float = q * (sorted_values.size() - 1)
	var lo: int = floori(pos)
	var hi: int = mini(lo + 1, sorted_values.size() - 1)
	return lerpf(float(sorted_values[lo]), float(sorted_values[hi]), pos - lo)


## Potential als Sterne (0,5 bis 5 in halben Schritten): 50 → 1 Stern, 90 → 5 Sterne.
static func potential_stars(potential: int) -> float:
	return clampf(roundf((potential - 42.0) / 9.6 * 2.0) / 2.0, 0.5, 5.0)


# --- Saisons des Jahres -----------------------------------------------------------

## Wettbewerbe des laufenden Jahres, in denen das Team spielt oder spielte, in der
## Reihenfolge des Kalenders: [{"label": "LCK Split 2" bzw. "MSI", "season", "tournament"}].
static func seasons_of_year(world: World, short: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var wl: World.WorldLeague = league_of(world, short)
	for phase: Dictionary in World.PHASES:
		var s: Season = null
		var tournament: Tournament = null
		if int(phase.get("split", 0)) > 0 and wl != null:
			var rec: World.SplitRecord = wl.record_for(world.year, int(phase["split"]))
			if rec != null and rec.season != null:
				s = rec.season
			elif wl.season != null and world.current_phase()["id"] == phase["id"]:
				s = wl.season
		elif phase.has("tournament"):
			tournament = world.get_tournament(world.year, phase["tournament"])
			if tournament != null and tournament.engine != null:
				s = tournament.engine
		if s != null and s.get_team(short) != null:
			var label: String = phase["name"] if tournament != null else "%s %s" % [wl.id(), phase["name"]]
			result.append({"label": label, "season": s, "tournament": tournament})
	return result


## Saisonstatistik eines Spielers je Wettbewerb des Jahres:
## [{"label", "games", "kills", "deaths", "assists", "avg", "mvps"}].
static func season_lines(world: World, tag: String, short: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry: Dictionary in seasons_of_year(world, short):
		var sp: SeasonPlayer = _season_player(entry["season"], short, tag)
		if sp == null or sp.games == 0:
			continue
		result.append({"label": entry["label"], "games": sp.games, "kills": sp.kills, "deaths": sp.deaths,
				"assists": sp.assists, "avg": sp.average_grade(), "mvps": sp.mvps})
	return result


static func _season_player(s: Season, short: String, tag: String) -> SeasonPlayer:
	var st: SeasonTeam = s.get_team(short)
	if st == null:
		return null
	for sp: SeasonPlayer in st.players:
		if sp.player.display_name() == tag:
			return sp
	return null


## Die letzten n Spiele eines Spielers im laufenden Jahr, ältestes zuerst:
## [{"label", "grade", "opponent", "won", "mvp"}]. Liga- und Turnierspiele.
static func recent_games(world: World, tag: String, short: String, n: int = 5) -> Array[Dictionary]:
	var games: Array[Dictionary] = []
	for group: Dictionary in recent_series(world, tag, short, n):
		for g: Dictionary in group["games"]:
			games.append({"label": group["label"], "grade": g["grade"], "opponent": group["opponent"],
					"won": g["won"], "mvp": g["mvp"]})
	return games


## Die letzten n Spiele eines Spielers im laufenden Jahr, nach Serie gruppiert, älteste
## Serie zuerst: [{"label" (Wettbewerb), "stage" (z. B. "Woche 3", "Playoffs · Finale"),
## "series" (Season.Series), "side" ("A"/"B"), "opponent" (Kürzel), "games":
## [{"index" (0-basiert in der Serie), "grade", "won", "mvp"}]}]. Die erste Serie kann
## nur teilweise drin sein, wenn die n Spiele mitten in ihr beginnen.
static func recent_series(world: World, tag: String, short: String, n: int = 5) -> Array[Dictionary]:
	var groups: Array[Dictionary] = []
	for entry: Dictionary in team_series_of_year(world, short):
		var ser: Season.Series = entry["series"]
		var side: String = entry["side"]
		var games: Array[Dictionary] = []
		for i: int in ser.games.size():
			var game: MatchResult = ser.games[i]
			for r: MatchResult.PlayerRating in game.ratings.get(side, []):
				if r.player != null and r.player.display_name() == tag:
					games.append({"index": i, "grade": r.grade, "won": game.winner == side, "mvp": r.name == game.mvp})
		if not games.is_empty():
			var group: Dictionary = entry.duplicate()
			group["games"] = games
			groups.append(group)
	# von hinten n Spiele nehmen
	var result: Array[Dictionary] = []
	var left: int = n
	for i: int in range(groups.size() - 1, -1, -1):
		if left <= 0:
			break
		var group: Dictionary = groups[i]
		var games: Array = group["games"]
		if games.size() > left:
			group["games"] = games.slice(games.size() - left)
		left -= (group["games"] as Array).size()
		result.push_front(group)
	return result


## Alle gespielten Serien eines Teams im laufenden Jahr in Spielreihenfolge:
## [{"label", "stage", "series", "side", "opponent"}]. Ligen: reguläre Saison, dann
## Playoffs; Turniere: Stufen in Reihenfolge.
static func team_series_of_year(world: World, short: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry: Dictionary in seasons_of_year(world, short):
		for item: Dictionary in competition_series(entry["season"], entry.get("tournament") as Tournament):
			var ser: Season.Series = item["series"]
			if ser.a != short and ser.b != short:
				continue
			var side: String = "A" if ser.a == short else "B"
			result.append({"label": entry["label"], "stage": item["stage"], "series": ser, "side": side,
					"opponent": ser.b if side == "A" else ser.a})
	return result


## Alle gespielten Serien eines Wettbewerbs in Spielreihenfolge: [{"stage", "series"}].
## Liga-Saison (tournament = null): Wochen, dann Playoffs. Turnier: Stufen, je Stufe
## nach Schritt.
static func competition_series(s: Season, tournament: Tournament = null) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if tournament != null:
		for st: TournamentStage in tournament.stages:
			var matches: Array[TournamentMatch] = st.all_matches()
			matches.sort_custom(func(x: TournamentMatch, y: TournamentMatch) -> bool:
				return x.step < y.step or (x.step == y.step and x.id < y.id))
			for m: TournamentMatch in matches:
				if m.series != null and not m.series.games.is_empty():
					result.append({"stage": "%s · %s" % [st.name, m.label] if not m.label.is_empty() else st.name,
							"series": m.series})
		return result
	if s == null:
		return result
	for w: Season.Week in s.results:
		for day: Array in w.days:
			for v: Variant in day:
				var ser: Season.Series = v as Season.Series
				if ser != null and not ser.games.is_empty():
					result.append({"stage": "Woche %d" % w.number, "series": ser})
	if s.playoffs != null:
		for r: Season.PlayoffRound in s.playoffs.rounds:
			for ser: Season.Series in r.series:
				if ser != null and not ser.games.is_empty():
					result.append({"stage": "Playoffs · " + r.name, "series": ser})
	return result


# --- Karriere und Titel ---------------------------------------------------------

## Karriere je Jahr aus den Schnappschüssen der Chronik (vor der Alterung) plus der
## aktuelle Stand: [{"year", "team", "age", "ovr", "stats": [5 Werte]}], ältestes zuerst.
static func career(world: World, tag: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for rec: World.YearRecord in world.year_records:
		for row: Variant in rec.snapshot:
			var r: Array = row
			if r.size() >= 11 and str(r[0]) == tag:
				result.append({"year": rec.year, "team": str(r[1]), "age": int(r[4]), "ovr": float(r[5]),
						"stats": [float(r[6]), float(r[7]), float(r[8]), float(r[9]), float(r[10])]})
				break
	return result


## Titel eines Teams: Liga-Meisterschaften und internationale Turniere, neuestes zuerst.
## ["2027 · LCK Split 2", "2027 · MSI", …]
static func team_titles(world: World, short: String) -> Array[String]:
	var result: Array[String] = []
	var wl: World.WorldLeague = league_of(world, short)
	if wl != null:
		for rec: World.SplitRecord in wl.records:
			if rec.champion == short:
				result.append("%d · %s Split %d" % [rec.year, rec.league_id, rec.split])
	for t: Tournament in world.tournaments:
		if t.done and t.champion == short:
			result.append("%d · %s" % [t.year, t.name])
	# Ältere Jahre: Splits stehen nur noch in der Chronik
	for yr: World.YearRecord in world.year_records:
		if wl != null and yr.champions.has(wl.id()):
			var champs: Array = yr.champions[wl.id()]
			for i: int in champs.size():
				var label: String = "%d · %s Split %d" % [yr.year, wl.id(), i + 1]
				if str(champs[i]) == short and not result.has(label):
					result.append(label)
	result.sort()
	result.reverse()
	return result


## Erfolge eines Spielers aus honors als Text, z. B. "2× Liga-Titel, 1× MSI".
static func honors_text(player: Player) -> String:
	var names: Dictionary = {"liga_titel": "Liga-Titel", "first_stand": "First Stand", "msi": "MSI",
			"worlds": "Worlds", "mvp": "MVP", "all_pro": "All-Pro"}
	var parts: PackedStringArray = []
	for key: String in names:
		var count: int = int(player.honors.get(key, 0))
		if count > 0:
			parts.append("%d× %s" % [count, names[key]])
	return ", ".join(parts) if not parts.is_empty() else "–"
