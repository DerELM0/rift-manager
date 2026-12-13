class_name Player
extends RefCounted
## Ein Spieler, eine Zeile aus players.csv. Spielwerte 0–100.

## Kürzel des Teams (team_short), über das der Spieler seinem Team zugeordnet wird.
var team_short: String = ""
## Echter Name (Spalte name), oft leer.
var real_name: String = ""
## Ingame-Name (Spalte nickname).
var nickname: String = ""
## Eins von RiftSim.ROLES (TOP, JGL, MID, ADC, SUP).
var role: String = ""
var age: int = 0
## "m" oder "f".
var gender: String = ""
## Sprachen als Kürzel, z. B. ["en", "ko"].
var languages: PackedStringArray = []
## Englischkenntnisse 0–100, wichtig für die Kommunikation im Team.
## Kommazahl, weil sie in der Saison in kleinen Schritten wächst.
var english: float = 0.0

## Spielwerte 0–100. Kommazahlen, weil das Training in der Saison sie in
## kleinen Schritten verändert (wie im Web-Simulator).
var mechanics: float = 0.0
var laning: float = 0.0
var macro: float = 0.0
var teamwork: float = 0.0
var mental: float = 0.0

## Charisma: hilft beim Aufbau von Chemistry und bei Fans.
var charisma: int = 0
## Höchster Wert, den der Spieler erreichen kann.
var potential: int = 0
## Aktuelle Form (um 71 herum). Wird später von der Saison gesetzt.
## Negativ heißt: noch keine Form, die Match-Simulation ignoriert sie dann
## (wie "form == null" im Web-Simulator).
var form: float = -1.0

## Reputation 0–100 (Marktwert, Gehalt, Fans; nicht in der Simulation). −1 = noch
## nicht gesetzt (wird beim Anlegen der Welt erzeugt).
var reputation: int = -1
## Professionalität 0–100, verdeckt (wie gut ein Spieler auf sich achtet). −1 = noch
## nicht gesetzt. Wirkt erst ab Schritt V4 (Alterung, Rücktritt).
var professionalism: int = -1
## Vertrag, null = vereinslos.
var contract: Contract = null
## Jahre je Region (Region -> Jahre). Ab market.csv residenz_jahre gilt der
## Spieler dort als Resident (Import-Regel).
var region_years: Dictionary = {}
## Erfolge der Karriere (für Reputation und Legendenstatus): "liga_titel",
## "first_stand", "msi", "worlds", "mvp", "all_pro" -> Anzahl.
var honors: Dictionary = {}
## Jahr, seit dem der Spieler vereinslos ist (Release oder Rookie); 0 = unter Vertrag
## bzw. unbekannt. Die Forderung Vereinsloser sinkt mit den Jahren ohne Vertrag.
var free_since: int = 0
## Jahr des Comebacks nach einem Rücktritt (V8e); 0 = keins. Nach einem Comeback ist ein
## erneuter Rücktritt endgültig.
var comeback_year: int = 0
## Comeback (V8e): noch aufzuholender Formverlust (OVR-Punkte auf alle fünf Werte) und
## die Menge, die zu Beginn jedes Splits zurückkommt. 0 = nichts mehr offen.
var comeback_rest: float = 0.0
var comeback_step: float = 0.0
## Erfolge der letzten gebuchten Saison (V9, nur mit Einsatz, Schlüssel wie honors) und
## die Reputationsänderung dabei: Grundlage für den Gehaltsanstieg nach Erfolgen.
var season_honors: Dictionary = {}
var rep_change: int = 0
## Titelpunkte je Jahr (V9, Jahr als Text -> Punkte) für das Star-Kriterium des Caps.
var title_points: Dictionary = {}
## Moral v1 (V9d): Zufriedenheit 0–100 (−1 = noch kein Wert, z. B. vereinslos), Zahl der
## Updates in Folge unter der Wunsch-Schwelle und Wechselwunsch mit Hauptgrund ("" = keiner,
## sonst ein Faktor aus MoraleRules.TEILE).
var satisfaction: float = -1.0
var satisfaction_low: int = 0
var transfer_wish: String = ""

## Zwischenspeicher für TraitRules (Baustein-Typ -> Effekte dieses Spielers). Nicht
## gespeichert, wird bei neuen Traits und neu geladenen Traits geleert.
var _trait_cache: Dictionary = {}
var _trait_cache_version: int = -1


## Eigenschaften à la Football Manager, z. B. ["Shotcaller", "Mentor"].
var traits: PackedStringArray = []:
	set(value):
		traits = value
		_trait_cache.clear()



## Name für die Anzeige: Nickname, sonst echter Name.
func display_name() -> String:
	return nickname if not nickname.is_empty() else real_name


## Die fünf Spielwerte in der Reihenfolge, die RiftSim erwartet:
## [Mechanics, Laning, Macro, Teamwork, Mental].
func stats() -> Array[float]:
	return [mechanics, laning, macro, teamwork, mental]


## Gesamtwert, berechnet aus Rolle und Stats (RiftSim.ovr_of).
func overall() -> float:
	return RiftSim.ovr_of(role, stats())


func has_form() -> bool:
	return form >= 0.0


func has_trait(trait_name: String) -> bool:
	return traits.has(trait_name)


## Unabhängige Kopie (z. B. für eine Saison). Änderungen an der Kopie
## wirken nicht auf das Original.
func copy() -> Player:
	var c := Player.new()
	c.team_short = team_short
	c.real_name = real_name
	c.nickname = nickname
	c.role = role
	c.age = age
	c.gender = gender
	c.languages = languages.duplicate()
	c.english = english
	c.mechanics = mechanics
	c.laning = laning
	c.macro = macro
	c.teamwork = teamwork
	c.mental = mental
	c.charisma = charisma
	c.potential = potential
	c.form = form
	c.traits = traits.duplicate()
	c.reputation = reputation
	c.professionalism = professionalism
	c.contract = contract.copy() if contract != null else null
	c.region_years = region_years.duplicate()
	c.honors = honors.duplicate()
	c.free_since = free_since
	c.comeback_year = comeback_year
	c.comeback_rest = comeback_rest
	c.comeback_step = comeback_step
	c.season_honors = season_honors.duplicate()
	c.rep_change = rep_change
	c.title_points = title_points.duplicate()
	c.satisfaction = satisfaction
	c.satisfaction_low = satisfaction_low
	c.transfer_wish = transfer_wish
	return c
