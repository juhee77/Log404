extends Node

# ==============================================================================
# JSON 데이터 로더 (tiles.json / synergies.json / bottles.json)
# - AutoLoad(GameData) 및 헤드리스 단위 테스트(GameData.load_database()) 모두 지원
# ==============================================================================
var tiles_by_id: Dictionary = {}
var base_tile_ids: Array[String] = []
var evolved_tile_ids: Array[String] = []
var relic_tile_ids: Array[String] = []

var evolutions: Array[Dictionary] = []
var evolutions_by_id: Dictionary = {}
var spirits: Array[Dictionary] = []
var spirits_by_id: Dictionary = {}

var bottles: Array[Dictionary] = []
var bottles_by_id: Dictionary = {}


func _ready() -> void:
	var db := load_database()
	tiles_by_id = db["tiles_by_id"]
	base_tile_ids = db["base_tile_ids"]
	evolved_tile_ids = db["evolved_tile_ids"]
	relic_tile_ids = db["relic_tile_ids"]
	evolutions = db["evolutions"]
	evolutions_by_id = db["evolutions_by_id"]
	spirits = db["spirits"]
	spirits_by_id = db["spirits_by_id"]
	bottles = db["bottles"]
	bottles_by_id = db["bottles_by_id"]


static func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("Missing data file: %s" % path)
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Cannot open data file: %s" % path)
		return {}
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Invalid JSON root in %s" % path)
		return {}
	return parsed


static func load_database() -> Dictionary:
	var tiles_json := _read_json("res://assets/data/tiles.json")
	var syn_json := _read_json("res://assets/data/synergies.json")
	var bottles_json := _read_json("res://assets/data/bottles.json")

	var t_by_id: Dictionary = {}
	var b_ids: Array[String] = []
	var e_ids: Array[String] = []
	var r_ids: Array[String] = []

	for raw_t in tiles_json.get("tiles", []):
		if typeof(raw_t) != TYPE_DICTIONARY:
			continue
		var t: Dictionary = raw_t.duplicate(true)
		var id := str(t.get("id", ""))
		var tier := int(t.get("tier", 0))
		var tags: Array[String] = []
		for tag in t.get("catalyst_tags", []):
			tags.append(str(tag))
		t["catalyst_tags"] = tags
		t_by_id[id] = t
		if tier == 0:
			b_ids.append(id)
		elif tier > 0:
			e_ids.append(id)
		else:
			r_ids.append(id)

	var evo_list: Array[Dictionary] = []
	var evo_by_id: Dictionary = {}
	for raw_e in syn_json.get("evolutions", []):
		if typeof(raw_e) != TYPE_DICTIONARY:
			continue
		var e: Dictionary = raw_e.duplicate(true)
		var ing: Array[String] = []
		for item in e.get("ingredients", []):
			ing.append(str(item))
		e["ingredients"] = ing
		evo_list.append(e)
		evo_by_id[str(e.get("id", ""))] = e

	var sp_list: Array[Dictionary] = []
	var sp_by_id: Dictionary = {}
	for raw_s in syn_json.get("spirits", []):
		if typeof(raw_s) != TYPE_DICTIONARY:
			continue
		var s: Dictionary = raw_s.duplicate(true)
		var req_all: Array[String] = []
		for r_a in s.get("required_all", []):
			req_all.append(str(r_a))
		var req_any: Array[String] = []
		for r_n in s.get("required_any", []):
			req_any.append(str(r_n))
		s["required_all"] = req_all
		s["required_any"] = req_any
		sp_list.append(s)
		sp_by_id[str(s.get("id", ""))] = s

	var b_list: Array[Dictionary] = []
	var b_by_id: Dictionary = {}
	for raw_b in bottles_json.get("bottles", []):
		if typeof(raw_b) != TYPE_DICTIONARY:
			continue
		var b: Dictionary = raw_b.duplicate(true)
		var deck_arr: Array[String] = []
		for d in b.get("deck", []):
			deck_arr.append(str(d))
		b["deck"] = deck_arr
		b_list.append(b)
		b_by_id[str(b.get("id", ""))] = b

	return {
		"tiles_by_id": t_by_id,
		"base_tile_ids": b_ids,
		"evolved_tile_ids": e_ids,
		"relic_tile_ids": r_ids,
		"evolutions": evo_list,
		"evolutions_by_id": evo_by_id,
		"spirits": sp_list,
		"spirits_by_id": sp_by_id,
		"bottles": b_list,
		"bottles_by_id": b_by_id
	}


func get_tile(tile_id: String) -> Dictionary:
	return tiles_by_id.get(tile_id, {})


func get_bottle_by_index(idx: int) -> Dictionary:
	for b in bottles:
		if int(b.get("index", 0)) == idx:
			return b
	return {}
