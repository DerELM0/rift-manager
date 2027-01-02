class_name MatchSim
extends RefCounted
## Match-Simulation, 1:1 portiert aus web-sim/sim.js (simulateGame, simulateSeries).
## Kennt keine Szenen oder Nodes.
##
## Gleicher Seed und gleiche Teams ergeben exakt dasselbe Spiel wie im Web-Simulator.
## Deshalb ist die Reihenfolge der Zufallszahlen genau wie im Original. Wer hier
## etwas umstellt, ändert alle Ergebnisse.
##
## Aufruf:
##   var result: MatchResult = MatchSim.simulate_game(team_a, team_b, {}, 42)
##
## Optionen (opt), wie im Original:
##   "pressure": bool        Druckspiel (Playoffs, Entscheidungsspiel). Dann gilt der
##                           Trait-Kontext "druck" (z. B. Clutch Player, Choker).
##   "international": bool   Internationales Turnier, Trait-Kontext "international"
##                           (z. B. Bühnenangst). Wird noch nirgends gesetzt.
##   "planA", "planB": String Jungle-Plan erzwingen: "Top", "Mid", "Bot", "Objectives"
##                           oder "Auto" (= automatisch, wie wenn nichts angegeben ist).
##   "consts": Dictionary    Überschreibt einzelne Werte aus RiftSim.DEFAULTS.
##
## Die Simulation läuft in vier Phasen: Draft, Laning (bis Minute 14),
## Midgame-Objectives (Minute 15–24) und Teamfights bis zur Base.

## Farm-Gold pro Minute je Rolle.
const FARM: Dictionary = {"TOP": 320, "JGL": 290, "MID": 340, "ADC": 360, "SUP": 210}
## Gewicht jeder Rolle beim Macro-Wert des Teams.
const MACRO_WEIGHT: Dictionary = {"TOP": 1.0, "JGL": 1.5, "MID": 1.0, "ADC": 1.0, "SUP": 1.25}
const LANES: Array[String] = ["Top", "Mid", "Bot"]
## Eigene Lane je Rolle (für den Trait-Baustein roam).
const OWN_LANE: Dictionary = {"TOP": "Top", "MID": "Mid", "ADC": "Bot", "SUP": "Bot"}
## Nachbarlanes auf der Karte (Top und Bot grenzen an Mid).
const NEIGHBOR_LANES: Dictionary = {"Top": ["Mid"], "Mid": ["Top", "Bot"], "Bot": ["Mid"]}
## Midgame-Objectives: [Minute, Kennung (begriffe.csv), Gold].
const OBJECTIVES: Array = [
	[15, "guardian", 600], [17, "drake", 300], [20, "tower", 550], [22, "drake", 300], [24, "tower", 550],
]


## Ein Spieler mit seinen effektiven Werten für dieses eine Spiel.
class PreparedPlayer extends RefCounted:
	var p: Player = null
	var role: String = ""
	## Index in RiftSim.ROLES, für die Match-Ereignisse.
	var slot: int = 0
	## Effektive Werte [Mechanics, Laning, Macro, Teamwork, Mental] für dieses Spiel.
	var s: Array[float] = []
	## Tagesform-Abweichung (Zufall, abhängig von Mental).
	var d: float = 0.0
	## Kommunikationswert K.
	var comm: float = 0.0
	## Overall aus den effektiven Werten.
	var ovr: float = 0.0
	var kills: int = 0
	var deaths: int = 0
	var assists: int = 0
	var gold: float = 500.0


## Ein Team mit seinen vorbereiteten Spielern.
class PreparedTeam extends RefCounted:
	var team: Team = null
	var coach: Coach = null
	var chem: float = 0.0
	## Spieler in Rollenreihenfolge TOP, JGL, MID, ADC, SUP.
	var ps: Array[PreparedPlayer] = []

	func by(role: String) -> PreparedPlayer:
		return ps[RiftSim.ROLES.find(role)]

	## Die Spieler des Teams (für Team-Boni aus Traits).
	func players() -> Array[Player]:
		var result: Array[Player] = []
		for pp: PreparedPlayer in ps:
			result.append(pp.p)
		return result


# Zustand eines laufenden Spiels (eine MatchSim-Instanz pro Spiel).
var _c: Dictionary = {}
var _opt: Dictionary = {}
var _rng: RiftSim.Rng = null
var _a: PreparedTeam = null
var _b: PreparedTeam = null
var _events: Array[MatchEvent] = []
var _seed: int = 0
var _draft: Dictionary = {}
## Golddifferenz A − B (immer eine ganze Zahl, als float wegen der Formeln).
var _gd: float = 0.0
var _gold_at: Array[int] = []
var _minute: int = 14
var _drakes: Dictionary = {"A": 0, "B": 0}
var _titan_buff: Dictionary = {"A": -1, "B": -1}




# --- Öffentliche Funktionen -------------------------------------------------

