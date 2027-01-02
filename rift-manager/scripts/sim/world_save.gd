class_name WorldSave
extends RefCounted
## Spielstände: speichert eine World komplett als JSON und lädt sie wieder.
## Kennt keine Szenen oder Nodes.
##
## Format: JSON, mit gzip gepackt (Datei <id>.json.gz). Entpackt (z. B. mit 7-Zip)
## ist es normales, lesbares JSON. Daneben liegt eine kleine, ungepackte Infodatei
## <id>.meta.json (Name, Datum, Jahr, Woche) für die Liste der Spielstände.
## Ablage: user://saves/ (unter Windows %APPDATA%/Godot/app_userdata/<Projekt>/saves).
##
## Warum JSON und nicht Godot-Resource (.tres/.res):
## - Robust gegen Code-Änderungen: Felder werden über Namen gelesen. Benennt man
##   Klassen oder Skripte um, bleiben alte Spielstände lesbar; neue Felder bekommen
##   beim Laden Standardwerte, alte Formate werden in _migrate() umgebaut.
## - Sicher: Resource-Dateien können Skripte enthalten, die beim Laden ausgeführt
##   werden. Fremde Spielstände wären damit gefährlich. JSON ist nur Daten.
## - Lesbar und prüfbar, auch außerhalb von Godot (z. B. mit Python).
##
## Exakt weiterspielen: Kommazahlen werden mit voller Genauigkeit geschrieben
## (17 Stellen), die Zufallsgeneratoren mit ihrem Zustand. Godots Zahlen-Parser
## liest 17 Stellen nicht in jedem Fall bitgenau zurück. Deshalb prüft _f() beim
## Speichern jede Kommazahl: Kommt sie beim Zurücklesen exakt heraus, steht sie
## als normale Zahl in der Datei, sonst als Text "f64:" plus die 8 Bytes in Hex.
## Eine geladene Welt spielt dadurch exakt so weiter wie die gespeicherte.
##
## Was gespeichert wird: Seed, Jahr, Woche (die Phase ergibt sich daraus), die
## Einstellungen, alle Ligen mit Team- und Spielerkopien, die laufenden Saisons
## mit allen Spielen, Playoffs und Zufallszustand sowie alle Split-Ergebnisse.
## Ganze Saisons gibt es nur fürs laufende Jahr (siehe World._start_new_year), ältere
## Splits nur als Zusammenfassung. So bleibt die Datei auch nach vielen Jahren klein.

## Version des Speicherformats. Bei jeder Änderung am Format erhöhen und in
## _migrate() einen Schritt von der alten zur neuen Version ergänzen.
const VERSION: int = 26
## Kennung am Dateianfang, damit fremde JSON-Dateien erkannt werden.
const FORMAT_ID: String = "rift-manager-save"

const SAVE_DIR: String = "user://saves/"
const DATA_EXTENSION: String = ".json.gz"
const META_EXTENSION: String = ".meta.json"
## Id des automatischen Spielstands (wird jedes Mal überschrieben).
const AUTOSAVE_ID: String = "autosave"
const AUTOSAVE_NAME: String = "Autosave"
## Kennung für Kommazahlen, die bitgenau als Hex gespeichert sind (siehe _f).
const FLOAT_TAG: String = "f64:"
## Die ersten zwei Bytes jeder gzip-Datei.
const GZIP_MAGIC_1: int = 0x1F
const GZIP_MAGIC_2: int = 0x8B
const UNPACK_ERROR: String = "Der Spielstand „%s“ ist beschädigt: Die Datei lässt sich nicht entpacken."
## Obergrenze beim Entpacken, schützt vor kaputten Dateien (256 MB).
const MAX_UNPACKED_BYTES: int = 256 * 1024 * 1024


## Ergebnis von save().
class SaveResult extends RefCounted:
	## Leer, wenn alles geklappt hat, sonst eine verständliche Fehlermeldung.
	var error: String = ""
	var id: String = ""
	## Größe der Datei (gepackt) und des JSON-Textes (ungepackt) in Bytes.
	var file_bytes: int = 0
	var json_bytes: int = 0

	func ok() -> bool:
		return error.is_empty()


## Ergebnis von load_save() und from_json().
class LoadResult extends RefCounted:
	## Die geladene Welt, oder null bei einem Fehler.
	var world: World = null
	## Leer, wenn alles geklappt hat, sonst eine verständliche Fehlermeldung.
	var error: String = ""
	## Version, mit der die Datei gespeichert wurde (0, wenn unbekannt).
	var version: int = 0

	func ok() -> bool:
		return world != null and error.is_empty()


## Ein Eintrag in der Liste der Spielstände.
class SaveInfo extends RefCounted:
	var id: String = ""
	var name: String = ""
	## Datum und Uhrzeit des Speicherns, z. B. "2026-11-27 14:05:12".
	var saved_at: String = ""
	var year: int = 0
	## Woche im Jahr, ab 1 gezählt (wie im Welt-Bildschirm).
	var week: int = 0
	var phase: String = ""
	## Kürzel von „dein Team“ (ab Format 16), sonst leer.
	var user_team: String = ""
	## Name des GM (ab Format 22, sonst leer).
	var gm_name: String = ""
	## Einstellung „Verdeckte Werte genau anzeigen“ an (ab Format 22).
	var hidden_values: bool = false
	var version: int = 0
	var file_bytes: int = 0
	## Nicht leer, wenn die Infodatei fehlt oder kaputt ist. Laden kann trotzdem gehen.
	var problem: String = ""


# --- Dateien ----------------------------------------------------------------

## Speichert die Welt unter einem Namen. Gleicher Name = gleiche Datei, sie wird
## überschrieben. id leer = aus dem Namen gebildet (id_from_name).
## Geschrieben wird erst in eine Zwischendatei, die dann umbenannt wird: Stürzt das
## Spiel beim Speichern ab, bleibt der alte Spielstand heil.
static func save(world: World, save_name: String, id: String = "") -> SaveResult:
	var result := SaveResult.new()
	result.id = id if not id.is_empty() else id_from_name(save_name)
	var dir_error: Error = DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	if dir_error != OK:
		result.error = "Der Ordner für Spielstände (%s) lässt sich nicht anlegen (Fehler %d)." % [SAVE_DIR, dir_error]
		return result

	var meta: Dictionary = _meta_for(world, save_name)
	var text: String = to_json(world, meta)
	var raw: PackedByteArray = text.to_utf8_buffer()
	var packed: PackedByteArray = raw.compress(FileAccess.COMPRESSION_GZIP)
	result.json_bytes = raw.size()
	result.file_bytes = packed.size()

	var path: String = data_path(result.id)
	var tmp_path: String = path + ".tmp"
	var write_error: String = _write_bytes(tmp_path, packed)
	if not write_error.is_empty():
		result.error = write_error
		return result
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	var rename_error: Error = DirAccess.rename_absolute(tmp_path, path)
	if rename_error != OK:
		result.error = "Der Spielstand konnte nicht abgelegt werden (Umbenennen fehlgeschlagen, Fehler %d)." % rename_error
		return result
	meta["file_bytes"] = result.file_bytes
	var meta_error: String = _write_bytes(meta_path(result.id), JSON.stringify(meta, "  ").to_utf8_buffer())
	if not meta_error.is_empty():
		result.error = "Spielstand gespeichert, aber die Infodatei fehlt: " + meta_error
	return result


## Lädt einen Spielstand. Bei Problemen (Datei fehlt, kaputt, zu neu) steht in
## LoadResult.error eine Meldung für den Spieler; es gibt keinen Absturz.
static func load_save(id: String) -> LoadResult:
	var path: String = data_path(id)
	if not FileAccess.file_exists(path):
		return _load_error("Den Spielstand „%s“ gibt es nicht (mehr)." % id)
	var packed: PackedByteArray = FileAccess.get_file_as_bytes(path)
	if packed.is_empty():
		return _load_error("Der Spielstand „%s“ lässt sich nicht lesen oder ist leer (Fehler %d)."
				% [id, FileAccess.get_open_error()])
	# Erst die gzip-Kennung prüfen (Bytes 1F 8B): Godot meldet beim Entpacken
	# fremder Daten sonst selbst Fehler im Debugger, bevor wir sie abfangen.
	if packed.size() < 2 or packed[0] != GZIP_MAGIC_1 or packed[1] != GZIP_MAGIC_2:
		return _load_error(UNPACK_ERROR % id)
	var raw: PackedByteArray = packed.decompress_dynamic(MAX_UNPACKED_BYTES, FileAccess.COMPRESSION_GZIP)
	if raw.is_empty():
		return _load_error(UNPACK_ERROR % id)
	return from_json(raw.get_string_from_utf8())


## Alle Spielstände, der neueste zuerst.
static func list_saves() -> Array[SaveInfo]:
	var result: Array[SaveInfo] = []
	if not DirAccess.dir_exists_absolute(SAVE_DIR):
		return result
	for file_name: String in DirAccess.get_files_at(SAVE_DIR):
		if not file_name.ends_with(DATA_EXTENSION):
			continue
		var info := SaveInfo.new()
		info.id = file_name.trim_suffix(DATA_EXTENSION)
		info.name = info.id
		var file := FileAccess.open(data_path(info.id), FileAccess.READ)
		if file != null:
			info.file_bytes = file.get_length()
		var meta: Variant = null
		if FileAccess.file_exists(meta_path(info.id)):
			meta = JSON.parse_string(FileAccess.get_file_as_string(meta_path(info.id)))
		if meta is Dictionary:
			info.name = str(meta.get("name", info.id))
			info.saved_at = str(meta.get("saved_at", ""))
			info.year = _as_int(meta.get("year", 0))
			info.week = _as_int(meta.get("week", 0))
			info.phase = str(meta.get("phase", ""))
			info.user_team = str(meta.get("user_team", ""))
			info.gm_name = str(meta.get("gm_name", ""))
			info.hidden_values = bool(meta.get("verdeckte_werte", false))
			info.version = _as_int(meta.get("version", 0))
			if info.version < 26:
				info.phase = LegacyNames.convert(info.phase)
		else:
			info.problem = "Infodatei fehlt oder ist beschädigt"
		result.append(info)
	result.sort_custom(func(x: SaveInfo, y: SaveInfo) -> bool: return x.saved_at > y.saved_at)
	return result


## Löscht einen Spielstand. Gibt eine Fehlermeldung zurück oder "".
static func delete_save(id: String) -> String:
	var path: String = data_path(id)
	if FileAccess.file_exists(path):
		var error: Error = DirAccess.remove_absolute(path)
		if error != OK:
			return "Der Spielstand „%s“ ließ sich nicht löschen (Fehler %d)." % [id, error]
	if FileAccess.file_exists(meta_path(id)):
		DirAccess.remove_absolute(meta_path(id))
	return ""


## Dateiname aus einem Namen: Kleinbuchstaben, Umlaute ausgeschrieben, alles
## außer a–z, 0–9, - und _ wird zu _. Leerer Name ergibt "spielstand".
static func id_from_name(save_name: String) -> String:
	var text: String = save_name.strip_edges().to_lower()
	for pair: Array in [["ä", "ae"], ["ö", "oe"], ["ü", "ue"], ["ß", "ss"]]:
		text = text.replace(pair[0], pair[1])
	var id: String = ""
	for c: String in text:
		var allowed: bool = (c >= "a" and c <= "z") or (c >= "0" and c <= "9") or c == "-" or c == "_"
		id += c if allowed else "_"
	id = id.strip_edges().left(60)
	return id if not id.replace("_", "").is_empty() else "spielstand"


