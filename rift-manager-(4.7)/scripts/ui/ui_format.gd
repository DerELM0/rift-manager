class_name UiFormat
extends RefCounted
## Zahlen- und Textformate der Oberfläche, an einer Stelle für das ganze Spiel
## (Plan UI2b). Nur Anzeige, keine Rechenlogik.
##
##   UiFormat.money_short(116000)    -> "116k €"      (Tabellen, Listen)
##   UiFormat.money_short(1290000)   -> "1,29 Mio. €"
##   UiFormat.money_full(116000)     -> "116.000 €"   (Spielerakte, Teamkopf)

## Platzhalter für fehlende Werte (z. B. Form vor dem ersten Spiel).
const NONE: String = "–"


## Geld kurz für Tabellen: ab 1 Mio. mit zwei Nachkommastellen, ab 1000 in k.
static func money_short(value: int) -> String:
	var sign: String = "-" if value < 0 else ""
	var v: int = absi(value)
	if v >= 1000000:
		return sign + decimal(v / 1000000.0, 2) + " Mio. €"
	if v >= 1000:
		return sign + "%dk €" % roundi(v / 1000.0)
	return sign + "%d €" % v


## Geld ausgeschrieben mit Tausenderpunkten: 1250000 -> "1.250.000 €".
static func money_full(value: int) -> String:
	return thousands(value) + " €"


## Ganze Zahl mit Tausenderpunkten: 1250000 -> "1.250.000".
static func thousands(value: int) -> String:
	var digits: String = str(absi(value))
	var out: String = ""
	while digits.length() > 3:
		out = "." + digits.right(3) + out
		digits = digits.left(digits.length() - 3)
	return ("-" if value < 0 else "") + digits + out


## Kommazahl mit deutschem Komma: decimal(0.35, 2) -> "0,35".
static func decimal(value: float, digits: int = 1) -> String:
	return (("%." + str(digits) + "f") % value).replace(".", ",")


## Form eines Spielers: "–" vor dem ersten Spiel, sonst mit einer Nachkommastelle.
static func form(p: Player) -> String:
	return "%.1f" % p.form if p.has_form() else NONE
