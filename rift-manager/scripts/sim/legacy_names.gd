class_name LegacyNames
extends RefCounted
## Alte Namen aus der Zeit vor dem eigenen Universum (02.01.2027). Das ist die einzige Datei,
## in der sie noch stehen dürfen:
## - WorldSave stellt damit Spielstände bis Format 25 auf die neuen Namen und Kennungen um.
## - Die Prüfung „Keine alten Namen“ (debug_database.gd) sucht FORBIDDEN in allen Texten.

## Wörter, die nirgends mehr vorkommen dürfen (Groß-/Kleinschreibung zählt, als ganzes Wort).
const FORBIDDEN: String = "(?<![A-Za-zÄÖÜäöüß])(LCK|LPL|LEC|LCS|CBLOL|LCP|MSI|Worlds|First[ -]Stands?|Barone?|Herolde?|Herald|Nexus|Kluft|Summoner.?s Rift|Elder)(?![A-Za-zÄÖÜäöüß])"
## Alte Kennungen in Code, Spalten und Dateinamen.
const FORBIDDEN_IDS: String = "(?<![A-Za-zÄÖÜäöüß])(lck|lpl|lec|lcs|cblol|lcp|msi|first_stand|baron|nexus)(?![A-Za-zÄÖÜäöüß])"

const _B: String = "(?:(?<=\\\\n)|(?<![A-Za-zÄÖÜäöüß]))"
const _E: String = "(?![A-Za-zÄÖÜäöüß])"
## Reihenfolge zählt: zuerst die Fälle mit Artikel, dann die Namen selbst.
const _RULES: Array[Array] = [
	["zu den Worlds" + _E, "zur World Championship"], [_B + "Worlds-", "World-Championship-"],
	[_B + "Worlds" + _E, "World Championship"],
	["zum MSI" + _E, "zu den Mid-Year Masters"], ["beim MSI" + _E, "bei den Mid-Year Masters"], ["für MSI" + _E, "für die Mid-Year Masters"],
	[_B + "MSI-", "Mid-Year-Masters-"], [_B + "MSI" + _E, "Mid-Year Masters"],
	[_B + "First-Stand-", "Season-Opener-"], [_B + "First Stand" + _E, "Season Opener"],
	["zerstört den Nexus", "zerstört die Base"],
	# Nachname aus der alten Namensliste; der Ersatz steht jetzt in names.csv
	[_B + "Nexus" + _E, "Vertex"],
	[_B + "Herold" + _E, "Wächter"], [_B + "Elder Drache" + _E, "Drachenmutter"], [_B + "Elder" + _E, "Drachenmutter"],
	[_B + "Baron" + _E, "Titan"],
	[_B + "LCK" + _E, "KEL"], [_B + "LPL" + _E, "CEL"], [_B + "LEC" + _E, "EPL"], [_B + "LCS" + _E, "NAPL"],
	[_B + "CBLOL" + _E, "LBR"], [_B + "LCP" + _E, "PPC"],
	[_B + "lck" + _E, "kel"], [_B + "lpl" + _E, "cel"], [_B + "lec" + _E, "epl"], [_B + "lcs" + _E, "napl"],
	[_B + "cblol" + _E, "lbr"], [_B + "lcp" + _E, "ppc"],
	[_B + "first_stand" + _E, "opener"], [_B + "msi" + _E, "mym"],
	# Kleines Transferfenster nach Split 1 (Wechselliste und Zähler)
	["\\|fs(?=[|\"])", "|opener"], ["\"fs\"", "\"opener\""],
]

## Nur für die Prüfung „Alter Spielstand“: macht aus neuen Namen wieder alte.
const _BACK: Array[Array] = [
	["World-Championship-", "Worlds-"], ["World Championship", "Worlds"], ["Mid-Year-Masters-", "MSI-"],
	["zu den Mid-Year Masters", "zum MSI"], ["Mid-Year Masters", "MSI"], ["Season-Opener-", "First-Stand-"], ["Season Opener", "First Stand"],
	["zerstört die Base", "zerstört den Nexus"], [_B + "Wächter" + _E, "Herold"], [_B + "Drachenmutter" + _E, "Elder Drache"],
	[_B + "Titan" + _E, "Baron"],
	[_B + "KEL" + _E, "LCK"], [_B + "CEL" + _E, "LPL"], [_B + "EPL" + _E, "LEC"], [_B + "NAPL" + _E, "LCS"],
	[_B + "LBR" + _E, "CBLOL"], [_B + "PPC" + _E, "LCP"],
	[_B + "kel" + _E, "lck"], [_B + "cel" + _E, "lpl"], [_B + "epl" + _E, "lec"], [_B + "napl" + _E, "lcs"],
	[_B + "lbr" + _E, "cblol"], [_B + "ppc" + _E, "lcp"],
	["\\|opener(?=[|\"])", "|fs"], [_B + "opener" + _E, "first_stand"], [_B + "mym" + _E, "msi"],
]


static func to_old(text: String) -> String:
	for rule: Array in _BACK:
		text = RegEx.create_from_string(rule[0]).sub(text, rule[1], true)
	return text


## Stellt einen Text (auch den ganzen JSON-Text eines Spielstands) auf die neuen Namen um.
static func convert(text: String) -> String:
	for rule: Array in _RULES:
		text = RegEx.create_from_string(rule[0]).sub(text, rule[1], true)
	return text