static func data_path(id: String) -> String:
	return SAVE_DIR + id + DATA_EXTENSION


static func meta_path(id: String) -> String:
	return SAVE_DIR + id + META_EXTENSION


# --- Text (ohne Datei) ------------------------------------------------------

## Nur der Weltzustand als JSON-Text, ohne Datum und Name. Gleicher Text =
## gleiche Welt (für Prüfungen).
static func world_json(world: World) -> String:
	return JSON.stringify(_enc_world(world), "", false, true)


## Ein Turnier allein als JSON-Text (für Prüfungen).
static func tournament_json(t: Tournament) -> String:
	return JSON.stringify(_enc_tournament(t), "", false, true)


## Liest ein Turnier aus tournament_json(). null bei Fehlern (Meldung in errors).
static func tournament_from_json(text: String, errors: PackedStringArray) -> Tournament:
	var data: Variant = JSON.parse_string(text)
	if not data is Dictionary:
		errors.append("kein gültiges JSON")
		return null
	var reader := Reader.new()
	var t: Tournament = _dec_tournament(reader, data)
	errors.append_array(reader.errors)
	return t if reader.errors.is_empty() else null


## Die ganze Welt als JSON-Text (eine Zeile, volle Genauigkeit).
static func to_json(world: World, meta: Dictionary = {}) -> String:
	var data: Dictionary = {
		"format": FORMAT_ID,
		"version": VERSION,
		"meta": meta if not meta.is_empty() else _meta_for(world, ""),
		"world": _enc_world(world),
	}
	return JSON.stringify(data, "", false, true)


## Liest eine Welt aus JSON-Text. Prüft Kennung, Version und alle Felder.
static func from_json(text: String) -> LoadResult:
	var json := JSON.new()
	if json.parse(text) != OK:
		return _load_error("Der Spielstand ist beschädigt: kein gültiges JSON (Zeile %d: %s)."
				% [json.get_error_line(), json.get_error_message()])
	var data: Variant = json.data
	if not data is Dictionary or data.get("format", "") != FORMAT_ID:
		return _load_error("Das ist kein Spielstand von Rift Manager.")
	var version_value: Variant = data.get("version", null)
	if not (version_value is int or version_value is float) or int(version_value) < 1:
		return _load_error("Der Spielstand ist beschädigt: Die Versionsnummer fehlt.")
	var version: int = int(version_value)
	if version > VERSION:
		var too_new := _load_error(("Dieser Spielstand stammt aus einer neueren Version von Rift Manager "
				+ "(Speicherformat %d). Diese Version kann Spielstände bis Format %d laden.") % [version, VERSION])
		too_new.version = version
		return too_new
	# Version 26 (eigenes Universum): alte Namen und Kennungen im ganzen Text ersetzen.
	if version < 26:
		data = JSON.parse_string(LegacyNames.convert(text))
	data = _migrate(data, version)
	# Geldfaktor (GM0): Beträge auf den aktuellen geld_faktor umrechnen.
	var world_data: Variant = data.get("world")
	if world_data is Dictionary:
		var saved_factor: float = _to_float(world_data.get("money_factor", 1.0))
		var factor: float = MarketRules.param("geld_faktor", 1.0)
		if saved_factor > 0.0 and not is_equal_approx(saved_factor, factor):
			scale_money(world_data, factor / saved_factor)
			world_data["money_factor"] = factor

	var reader := Reader.new()
	var world: World = _dec_world(reader, reader.dict(data, "world", "Datei"))
	var result := LoadResult.new()
	result.version = version
	if not reader.errors.is_empty():
		result.error = "Der Spielstand ist beschädigt:\n– " + "\n– ".join(reader.errors)
		return result
	# Version 5 (Verträge, Schritt V1): Ältere Stände haben keine Markt-Werte. Sie
	# werden wie beim Anlegen einer Welt erzeugt (eigener Zufall, ohne Wirkung auf die
	# Simulation).
	if version < 5:
		world.init_market_data()
	# Version 7 (Kader 6–8, Schritt V3): Kader älterer Stände haben 5 Spieler und
	# werden wie beim Anlegen einer Welt aufgefüllt (mit Vertrag zur Forderung).
	if version < 7:
		world.ensure_rosters(true)
	result.world = world
	return result


## Baut ältere Speicherformate Schritt für Schritt auf VERSION um.
## Version 1 -> 2 (Turniere, 27.11.2026): Liste "tournaments" (leer) und je
## Split-Ergebnis "final_ranking". Ist die Saison noch gespeichert, wird die
## Platzierung genau berechnet (Halbfinal-Verlierer nach Tabelle), sonst
## angenähert: Meister, Finalist, dann die Tabelle.
## Version 2 -> 3 (Mid-Year Masters und World Championship, 27.11.2026): Teilnehmer bekommen "stage" (0,
## alle starteten in der ersten Stufe) und "place" (aus der Bezeichnung, z. B.
## "KEL 2" -> 2); Swiss-Stufen bekommen "round_one" (leer, keine Lostöpfe) und
## "pairing_levels" (leer, unbekannt).
## Version 25 -> 26 (eigenes Universum und Match-Ereignisse, 02.01.2027): Ligen, Turniere und
## Spielbegriffe heißen anders; from_json ersetzt alte Namen und Kennungen im ganzen Text
## (LegacyNames), der Spielverlauf alter Spiele zeigt dadurch ebenfalls die neuen Namen.
## Spiele haben "events" und "seed" statt "log" (alte behalten ihren Text), die Welt hat
## "match_archive" (fehlt es, leer).
## Version 24 -> 25 (Wochenablauf GM2, 30.12.2026): keine Umbauten. Die Welt hat "open_week"
## (vor einer eigenen Serie angehaltene Woche), "week_results" und "reported_mood", Saisons
## "waiting", "week_open" und "open_round", Turniere "open_steps", Stufen "open_step".
## Fehlen sie, ist nichts angehalten. Aufträge kennen neu den Typ "training".
## Version 22 -> 23 (Welt-Standards, 19.12.2026): Ältere Welten spielen alle Ligen
## einheitlich und die CEL mit 16 Teams. Ihre Einstellungen werden darauf gesetzt
## ("formate" Einheitlich, "cel_16_teams" an), damit sie so weiterlaufen wie bisher.
## Version 21 -> 22 (Spielstart GM1, 19.12.2026): keine Umbauten. Die Welt hat "gm_name"
## (fehlt er, leer) und "board_goals" (Saisonziele; fehlen sie und ist ein Team gewählt,
## werden sie beim Laden aus dem aktuellen Kader neu bestimmt, ohne Nachricht). Die
## Infodatei hat "gm_name" und "verdeckte_werte". Die Einstellungen haben "verletzungen" (fehlt
## es, aus).
## Version 20 -> 21 (GM-Modus Grundlagen GM0, 19.12.2026): keine Umbauten im JSON. Die Welt
## hat "gm_settings" (Spiel-Einstellungen; fehlen sie, alle Autopiloten an = Verhalten wie
## vorher), "orders" und "inbox" (fehlen sie, leer) und "money_factor" (Geldfaktor der
## Beträge; fehlt er, 1). Weicht er vom aktuellen geld_faktor ab, werden beim Laden alle
## Geldbeträge umgerechnet (scale_money): Alte Stände kommen so auf die Skala × 3,3.
## Version 19 -> 20 (Moral v1 und Ablösen, Schritt V9d, 13.12.2026): keine Umbauten. Spieler
## haben "satisfaction" (Zufriedenheit, −1 = ohne Wert), "satisfaction_low" und
## "transfer_wish" (Wechselwunsch mit Grund); fehlen sie, −1, 0 und "" (der Wert entsteht beim
## nächsten Update). Die Transfer-Zahlen der Chronik können "abloese_kauf|…" und
## "wunsch_neu|…" enthalten.
## Version 18 -> 19 (Gehaltsregeln, Schritt V9, 13.12.2026): keine Umbauten. Spieler haben
## "season_honors" (Erfolge der letzten Saison), "rep_change" und "title_points" (Jahr ->
## Titelpunkte); fehlen sie, leer bzw. 0 (kein Erfolgsaufschlag, kein Star-Rabatt bis zur
## nächsten Offseason). Die Bilanz der Chronik kann "steuer", "umverteilung" und
## "cap_summe" enthalten.
## Version 17 -> 18 (Comebacks, Schritt V8e, 12.12.2026): keine Umbauten. Die Welt hat
## "retired_pool" (zurückgetretene Spieler, die noch zurückkommen können, mit Rücktrittsjahr,
## OVR beim Rücktritt, Region und letztem Team; fehlt er, leer: Spieler, die vor dem Laden
## zurückgetreten sind, kommen nicht zurück). Spieler haben "comeback_year",
## "comeback_rest" und "comeback_step" (fehlen sie, 0).
## Die Transfer-Zahlen der Chronik können "comebacks" enthalten.
## Version 16 -> 17 (Rücktritte und Professionalität, Schritt V7, 12.12.2026): keine
## Umbauten. Rücktritte der Chronik haben "grund" ("alter", "kein_angebot", "nur_bank",
## "lange_vereinslos"; fehlt er, "alter") und "pro" (Professionalität, fehlt sie, -1). Die
## Transfer-Zahlen der Chronik können "fa_angebot", "fa_angebot_start" (Gamertags) und
## "ruecktritt_w6" enthalten (fehlen sie in einem alten Stand mitten im Fenster, zählen die
## Vereinslosen als ohne Angebot).
## Version 15 -> 16 (Oberfläche UI1, 05.12.2026): keine Umbauten. Die Welt hat "user_team"
## (Kürzel von „dein Team“, nur Blickwinkel der Oberfläche; fehlt es, leer = kein Team
## gewählt). Die Infodatei hat dasselbe Feld.
## Version 14 -> 15 (05.12.2026): keine Umbauten. Saisons haben "form_leader" (Team mit
## der besten Saisonform am Ende der regulären Saison, nur Info; fehlt es, leer).
## Version 13 -> 14 (Saisonform, 05.12.2026): keine Umbauten. Teams haben "morale"
## (fehlt sie, 0), Saison-Teams "peaks" und "crashouts" (fehlen sie, 0), Saisons die
## Option "formSpan" (fehlt sie, wirkt die Form wie früher).
## Version 12 -> 13 (Spielbonus, 05.12.2026): keine Umbauten. Saisonspieler haben
## "train_gain" und "game_gain" (fehlen sie, 0); Saisons die Optionen "gameBonus" und
## "gameBonusMult" (fehlen sie, gibt die Saison keinen Spielbonus).
## Version 11 -> 12 (Training normiert, 05.12.2026): keine Umbauten. Liga-Saisons haben
## die Option "trainScale"; fehlt sie (alte Stände), trainiert die laufende Saison wie
## bisher nur in den Spielwochen.
## Version 10 -> 11 (Wechsel zwischen Teams, Schritt V6, 05.12.2026): keine Umbauten.
## Neu sind "window_stats" (Zahlen der kleinen Fenster des laufenden Jahres, fehlt = leer)
## und in Liga-Saisons die Optionen "importMax" und "region" (fehlen sie, gilt die
## Importregel in dieser Saison nicht).
## Version 9 -> 10 (Stars im Pool, 05.12.2026): keine Umbauten. Neu ist je Spieler
## "free_since" (Jahr, seit dem er vereinslos ist); fehlt es, gilt 0 (unbekannt, die
## nächste Offseason setzt es für Vereinslose).
## Version 8 -> 9 (Transferfenster, Schritt V5, 05.12.2026): keine Umbauten. Neu ist
## die Transfer-Statistik je Jahr in der Chronik ("transfers"); fehlt sie, bleibt sie
## leer (eine laufende Offseason zählt dann ab der nächsten Runde).
## Version 7 -> 8 (Vertragsende, Schritt V4, 29.11.2026): keine Umbauten. Neu ist die
## Vertragsstatistik je Jahr in der Chronik ("contracts"); fehlt sie, bleibt sie leer.
## Version 6 -> 7 (Kader, Schritt V3, 27.11.2026): keine Umbauten. Neu ist die
## Aufstellung je Team ("lineup", Rolle -> Index im Kader); fehlt sie, spielt je
## Rolle der erste Spieler. from_json füllt Kader alter Stände auf 6 auf.
## Version 5 -> 6 (Finanzen, Schritt V2, 27.11.2026): keine Umbauten. Neu sind die
## Bilanz je Team in der Chronik ("finances") und die Karriere-Erfolge je Spieler
## ("honors"); fehlen sie, bleiben sie leer.
## Version 4 -> 5 (Verträge, Schritt V1, 27.11.2026): keine Umbauten im JSON. Die
## neuen Felder (Reputation, Professionalität, Vertrag, Residenz, Budget, Vorstand,
## Liga-Finanzen) fehlen in alten Ständen; from_json erzeugt sie nach dem Lesen.
## Version 3 -> 4 (Offseason, 27.11.2026): "free_agents" (leer) und "year_records"
## (leer, frühere Jahre haben keine Chronik).
static func _migrate(data: Dictionary, from_version: int) -> Dictionary:
	data = _migrate_to_3(data, from_version)
	if from_version < 23:
		var w23: Variant = data.get("world")
		if w23 is Dictionary and (w23 as Dictionary).get("settings") is Dictionary:
			var st: Dictionary = (w23 as Dictionary)["settings"]
			st["formate"] = GameSettings.Formate.EINHEITLICH
			st["cel_16_teams"] = true
	# 24 (20.12.2026): Championship Points und Qualifikationsreihenfolge je Split,
	# points_before je Saison. Fehlen sie, sind sie leer; ältere Welten behalten ihre
	# Formate aus dem Spielstand (CEL und PPC dort noch einheitlich). Kein Schritt nötig.
	if from_version < 4:
		var world: Variant = data.get("world")
		if world is Dictionary:
			if not (world as Dictionary).has("free_agents"):
				world["free_agents"] = {}
			if not (world as Dictionary).has("year_records"):
				world["year_records"] = []
	return data


