extends Node

const DIR_16_9: String = "/Users/juhee/.gemini/antigravity/brain/dd8ec850-650c-4f73-a832-0cea6ea134a9/scratch/game04_qa"
const DIR_IPHONE: String = "/Users/juhee/.gemini/antigravity/brain/dd8ec850-650c-4f73-a832-0cea6ea134a9/scratch/game04_qa_iphone"
var out_dir: String = DIR_16_9


func _ready() -> void:
	await get_tree().process_frame
	var vp := get_viewport().get_visible_rect().size
	out_dir = DIR_IPHONE if vp.x > 1400.0 else DIR_16_9
	DirAccess.make_dir_recursive_absolute(out_dir)

	_run_unit_tests()

	var main_sc: PackedScene = load("res://scenes/main.tscn")
	var main_inst := main_sc.instantiate()
	add_child(main_inst)
	await _run_visual_qa(main_inst)


func _run_unit_tests() -> void:
	var r1 := TeaData.evaluate_brew(1, "rooibos", ["chamomile", "jasmine"], "honey", "mid")
	assert(r1["grade"] == "perfect", "Night 1 perfect blend should pass")

	var r2 := TeaData.evaluate_brew(2, "green", ["moss", "yuzu"], "saltsnow", "high")
	assert(r2["grade"] == "unexpected", "Green tea at 98C must trigger scalded unexpected trap")

	var r3 := TeaData.evaluate_brew(3, "white", ["rosemary"], "honey", "low")
	assert(r3["grade"] == "partial", "Night 3 partial blend should score partial (4)")
	print("GAME04_UNIT_TESTS_OK")


func _snap(name: String) -> void:
	for _i in range(4):
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(out_dir + "/" + name)
	if err != OK:
		push_error("Failed saving shot %s (%d)" % [name, err])


func _run_visual_qa(main_inst: Node) -> void:
	TeaAudio.bgm_enabled = false
	await get_tree().create_timer(0.25).timeout

	# 1. Title Screen
	await _snap("01_title.png")
	main_inst.title_screen.start_new_game.emit()
	await get_tree().create_timer(0.45).timeout

	# 2. Night 1 Counter & Guest
	main_inst._finish_typewriter()
	await _snap("02_night1_counter.png")

	# 3. Brewing Station
	main_inst.brewing.visible = true
	main_inst.phase = "brew"
	await get_tree().create_timer(0.25).timeout
	await _snap("03_night1_brewing.png")

	# 4. Herbarium Modal
	main_inst.herbarium.open_book(0)
	await get_tree().create_timer(0.25).timeout
	await _snap("04_herbarium.png")
	main_inst.herbarium.visible = false

	# 5. Debug solve Night 1 -> Tasting reaction
	main_inst.brewing.debug_solve()
	await get_tree().create_timer(0.25).timeout
	main_inst._finish_typewriter()
	await _snap("05_tasting_result.png")

	# 6. Play through Nights 2..5 to verify Noah & Tick Cameo
	for _k in range(4):
		TeaState.advance_night()
		main_inst._begin_night(TeaState.current_night)
		if TeaState.current_night < 5:
			main_inst._trigger_debug_solve()
			await get_tree().create_timer(0.1).timeout
	assert(TeaState.current_night == 5, "Should reach Night 5")
	main_inst._finish_typewriter()
	await _snap("06_night5_noah_cameo.png")

	# 7. Solve Nights 5..7 & capture Ending B Epilogue
	main_inst._trigger_debug_solve() # Night 5 brew
	TeaState.advance_night()
	main_inst._begin_night(6)
	main_inst._trigger_debug_solve() # Night 6 brew
	TeaState.advance_night()
	main_inst._begin_night(7)
	main_inst._trigger_debug_solve() # Night 7 brew
	main_inst._on_primary_pressed() # Ending modal
	await get_tree().create_timer(0.3).timeout
	assert(main_inst.ending_modal.visible, "Ending modal must appear on Night 7 finish")
	await _snap("07_ending_epilogue.png")

	print("QA_GAME04_OK")
	get_tree().quit(0)