## Simuliert ein Spiel (simulateGame). Gibt null zurück, wenn ein Team nicht
## genau einen Spieler pro Rolle hat (das Original würde dann abstürzen).
static func simulate_game(team_a: Team, team_b: Team, opt: Dictionary = {}, seed_value: int = 0) -> MatchResult:
	for team: Team in [team_a, team_b]:
		for role: String in RiftSim.ROLES:
			if team.get_player(role) == null:
				push_warning("MatchSim: Team %s hat keinen Spieler auf %s, Spiel nicht simuliert." % [team.short, role])
				return null
	var sim: MatchSim = MatchSim.new()
	return sim._run(team_a, team_b, opt, seed_value)


## Simuliert eine Serie (simulateSeries), z. B. best_of = 3 für ein Bo3.
## Spiel i bekommt den Seed seed + i * 7919. Im Entscheidungsspiel einer Serie
## (beide Teams eins vor dem Sieg) gilt automatisch "pressure".
static func simulate_series(team_a: Team, team_b: Team, best_of: int, opt: Dictionary = {}, seed_value: int = 0) -> SeriesResult:
	var result := SeriesResult.new()
	var need: int = ceili(best_of / 2.0)
	var i: int = 0
	while result.wins_a < need and result.wins_b < need:
		var decider: bool = result.wins_a == need - 1 and result.wins_b == need - 1
		var game_opt: Dictionary = opt.duplicate()
		game_opt["pressure"] = bool(opt.get("pressure", false)) or (best_of > 1 and decider)
		var game: MatchResult = simulate_game(team_a, team_b, game_opt, (seed_value + i * 7919) & 0xFFFFFFFF)
		if game == null:
			return result
		result.games.append(game)
		if game.winner == "A":
			result.wins_a += 1
		else:
			result.wins_b += 1
		i += 1
	return result


# --- Ablauf eines Spiels ----------------------------------------------------