static func _migrate_to_3(data: Dictionary, from_version: int) -> Dictionary:
	data = _migrate_to_2(data, from_version)
	if from_version < 3:
		var world: Variant = data.get("world")
		var tournaments: Variant = world.get("tournaments", []) if world is Dictionary else []
		for t: Variant in (tournaments if tournaments is Array else []):
			if not t is Dictionary:
				continue
			var entries: Variant = t.get("entries", [])
			for e: Variant in (entries if entries is Array else []):
				if e is Dictionary:
					if not (e as Dictionary).has("stage"):
						e["stage"] = 0
					if not (e as Dictionary).has("place"):
						var parts: PackedStringArray = str(e.get("label", "")).split(" ")
						e["place"] = parts[parts.size() - 1].to_int() if parts.size() > 0 else 0
			var stages: Variant = t.get("stages", [])
			for st: Variant in (stages if stages is Array else []):
				_add_round_one(st)
	return data


## Version 2 -> 3: Swiss-Stufen (auch in Gruppen) bekommen ein leeres "round_one".
static func _add_round_one(stage: Variant) -> void:
	if not stage is Dictionary:
		return
	if str(stage.get("type", "")) == "swiss" and not (stage as Dictionary).has("round_one"):
		stage["round_one"] = []
	if str(stage.get("type", "")) == "swiss" and not (stage as Dictionary).has("pairing_levels"):
		stage["pairing_levels"] = []
	var groups: Variant = stage.get("groups", [])
	for g: Variant in (groups if groups is Array else []):
		_add_round_one(g)


static func _migrate_to_2(data: Dictionary, from_version: int) -> Dictionary:
	if from_version < 2:
		var world: Variant = data.get("world")
		if world is Dictionary:
			if not (world as Dictionary).has("tournaments"):
				world["tournaments"] = []
			var leagues: Variant = world.get("leagues", [])
			for league: Variant in (leagues if leagues is Array else []):
				if not league is Dictionary:
					continue
				var records: Variant = league.get("records", [])
				for record: Variant in (records if records is Array else []):
					if record is Dictionary and not (record as Dictionary).has("final_ranking"):
						record["final_ranking"] = _ranking_from_v1(record)
	return data


## Platzierung für ein Split-Ergebnis aus Version 1 (siehe _migrate).
static func _ranking_from_v1(record: Dictionary) -> Array:
	var order: Array = []
	var table: Variant = record.get("table", [])
	for row: Variant in (table if table is Array else []):
		if row is Dictionary:
			order.append(str(row.get("short", "")))
	var result: Array = [str(record.get("champion", "")), str(record.get("runner_up", ""))]
	var season: Variant = record.get("season")
	if season is Dictionary and season.get("playoffs") is Dictionary:
		var rounds: Variant = season["playoffs"].get("rounds", [])
		if rounds is Array and rounds.size() >= 2:
			for round_index: int in [1, 0]:
				var losers: Array = []
				var round_data: Variant = rounds[round_index]
				var series_list: Variant = round_data.get("series", []) if round_data is Dictionary else []
				for sr: Variant in (series_list if series_list is Array else []):
					if sr is Dictionary:
						var a: String = str(sr.get("a", ""))
						losers.append(str(sr.get("b", "")) if str(sr.get("winner", "")) == a else a)
				losers.sort_custom(func(x: String, y: String) -> bool: return order.find(x) < order.find(y))
				result.append_array(losers)
	for short: Variant in order:
		if not result.has(short):
			result.append(short)
	return result


# --- Kodieren (Welt -> Dictionary) ------------------------------------------

static func _meta_for(world: World, save_name: String) -> Dictionary:
	return {
		"name": save_name,
		"saved_at": Time.get_datetime_string_from_system(false, true),
		"version": VERSION,
		"year": world.year,
		"week": world.week + 1,
		"phase": world.current_phase()["name"],
		"world_seed": world.world_seed,
		"user_team": world.user_team,
		"gm_name": world.gm_name,
		"verdeckte_werte": bool(world.gm_settings.get("verdeckte_werte", false)),
	}


static func _enc_world(w: World) -> Dictionary:
	var free_agents: Dictionary = {}
	for region: String in w.free_agents:
		var list: Array = []
		for p: Player in w.free_agents[region]:
			list.append(_enc_player(p))
		free_agents[region] = list
	var archive: Array = []
	for entry: World.ArchivedSeries in w.match_archive:
		archive.append({"year": entry.year, "split": entry.split, "league_id": entry.league_id,
			"stage": entry.stage, "final": entry.is_final,
			"name_a": entry.series.games[0].team_a.name, "name_b": entry.series.games[0].team_b.name,
			"series": _enc_series(null, entry.series)})
	var years: Array = []
	for r: World.YearRecord in w.year_records:
		years.append(_enc_year(r))
	var retired_pool: Array = []
	for e: Dictionary in w.retired_pool:
		retired_pool.append({"player": _enc_player(e["player"]), "year": e["year"], "ovr": _f(e["ovr"]),
			"region": e["region"], "team": e["team"]})
	var tournaments: Array = []
	for t: Tournament in w.tournaments:
		tournaments.append(_enc_tournament(t))
	var leagues: Array = []
	for wl: World.WorldLeague in w.leagues:
		var records: Array = []
		for r: World.SplitRecord in wl.records:
			records.append(_enc_record(r))
		leagues.append({
			"league": _enc_league(wl.league),
			"teams": _enc_teams(wl.teams),
			"season": _enc_season(wl.season) if wl.season != null else null,
			"format": wl.format,
			"records": records,
		})
	return {
		"world_seed": w.world_seed,
		"year": w.year,
		"week": w.week,
		"settings": _enc_settings(w.settings),
		"leagues": leagues,
		"tournaments": tournaments,
		"free_agents": free_agents,
		"year_records": years,
		"window_stats": w.window_stats,
		"user_team": w.user_team,
		"retired_pool": retired_pool,
		"gm_settings": w.gm_settings,
		"orders": w.orders,
		"inbox": w.inbox,
		"money_factor": _f(w.money_factor),
		"gm_name": w.gm_name,
		"board_goals": w.board_goals,
		"open_week": w.open_week,
		"week_results": w.week_results,
		"match_archive": archive,
		"reported_mood": w.reported_mood,
	}


static func _enc_settings(s: GameSettings) -> Dictionary:
	return {
		"tier1_modell": s.tier1_modell, "formate": s.formate, "cel_16_teams": s.cel_16_teams,
		"regionale_entwicklung": s.regionale_entwicklung,
		"burnout": s.burnout, "draft": s.draft, "spielerinnen": s.spielerinnen, "autosave": s.autosave,
		"verletzungen": s.verletzungen,
	}


static func _enc_league(l: League) -> Dictionary:
	return {
		"id": l.id, "name": l.name, "region": l.region, "tier": l.tier,
		"team_count": l.team_count, "team_count_setting": l.team_count_setting,
		"formats": Array(l.formats), "slots_opener": l.slots_opener,
		"slots_mym": l.slots_mym, "slots_worlds": l.slots_worlds,
		"tier1_model": l.tier1_model, "guest_slots": l.guest_slots, "parent": l.parent,
		"start_budget": l.start_budget, "sponsor_basis": l.sponsor_basis, "import_max": l.import_max,
	}


static func _enc_teams(teams: Array[Team]) -> Array:
	var result: Array = []
	for t: Team in teams:
		result.append(_enc_team(t))
	return result


static func _enc_team(t: Team) -> Dictionary:
	var lineup: Dictionary = {}
	for role: Variant in t.lineup:
		var index: int = t.players.find(t.lineup[role])
		if index >= 0:
			lineup[role] = index
	var players: Array = []
	for p: Player in t.players:
		players.append(_enc_player(p))
	var coach: Variant = null
	if t.coach != null:
		coach = {"name": t.coach.name, "drafting": t.coach.drafting, "development": t.coach.development,
			"motivation": t.coach.motivation, "tactics": t.coach.tactics, "management": t.coach.management}
	return {"short": t.short, "name": t.name, "league": t.league, "tier": t.tier,
		"language": t.language, "chemistry": _f(t.chemistry), "coach": coach, "players": players,
		"budget": t.budget, "reputation": t.reputation, "board": t.board, "lineup": lineup,
		"morale": _f(t.morale)}


static func _enc_player(p: Player) -> Dictionary:
	return {
		"team_short": p.team_short, "real_name": p.real_name, "nickname": p.nickname,
		"role": p.role, "age": p.age, "gender": p.gender, "languages": Array(p.languages),
		"english": _f(p.english), "mechanics": _f(p.mechanics), "laning": _f(p.laning),
		"macro": _f(p.macro), "teamwork": _f(p.teamwork), "mental": _f(p.mental),
		"charisma": p.charisma, "potential": p.potential, "form": _f(p.form),
		"traits": Array(p.traits),
		"reputation": p.reputation, "professionalism": p.professionalism,
		"contract": _enc_contract(p.contract) if p.contract != null else null,
		"region_years": p.region_years,
		"honors": p.honors,
		"free_since": p.free_since,
		"comeback_year": p.comeback_year,
		"comeback_rest": _f(p.comeback_rest),
		"comeback_step": _f(p.comeback_step),
		"season_honors": p.season_honors,
		"rep_change": p.rep_change,
		"title_points": p.title_points,
		"satisfaction": _f(p.satisfaction),
		"satisfaction_low": p.satisfaction_low,
		"transfer_wish": p.transfer_wish,
	}


