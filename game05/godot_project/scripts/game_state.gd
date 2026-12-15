extends Node

# ==============================================================================
# 게임 진행 상태 · 영구 저장(user://save_game05.json) · 진열장 & 도감 관리
# ==============================================================================
signal progress_changed
signal mood_changed(mood: String)

const DEFAULT_SAVE_PATH: String = "user://save_game05.json"

var save_path: String = DEFAULT_SAVE_PATH
var bottle_stars: Dictionary = {}          # bottle_id -> int (1..3)
var bottle_best_scores: Dictionary = {}    # bottle_id -> int
var discovered_evolutions: Array[String] = []
var discovered_spirits: Array[String] = []
var shelf_terrariums: Dictionary = {}      # bottle_id -> Dictionary snapshot
var current_mood: String = "dawn_moon"
var one_tap_place: bool = false
var last_played_bottle_id: String = "bottle_01"


func _ready() -> void:
	load_progress()


func has_save_file() -> bool:
	return FileAccess.file_exists(save_path)


func set_mood(mood: String) -> void:
	if current_mood == mood:
		return
	current_mood = mood
	mood_changed.emit(mood)
	save_progress()


func toggle_one_tap_place() -> bool:
	one_tap_place = not one_tap_place
	save_progress()
	return one_tap_place


func discover_evolution(evo_id: String) -> void:
	if evo_id == "" or discovered_evolutions.has(evo_id):
		return
	var next := discovered_evolutions.duplicate()
	next.append(evo_id)
	discovered_evolutions = next
	progress_changed.emit()


func discover_spirit(spirit_id: String) -> void:
	if spirit_id == "" or discovered_spirits.has(spirit_id):
		return
	var next := discovered_spirits.duplicate()
	next.append(spirit_id)
	discovered_spirits = next
	progress_changed.emit()


func get_bottle_stars(bottle_id: String) -> int:
	return int(bottle_stars.get(bottle_id, 0))


func get_total_stars() -> int:
	var sum := 0
	for k in bottle_stars.keys():
		sum += int(bottle_stars[k])
	return sum


func is_bottle_unlocked(index: int) -> bool:
	if index <= 1:
		return true
	var prev_id := "bottle_%02d" % (index - 1)
	return get_bottle_stars(prev_id) >= 1


func get_next_unsolved_bottle_index() -> int:
	for idx in range(1, 16):
		var b_id := "bottle_%02d" % idx
		if get_bottle_stars(b_id) == 0:
			return idx
	return 15


func record_stage_clear(
	bottle_cfg: Dictionary,
	stars: int,
	score: int,
	board: Dictionary,
	spirits: Array[String],
	mood: String
) -> void:
	var b_id := str(bottle_cfg.get("id", ""))
	if b_id == "":
		return
	last_played_bottle_id = b_id

	var prev_stars := int(bottle_stars.get(b_id, 0))
	if stars > prev_stars:
		var next_stars := bottle_stars.duplicate()
		next_stars[b_id] = stars
		bottle_stars = next_stars

	var prev_best := int(bottle_best_scores.get(b_id, 0))
	if score > prev_best:
		var next_scores := bottle_best_scores.duplicate()
		next_scores[b_id] = score
		bottle_best_scores = next_scores

	for sp in spirits:
		discover_spirit(sp)

	save_terrarium_to_shelf(bottle_cfg, board, spirits, mood, score, stars, false)
	save_progress()
	progress_changed.emit()


func save_terrarium_to_shelf(
	bottle_cfg: Dictionary,
	board: Dictionary,
	spirits: Array[String],
	mood: String,
	score: int,
	stars: int = 0,
	is_sandbox: bool = false
) -> void:
	var b_id := str(bottle_cfg.get("id", "sandbox_01"))
	var shelf_key := ("sandbox_" + b_id) if is_sandbox else b_id
	var next_shelf := shelf_terrariums.duplicate(true)
	next_shelf[shelf_key] = {
		"key": shelf_key,
		"bottle_id": b_id,
		"name": str(bottle_cfg.get("name", "유리병")),
		"shape": str(bottle_cfg.get("shape", "potion")),
		"cells": bottle_cfg.get("cells", []).duplicate(true),
		"board": board.duplicate(true),
		"spirits": spirits.duplicate(),
		"mood": mood,
		"score": score,
		"stars": stars,
		"is_sandbox": is_sandbox
	}
	shelf_terrariums = next_shelf
	for sp in spirits:
		discover_spirit(sp)
	save_progress()
	progress_changed.emit()


func build_save_payload() -> Dictionary:
	return {
		"version": 1,
		"bottle_stars": bottle_stars,
		"bottle_best_scores": bottle_best_scores,
		"discovered_evolutions": discovered_evolutions,
		"discovered_spirits": discovered_spirits,
		"shelf_terrariums": shelf_terrariums,
		"current_mood": current_mood,
		"one_tap_place": one_tap_place,
		"last_played_bottle_id": last_played_bottle_id
	}


func apply_save_payload(parsed: Dictionary) -> void:
	var raw_stars: Dictionary = parsed.get("bottle_stars", {})
	var next_stars: Dictionary = {}
	for k in raw_stars.keys():
		next_stars[str(k)] = int(raw_stars[k])
	bottle_stars = next_stars

	var raw_scores: Dictionary = parsed.get("bottle_best_scores", {})
	var next_scores: Dictionary = {}
	for k in raw_scores.keys():
		next_scores[str(k)] = int(raw_scores[k])
	bottle_best_scores = next_scores

	var next_evos: Array[String] = []
	for e in parsed.get("discovered_evolutions", []):
		var eid := str(e)
		if not next_evos.has(eid):
			next_evos.append(eid)
	discovered_evolutions = next_evos

	var next_spirits: Array[String] = []
	for s in parsed.get("discovered_spirits", []):
		var sid := str(s)
		if not next_spirits.has(sid):
			next_spirits.append(sid)
	discovered_spirits = next_spirits

	var raw_shelf: Dictionary = parsed.get("shelf_terrariums", {})
	shelf_terrariums = raw_shelf.duplicate(true)

	current_mood = str(parsed.get("current_mood", "dawn_moon"))
	one_tap_place = bool(parsed.get("one_tap_place", false))
	last_played_bottle_id = str(parsed.get("last_played_bottle_id", "bottle_01"))


func save_progress() -> void:
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(build_save_payload()))


func load_progress() -> bool:
	if not FileAccess.file_exists(save_path):
		return false
	var file := FileAccess.open(save_path, FileAccess.READ)
	if file == null:
		return false
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	apply_save_payload(parsed)
	progress_changed.emit()
	return true


func reset_all_progress() -> void:
	bottle_stars = {}
	bottle_best_scores = {}
	discovered_evolutions = []
	discovered_spirits = []
	shelf_terrariums = {}
	last_played_bottle_id = "bottle_01"
	save_progress()
	progress_changed.emit()