func _run(team_a: Team, team_b: Team, opt: Dictionary, seed_value: int) -> MatchResult:
	_opt = opt
	_c = RiftSim.merge_consts(opt.get("consts", {}))
	_seed = seed_value
	_rng = RiftSim.make_rng(seed_value)
	_a = _prep_team(team_a)
	_b = _prep_team(team_b)
	_gold_at.resize(61)
	_gold_at.fill(0)

	# ---- Phase 1: Draft ----
	_draft = _make_draft()
	_add_event(MatchEvent.Kind.DRAFT, 0, "", 0, _raw_gold(_a))

	# ---- Phase 2: Laning ----
	var la: Dictionary = _lane_values(_a)
	var lb: Dictionary = _lane_values(_b)
	var ja: float = _jungle_value(_a)
	var jb: float = _jungle_value(_b)
	# Roamer: +3 auf die schwächste andere Lane, −2 auf die eigene
	_apply_roamers(_a, la, lb)
	_apply_roamers(_b, lb, la)
	var plan_a: String = _plan(la, lb, ja, jb, str(opt.get("planA", "")))
	var plan_b: String = _plan(lb, la, jb, ja, str(opt.get("planB", "")))
	_add_event(MatchEvent.Kind.PLAN, 0, "", 0, _raw_gold(_a))
	var start_gold: float = _raw_gold(_a)

	var lane_eff: Dictionary = {}
	var gold14: float = 0.0
	for lane: String in LANES:
		var a: float = la[lane] + _proximity(_a, plan_a, ja, lane)
		var b: float = lb[lane] + _proximity(_b, plan_b, jb, lane)
		lane_eff[lane] = [a, b]
		gold14 += _c["lane"] * (a - b)
	gold14 += _c["jgl"] * (ja - jb)
	# Lane-Vorsprung als zusätzlicher Farm der Laner
	for lane: String in LANES:
		var v: float = _c["lane"] * (lane_eff[lane][0] - lane_eff[lane][1])
		var lane_team: PreparedTeam = _a if v >= 0 else _b
		var ps: Array[PreparedPlayer] = _lane_players(lane_team, lane)
		if ps.size() > 1:
			ps[0].gold += 0.7 * absf(v)
			ps[1].gold += 0.3 * absf(v)
		else:
			ps[0].gold += absf(v)
	var jv: float = _c["jgl"] * (ja - jb)
	var jungle_team: PreparedTeam = _a if jv >= 0 else _b
	jungle_team.by("JGL").gold += absf(jv)

	var timeline: Array[float] = []  # Golddifferenz-Ereignisse pro Minute (A − B)
	timeline.resize(61)
	timeline.fill(0.0)
	var base14: float = gold14
	var kill_events: Array = []
	# Lane-Vorsprung von Team A, wächst bis Minute 14 gleichmäßig (nur für die Ereignisse)
	var farm_lead_a: float = _raw_gold(_a) - start_gold
	for lane: String in LANES:
		var n: int = _rng.poisson(_c["killsPerLane"])
		# Trait-Baustein fokus_lane_kills: Extra-Kills in der Lane, die ein Jungler fokussiert
		var extra: int = 0
		if plan_a == lane:
			extra = maxi(extra, TraitRules.focus_lane_kills(_a.by("JGL").p))
		if plan_b == lane:
			extra = maxi(extra, TraitRules.focus_lane_kills(_b.by("JGL").p))
		n += extra
		for _i: int in n:
			var a: float = lane_eff[lane][0]
			var b: float = lane_eff[lane][1]
			var win_a: bool = _rng.next_float() < RiftSim.sig((a - b) / 10.0)
			var w_team: PreparedTeam = _a if win_a else _b
			var l_team: PreparedTeam = _b if win_a else _a
			var w_plan: String = plan_a if win_a else plan_b
			var killers: Array[PreparedPlayer] = _lane_players(w_team, lane)
			var victims: Array[PreparedPlayer] = _lane_players(l_team, lane)
			var killer: PreparedPlayer = killers[0]
			if killers.size() > 1:
				killer = killers[0] if _rng.next_float() < 0.6 else killers[1]
			var jg: PreparedPlayer = w_team.by("JGL")
			if w_plan == lane:
				# Gank-Anteil hängt an Jungler und Laner (Trait-Baustein gank_anteil)
				var share: float = TraitRules.gank_share(_c["gankShare"], jg.p, killer.p)
				if _rng.next_float() < clampf(share, 0.05, 0.45):
					killer = jg
			var victim: PreparedPlayer = victims[0]
			if victims.size() > 1:
				var weights: Array[float] = []
				for vp: PreparedPlayer in victims:
					# Mental in der Laning-Phase inklusive Trait-Boni (stat_bonus phase laning)
					weights.append(TraitRules.death_weight(vp.p, 100 - _laning_stats(vp)[4], "laning"))
				victim = _rng.weighted(victims, weights)
			killer.kills += 1
			victim.deaths += 1
			var pool: Array[PreparedPlayer] = killers.duplicate()
			if w_plan == lane:
				pool.append(jg)
			var assists: Array[PreparedPlayer] = []
			for x: PreparedPlayer in pool:
				if x != killer:
					assists.append(x)
			for x: PreparedPlayer in assists:
				x.assists += 1
			_pay_kill(killer, assists)
			var minute: int = _free_minute(kill_events, _rng.int_range(3, 13), killer, victim)
			kill_events.append({"min": minute, "win_a": win_a, "killer": killer, "victim": victim, "lane": lane,
					"assists": assists})

	kill_events = RiftSim.stable_sort(kill_events, func(x: Dictionary, y: Dictionary) -> bool:
		return x["min"] < y["min"])
	var early_diff: float = 0.0
	var early_kills_a: int = 0
	for e: Dictionary in kill_events:
		timeline[e["min"]] += (1 if e["win_a"] else -1) * _c["kill"]
		early_diff += (1 if e["win_a"] else -1) * _c["kill"]
		early_kills_a += 1 if e["win_a"] else 0
		var part: float = e["min"] / 14.0
		var ke: MatchEvent = _add_kill(e["min"], "A" if e["win_a"] else "B", e["killer"], e["victim"], e["assists"])
		_set_event_gold(ke, RiftSim.js_round(base14 * part + early_diff),
				start_gold + farm_lead_a * part + early_kills_a * _c["kill"])
		# Lane aus der Simulation; die Stelle (Mitte oder Hälfte des Opfers) ist abgeleitet
		ke.area = "%s_%s" % [str(e["lane"]).to_lower(), "mid" if _derive(2) == 0 else ("red" if e["win_a"] else "blue")]

	# Golddifferenz-Verlauf
	var cum: float = 0.0
	for m: int in range(1, 15):
		cum += timeline[m]
		_gold_at[m] = RiftSim.js_round(base14 * m / 14.0 + cum)
	_gd = _gold_at[14]
	_add_event(MatchEvent.Kind.PHASE, 14, "A" if _gd >= 0 else "B", int(_gd), _raw_gold(_a))
	var leader14: String = "" if _gd == 0 else ("A" if _gd > 0 else "B")

	# ---- Phase 3: Midgame ----
	var macro_a: float = _macro(_a)
	var macro_b: float = _macro(_b)
	var early_obj: int = 0
	_minute = 14
	for obj: Array in OBJECTIVES:
		var m: int = obj[0]
		var obj_id: String = obj[1]
		var g: int = obj[2]
		var m_a: float = macro_a + _vision(_a)
		var m_b: float = macro_b + _vision(_b)
		if early_obj < 3 and obj_id != "tower":
			if plan_a == "Objectives":
				m_a += 0.05 * ja
			if plan_b == "Objectives":
				m_b += 0.05 * jb
			early_obj += 1
		var p_a: float = RiftSim.sig((m_a - m_b) / _c["objDiv"] + _gd / _c["objGold"]
				+ (_comp_at("A", m) - _comp_at("B", m)) / _c["compDiv"])
		var win_a: bool = _rng.next_float() < p_a
		_gd += (1 if win_a else -1) * g
		_pay_team(_a if win_a else _b, g)
		if obj_id == "drake":
			_drakes["A" if win_a else "B"] += 1
		var side: String = "A" if win_a else "B"
		# Gelegentliches Scharmützel
		if _rng.next_float() < _c["skirmish"]:
			var w_team: PreparedTeam = _a if win_a else _b
			var l_team: PreparedTeam = _b if win_a else _a
			var kw: Array[float] = []
			for x: PreparedPlayer in w_team.ps:
				kw.append(maxf(1.0, x.s[0]))
			var killer: PreparedPlayer = _rng.weighted(w_team.ps, kw)
			var victim: PreparedPlayer = _rng.weighted(l_team.ps, _victim_weights(l_team, "midgame"))
			killer.kills += 1
			victim.deaths += 1
			_gd += (1 if win_a else -1) * _c["kill"]
			var assists: Array[PreparedPlayer] = []
			for x: PreparedPlayer in w_team.ps:
				if x != killer and _rng.next_float() < x.s[3] / 100.0 * 0.5:
					assists.append(x)
			for x: PreparedPlayer in assists:
				x.assists += 1
			_pay_kill(killer, assists)
			_add_kill(m, side, killer, victim, assists)
		_set_gold(m, _gd)
		var oe: MatchEvent = _add_event(MatchEvent.Kind.OBJECTIVE, m, side, int(_gd), _raw_gold(_a))
		oe.objective = obj_id
		oe.area = _objective_area(obj_id, side)

	# ---- Phase 4: Teamfights ----
	var pressure: Dictionary = {"A": 0, "B": 0}
	var titan_cd: float = 20.0
	var drake_mother_cd: float = 35.0
	var winner: String = ""
	var t: float = 25.0
	var fights: int = 0
	while winner.is_empty():
		t += 1.2 + _rng.next_float() * 1.8
		var tm: int = RiftSim.js_round(t)
		var f_a: float = _fight_value(_a, "A", tm) + _c["fightGold"] * _gd / 1000.0
		var f_b: float = _fight_value(_b, "B", tm)
		var win_a: bool = false
		var thrown: bool = false
		if absf(_gd) > 5000:
			var lead: PreparedTeam = _a if _gd > 0 else _b
			var men_sum: float = 0.0
			for x: PreparedPlayer in lead.ps:
				men_sum += x.s[4]
			var men_avg: float = men_sum / 5.0
			if _rng.next_float() < _c["throwBase"] * (1 - men_avg / 100.0):
				win_a = _gd < 0
				thrown = true
		if not thrown:
			win_a = _rng.next_float() < RiftSim.sig((f_a - f_b) / _c["fightDiv"])
		fights += 1
		var side: String = "A" if win_a else "B"
		var other: String = "B" if win_a else "A"
		var w_team: PreparedTeam = _a if win_a else _b
		var l_team: PreparedTeam = _b if win_a else _a
		var was_behind: bool = _gd < 0 if win_a else _gd > 0
		var g: float = 800 + _rng.next_float() * 700
		if was_behind:
			g += _c["shutdown"] * absf(_gd)
		# Kills: Sieger im Schnitt fightKills, Verlierer etwa ein Drittel davon
		var nk: int = mini(5, maxi(1, _rng.poisson(_c["fightKills"])))
		var nb: int = mini(4, _rng.poisson(_c["fightKills"] / 3.0))
		_do_fight_kills(w_team, l_team, nk, tm, side)
		_do_fight_kills(l_team, w_team, nb, tm, other)
		_pay_team(w_team, g)
		g += (nk - nb) * _c["kill"]
		var obj_id: String = "tower"
		var pr: int = 1
		if t >= drake_mother_cd and t >= 35:
			obj_id = "drake_mother"
			pr = 3
			drake_mother_cd = t + 6
		elif t >= titan_cd:
			obj_id = "titan"
			pr = 2
			titan_cd = t + 6
			_titan_buff[side] = tm + 3
			g += 1500
			_pay_team(w_team, 1500)
		pressure[side] += pr
		pressure[other] = maxi(0, pressure[other] - 1)
		_gd += (1 if win_a else -1) * RiftSim.js_round(g)
		_set_gold(mini(60, tm), _gd)
		var fe: MatchEvent = _add_event(MatchEvent.Kind.TEAMFIGHT, tm, side, int(_gd), _raw_gold(_a))
		fe.objective = obj_id
		fe.area = _objective_area(obj_id, side)
		if thrown:
			fe.marks |= MatchEvent.THROW
		if was_behind:
			fe.marks |= MatchEvent.COMEBACK
		if pressure[side] >= 4 or t >= 45:
			winner = side
			var ee: MatchEvent = _add_event(MatchEvent.Kind.END, tm, side, int(_gd), _raw_gold(_a))
			ee.objective = "base"
			ee.area = "base_red" if win_a else "base_blue"

	var dur: int = RiftSim.js_round(t)
	for x: int in range(_minute + 1, mini(60, dur) + 1):
		_gold_at[x] = int(_gd)

	# ---- Farm über die Spielzeit (für beide Teams gleich) ----
	for team: PreparedTeam in [_a, _b]:
		for x: PreparedPlayer in team.ps:
			x.gold += FARM[x.role] * t

	# ---- Ergebnis ----
	var result := MatchResult.new()
	result.team_a = team_a
	result.team_b = team_b
	result.winner = winner
	result.duration = dur
	result.gold = _gold_at.slice(0, mini(60, dur) + 1)
	result.gold14 = _gold_at[14]
	result.leader14 = leader14
	result.set_events(_events)
	result.game_seed = _seed
	result.draft = _draft
	result.plans = {"A": plan_a, "B": plan_b}
	var ratings_a: Array[MatchResult.PlayerRating] = _rate(_a, _b, winner == "A")
	var ratings_b: Array[MatchResult.PlayerRating] = _rate(_b, _a, winner == "B")
	result.ratings = {"A": ratings_a, "B": ratings_b}
	result.mvp = _mvp(ratings_a if winner == "A" else ratings_b)
	result.drakes = _drakes
	result.fights = fights
	result.team_gold = {"A": _team_gold(_a), "B": _team_gold(_b)}
	result.kills = {"A": _team_kills(_a), "B": _team_kills(_b)}
	_events[-1].gold_a = result.team_gold["A"]  # Endstand mit dem Farm der genauen Spielzeit
	return result


