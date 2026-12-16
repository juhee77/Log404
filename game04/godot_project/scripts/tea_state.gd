extends Node

signal state_changed
signal dialogue_requested(speaker: String, text: String)

const SAVE_PATH: String = "user://save_game04.json"

var current_night: int = 1
var perfect_count: int = 0
var weird_count: int = 0
var clues_collected: Array[String] = []
var served_nights: Array[int] = []
var weird_drinks: Array[String] = []
var endings_unlocked: Array[String] = []


func _ready() -> void:
	_load_meta()


func _load_meta() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	for e in parsed.get("endings_unlocked", []):
		var code := str(e)
		if not endings_unlocked.has(code):
			endings_unlocked.append(code)
	for w in parsed.get("weird_drinks", []):
		var wname := str(w)
		if not weird_drinks.has(wname):
			weird_drinks.append(wname)


func start_new_run() -> void:
	current_night = 1
	perfect_count = 0
	weird_count = 0
	clues_collected = []
	served_nights = []
	_record_night_clues(1)
	state_changed.emit()
	save_progress()


func _record_night_clues(night_num: int) -> void:
	var n := TeaData.get_night(night_num)
	for c in n.get("clues", []):
		var line := "[%d일차] %s" % [night_num, str(c)]
		if not clues_collected.has(line):
			clues_collected.append(line)


func record_brew_result(night_num: int, eval_res: Dictionary) -> void:
	var grade := str(eval_res.get("grade", "partial"))
	if not served_nights.has(night_num):
		served_nights.append(night_num)
	if grade == "perfect":
		perfect_count += 1
	elif grade == "unexpected":
		weird_count += 1
		var dname := str(eval_res.get("drink_name", "기이한 차"))
		if not weird_drinks.has(dname):
			weird_drinks.append(dname)
	state_changed.emit()
	save_progress()


func advance_night() -> void:
	if current_night < 7:
		current_night += 1
		_record_night_clues(current_night)
	state_changed.emit()
	save_progress()


func unlock_ending(code: String) -> void:
	if not endings_unlocked.has(code):
		endings_unlocked.append(code)
	state_changed.emit()
	save_progress()


func determine_ending() -> String:
	if weird_count >= 2:
		return "C"
	if perfect_count >= 5:
		return "B"
	return "A"


func has_save_file() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save_progress() -> void:
	var payload := {
		"version": 1,
		"current_night": current_night,
		"perfect_count": perfect_count,
		"weird_count": weird_count,
		"clues_collected": clues_collected,
		"served_nights": served_nights,
		"weird_drinks": weird_drinks,
		"endings_unlocked": endings_unlocked
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(payload))


func load_progress() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	current_night = clampi(int(parsed.get("current_night", 1)), 1, 7)
	perfect_count = int(parsed.get("perfect_count", 0))
	weird_count = int(parsed.get("weird_count", 0))
	clues_collected = []
	for c in parsed.get("clues_collected", []):
		clues_collected.append(str(c))
	served_nights = []
	for sn in parsed.get("served_nights", []):
		served_nights.append(int(sn))
	weird_drinks = []
	for wd in parsed.get("weird_drinks", []):
		weird_drinks.append(str(wd))
	endings_unlocked = []
	for e in parsed.get("endings_unlocked", []):
		endings_unlocked.append(str(e))
	if clues_collected.is_empty():
		_record_night_clues(current_night)
	state_changed.emit()
	return true
