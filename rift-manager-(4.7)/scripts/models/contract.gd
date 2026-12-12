class_name Contract
extends RefCounted
## Vertrag eines Spielers mit einem Team. Reine Daten.
## Ein Vertrag gilt für die Spielzeiten start_year bis end_year und endet in der
## Offseason von end_year. Den festen Buyout legt der Abschluss fest: Zahlt ein Team
## ihn, darf der Spieler wechseln, wenn er will (GDD Markt und Geld).

## Kürzel des Teams.
var team: String = ""
## Gehalt pro Jahr in €.
var salary: int = 0
## Erste und letzte Spielzeit (Jahr).
var start_year: int = 0
var end_year: int = 0
## Fester Buyout in €.
var buyout: int = 0


static func make(team_short: String, salary_eur: int, first_year: int, last_year: int, buyout_eur: int) -> Contract:
	var c := Contract.new()
	c.team = team_short
	c.salary = salary_eur
	c.start_year = first_year
	c.end_year = last_year
	c.buyout = buyout_eur
	return c


## Laufzeit in Jahren.
func years() -> int:
	return end_year - start_year + 1


func copy() -> Contract:
	return Contract.make(team, salary, start_year, end_year, buyout)