# --- Vorbereitung -----------------------------------------------------------

## Effektive Werte aller Spieler für dieses Spiel (prepTeam).
func _prep_team(team: Team) -> PreparedTeam:
	var pt := PreparedTeam.new()
	pt.team = team
	pt.coach = team.coach if team.coach != null else Coach.fallback()
	# Chemistry mit abnehmendem Nutzen (V8b): oberhalb von chem_knie wirkt sie nur noch
	# × chem_oben_faktor. Standard (100 / 1,0) = volle Wirkung wie vorher.
	var knee: float = PlayerGenerator.param("chem_knie", 100.0)
	pt.chem = team.chemistry
	if pt.chem > knee:
		pt.chem = knee + (pt.chem - knee) * PlayerGenerator.param("chem_oben_faktor", 1.0)
	var champ: float = 0.85 + 0.15 * _c["mastery"] / 100.0
	for role: String in RiftSim.ROLES:
		var p: Player = team.get_player(role)
		# Trait-Bausteine stat_bonus (phase spiel) und schwankung
		var stats: Array[float] = p.stats()
		TraitRules.apply_stat_bonuses(p, stats, "spiel", _trait_context())
		var mec: float = stats[0]
		var lan: float = stats[1]
		var mac: float = stats[2]
		var tea: float = stats[3]
		var men: float = stats[4]
		var sd: float = _c["sigmaBase"] * (1.5 - men / 100.0)
		sd = TraitRules.variance_factor(p, sd, _trait_context())
		var d: float = _rng.gauss() * sd
		var k: float = RiftSim.comm_k(p, team.language)
		var fm: float = 0.0
		var span: float = float(_opt.get("formSpan", 0.0))
		if span > 0.0:
			fm = Season.season_form_bonus(p, team.morale, span)  # Saisonform (Welt)
		elif p.has_form():
			fm = clampf((p.form - _c["formCenter"]) / _c["formDiv"], -4.0, 4.0)
		var base: Array[float] = []
		for x: float in [mec, lan, mac, tea, men]:
			base.append(x * champ + d + fm)
		base[3] = base[3] * (0.80 + 0.40 * pt.chem / 100.0) * (0.80 + 0.20 * k / 100.0)
		var pp := PreparedPlayer.new()
		pp.p = p
		pp.role = role
		pp.slot = RiftSim.ROLES.find(role)
		pp.s = base
		pp.d = d
		pp.comm = k
		pp.ovr = RiftSim.ovr_of(role, base)
		pt.ps.append(pp)
	return pt