static func _enc_contract(c: Contract) -> Dictionary:
	return {"team": c.team, "salary": c.salary, "start_year": c.start_year, "end_year": c.end_year,
		"buyout": c.buyout}


static func _dec_contract(d: Dictionary) -> Contract:
	return Contract.make(str(d.get("team", "")), _as_int(d.get("salary", 0)), _as_int(d.get("start_year", 0)),
			_as_int(d.get("end_year", 0)), _as_int(d.get("buyout", 0)))


## Chronik eines Jahres. Kommazahlen über _f() (bitgenau, siehe oben).
static func _enc_year(r: World.YearRecord) -> Dictionary:
	var retired: Array = []
	for e: Dictionary in r.retired:
		var row: Dictionary = e.duplicate()
		row["ovr"] = _f(float(e["ovr"]))
		retired.append(row)
	var snapshot: Array = []
	for row: Array in r.snapshot:
		var out: Array = row.slice(0, 5)
		for i: int in range(5, mini(11, row.size())):
			out.append(_f(float(row[i])))
		if row.size() > 11:
			out.append(int(row[11]))
		snapshot.append(out)
	return {"year": r.year, "players_before": r.players_before, "retired": retired, "rookies": r.rookies,
		"promoted": r.promoted, "champions": r.champions, "tournament_winners": r.tournament_winners,
		"finances": r.finances, "contracts": r.contracts, "transfers": r.transfers, "snapshot": snapshot}


static func _enc_record(r: World.SplitRecord) -> Dictionary:
	return {
		"year": r.year, "split": r.split, "league_id": r.league_id, "format": r.format,
		"champion": r.champion, "champion_name": r.champion_name, "runner_up": r.runner_up,
		"table": r.table, "awards": _enc_awards(r.awards), "final_ranking": r.final_ranking,
		"points": r.points, "points_total": r.points_total, "qualification": r.qualification,
		"season": _enc_season(r.season) if r.season != null else null,
	}


static func _enc_tournament(t: Tournament, with_engine: bool = true) -> Dictionary:
	var entries: Array = []
	for e: Tournament.Entry in t.entries:
		entries.append({"short": e.short, "name": e.name, "region": e.region, "league_id": e.league_id,
			"label": e.label, "stage": e.stage, "place": e.place})
	var stages: Array = []
	for st: TournamentStage in t.stages:
		stages.append(_enc_stage(t, st))
	return {
		"id": t.id, "name": t.name, "year": t.year, "seed": t.tournament_seed, "preset": t.preset,
		"entries": entries, "engine": _enc_season(t.engine) if with_engine else null, "stages": stages,
		"stage_index": t.stage_index, "weeks_played": t.weeks_played, "done": t.done,
		"champion": t.champion, "open_steps": t.open_steps,
	}


static func _enc_stage(t: Tournament, st: TournamentStage) -> Dictionary:
	var d: Dictionary = {"type": str(st.config.get("type", "")), "name": st.name, "config": st.config,
		"seeds": st.seeds, "steps_played": st.steps_played, "open_step": st.open_step}
	if st is BracketStage:
		var b: BracketStage = st
		d["matches"] = _enc_matches(t, b.matches)
		d["advance_from"] = b.advance_from
		d["out_step"] = b.out_step
	elif st is SwissStage:
		var sw: SwissStage = st
		d["matches"] = _enc_matches(t, sw.matches)
		d["records"] = sw.records
		d["qualified"] = sw.qualified
		d["eliminated"] = sw.eliminated
		d["out_step"] = sw.out_step
		d["round_one"] = sw.round_one
		d["pairing_levels"] = sw.pairing_levels
		d["round_one_level"] = sw.round_one_level
	elif st is GroupStage:
		var groups: Array = []
		for g: TournamentStage in (st as GroupStage).groups:
			groups.append(_enc_stage(t, g))
		d["groups"] = groups
	return d


static func _enc_matches(t: Tournament, matches: Array[TournamentMatch]) -> Array:
	var result: Array = []
	for m: TournamentMatch in matches:
		result.append({
			"id": m.id, "bracket": m.bracket, "round": m.round_number, "label": m.label,
			"src_a": m.src_a, "src_b": m.src_b, "best_of": m.best_of, "elimination": m.elimination,
			"team_a": m.team_a, "team_b": m.team_b, "winner": m.winner, "loser": m.loser,
			"step": m.step, "week": m.week,
			"series": _enc_series(t.engine, m.series) if m.series != null else null,
		})
	return result


static func _enc_awards(awards: Dictionary) -> Dictionary:
	var result: Dictionary = awards.duplicate()
	result["improved_gain"] = _f(float(awards.get("improved_gain", 0.0)))
	return result


static func _enc_season(s: Season) -> Dictionary:
	var teams: Array = []
	for t: SeasonTeam in s.teams:
		var players: Array = []
		for sp: SeasonPlayer in t.players:
			var start_stats: Array = []
			for x: float in sp.start_stats:
				start_stats.append(_f(x))
			var history: Array = []
			for h: Dictionary in sp.history:
				history.append({"week": h["week"], "form": _f(h["form"]), "ovr": _f(h["ovr"])})
			players.append({
				"start_stats": start_stats, "start_ovr": _f(sp.start_ovr), "start_form": _f(sp.start_form),
				"games": sp.games, "grade_sum": sp.grade_sum, "mvps": sp.mvps, "kills": sp.kills,
				"deaths": sp.deaths, "assists": sp.assists, "gold": sp.gold, "grades": sp.grades,
				"history": history, "train_gain": _f(sp.train_gain), "game_gain": _f(sp.game_gain),
			})
		teams.append({
			"team": _enc_team(t.team), "players": players, "chem_start": _f(t.chem_start),
			"wins": t.wins, "losses": t.losses, "maps_won": t.maps_won, "maps_lost": t.maps_lost,
			"last": t.last, "streak": t.streak, "group": t.group, "peaks": t.peaks, "crashouts": t.crashouts,
		})
	var results: Array = []
	for w: Season.Week in s.results:
		var days: Array = []
		for day: Array in w.days:
			var series: Array = []
			for sr: Season.Series in day:
				series.append(_enc_series(s, sr))
			days.append(series)
		results.append({"number": w.number, "phase": w.phase, "days": days})
	var playoffs: Variant = null
	if s.playoffs != null:
		var rounds: Array = []
		for r: Season.PlayoffRound in s.playoffs.rounds:
			rounds.append(_enc_round(s, r))
		playoffs = {"seeds": s.playoffs.seeds, "rounds": rounds, "champion": s.playoffs.champion}
	return {
		"opt": _enc_opt(s.opt), "teams": teams, "weeks": s.weeks, "week": s.week, "results": results,
		"playoffs": playoffs, "done": s.done, "phase": s.phase, "phase2_pending": s.phase2_pending,
		"form_leader": s.form_leader,
		# Originalgetreue Formate (Format 23): Stufen nach der regulären Saison (Turnier auf
		# dieser Saison, ohne eigene Engine) und Zahl der Wochenentwicklungen über die Welt.
		"bracket": _enc_tournament(s.bracket, false) if s.bracket != null else null,
		"dev_count": s.dev_count,
		"points_before": s.points_before,
		# Anhalten vor eigenen Serien (Format 25)
		"waiting": s.waiting, "week_open": s.week_open,
		"open_round": _enc_round(s, s.open_round) if s.open_round != null else null,
		# interne Felder der Saison: Serien-Zähler und Zufallsgenerator
		"seed_ctr": s._seed_ctr, "rng_state": s._rng.get_state(),
	}


static func _enc_round(s: Season, r: Season.PlayoffRound) -> Dictionary:
	var series: Array = []
	for sr: Season.Series in r.series:
		series.append(_enc_series(s, sr))
	return {"name": r.name, "series": series}


static func _dec_round(rd: Reader, s: Season, d: Dictionary, where: String) -> Season.PlayoffRound:
	var pr := Season.PlayoffRound.new()
	pr.name = rd.text(d, "name", where)
	for sv: Variant in rd.arr(d, "series", where):
		var sr: Season.Series = _dec_series(rd, s, rd.item(sv, where), where)
		if sr != null:
			pr.series.append(sr)
	return pr


static func _enc_series(s: Season, sr: Season.Series) -> Dictionary:
	var games: Array = []
	for g: MatchResult in sr.games:
		games.append(_enc_game(s, sr, g))
	return {"a": sr.a, "b": sr.b, "best_of": sr.best_of, "wins_a": sr.wins_a, "wins_b": sr.wins_b,
		"winner": sr.winner, "games": games}


## Ein Spiel. Die Ereignisse stehen als kurzer Code (MatchEvent.encode),
## der Textverlauf entsteht daraus. Spiele aus Spielständen bis Format 25 haben stattdessen
## ihren fertigen Text als [Minute, Text, Seite, Art]. Die Spieler der Bewertungen stehen als
## Position im Kader (Rollenreihenfolge), im Archiv (s = null) als −1.
static func _enc_game(s: Season, sr: Season.Series, g: MatchResult) -> Dictionary:
	var ratings: Dictionary = {}
	for side: String in ["A", "B"]:
		var team: Team = s.get_team(sr.a if side == "A" else sr.b).team if s != null else null
		var list: Array = []
		for r: MatchResult.PlayerRating in g.ratings[side]:
			list.append({"player": team.players.find(r.player) if team != null else -1, "name": r.name, "role": r.role,
				"kills": r.kills, "deaths": r.deaths, "assists": r.assists, "kda": _f(r.kda),
				"grade": r.grade, "comm": _f(r.comm), "gold": r.gold})
		ratings[side] = list
	var d: Dictionary = {
		"winner": g.winner, "duration": g.duration, "gold": g.gold, "gold14": g.gold14,
		"leader14": g.leader14, "draft": g.draft, "plans": g.plans,
		"ratings": ratings, "mvp": g.mvp, "drakes": g.drakes, "fights": g.fights,
		"team_gold": g.team_gold, "kills": g.kills,
	}
	if not g.has_events():
		var log_entries: Array = []
		for e: MatchResult.LogEntry in g.old_log:
			log_entries.append([e.minute, e.text, e.side, e.kind])
		d["log"] = log_entries
	else:
		d["events"] = g.events_code()
		d["seed"] = g.game_seed
	return d


# --- Dekodieren (Dictionary -> Welt) ----------------------------------------

