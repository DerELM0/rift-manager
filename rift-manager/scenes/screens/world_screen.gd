class_name WorldScreen
extends PanelContainer
## Einfacher Welt-Bildschirm: Jahr, Woche und Phase, Buttons zum Weiterspielen und
## je Liga eine kompakte Karte (WorldLeagueCard). Die Logik steckt in World.
##
## Layout und Texte in world_screen.tscn, Farben im Theme themes/rift_dark.tres.
## Die Buttons sind im Editor verbunden (Node-Dock > Signale).

## Klick auf „Im Saison-Bildschirm zeigen“ einer Liga. main.gd zeigt daraufhin die
## Saison im Saison-Bildschirm. label z. B. "LCK · Split 2 · 2026".
signal league_opened(season: Season, label: String, format: Dictionary)

const LEAGUE_CARD: PackedScene = preload("res://scenes/components/world_league_card.tscn")

@onready var _info_label: Label = %InfoLabel
@onready var _phase_chip: Label = %PhaseChip
@onready var _seed_spin: SpinBox = %SeedSpin
@onready var _timing_label: Label = %TimingLabel
@onready var _card_flow: HFlowContainer = %CardFlow

var _world: World = null


func _ready() -> void:
	_new_world()


## Die aktuelle Welt (z. B. für andere Bildschirme).
func get_world() -> World:
	return _world


func _new_world() -> void:
	_world = World.create(Database.get_all_teams(), Database.get_all_league_defs(),
			GameSettings.current(), int(_seed_spin.value))
	_timing_label.text = "Neue Welt mit Seed %d." % _world.world_seed
	_build_cards()
	_refresh()


# --- Buttons ----------------------------------------------------------------

func _on_next_week_button_pressed() -> void:
	_advance(func() -> void: _world.advance_week())


func _on_phase_end_button_pressed() -> void:
	_advance(func() -> void: _world.advance_to_phase_end())


func _on_year_end_button_pressed() -> void:
	_advance(func() -> void: _world.advance_to_year_end())


func _on_new_world_button_pressed() -> void:
	_new_world()


func _on_random_seed_button_pressed() -> void:
	_seed_spin.value = randi()


## Führt einen Schritt aus und misst die Rechenzeit.
func _advance(step: Callable) -> void:
	var start_ms: int = Time.get_ticks_msec()
	step.call()
	_timing_label.text = "Letzter Schritt: %.2f s" % ((Time.get_ticks_msec() - start_ms) / 1000.0)
	_refresh()


func _on_card_open_requested(league_id: String) -> void:
	var wl: World.WorldLeague = _world.get_league(league_id)
	var season: Season = wl.latest_season() if wl != null else null
	if season == null:
		return
	var split: int = int(_world.current_phase()["split"]) if wl.season != null else wl.records[-1].split
	var year: int = _world.year if wl.season != null else wl.records[-1].year
	league_opened.emit(season, "%s · Split %d · %d" % [wl.league.name, split, year], wl.latest_format())


# --- Anzeige ----------------------------------------------------------------

func _build_cards() -> void:
	for child: Node in _card_flow.get_children():
		_card_flow.remove_child(child)
		child.queue_free()
	for wl: World.WorldLeague in _world.leagues:
		var card: WorldLeagueCard = LEAGUE_CARD.instantiate()
		_card_flow.add_child(card)
		card.open_requested.connect(_on_card_open_requested)


func _refresh() -> void:
	var phase: Dictionary = _world.current_phase()
	_info_label.text = "Jahr %d · Woche %d von %d · %s (Woche %d von %d)" % [
		_world.year, _world.week + 1, World.weeks_per_year(), phase["name"],
		_world.week_in_phase() + 1, int(phase["weeks"])]
	_phase_chip.text = "Spielt: alle Tier-1-Ligen" if int(phase["split"]) > 0 else "Platzhalter-Wochen"
	var cards: Array[Node] = _card_flow.get_children()
	for i: int in _world.leagues.size():
		var card: WorldLeagueCard = cards[i]
		card.setup(_world, _world.leagues[i])