## Draft: Wer zuerst seine Comp festlegt, wird ausgelost; der andere kann kontern.
func _make_draft() -> Dictionary:
	var a_first: bool = _rng.next_float() < 0.5
	var second: PreparedTeam = _b if a_first else _a
	var a1: String = _rng.pick(RiftSim.ARCH)
	var a2: String
	if _rng.next_float() < 0.30 + 0.50 * second.coach.drafting / 100.0:
		a2 = RiftSim.best_counter(a1)
	else:
		a2 = _rng.pick(RiftSim.ARCH)
	var arch_a: String = a1 if a_first else a2
	var arch_b: String = a2 if a_first else a1
	var score_a: int = _comp_score(_a)
	var score_b: int = _comp_score(_b)
	return {"A": {"arch": arch_a, "score": score_a}, "B": {"arch": arch_b, "score": score_b}}


func _comp_score(team: PreparedTeam) -> int:
	return clampi(RiftSim.js_round(_rng.next_float() * 3 + 2.0 * team.coach.drafting / 100.0), 0, 5)


## Comp-Stärke einer Seite zu einer Spielminute (compAt): Draft-Score + Zeitkurve + Counter.
func _comp_at(side: String, minute: int) -> int:
	var me: Dictionary = _draft[side]
	var op: Dictionary = _draft["B" if side == "A" else "A"]
	var idx: int = 0 if minute < 25 else (1 if minute < 35 else 2)
	return me["score"] + RiftSim.CURVE[me["arch"]][idx] + RiftSim.counter(me["arch"], op["arch"])


