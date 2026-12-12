class_name Team
extends RefCounted
## Ein Team, eine Zeile aus teams.csv, plus seine Spieler aus players.csv.

## Kürzel (Spalte short), eindeutig. Darüber werden Spieler zugeordnet.
var short: String = ""
var name: String = ""
## Liga, z. B. "LCK" oder "EMEA T3".
var league: String = ""
## 1 = Top-Liga, 3 = unterste Stufe.
var tier: int = 1
## Teamsprache (Spalte team_language), z. B. "ko".
var language: String = ""
## Chemistry 0–100 (Spalte chem). Kommazahl, weil sie sich in der Saison
## in kleinen Schritten verändert.
var chemistry: float = 0.0
## null, wenn das Team keinen Coach hat (Spalte coach_name leer).
var coach: Coach = null
## Kader: alle Spieler des Teams (Starter und Ersatz). In der Standarddatenbank nach
## Rolle sortiert (TOP, JGL, MID, ADC, SUP); in der Welt 6 bis 8 Spieler.
var players: Array[Player] = []
## Aufstellung: Rolle -> Spieler aus players. Setzt die KI vor jeder Serie
## (Season._pick_lineup). Fehlt eine Rolle, spielt der erste Spieler dieser Rolle.
var lineup: Dictionary = {}
## Team-Moral −1 bis 1 (Saisonform, 0 = neutral). Siegesserien, Titel und frühes
## Ausscheiden bewegen sie; wöchentlicher Zug zur Mitte, Reset in der Offseason.
var morale: float = 0.0
## Kontostand in €. −1 = noch nicht gesetzt (wird beim Anlegen der Welt erzeugt).
var budget: int = -1
## Team-Reputation 0–100. −1 = noch nicht gesetzt.
var reputation: int = -1
## Vorstandsprofil (id aus boards.csv), leer = noch nicht gesetzt.
var board: String = ""


## Starter auf einer Rolle (z. B. "MID"): laut Aufstellung, sonst der erste Spieler
## dieser Rolle im Kader; null, wenn es keinen gibt.
func get_player(role: String) -> Player:
	var chosen: Variant = lineup.get(role)
	if chosen != null and players.has(chosen):
		return chosen
	for player: Player in players:
		if player.role == role:
			return player
	return null


## Die 5 Starter in Rollenreihenfolge (TOP bis SUP).
func starters() -> Array[Player]:
	var result: Array[Player] = []
	for role: String in RiftSim.ROLES:
		var p: Player = get_player(role)
		if p != null:
			result.append(p)
	return result


## Ersatzspieler: alle im Kader, die gerade nicht starten.
func bench() -> Array[Player]:
	var result: Array[Player] = []
	for p: Player in players:
		if get_player(p.role) != p:
			result.append(p)
	return result


func is_starter(p: Player) -> bool:
	return get_player(p.role) == p


## Team-Overall: Durchschnitt der 5 Starter (RiftSim.team_ovr).
func overall() -> float:
	return RiftSim.team_ovr(self)


## Unabhängige Kopie mit kopierten Spielern und Coach (z. B. für eine Saison).
## Änderungen an der Kopie wirken nicht auf das Original in der Database.
func copy() -> Team:
	var c := Team.new()
	c.short = short
	c.name = name
	c.league = league
	c.tier = tier
	c.language = language
	c.chemistry = chemistry
	c.morale = morale
	c.coach = coach.copy() if coach != null else null
	c.budget = budget
	c.reputation = reputation
	c.board = board
	for player: Player in players:
		c.players.append(player.copy())
	for role: Variant in lineup:
		var index: int = players.find(lineup[role])
		if index >= 0:
			c.lineup[role] = c.players[index]
	return c