## Liest Felder und merkt sich Fehler, statt abzustürzen. Fehlt ein Feld oder hat
## es den falschen Typ, kommt ein Standardwert zurück und ein Eintrag in errors.
class Reader extends RefCounted:
	const MAX_ERRORS: int = 8
	var errors: PackedStringArray = []

	func fail(message: String) -> void:
		if errors.size() < MAX_ERRORS:
			errors.append(message)

	func dict(d: Dictionary, key: String, where: String) -> Dictionary:
		var v: Variant = d.get(key)
		if v is Dictionary:
			return v
		fail("%s: Feld „%s“ fehlt oder ist kein Objekt." % [where, key])
		return {}

	## Dictionary oder null (für Felder, die leer sein dürfen).
	func dict_or_null(d: Dictionary, key: String, where: String) -> Variant:
		var v: Variant = d.get(key)
		if v == null or v is Dictionary:
			return v
		fail("%s: Feld „%s“ ist kein Objekt." % [where, key])
		return null

	func arr(d: Dictionary, key: String, where: String) -> Array:
		var v: Variant = d.get(key)
		if v is Array:
			return v
		fail("%s: Feld „%s“ fehlt oder ist keine Liste." % [where, key])
		return []

	func num(d: Dictionary, key: String, where: String) -> float:
		var v: Variant = d.get(key)
		if v is float or v is int or WorldSave._is_tagged_float(v):
			return WorldSave._to_float(v)
		fail("%s: Feld „%s“ fehlt oder ist keine Zahl." % [where, key])
		return 0.0

	func integer(d: Dictionary, key: String, where: String) -> int:
		return int(num(d, key, where))

	func text(d: Dictionary, key: String, where: String) -> String:
		var v: Variant = d.get(key)
		if v is String:
			return v
		fail("%s: Feld „%s“ fehlt oder ist kein Text." % [where, key])
		return ""

	func flag(d: Dictionary, key: String, where: String) -> bool:
		var v: Variant = d.get(key)
		if v is bool:
			return v
		fail("%s: Feld „%s“ fehlt oder ist nicht wahr/falsch." % [where, key])
		return false

	## Listeneintrag als Dictionary.
	func item(v: Variant, where: String) -> Dictionary:
		if v is Dictionary:
			return v
		fail("%s: Eintrag ist kein Objekt." % where)
		return {}

	func strings(d: Dictionary, key: String, where: String) -> Array[String]:
		var result: Array[String] = []
		for v: Variant in arr(d, key, where):
			result.append(str(v))
		return result

	func ints(d: Dictionary, key: String, where: String) -> Array[int]:
		var result: Array[int] = []
		for v: Variant in arr(d, key, where):
			result.append(WorldSave._as_int(v))
		return result

	func floats(d: Dictionary, key: String, where: String) -> Array[float]:
		var result: Array[float] = []
		for v: Variant in arr(d, key, where):
			if v is float or v is int or WorldSave._is_tagged_float(v):
				result.append(WorldSave._to_float(v))
			else:
				fail("%s: Feld „%s“ enthält etwas anderes als Zahlen." % [where, key])
				result.append(0.0)
		return result


static func _dec_world(rd: Reader, d: Dictionary) -> World:
	var w := World.new()
	w.world_seed = rd.integer(d, "world_seed", "Welt")
	w.year = rd.integer(d, "year", "Welt")
	w.week = rd.integer(d, "week", "Welt")
	if w.week < 0 or w.week >= World.weeks_per_year():
		rd.fail("Welt: Woche %d liegt außerhalb des Jahres." % w.week)
		w.week = 0
	w.settings = _dec_settings(d.get("settings"))
	for v: Variant in rd.arr(d, "leagues", "Welt"):
		var ld: Dictionary = rd.item(v, "Liga")
		var wl := World.WorldLeague.new()
		wl.league = _dec_league(rd, rd.dict(ld, "league", "Liga"))
		var where: String = "Liga %s" % wl.league.id
		wl.teams = _dec_teams(rd, rd.arr(ld, "teams", where), where)
		var season_data: Variant = rd.dict_or_null(ld, "season", where)
		if season_data != null:
			wl.season = _dec_season(rd, season_data, where)
		wl.format = _dec_format(ld.get("format"))
		for rv: Variant in rd.arr(ld, "records", where):
			wl.records.append(_dec_record(rd, rd.item(rv, where), where))
		w.leagues.append(wl)
	for tv: Variant in rd.arr(d, "tournaments", "Welt"):
		w.tournaments.append(_dec_tournament(rd, rd.item(tv, "Turnier")))
	var pools: Dictionary = rd.dict(d, "free_agents", "Welt")
	for region: Variant in pools:
		var list: Array[Player] = []
		var raw: Variant = pools[region]
		for pv: Variant in (raw if raw is Array else []):
			list.append(_dec_player(rd, rd.item(pv, "Vereinslose"), "Vereinslose %s" % region))
		w.free_agents[str(region)] = list
	for yv: Variant in rd.arr(d, "year_records", "Welt"):
		w.year_records.append(_dec_year(rd, rd.item(yv, "Chronik")))
	_dec_counts(d.get("window_stats", {}), w.window_stats)
	w.user_team = str(d.get("user_team", ""))
	# ab Version 18 (Comebacks, V8e); fehlt es, ist der Ruhestand-Pool leer
	var raw_pool: Variant = d.get("retired_pool", [])
	for ev: Variant in (raw_pool if raw_pool is Array else []):
		var e: Dictionary = rd.item(ev, "Ruhestand")
		w.retired_pool.append({"player": _dec_player(rd, rd.dict(e, "player", "Ruhestand"), "Ruhestand"),
			"year": rd.integer(e, "year", "Ruhestand"), "ovr": rd.num(e, "ovr", "Ruhestand"),
			"region": rd.text(e, "region", "Ruhestand"), "team": rd.text(e, "team", "Ruhestand")})
	# ab Version 21 (GM0)
	var raw_settings: Variant = d.get("gm_settings", null)
	w.gm_settings = GmRules.normalize(raw_settings if raw_settings is Dictionary else {},
			{} if raw_settings is Dictionary else GmRules.defaults_all_autopilot())
	var raw_orders: Variant = d.get("orders", [])
	for ov: Variant in (raw_orders if raw_orders is Array else []):
		if ov is Dictionary:
			w.orders.append(_normalize_numbers(ov))
	var raw_inbox: Variant = d.get("inbox", [])
	for mv: Variant in (raw_inbox if raw_inbox is Array else []):
		if mv is Dictionary:
			w.inbox.append(_normalize_numbers(mv))
	w.money_factor = _to_float(d.get("money_factor", 1.0))
	# ab Version 22 (GM1)
	w.gm_name = str(d.get("gm_name", ""))
	var raw_goals: Variant = d.get("board_goals", null)
	if raw_goals is Dictionary:
		w.board_goals = _normalize_numbers(raw_goals)
	elif not w.user_team.is_empty():
		w.board_goals = GmRules.season_goals(w, w.user_team)
	# ab Version 25 (GM2): angehaltene Woche
	var raw_open: Variant = d.get("open_week", {})
	if raw_open is Dictionary:
		w.open_week = _normalize_numbers(raw_open)
	var raw_results: Variant = d.get("week_results", [])
	for wr: Variant in (raw_results if raw_results is Array else []):
		if wr is Dictionary:
			w.week_results.append(_normalize_numbers(wr))
	w.reported_mood = _as_int(d.get("reported_mood", 0))
	# ab Version 26 (M0): eigene Liga-Serien und Split-Finals früherer Jahre
	var raw_archive: Variant = d.get("match_archive", [])
	for av: Variant in (raw_archive if raw_archive is Array else []):
		var ad: Dictionary = rd.item(av, "Match-Archiv")
		var entry := World.ArchivedSeries.new()
		entry.year = rd.integer(ad, "year", "Match-Archiv")
		entry.split = rd.integer(ad, "split", "Match-Archiv")
		entry.league_id = rd.text(ad, "league_id", "Match-Archiv")
		entry.stage = rd.text(ad, "stage", "Match-Archiv")
		entry.is_final = bool(ad.get("final", false))
		var sd: Dictionary = rd.dict(ad, "series", "Match-Archiv")
		entry.series = _dec_series(rd, null, sd, "Match-Archiv",
				World.team_stub(str(sd.get("a", "")), str(ad.get("name_a", "")), entry.league_id),
				World.team_stub(str(sd.get("b", "")), str(ad.get("name_b", "")), entry.league_id))
		if entry.series != null and not entry.series.games.is_empty():
			w.match_archive.append(entry)
		else:
			rd.fail("Match-Archiv: Serie ohne Spiele.")
	if not w.open_week.is_empty() and (int(w.open_week.get("liga", 0)) >= w.leagues.size() or w.open_match().is_empty()):
		rd.fail("Welt: Die angehaltene Woche passt zu keiner offenen Serie.")
		w.open_week = {}
	return w


## Zähler (int) und Namenslisten (Array[String]) einer Chronik-Statistik.
static func _dec_counts(source: Variant, target: Dictionary) -> void:
	if not source is Dictionary:
		return
	for key: Variant in source:
		var value: Variant = source[key]
		if value is Array:
			var names: Array[String] = []
			for item: Variant in value:
				names.append(str(item))
			target[str(key)] = names
		else:
			target[str(key)] = _as_int(value)


static func _dec_year(rd: Reader, d: Dictionary) -> World.YearRecord:
	var r := World.YearRecord.new()
	r.year = rd.integer(d, "year", "Chronik")
	var where: String = "Chronik %d" % r.year
	r.players_before = rd.integer(d, "players_before", where)
	for v: Variant in rd.arr(d, "retired", where):
		var e: Dictionary = rd.item(v, where)
		r.retired.append({"name": str(e.get("name", "")), "team": str(e.get("team", "")),
			"region": str(e.get("region", "")), "role": str(e.get("role", "")),
			"age": _as_int(e.get("age", 0)), "ovr": WorldSave._to_float(e.get("ovr", 0.0)),
			"grund": str(e.get("grund", "alter")), "pro": _as_int(e.get("pro", -1)),
			"titel": str(e.get("titel", "")), "rep": _as_int(e.get("rep", -1))})
	r.rookies = rd.strings(d, "rookies", where)
	for v: Variant in rd.arr(d, "promoted", where):
		var e: Dictionary = rd.item(v, where)
		var entry: Dictionary = {"name": str(e.get("name", "")), "team": str(e.get("team", "")),
			"role": str(e.get("role", "")), "for": str(e.get("for", ""))}
		if e.has("aus"):
			entry["aus"] = str(e["aus"])
		r.promoted.append(entry)
	var champions: Dictionary = rd.dict(d, "champions", where)
	for key: Variant in champions:
		r.champions[str(key)] = Array(champions[key]) if champions[key] is Array else []
	var winners: Dictionary = rd.dict(d, "tournament_winners", where)
	for key: Variant in winners:
		r.tournament_winners[str(key)] = str(winners[key])
	_dec_counts(d.get("contracts", {}), r.contracts)
	_dec_counts(d.get("transfers", {}), r.transfers)
	var finances: Variant = d.get("finances", {})
	if finances is Dictionary:
		for short: Variant in finances:
			var row: Variant = finances[short]
			if not row is Dictionary:
				continue
			var entry: Dictionary = {}
			for key: Variant in row:
				entry[str(key)] = _as_int(row[key])
			r.finances[str(short)] = entry
	for row: Variant in rd.arr(d, "snapshot", where):
		if row is Array and (row.size() == 11 or row.size() == 12):
			var snap: Array = [str(row[0]), str(row[1]), str(row[2]), str(row[3]), _as_int(row[4]),
				_to_float(row[5]), _to_float(row[6]), _to_float(row[7]), _to_float(row[8]),
				_to_float(row[9]), _to_float(row[10])]
			if row.size() == 12:
				snap.append(_as_int(row[11]))
			r.snapshot.append(snap)
		else:
			rd.fail("%s: Zeile im Spieler-Schnappschuss ist ungültig." % where)
	return r