# --- Laning -----------------------------------------------------------------

## Effektive Werte in der Laning-Phase: Spielwerte plus Trait-Boni (stat_bonus phase laning).
func _laning_stats(pp: PreparedPlayer) -> Array[float]:
	var stats: Array[float] = pp.s.duplicate()
	TraitRules.apply_stat_bonuses(pp.p, stats, "laning", _trait_context())
	return stats


func _lane_value(pp: PreparedPlayer) -> float:
	var stats: Array[float] = _laning_stats(pp)
	return 0.6 * stats[1] + 0.4 * stats[0]


## Lane-Stärke je Lane (L im Original).
func _lane_values(team: PreparedTeam) -> Dictionary:
	var top: float = _lane_value(team.by("TOP"))
	var mid: float = _lane_value(team.by("MID"))
	var bot: float = 0.6 * _lane_value(team.by("ADC")) + 0.4 * _lane_value(team.by("SUP"))
	return {"Top": top, "Mid": mid, "Bot": bot}


## Jungle-Stärke (Jval im Original).
func _jungle_value(team: PreparedTeam) -> float:
	var j: PreparedPlayer = team.by("JGL")
	var stats: Array[float] = _laning_stats(j)
	return 0.6 * stats[2] + 0.4 * stats[0] + TraitRules.jungle_pressure(j.p)


## Trait-Baustein roam: Bonus auf die schwächste andere Lane, Abzug auf der eigenen.
## Spieler in Rollenreihenfolge (Mid vor Support), Jungler haben keine eigene Lane.
func _apply_roamers(team: PreparedTeam, mine: Dictionary, theirs: Dictionary) -> void:
	for pp: PreparedPlayer in team.ps:
		var effect: TraitEffect = TraitRules.roam_effect(pp.p)
		if effect == null or not OWN_LANE.has(pp.role):
			continue
		var own: String = OWN_LANE[pp.role]
		# Schwächere Nachbarlane (GDD: "+3 L in einer Nachbarlane"); bei Gleichstand die zuerst genannte
		var weakest: String = ""
		for lane: String in NEIGHBOR_LANES[own]:
			if weakest.is_empty() or mine[lane] - theirs[lane] < mine[weakest] - theirs[weakest]:
				weakest = lane
		mine[weakest] += effect.num("bonus")
		mine[own] += effect.num("eigene")


## Jungle-Plan: stärkste Lane bei klarem Vorsprung, sonst Objectives, sonst schwächste Lane.
func _plan(mine: Dictionary, theirs: Dictionary, j_mine: float, j_theirs: float, forced: String) -> String:
	if not forced.is_empty() and forced != "Auto":
		return forced
	var diffs: Array = []
	for lane: String in LANES:
		diffs.append([lane, mine[lane] - theirs[lane]])
	diffs = RiftSim.stable_sort(diffs, func(x: Array, y: Array) -> bool: return x[1] > y[1])
	if diffs[0][1] >= 3:
		return diffs[0][0]
	if j_mine >= j_theirs + 3:
		return "Objectives"
	return diffs[2][0]


## Wie viel der Jungler einer Lane hilft (prox im Original).
func _proximity(team: PreparedTeam, plan: String, j: float, lane: String) -> float:
	if plan == "Objectives":
		return 0.0
	if plan == lane:
		return 0.10 * j
	var lane_player: PreparedPlayer = null
	if lane == "Top":
		lane_player = team.by("TOP")
	elif lane == "Bot":
		lane_player = team.by("ADC")
	# Trait-Baustein weak_side ersetzt den Faktor 0,025
	var factor: float = 0.025
	if lane_player != null:
		factor = TraitRules.weak_side_factor(lane_player.p, factor)
	return factor * j


func _lane_players(team: PreparedTeam, lane: String) -> Array[PreparedPlayer]:
	if lane == "Top":
		return [team.by("TOP")]
	if lane == "Mid":
		return [team.by("MID")]
	return [team.by("ADC"), team.by("SUP")]


## Minute eines Laning-Kills: die gewürfelte oder die nächste, in der das Opfer schon wieder
## auf der Karte ist (zwei Tode mindestens 2 Minuten auseinander, sonst nie dieselbe Minute)
## und der Killer nicht gerade selbst gefallen ist. Braucht keinen Zufall.
func _free_minute(kill_events: Array, wanted: int, killer: PreparedPlayer, victim: PreparedPlayer) -> int:
	for gap: int in [2, 1]:
		for distance: int in 11:
			for m: int in [wanted + distance, wanted - distance]:
				if m < 3 or m > 13:
					continue
				var free: bool = true
				for e: Dictionary in kill_events:
					if e["victim"] == victim and absi(e["min"] - m) < gap:
						free = false
					elif e["min"] == m and (e["victim"] == killer or e["killer"] == victim):
						free = false
				if free:
					return m
	return wanted


