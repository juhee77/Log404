extends Node

const SHOT_DIR: String = "/Users/juhee/.gemini/antigravity/brain/dd8ec850-650c-4f73-a832-0cea6ea134a9/scratch/qa_shots"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SHOT_DIR)
	var main_scene: PackedScene = load("res://scenes/main.tscn")
	var main_inst := main_scene.instantiate()
	add_child(main_inst)
	await _run_qa(main_inst)


func _snap(filename: String) -> void:
	for _i in range(4):
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(SHOT_DIR + "/" + filename)
	if err != OK:
		push_error("Failed to save screenshot: %s (%d)" % [filename, err])


func _run_qa(main_inst: Node) -> void:
	# Mute BGM during automated QA run
	SoundManager.bgm_enabled = false
	await get_tree().create_timer(0.3).timeout

	# 1. Verify Title Screen has no chapter jump buttons
	await _snap("01_title.png")
	var title_screen: Control = main_inst.title_screen
	assert(title_screen.visible, "Title screen should be visible on boot")

	# 2. Start new game from beginning -> Ch.1
	title_screen.start_new_game.emit()
	await get_tree().create_timer(0.55).timeout
	assert(GameState.current_chapter == 1, "New game must start at Chapter 1")
	await _snap("02_ch1_room.png")

	# 3. Click coat to join Tick, then open Suitcase modal (zoom-in)
	main_inst.call("_on_hotspot_clicked", "coat")
	await get_tree().create_timer(0.25).timeout
	assert(GameState.has_flag("tick_joined"), "Tick should join after coat search")
	main_inst.call("_on_hotspot_clicked", "suitcase")
	await get_tree().create_timer(0.5).timeout
	await _snap("03_ch1_suitcase_modal.png")
	main_inst.modal.debug_solve_current()
	await get_tree().create_timer(0.25).timeout
	assert(GameState.has_flag("suitcase_opened"), "Suitcase debug solve should open suitcase")

	# 4. Jump via sequential clear to Ch.2 & open Tea Logic modal
	GameState.start_chapter(2)
	await get_tree().create_timer(0.55).timeout
	main_inst.call("_on_hotspot_clicked", "tea_bar")
	await get_tree().create_timer(0.35).timeout
	main_inst.modal.debug_solve_current()
	await get_tree().create_timer(0.2).timeout
	main_inst.call("_on_hotspot_clicked", "tea_tables")
	await get_tree().create_timer(0.45).timeout
	await _snap("04_ch2_tea_modal.png")
	main_inst.modal.close_modal()

	# 5. Ch.3 room + Mirror Diff modal
	GameState.start_chapter(3)
	await get_tree().create_timer(0.55).timeout
	await _snap("05_ch3_room.png")
	main_inst.modal.open_mirror_diff_view()
	await get_tree().create_timer(0.4).timeout
	await _snap("05b_ch3_mirror_modal.png")
	main_inst.modal.close_modal()

	# 6. Ch.4 Truth Cutscene
	GameState.start_chapter(4)
	await get_tree().create_timer(0.55).timeout
	main_inst.modal.open_truth_cutscene_view()
	await get_tree().create_timer(0.4).timeout
	await _snap("06_ch4_cutscene.png")
	main_inst.modal.close_modal()

	# 7. Ch.5 Engine Room & Final Choice
	GameState.start_chapter(5)
	await get_tree().create_timer(0.55).timeout
	await _snap("07_ch5_room.png")
	main_inst.modal.open_final_choice_view()
	await get_tree().create_timer(0.4).timeout
	await _snap("07b_ch5_ending_choice.png")

	print("QA_PLAYTEST_OK")
	get_tree().quit(0)