static func _dec_tournament(rd: Reader, d: Dictionary, engine: Season = null) -> Tournament:
	var t := Tournament.new()
	t.id = rd.text(d, "id", "Turnier")
	var where: String = "Turnier %s" % t.id
	t.name = rd.text(d, "name", where)
	t.year = rd.integer(d, "year", where)
	where = "%s %d" % [where, t.year]
	t.tournament_seed = rd.integer(d, "seed", where)
	t.preset = _normalize_numbers(rd.dict(d, "preset", where))
	for ev: Variant in rd.arr(d, "entries", where):
		var ed: Dictionary = rd.item(ev, where)
		var e := Tournament.Entry.new()
		e.short = rd.text(ed, "short", where)
		e.name = rd.text(ed, "name", where)
		e.region = rd.text(ed, "region", where)
		e.league_id = rd.text(ed, "league_id", where)
		e.label = rd.text(ed, "label", where)
		e.stage = rd.integer(ed, "stage", where)
		e.place = rd.integer(ed, "place", where)
		t.entries.append(e)
	t.engine = engine if engine != null else _dec_season(rd, rd.dict(d, "engine", where), where)
	for sv: Variant in rd.arr(d, "stages", where):
		var st: TournamentStage = _dec_stage(rd, t, rd.item(sv, where), where)
		if st != null:
			t.stages.append(st)
	t.stage_index = rd.integer(d, "stage_index", where)
	t.weeks_played = rd.integer(d, "weeks_played", where)
	t.done = rd.flag(d, "done", where)
	t.champion = rd.text(d, "champion", where)
	t.open_steps = _as_int(d.get("open_steps", -1))
	if not t.done and (t.stage_index < 0 or t.stage_index >= t.stages.size()):
		rd.fail("%s: laufende Stufe %d gibt es nicht." % [where, t.stage_index])
		t.done = true
	return t


static func _dec_stage(rd: Reader, t: Tournament, d: Dictionary, where: String) -> TournamentStage:
	var type: String = rd.text(d, "type", where)
	var st: TournamentStage = null
	match type:
		"single_elim", "double_elim":
			st = BracketStage.new()
		"swiss":
			st = SwissStage.new()
		"groups":
			st = GroupStage.new()
		_:
			rd.fail("%s: unbekannter Turnier-Baustein '%s'." % [where, type])
			return null
	st.name = rd.text(d, "name", where)
	where = "%s, %s" % [where, st.name]
	st.config = _normalize_numbers(rd.dict(d, "config", where))
	st.seeds = rd.strings(d, "seeds", where)
	st.steps_played = rd.integer(d, "steps_played", where)
	st.open_step = _as_int(d.get("open_step", -1))
	if st is BracketStage:
		var b: BracketStage = st
		b.matches = _dec_matches(rd, t, rd.arr(d, "matches", where), where)
		b.advance_from = rd.ints(d, "advance_from", where)
		b.out_step = _dec_int_map(rd.dict(d, "out_step", where))
		for id: int in b.advance_from:
			if id < 0 or id >= b.matches.size():
				rd.fail("%s: ungültige Paarung %d." % [where, id])
		for m: TournamentMatch in b.matches:
			for src: Dictionary in [m.src_a, m.src_b]:
				var ref: int = int(src.get("ref", -1))
				if str(src.get("kind", "")) != "seed" and (ref < 0 or ref >= m.id):
					rd.fail("%s: Paarung %d verweist auf eine ungültige Paarung." % [where, m.id])
	elif st is SwissStage:
		var sw: SwissStage = st
		sw.matches = _dec_matches(rd, t, rd.arr(d, "matches", where), where)
		var records: Dictionary = rd.dict(d, "records", where)
		for short: String in st.seeds:
			var rec: Variant = records.get(short)
			if rec is Array and rec.size() == 2:
				sw.records[short] = [_as_int(rec[0]), _as_int(rec[1])]
			else:
				rd.fail("%s: Bilanz von %s fehlt." % [where, short])
				sw.records[short] = [0, 0]
		sw.qualified = rd.strings(d, "qualified", where)
		sw.eliminated = rd.strings(d, "eliminated", where)
		sw.out_step = _dec_int_map(rd.dict(d, "out_step", where))
		for pair: Variant in rd.arr(d, "round_one", where):
			if pair is Array and pair.size() == 2 and st.seeds.has(str(pair[0])) and st.seeds.has(str(pair[1])):
				sw.round_one.append([str(pair[0]), str(pair[1])])
			else:
				rd.fail("%s: ungültige Paarung in der ersten Runde." % where)
		sw.pairing_levels = rd.ints(d, "pairing_levels", where)
		sw.round_one_level = _as_int(d.get("round_one_level", 0))
	elif st is GroupStage:
		for gv: Variant in rd.arr(d, "groups", where):
			var g: TournamentStage = _dec_stage(rd, t, rd.item(gv, where), where)
			if g != null:
				(st as GroupStage).groups.append(g)
	return st


static func _dec_matches(rd: Reader, t: Tournament, list: Array, where: String) -> Array[TournamentMatch]:
	var result: Array[TournamentMatch] = []
	for mv: Variant in list:
		var md: Dictionary = rd.item(mv, where)
		var m := TournamentMatch.new()
		m.id = rd.integer(md, "id", where)
		m.bracket = rd.text(md, "bracket", where)
		m.round_number = rd.integer(md, "round", where)
		m.label = rd.text(md, "label", where)
		m.src_a = _dec_source(md.get("src_a"))
		m.src_b = _dec_source(md.get("src_b"))
		m.best_of = rd.integer(md, "best_of", where)
		m.elimination = rd.flag(md, "elimination", where)
		m.team_a = rd.text(md, "team_a", where)
		m.team_b = rd.text(md, "team_b", where)
		m.winner = rd.text(md, "winner", where)
		m.loser = rd.text(md, "loser", where)
		m.step = rd.integer(md, "step", where)
		m.week = rd.integer(md, "week", where)
		var series_data: Variant = rd.dict_or_null(md, "series", where)
		if series_data != null:
			m.series = _dec_series(rd, t.engine, series_data, where)
		if m.id != result.size():
			rd.fail("%s: Paarungen sind nicht fortlaufend nummeriert." % where)
		result.append(m)
	return result


## Quelle einer Paarung: {"kind": String, "ref": int}, leer bei Swiss.
static func _dec_source(v: Variant) -> Dictionary:
	if not v is Dictionary or (v as Dictionary).is_empty():
		return {}
	return {"kind": str(v.get("kind", "")), "ref": _as_int(v.get("ref", -1))}


## Geldbeträge im Spielstand (GM0): Schlüssel, deren Zahl ein Betrag ist, überall in der Welt.
const MONEY_KEYS: Array[String] = ["salary", "buyout", "budget", "start_budget", "sponsor_basis"]
## Geld in den Transfer-Zahlen der Chronik und der kleinen Fenster (Schlüssel bzw. Anfang).
const MONEY_STAT_KEYS: Array[String] = ["ablose_summe", "ablose_buyout", "gehalt_summe", "forderung_summe",
	"gehalt_angebot", "gehalt_alt"]
const MONEY_STAT_PREFIXES: Array[String] = ["verkauf_ein|", "fenster_gehalt|"]


## Rechnet alle Geldbeträge einer Welt (JSON-Dictionary, vor dem Lesen) mit ratio um und
## rundet auf ganze €: Verträge, Budgets, Liga-Finanzen, die Bilanz der Chronik (alle Zahlen
## unter "finances"), Geld in den Transfer-Zahlen und Ablöse/Gehalt in der Wechselliste.
## Neue Geldfelder hier eintragen (Prüfung „Welt gleich bis auf Geld × Faktor“).
static func scale_money(v: Variant, ratio: float) -> void:
	if v is Array:
		for item: Variant in v:
			scale_money(item, ratio)
		return
	if not v is Dictionary:
		return
	var d: Dictionary = v
	for key: Variant in d.keys():
		var k: String = str(key)
		var value: Variant = d[key]
		if MONEY_KEYS.has(k) and (value is float or value is int):
			d[key] = roundi(float(value) * ratio)
		elif k == "finances" and value is Dictionary:
			for team_key: Variant in value:
				var f: Variant = value[team_key]
				if f is Dictionary:
					for fk: Variant in f:
						if f[fk] is float or f[fk] is int:
							f[fk] = roundi(float(f[fk]) * ratio)
		elif (k == "transfers" or k == "window_stats") and value is Dictionary:
			_scale_money_stats(value, ratio)
		else:
			scale_money(value, ratio)


static func _scale_money_stats(stats: Dictionary, ratio: float) -> void:
	for key: Variant in stats:
		var k: String = str(key)
		var value: Variant = stats[key]
		var is_money: bool = MONEY_STAT_KEYS.has(k)
		for prefix: String in MONEY_STAT_PREFIXES:
			is_money = is_money or k.begins_with(prefix)
		if is_money and (value is float or value is int):
			stats[key] = roundi(float(value) * ratio)
		elif k == "wechsel_liste" and value is Array:
			var list: Array = value
			for i: int in list.size():
				var parts: PackedStringArray = str(list[i]).split("|")
				if parts.size() >= 6:
					for field: int in [4, 5]:
						if parts[field].is_valid_int():
							parts[field] = str(roundi(parts[field].to_int() * ratio))
					list[i] = "|".join(parts)


## Formate (Turnier-Presets, Stufen-Konfiguration) enthalten nur ganze Zahlen:
## JSON liefert sie als Kommazahlen zurück, hier werden sie wieder ganz.
static func _normalize_numbers(v: Variant) -> Variant:
	if v is float and is_equal_approx(v, roundf(v)) and absf(v) < 1e15:
		return int(v)
	if v is Dictionary:
		var result: Dictionary = {}
		for key: Variant in v:
			result[key] = _normalize_numbers(v[key])
		return result
	if v is Array:
		var result: Array = []
		for item: Variant in v:
			result.append(_normalize_numbers(item))
		return result
	return v