# --- Midgame und Teamfights -------------------------------------------------

## Macro-Wert des Teams: gewichteter Macro-Schnitt + Shotcaller + Coach-Taktik.
func _macro(team: PreparedTeam) -> float:
	var s: float = 0.0
	var w: float = 0.0
	for pp: PreparedPlayer in team.ps:
		s += MACRO_WEIGHT[pp.role] * pp.s[2]
		w += MACRO_WEIGHT[pp.role]
	var m: float = s / w
	# Trait-Baustein shotcaller: nur der Shotcaller mit dem höchsten Charisma zählt
	var best_charisma: int = -1
	var best_value: float = 0.0
	for pp: PreparedPlayer in team.ps:
		var value: float = TraitRules.shotcaller_value(pp.p)
		if value >= 0.0 and pp.p.charisma > best_charisma:
			best_charisma = pp.p.charisma
			best_value = value
	if best_charisma >= 0:
		m += best_value * best_charisma / 100.0
	m += (team.coach.tactics - 50) / 10.0
	return m


## Trait-Baustein team_macro (z. B. Vision Master), einmal je Team.
func _vision(team: PreparedTeam) -> float:
	return TraitRules.team_bonus(team.players(), "team_macro")


## Teamfight-Stärke einer Seite (F im Original).
func _fight_value(team: PreparedTeam, side: String, tm: int) -> float:
	var ahead: bool = _gd > 0 if side == "A" else _gd < 0
	var f: float = 0.0
	var ctx: Dictionary = _trait_context()
	ctx["gold_vorne"] = ahead
	ctx["minute"] = tm
	for pp: PreparedPlayer in team.ps:
		# Trait-Baustein stat_bonus mit phase teamfight
		var stats: Array[float] = pp.s.duplicate()
		TraitRules.apply_stat_bonuses(pp.p, stats, "teamfight", ctx)
		f += 0.5 * stats[0] + 0.3 * stats[3] + 0.2 * stats[2]
	# Trait-Baustein team_fight (z. B. Engage Caller), einmal je Team
	var team_fight: float = TraitRules.team_bonus(team.players(), "team_fight")
	if team_fight != 0.0:
		f += team_fight
	f += _comp_at(side, tm) + _drakes[side]
	if _titan_buff[side] >= tm:
		f += 5
	return f


## Kills in einem Teamfight (doKills im Original).
func _do_fight_kills(winners: PreparedTeam, losers: PreparedTeam, n: int, minute: int, side: String) -> void:
	# Jeder fällt höchstens einmal je Fight (02.01.2027); n ist nie größer als 5
	var standing: Array[PreparedPlayer] = losers.ps.duplicate()
	var weights: Array[float] = _victim_weights(losers, "teamfight")
	for _i: int in n:
		var kw: Array[float] = []
		for x: PreparedPlayer in winners.ps:
			var mec: float = maxf(1.0, x.s[0])
			kw.append(mec * mec)
		var killer: PreparedPlayer = _rng.weighted(winners.ps, kw)
		var victim: PreparedPlayer = _rng.weighted(standing, weights)
		weights.remove_at(standing.find(victim))
		standing.erase(victim)
		killer.kills += 1
		victim.deaths += 1
		var assists: Array[PreparedPlayer] = []
		for x: PreparedPlayer in winners.ps:
			if x != killer and _rng.next_float() < x.s[3] / 100.0:
				assists.append(x)
		for x: PreparedPlayer in assists:
			x.assists += 1
		_pay_kill(killer, assists)
		_add_kill(minute, side, killer, victim, assists)


## Opfer-Gewichte: wenig Mental = eher Opfer; Trait-Baustein todes_gewicht ändert das.
## phase: "midgame" (Scharmützel bei Objectives) oder "teamfight".
func _victim_weights(team: PreparedTeam, phase: String) -> Array[float]:
	var weights: Array[float] = []
	for x: PreparedPlayer in team.ps:
		weights.append(TraitRules.death_weight(x.p, maxf(1.0, 100 - x.s[4]), phase))
	return weights


## Kontext für Trait-Bedingungen: "druck" = Playoffs oder Entscheidungsspiel.
func _trait_context() -> Dictionary:
	return {"druck": bool(_opt.get("pressure", false)), "playoffs": bool(_opt.get("playoffs", false)),
			"international": bool(_opt.get("international", false))}


# --- Gold, Log, Bewertung ---------------------------------------------------

