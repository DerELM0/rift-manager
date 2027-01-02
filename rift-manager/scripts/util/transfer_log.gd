class_name TransferLog
extends RefCounted
## Liest die Wechselliste der Chronik (UI4, 12.12.2026): World._log_transfer schreibt je
## Wechsel "Gamertag|Rolle|von|nach|Ablöse|Gehalt|Fenster|OVR" nach
## transfers["wechsel_liste"] (YearRecord.transfers bzw. World.window_stats). Ohne Nodes.

static var WINDOW_NAMES: Dictionary = Terms.fill_all({"": "Hauptfenster", "opener": "Fenster {opener}", "mym": "Fenster {mym}",
	"notfall": "Notfall / Kader aufgefüllt"})


## Einträge als Dictionaries in Reihenfolge der Wechsel: {"name", "role", "from" ("" =
## vereinslos), "to", "fee", "salary", "window", "window_name", "ovr", "week" (Woche des
## Jahres, 0 = unbekannt), "age" (beim Wechsel, -1 = unbekannt), "index"}.
static func entries_of(transfers: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for raw: Variant in transfers.get("wechsel_liste", []):
		var parts: PackedStringArray = str(raw).split("|")
		if parts.size() < 8:
			continue
		result.append({"name": parts[0], "role": parts[1], "from": parts[2], "to": parts[3],
			"fee": parts[4].to_int(), "salary": parts[5].to_int(), "window": parts[6],
			"window_name": WINDOW_NAMES.get(parts[6], parts[6]), "ovr": parts[7].to_float(),
			"week": parts[8].to_int() if parts.size() > 8 else 0, "age": parts[9].to_int() if parts.size() > 9 else -1,
			"index": result.size()})
	return result


## true, wenn die Chronik eine Wechselliste hat (ältere Spielstände haben keine).
static func has_log(transfers: Dictionary) -> bool:
	return transfers.has("wechsel_liste")
