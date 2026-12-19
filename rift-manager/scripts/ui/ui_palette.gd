class_name UiPalette
extends RefCounted
## Zentrale Farben der Oberfläche. Die Akzentfarbe steht genau einmal hier (ACCENT);
## UiTheme leitet beim Start alle Akzent-Töne im Theme daraus ab (Knöpfe, Fokus,
## Balken, Reiter). Andere Akzentfarbe = nur ACCENT ändern.
##
## Dazu Hilfen für Platzhalter-Wappen: Teamfarbe (Spalte farbe in teams.csv, sonst
## aus dem Teamnamen erzeugt) und Initialen.

## Akzentfarbe (Entscheidung 05.12.2026: vorerst Blau).
const ACCENT: Color = Color("#5B93FF")

## Hintergründe, von dunkel nach hell.
const BG: Color = Color(0.055, 0.071, 0.102)
const BG_BAR: Color = Color(0.071, 0.09, 0.129)
const BG_RAISED: Color = Color(0.086, 0.11, 0.153)
const BG_HOVER: Color = Color(0.133, 0.169, 0.235)
const BORDER: Color = Color(0.157, 0.188, 0.263)
const BORDER_STRONG: Color = Color(0.227, 0.271, 0.376)

## Schrift.
const TEXT: Color = Color(0.906, 0.922, 0.953)
const TEXT_MUTED: Color = Color(0.592, 0.631, 0.714)
const TEXT_ON_ACCENT: Color = Color(0.055, 0.071, 0.102)

## Signalfarben für Werte und Ergebnisse.
const GOOD: Color = Color(0.298, 0.761, 0.494)
const WARN: Color = Color(0.886, 0.714, 0.298)
const BAD: Color = Color(1.0, 0.478, 0.42)
## Dunkler, halbtransparenter Hintergrund hinter modalen Dialogen (GM1).
const MODAL_SHADE: Color = Color(0.0, 0.0, 0.0, 0.6)

## Feste Farbe je Rolle für Rollen-Badges (Plan UI2b). Nur hier ändern.
const ROLE_COLORS: Dictionary[String, Color] = {
	"TOP": Color("#E0794A"),
	"JGL": Color("#4FB477"),
	"MID": Color("#5B93FF"),
	"ADC": Color("#D9B23F"),
	"SUP": Color("#B47FE0"),
}

## Farben der Trait-Arten (positiv ▲, gemischt ◆, negativ ▼).
const TRAIT_COLORS: Dictionary[String, Color] = {
	"positiv": Color(0.298, 0.761, 0.494),
	"gemischt": Color(0.886, 0.714, 0.298),
	"negativ": Color(1.0, 0.478, 0.42),
}
const TRAIT_SYMBOLS: Dictionary[String, String] = {"positiv": "▲", "gemischt": "◆", "negativ": "▼"}


## Akzent beim Hover (heller).
static func accent_hover() -> Color:
	return ACCENT.lightened(0.18)


## Akzent beim Drücken (dunkler).
static func accent_pressed() -> Color:
	return ACCENT.darkened(0.15)


## Akzent mit Transparenz, z. B. für Hervorhebungen in Listen.
static func accent_soft(alpha: float = 0.18) -> Color:
	return Color(ACCENT, alpha)


## Teamfarbe: aus teams.csv (Spalte farbe), sonst aus dem Teamnamen erzeugt. Derselbe
## Name ergibt immer dieselbe Farbe (Farbton aus einem Hash, Sättigung und Helligkeit
## fest, damit weiße Initialen gut lesbar bleiben).
static func team_color(short: String, team_name: String) -> Color:
	if Database.has_team_color(short):
		return Database.get_team_color(short)
	var source: String = team_name if not team_name.is_empty() else short
	var h: int = source.hash() & 0x7FFFFFFF
	var hue: float = float(h % 360) / 360.0
	var sat: float = 0.55 + float((h >> 9) % 20) / 100.0
	var val: float = 0.62 + float((h >> 14) % 14) / 100.0
	return Color.from_hsv(hue, sat, val)


## Schriftfarbe, die auf einer Hintergrundfarbe gut lesbar ist.
static func text_on(background: Color) -> Color:
	return TEXT_ON_ACCENT if background.get_luminance() > 0.6 else Color.WHITE


## Initialen für Platzhalter-Wappen und -Porträts: bis zu drei Großbuchstaben aus den
## Wörtern des Namens ("Cloud 7" -> "C7", "Team All In" -> "TAI").
static func initials(text: String, max_letters: int = 3) -> String:
	var result: String = ""
	for word: String in text.split(" ", false):
		if result.length() >= max_letters:
			break
		result += word.substr(0, 1).to_upper()
	return result if not result.is_empty() else "?"


## Farbe einer Rolle (TOP, JGL, MID, ADC, SUP); unbekannt = gedämpft.
static func role_color(role: String) -> Color:
	return ROLE_COLORS.get(role, TEXT_MUTED)