## Kill-Gold: 70 % an den Killer, 30 % an die Assists.
func _pay_kill(killer: PreparedPlayer, assists: Array[PreparedPlayer]) -> void:
	if not assists.is_empty():
		killer.gold += 0.7 * _c["kill"]
		for x: PreparedPlayer in assists:
			x.gold += 0.3 * _c["kill"] / assists.size()
	else:
		killer.gold += _c["kill"]


func _pay_team(team: PreparedTeam, g: float) -> void:
	for x: PreparedPlayer in team.ps:
		x.gold += g / 5.0


## Trägt die Golddifferenz für alle Minuten bis m ein (setGold).
func _set_gold(m: int, value: float) -> void:
	for x: int in range(_minute + 1, m + 1):
		_gold_at[x] = int(value)
	_minute = m


## Gold aller Spieler ohne Farm über die Spielzeit (der kommt erst am Ende dazu).
func _raw_gold(team: PreparedTeam) -> float:
	var total: float = 0.0
	for x: PreparedPlayer in team.ps:
		total += x.gold
	return total


## Neues Ereignis. gold_a ohne Farm über die Spielzeit, der wird hier ergänzt.
func _add_event(kind: MatchEvent.Kind, minute: int, side: String, diff: int, gold_a: float) -> MatchEvent:
	var e := MatchEvent.new()
	e.kind = kind
	e.minute = minute
	e.side = side
	_events.append(e)
	_set_event_gold(e, diff, gold_a)
	return e


## Kill. Gold und Ort von Kills in Fights ergänzt MatchEvent.complete beim ersten Lesen.
func _add_kill(minute: int, side: String, killer: PreparedPlayer, victim: PreparedPlayer,
		assists: Array[PreparedPlayer]) -> MatchEvent:
	var e := MatchEvent.new()
	e.kind = MatchEvent.Kind.KILL
	e.minute = minute
	e.side = side
	e.killer = killer.slot
	e.victim = victim.slot
	var mask: int = 0
	for x: PreparedPlayer in assists:
		mask |= 1 << x.slot
	e.assists = mask
	_events.append(e)
	return e


## Goldstand nach einem Ereignis. gold_a ohne Farm über die Spielzeit, der kommt hier dazu.
func _set_event_gold(e: MatchEvent, diff: int, gold_a: float) -> void:
	e.gold_diff = diff
	e.gold_a = RiftSim.js_round(gold_a + MatchEvent.FARM_PER_MINUTE * e.minute)


# --- Orte -------------------------------------------------------------------

func _derive(n: int) -> int:
	return MatchEvent.derive(_seed, _events.size(), n)


## Ort eines Objectives. side: wer es holt. Türme stehen auf der Hälfte des Gegners, ihre Lane
## ist abgeleitet.
func _objective_area(id: String, side: String) -> String:
	match id:
		"drake", "drake_mother":
			return "drake_pit"
		"titan", "guardian":
			return "titan_pit"
	return "%s_%s" % [["top", "mid", "bot"][_derive(3)], "red" if side == "A" else "blue"]


func _team_gold(team: PreparedTeam) -> int:
	var total: float = 0.0
	for x: PreparedPlayer in team.ps:
		total += x.gold
	return RiftSim.js_round(total)


func _team_kills(team: PreparedTeam) -> int:
	var total: int = 0
	for x: PreparedPlayer in team.ps:
		total += x.kills
	return total


## Spielnoten (rate im Original).
func _rate(team: PreparedTeam, opponent: PreparedTeam, won: bool) -> Array[MatchResult.PlayerRating]:
	var result: Array[MatchResult.PlayerRating] = []
	for pp: PreparedPlayer in team.ps:
		var opp: PreparedPlayer = opponent.by(pp.role)
		var kda: float = float(pp.kills + pp.assists) / maxi(1, pp.deaths)
		var wn: int = 1 if won else -1
		var kda_base: float = float(_c["kdaBase"].get(pp.role, 3))
		var raw: float = clampf(_c["ratingBase"] + 5 * wn + 0.4 * (pp.ovr - opp.ovr)
				+ 2 * clampf(kda - kda_base, -4.0, 4.0) + pp.d, 0.0, 100.0)
		var grade: float = 100 - (100 - raw) * _c["ratingCompress"]  # höherer Boden, gleiche Spitze
		var rating := MatchResult.PlayerRating.new()
		rating.player = pp.p
		rating.name = pp.p.display_name()
		rating.role = pp.role
		rating.kills = pp.kills
		rating.deaths = pp.deaths
		rating.assists = pp.assists
		rating.kda = kda
		rating.grade = RiftSim.js_round(grade)
		rating.comm = pp.comm
		rating.gold = RiftSim.js_round(pp.gold)
		result.append(rating)
	return result


## MVP: beste Note im Siegerteam; bei Gleichstand der Spieler mit der früheren Rolle.
func _mvp(ratings: Array[MatchResult.PlayerRating]) -> String:
	var best: MatchResult.PlayerRating = ratings[0]
	for rating: MatchResult.PlayerRating in ratings:
		if rating.grade > best.grade:
			best = rating
	return best.name