## Dictionary Text -> ganze Zahl (JSON liefert Kommazahlen).
static func _dec_int_map(d: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for key: Variant in d:
		result[str(key)] = _as_int(d[key])
	return result


## Einstellungen sind tolerant: Fehlende oder falsche Werte bekommen den Standard.
## So bleiben Spielstände lesbar, wenn später neue Einstellungen dazukommen.
static func _dec_settings(v: Variant) -> GameSettings:
	var s := GameSettings.new()
	if not v is Dictionary:
		return s
	var d: Dictionary = v
	s.tier1_modell = clampi(_as_int(d.get("tier1_modell", s.tier1_modell)), 0, GameSettings.Tier1Modell.size() - 1) as GameSettings.Tier1Modell
	s.formate = clampi(_as_int(d.get("formate", s.formate)), 0, GameSettings.Formate.size() - 1) as GameSettings.Formate
	s.draft = clampi(_as_int(d.get("draft", s.draft)), 0, GameSettings.Draft.size() - 1) as GameSettings.Draft
	s.cel_16_teams = bool(d.get("cel_16_teams", s.cel_16_teams))
	s.regionale_entwicklung = clampi(_as_int(d.get("regionale_entwicklung", s.regionale_entwicklung)), 0,
			GameSettings.RegionaleEntwicklung.size() - 1) as GameSettings.RegionaleEntwicklung
	s.burnout = bool(d.get("burnout", s.burnout))
	s.spielerinnen = bool(d.get("spielerinnen", s.spielerinnen))
	s.autosave = bool(d.get("autosave", s.autosave))
	s.verletzungen = bool(d.get("verletzungen", s.verletzungen))
	return s


static func _dec_league(rd: Reader, d: Dictionary) -> League:
	var l := League.new()
	var where: String = "Liga"
	l.id = rd.text(d, "id", where)
	where = "Liga %s" % l.id
	l.name = rd.text(d, "name", where)
	l.region = rd.text(d, "region", where)
	l.tier = rd.integer(d, "tier", where)
	l.team_count = rd.integer(d, "team_count", where)
	l.team_count_setting = rd.integer(d, "team_count_setting", where)
	l.formats = PackedStringArray(rd.strings(d, "formats", where))
	l.slots_opener = rd.integer(d, "slots_opener", where)
	l.slots_mym = rd.integer(d, "slots_mym", where)
	l.slots_worlds = rd.integer(d, "slots_worlds", where)
	l.tier1_model = rd.text(d, "tier1_model", where)
	l.guest_slots = rd.integer(d, "guest_slots", where)
	l.parent = rd.text(d, "parent", where)
	# ab Version 5; fehlen sie in alten Ständen, gelten die Standardwerte
	l.start_budget = _as_int(d.get("start_budget", 0))
	l.sponsor_basis = _as_int(d.get("sponsor_basis", 0))
	l.import_max = _as_int(d.get("import_max", 2))
	return l


## Format einer Saison (Eintrag wie in World.UNIFORM_FORMATS). bestOf als ganze Zahl.
static func _dec_format(v: Variant) -> Dictionary:
	if not v is Dictionary:
		return {}
	var f: Dictionary = _normalize_numbers(v)
	if f.has("bestOf"):
		f["bestOf"] = _as_int(f["bestOf"])
	return f


static func _dec_teams(rd: Reader, list: Array, where: String) -> Array[Team]:
	var result: Array[Team] = []
	for v: Variant in list:
		result.append(_dec_team(rd, rd.item(v, where), where))
	return result


static func _dec_team(rd: Reader, d: Dictionary, where: String) -> Team:
	var t := Team.new()
	t.short = rd.text(d, "short", where)
	where = "%s, Team %s" % [where, t.short]
	t.name = rd.text(d, "name", where)
	t.league = rd.text(d, "league", where)
	t.tier = rd.integer(d, "tier", where)
	t.language = rd.text(d, "language", where)
	t.chemistry = rd.num(d, "chemistry", where)
	t.morale = _to_float(d.get("morale", 0.0))
	# ab Version 5 (fehlt es, erzeugt from_json die Werte)
	t.budget = _as_int(d.get("budget", -1))
	t.reputation = _as_int(d.get("reputation", -1))
	t.board = str(d.get("board", ""))
	var coach_data: Variant = rd.dict_or_null(d, "coach", where)
	if coach_data != null:
		var c := Coach.new()
		c.name = rd.text(coach_data, "name", where)
		c.drafting = rd.integer(coach_data, "drafting", where)
		c.development = rd.integer(coach_data, "development", where)
		c.motivation = rd.integer(coach_data, "motivation", where)
		c.tactics = rd.integer(coach_data, "tactics", where)
		c.management = rd.integer(coach_data, "management", where)
		t.coach = c
	for v: Variant in rd.arr(d, "players", where):
		t.players.append(_dec_player(rd, rd.item(v, where), where))
	var lineup: Variant = d.get("lineup", {})
	if lineup is Dictionary:
		for role: Variant in lineup:
			var index: int = _as_int(lineup[role])
			if index >= 0 and index < t.players.size():
				t.lineup[str(role)] = t.players[index]
	return t


static func _dec_player(rd: Reader, pd: Dictionary, where: String) -> Player:
	var p := Player.new()
	p.team_short = rd.text(pd, "team_short", where)
	p.real_name = rd.text(pd, "real_name", where)
	p.nickname = rd.text(pd, "nickname", where)
	p.role = rd.text(pd, "role", where)
	p.age = rd.integer(pd, "age", where)
	p.gender = rd.text(pd, "gender", where)
	p.languages = PackedStringArray(rd.strings(pd, "languages", where))
	p.english = rd.num(pd, "english", where)
	p.mechanics = rd.num(pd, "mechanics", where)
	p.laning = rd.num(pd, "laning", where)
	p.macro = rd.num(pd, "macro", where)
	p.teamwork = rd.num(pd, "teamwork", where)
	p.mental = rd.num(pd, "mental", where)
	p.charisma = rd.integer(pd, "charisma", where)
	p.potential = rd.integer(pd, "potential", where)
	p.form = rd.num(pd, "form", where)
	p.traits = PackedStringArray(rd.strings(pd, "traits", where))
	# ab Version 5 (fehlt es, erzeugt from_json die Werte)
	p.reputation = _as_int(pd.get("reputation", -1))
	p.professionalism = _as_int(pd.get("professionalism", -1))
	var contract_data: Variant = pd.get("contract")
	if contract_data is Dictionary:
		p.contract = _dec_contract(contract_data)
	var years: Variant = pd.get("region_years", {})
	if years is Dictionary:
		for region: Variant in years:
			p.region_years[str(region)] = _as_int(years[region])
	var honors: Variant = pd.get("honors", {})
	if honors is Dictionary:
		for key: Variant in honors:
			p.honors[str(key)] = _as_int(honors[key])
	p.free_since = _as_int(pd.get("free_since", 0))
	p.comeback_year = _as_int(pd.get("comeback_year", 0))
	p.comeback_rest = _to_float(pd.get("comeback_rest", 0.0))
	p.comeback_step = _to_float(pd.get("comeback_step", 0.0))
	# ab Version 19 (Gehaltsregeln, V9); fehlen sie, gibt es keinen Erfolgsaufschlag
	var season: Variant = pd.get("season_honors", {})
	if season is Dictionary:
		for key: Variant in season:
			p.season_honors[str(key)] = _as_int(season[key])
	p.rep_change = _as_int(pd.get("rep_change", 0))
	var points: Variant = pd.get("title_points", {})
	if points is Dictionary:
		for key: Variant in points:
			p.title_points[str(key)] = _as_int(points[key])
	# ab Version 20 (Moral v1, V9d); fehlen sie, entsteht der Wert beim nächsten Update
	p.satisfaction = _to_float(pd.get("satisfaction", -1.0))
	p.satisfaction_low = _as_int(pd.get("satisfaction_low", 0))
	p.transfer_wish = str(pd.get("transfer_wish", ""))
	return p


static func _dec_record(rd: Reader, d: Dictionary, where: String) -> World.SplitRecord:
	var r := World.SplitRecord.new()
	r.year = rd.integer(d, "year", where)
	r.split = rd.integer(d, "split", where)
	where = "%s, Split %d/%d" % [where, r.split, r.year]
	r.league_id = rd.text(d, "league_id", where)
	r.format = _dec_format(d.get("format"))
	r.champion = rd.text(d, "champion", where)
	r.champion_name = rd.text(d, "champion_name", where)
	r.runner_up = rd.text(d, "runner_up", where)
	for v: Variant in rd.arr(d, "table", where):
		var row: Dictionary = rd.item(v, where)
		r.table.append({"short": rd.text(row, "short", where), "name": rd.text(row, "name", where),
			"wins": rd.integer(row, "wins", where), "losses": rd.integer(row, "losses", where),
			"maps_won": rd.integer(row, "maps_won", where), "maps_lost": rd.integer(row, "maps_lost", where)})
	var aw: Dictionary = rd.dict(d, "awards", where)
	r.awards = {
		"mvp": str(aw.get("mvp", "")),
		"all_pro": Array(rd.strings(aw, "all_pro", where)),
		"rookie": str(aw.get("rookie", "")),
		"improved": str(aw.get("improved", "")),
		"improved_gain": rd.num(aw, "improved_gain", where),
	}
	r.final_ranking = rd.strings(d, "final_ranking", where)
	r.points = _dec_points(d.get("points", {}))
	r.points_total = _dec_points(d.get("points_total", {}))
	if d.has("qualification"):
		r.qualification = rd.strings(d, "qualification", where)
	var season_data: Variant = rd.dict_or_null(d, "season", where)
	if season_data != null:
		r.season = _dec_season(rd, season_data, where)
	return r


static func _dec_season(rd: Reader, d: Dictionary, where: String) -> Season:
	where += ", Saison"
	var s := Season.new()
	var od: Dictionary = rd.dict(d, "opt", where)
	s.opt = {"seed": rd.integer(od, "seed", where), "preset": rd.text(od, "preset", where),
		"bestOf": rd.integer(od, "bestOf", where), "keepForm": bool(od.get("keepForm", false))}
	if od.has("international"):
		s.opt["international"] = bool(od["international"])
	if od.has("importMax"):
		s.opt["importMax"] = _as_int(od["importMax"])
		s.opt["region"] = str(od.get("region", ""))
	if od.get("format") is Dictionary:
		s.opt["format"] = _normalize_numbers(od["format"])
		s.opt["worldDev"] = bool(od.get("worldDev", false))
		s.opt["year"] = _as_int(od.get("year", 0))
		s.opt["league"] = str(od.get("league", ""))
		if od.has("split"):
			s.opt["split"] = _as_int(od["split"])
	for key: String in ["trainScale", "gameBonus", "gameBonusMult", "formSpan"]:
		if od.has(key):
			s.opt[key] = _to_float(od[key])
	if od.get("regionScale") is Dictionary:
		var scale: Dictionary = {}
		for short: String in od["regionScale"]:
			scale[short] = _to_float(od["regionScale"][short])
		s.opt["regionScale"] = scale
	if od.get("consts") is Dictionary:
		s.opt["consts"] = od["consts"]
	s._c = RiftSim.merge_consts(s.opt.get("consts", {}))

	for v: Variant in rd.arr(d, "teams", where):
		var td: Dictionary = rd.item(v, where)
		var team: Team = _dec_team(rd, rd.dict(td, "team", where), where)
		# SeasonTeam kopiert das Team; keep_form = true behält die gespeicherte Form.
		var t := SeasonTeam.new(team, 0.0, true)
		# SeasonTeam setzt Spielern ohne Form eine Startform; gespeichert ist der echte Wert.
		for i: int in mini(team.players.size(), t.team.players.size()):
			t.team.players[i].form = team.players[i].form
		var tw: String = "%s, Team %s" % [where, t.short()]
		var players: Array = rd.arr(td, "players", tw)
		if players.size() != t.players.size():
			rd.fail("%s: %d Saisonspieler, aber %d Spieler im Kader." % [tw, players.size(), t.players.size()])
		for i: int in mini(players.size(), t.players.size()):
			var pd: Dictionary = rd.item(players[i], tw)
			var sp: SeasonPlayer = t.players[i]
			sp.start_stats = rd.floats(pd, "start_stats", tw)
			sp.start_ovr = rd.num(pd, "start_ovr", tw)
			sp.start_form = rd.num(pd, "start_form", tw)
			sp.games = rd.integer(pd, "games", tw)
			sp.grade_sum = rd.integer(pd, "grade_sum", tw)
			sp.mvps = rd.integer(pd, "mvps", tw)
			sp.kills = rd.integer(pd, "kills", tw)
			sp.deaths = rd.integer(pd, "deaths", tw)
			sp.assists = rd.integer(pd, "assists", tw)
			sp.gold = rd.integer(pd, "gold", tw)
			sp.grades = rd.ints(pd, "grades", tw)
			sp.train_gain = _to_float(pd.get("train_gain", 0.0))
			sp.game_gain = _to_float(pd.get("game_gain", 0.0))
			sp.history.clear()
			for hv: Variant in rd.arr(pd, "history", tw):
				var h: Dictionary = rd.item(hv, tw)
				sp.history.append({"week": rd.integer(h, "week", tw), "form": rd.num(h, "form", tw),
					"ovr": rd.num(h, "ovr", tw)})
		t.chem_start = rd.num(td, "chem_start", tw)
		t.wins = rd.integer(td, "wins", tw)
		t.losses = rd.integer(td, "losses", tw)
		t.maps_won = rd.integer(td, "maps_won", tw)
		t.maps_lost = rd.integer(td, "maps_lost", tw)
		t.last = rd.strings(td, "last", tw)
		t.streak = rd.integer(td, "streak", tw)
		t.peaks = _as_int(td.get("peaks", 0))
		t.crashouts = _as_int(td.get("crashouts", 0))
		t.group = rd.text(td, "group", tw)
		s.teams.append(t)
		s._by_short[t.short()] = t

	# Spielplan: Wochen > Spieltage > Paarungen [a, b]
	for week_v: Variant in rd.arr(d, "weeks", where):
		var week_days: Array = []
		for day_v: Variant in (week_v if week_v is Array else []):
			var pairs: Array = []
			for pair_v: Variant in (day_v if day_v is Array else []):
				if not pair_v is Array or pair_v.size() != 2 or not _has_teams(s, [str(pair_v[0]), str(pair_v[1])]):
					rd.fail("%s: Spielplan enthält eine ungültige Paarung." % where)
					continue
				pairs.append([str(pair_v[0]), str(pair_v[1])])
			week_days.append(pairs)
		s.weeks.append(week_days)
	s.week = rd.integer(d, "week", where)
	s.done = rd.flag(d, "done", where)
	s.phase = rd.integer(d, "phase", where)
	s.phase2_pending = rd.flag(d, "phase2_pending", where)
	s.form_leader = str(d.get("form_leader", ""))
	s._seed_ctr = rd.integer(d, "seed_ctr", where)
	s._rng = RiftSim.make_rng(0)
	s._rng.set_state(rd.integer(d, "rng_state", where))
	if s.week < 0 or (s.week > s.weeks.size() and s.opt["preset"] != Season.TOURNAMENT_PRESET):
		rd.fail("%s: Woche %d passt nicht zum Spielplan." % [where, s.week])

	for wv: Variant in rd.arr(d, "results", where):
		var wd: Dictionary = rd.item(wv, where)
		var w := Season.Week.new()
		w.number = rd.integer(wd, "number", where)
		w.phase = rd.integer(wd, "phase", where)
		for day_v: Variant in rd.arr(wd, "days", where):
			var day: Array[Season.Series] = []
			for sv: Variant in (day_v if day_v is Array else []):
				var sr: Season.Series = _dec_series(rd, s, rd.item(sv, where), where)
				if sr != null:
					day.append(sr)
			w.days.append(day)
		s.results.append(w)

	var po_data: Variant = rd.dict_or_null(d, "playoffs", where)
	if po_data != null:
		var po := Season.Playoffs.new()
		po.seeds = rd.strings(po_data, "seeds", where)
		if po.seeds.size() != 6 or not _has_teams(s, po.seeds):
			rd.fail("%s: Playoff-Setzliste ist ungültig." % where)
		po.champion = rd.text(po_data, "champion", where)
		for rv: Variant in rd.arr(po_data, "rounds", where):
			po.rounds.append(_dec_round(rd, s, rd.item(rv, where), where))
		s.playoffs = po
	s.dev_count = _as_int(d.get("dev_count", 0))
	s.points_before = _dec_points(d.get("points_before", {}))
	var waiting: Variant = d.get("waiting", {})
	if waiting is Dictionary and not (waiting as Dictionary).is_empty():
		if _has_teams(s, [str(waiting.get("a", "")), str(waiting.get("b", ""))]):
			s.waiting = {"a": str(waiting["a"]), "b": str(waiting["b"]), "bo": _as_int(waiting.get("bo", 1)),
				"stufe": str(waiting.get("stufe", ""))}
		else:
			rd.fail("%s: Die angehaltene Serie hat unbekannte Teams." % where)
	s.week_open = bool(d.get("week_open", false))
	var open_round: Variant = rd.dict_or_null(d, "open_round", where) if d.has("open_round") else null
	if open_round != null:
		s.open_round = _dec_round(rd, s, open_round, where)
	var bracket_data: Variant = d.get("bracket", null)
	if bracket_data is Dictionary:
		s.bracket = _dec_tournament(rd, bracket_data, s)
	return s


## Championship Points (Kürzel -> Punkte); JSON liefert Zahlen als float.
static func _dec_points(v: Variant) -> Dictionary:
	var result: Dictionary = {}
	if v is Dictionary:
		for k: Variant in v:
			result[str(k)] = _as_int(v[k])
	return result


## s = null (Match-Archiv): Die Teams kommen als Platzhalter stub_a und stub_b.
static func _dec_series(rd: Reader, s: Season, d: Dictionary, where: String, stub_a: Team = null,
		stub_b: Team = null) -> Season.Series:
	var sr := Season.Series.new()
	sr.a = rd.text(d, "a", where)
	sr.b = rd.text(d, "b", where)
	if s != null and not _has_teams(s, [sr.a, sr.b]):
		rd.fail("%s: Serie mit unbekanntem Team (%s gegen %s)." % [where, sr.a, sr.b])
		return null
	sr.best_of = rd.integer(d, "best_of", where)
	sr.wins_a = rd.integer(d, "wins_a", where)
	sr.wins_b = rd.integer(d, "wins_b", where)
	sr.winner = rd.text(d, "winner", where)
	var team_a: Team = s.get_team(sr.a).team if s != null else stub_a
	var team_b: Team = s.get_team(sr.b).team if s != null else stub_b
	for gv: Variant in rd.arr(d, "games", where):
		var gd: Dictionary = rd.item(gv, where)
		var g := MatchResult.new()
		g.team_a = team_a
		g.team_b = team_b
		g.winner = rd.text(gd, "winner", where)
		g.duration = rd.integer(gd, "duration", where)
		g.gold = rd.ints(gd, "gold", where)
		g.gold14 = rd.integer(gd, "gold14", where)
		g.leader14 = rd.text(gd, "leader14", where)
		if gd.has("events"):
			g.game_seed = rd.integer(gd, "seed", where)
			# gelesen wird der Code erst, wenn jemand das Spiel ansieht (MatchResult.events)
			var code: String = rd.text(gd, "events", where)
			if code.is_empty():
				rd.fail("%s: Ereignisse eines Spiels fehlen." % where)
			g.set_events_code(code)
		for ev: Variant in (rd.arr(gd, "log", where) if not gd.has("events") else []):
			if ev is Array and ev.size() == 4:
				g.old_log.append(MatchResult.LogEntry.new(_as_int(ev[0]), str(ev[1]), str(ev[2]), str(ev[3])))
			else:
				rd.fail("%s: Eintrag im Spielverlauf ist ungültig." % where)
		var draft: Dictionary = rd.dict(gd, "draft", where)
		for side: String in ["A", "B"]:
			var dd: Dictionary = rd.dict(draft, side, where)
			g.draft[side] = {"arch": rd.text(dd, "arch", where), "score": rd.integer(dd, "score", where)}
		var plans: Dictionary = rd.dict(gd, "plans", where)
		var ratings: Dictionary = rd.dict(gd, "ratings", where)
		var drakes: Dictionary = rd.dict(gd, "drakes", where)
		var team_gold: Dictionary = rd.dict(gd, "team_gold", where)
		var kills: Dictionary = rd.dict(gd, "kills", where)
		for side: String in ["A", "B"]:
			g.plans[side] = rd.text(plans, side, where)
			g.drakes[side] = rd.integer(drakes, side, where)
			g.team_gold[side] = rd.integer(team_gold, side, where)
			g.kills[side] = rd.integer(kills, side, where)
			var team: Team = team_a if side == "A" else team_b
			var list: Array[MatchResult.PlayerRating] = []
			for rv: Variant in rd.arr(ratings, side, where):
				var r: Dictionary = rd.item(rv, where)
				var pr := MatchResult.PlayerRating.new()
				var index: int = rd.integer(r, "player", where)
				pr.player = team.players[index] if index >= 0 and index < team.players.size() else null
				pr.name = rd.text(r, "name", where)
				pr.role = rd.text(r, "role", where)
				pr.kills = rd.integer(r, "kills", where)
				pr.deaths = rd.integer(r, "deaths", where)
				pr.assists = rd.integer(r, "assists", where)
				pr.kda = rd.num(r, "kda", where)
				pr.grade = rd.integer(r, "grade", where)
				pr.comm = rd.num(r, "comm", where)
				pr.gold = rd.integer(r, "gold", where)
				list.append(pr)
			g.ratings[side] = list
		g.mvp = rd.text(gd, "mvp", where)
		g.fights = rd.integer(gd, "fights", where)
		sr.games.append(g)
	return sr


# --- Hilfsfunktionen --------------------------------------------------------

## Kommazahl für die Datei: als normale Zahl, wenn sie beim Lesen exakt so
## zurückkommt, sonst bitgenau als "f64:<16 Hex-Zeichen>".
## Saison-Optionen; trainScale als Kommazahl bitgenau (_f).
static func _enc_opt(opt: Dictionary) -> Dictionary:
	var out: Dictionary = opt.duplicate()
	for key: String in ["trainScale", "gameBonus", "gameBonusMult", "formSpan"]:
		if out.has(key):
			out[key] = _f(float(out[key]))
	if out.has("regionScale"):
		var scale: Dictionary = {}
		for short: String in out["regionScale"]:
			scale[short] = _f(float(out["regionScale"][short]))
		out["regionScale"] = scale
	return out


static func _f(x: float) -> Variant:
	if JSON.stringify(x, "", false, true).to_float() == x:
		return x
	var bytes := PackedByteArray()
	bytes.resize(8)
	bytes.encode_double(0, x)
	return FLOAT_TAG + bytes.hex_encode()


static func _is_tagged_float(v: Variant) -> bool:
	return v is String and (v as String).begins_with(FLOAT_TAG) and (v as String).length() == FLOAT_TAG.length() + 16


## Liest eine Zahl aus der Datei (normale Zahl oder "f64:…", siehe _f).
static func _to_float(v: Variant) -> float:
	if _is_tagged_float(v):
		var bytes: PackedByteArray = (v as String).substr(FLOAT_TAG.length()).hex_decode()
		return bytes.decode_double(0) if bytes.size() == 8 else 0.0
	return float(v)

static func _has_teams(s: Season, shorts: Array) -> bool:
	for short: Variant in shorts:
		if s.get_team(str(short)) == null:
			return false
	return true


## JSON kennt nur Kommazahlen: ganze Zahlen kommen als float zurück.
static func _as_int(v: Variant) -> int:
	if v is int or v is float:
		return int(v)
	if v is String and (v as String).is_valid_int():
		return (v as String).to_int()
	return 0


static func _load_error(message: String) -> LoadResult:
	var result := LoadResult.new()
	result.error = message
	return result


static func _write_bytes(path: String, bytes: PackedByteArray) -> String:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return "Die Datei %s lässt sich nicht schreiben (Fehler %d)." % [path, FileAccess.get_open_error()]
	file.store_buffer(bytes)
	var error: Error = file.get_error()
	file.close()
	if error != OK:
		return "Beim Schreiben von %s ist ein Fehler aufgetreten (Fehler %d)." % [path, error]
	return ""
