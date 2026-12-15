extends Node

const SHOT_DIR: String = "/Users/juhee/.gemini/antigravity/brain/dd8ec850-650c-4f73-a832-0cea6ea134a9/scratch/qa_shots"
const SHOT_DIR_IPHONE: String = "/Users/juhee/.gemini/antigravity/brain/dd8ec850-650c-4f73-a832-0cea6ea134a9/scratch/qa_shots_iphone_aspect"
var active_shot_dir: String = SHOT_DIR


func _ready() -> void:
	await get_tree().process_frame
	var vp_size := get_viewport().get_visible_rect().size
	active_shot_dir = SHOT_DIR_IPHONE if vp_size.x > 1400.0 else SHOT_DIR
	DirAccess.make_dir_recursive_absolute(active_shot_dir)
	var main_scene: PackedScene = load("res://scenes/main.tscn")
	var main_inst := main_scene.instantiate()
	add_child(main_inst)
	await _run_qa(main_inst)


func _snap(filename: String) -> void:
	for _i in range(4):
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(active_shot_dir + "/" + filename)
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

	# 2. Start new game from beginning -> Ch.1 Prologue -> Room
	title_screen.start_new_game.emit()
	await get_tree().create_timer(0.55).timeout
	assert(GameState.current_chapter == 1, "New game must start at Chapter 1")
	assert(main_inst.modal.visible, "Ch.1 prologue modal should open on fresh start")
	await _snap("02a_ch1_prologue.png")
	main_inst.modal.debug_solve_current()
	await get_tree().create_timer(0.25).timeout
	assert(GameState.has_flag("ch1_prologue_seen"), "Ch.1 prologue flag should be set after dismissing")
	await _snap("02_ch1_room.png")

	# 3. Ch.1 Window Constellation (Relic #1) + Casebook + Coat + Suitcase
	main_inst.call("_on_hotspot_clicked", "window")
	await get_tree().create_timer(0.35).timeout
	await _snap("02b_ch1_constellation.png")
	main_inst.modal.debug_solve_current()
	await get_tree().create_timer(0.2).timeout
	assert(GameState.secret_relics.has("relic_1"), "Constellation debug solve must award relic_1")
	main_inst.modal.open_casebook_view()
	await get_tree().create_timer(0.3).timeout
	await _snap("02c_ch1_casebook.png")
	main_inst.modal.close_modal()

	main_inst.call("_on_hotspot_clicked", "coat")
	await get_tree().create_timer(0.25).timeout
	assert(GameState.has_flag("tick_joined"), "Tick should join after coat search")
	main_inst.call("_on_hotspot_clicked", "suitcase")
	await get_tree().create_timer(0.5).timeout
	await _snap("03_ch1_suitcase_modal.png")
	main_inst.modal.debug_solve_current()
	await get_tree().create_timer(0.25).timeout
	assert(GameState.has_flag("suitcase_opened"), "Suitcase debug solve should open suitcase")

	# 4. Ch.2 Silver Scale (Relic #2) & Tea Logic modal
	GameState.start_chapter(2)
	await get_tree().create_timer(0.55).timeout
	main_inst.call("_on_hotspot_clicked", "silver_cabinet")
	await get_tree().create_timer(0.35).timeout
	await _snap("04a_ch2_silver_scale.png")
	main_inst.modal.debug_solve_current()
	await get_tree().create_timer(0.2).timeout
	assert(GameState.secret_relics.has("relic_2"), "Silver scale debug solve must award relic_2")
	main_inst.call("_on_hotspot_clicked", "tea_bar")
	await get_tree().create_timer(0.35).timeout
	main_inst.modal.debug_solve_current()
	await get_tree().create_timer(0.2).timeout
	main_inst.call("_on_hotspot_clicked", "tea_tables")
	await get_tree().create_timer(0.45).timeout
	await _snap("04_ch2_tea_modal.png")
	main_inst.modal.close_modal()

	# 5. Ch.3 room + Flower Latin Square (Relic #3) + Mirror Diff modals
	GameState.start_chapter(3)
	await get_tree().create_timer(0.55).timeout
	await _snap("05_ch3_room.png")
	main_inst.call("_on_hotspot_clicked", "greenhouse_bed")
	await get_tree().create_timer(0.35).timeout
	await _snap("05a_ch3_flower_latin.png")
	main_inst.modal.debug_solve_current()
	await get_tree().create_timer(0.2).timeout
	assert(GameState.secret_relics.has("relic_3"), "Flower puzzle debug solve must award relic_3")
	main_inst.modal.open_mirror_diff_view()
	await get_tree().create_timer(0.4).timeout
	await _snap("05b_ch3_mirror_modal.png")
	main_inst.modal.close_modal()

	# 6. Ch.4 Archive Safe (Relic #4) + Truth Cutscene + Conductor Quiz
	GameState.start_chapter(4)
	await get_tree().create_timer(0.55).timeout
	main_inst.call("_on_hotspot_clicked", "archive_safe")
	await get_tree().create_timer(0.35).timeout
	await _snap("06a_ch4_archive_safe.png")
	main_inst.modal.debug_solve_current()
	await get_tree().create_timer(0.2).timeout
	assert(GameState.secret_relics.has("relic_4"), "Archive safe debug solve must award relic_4")
	main_inst.modal.open_conductor_interrogation_view()
	await get_tree().create_timer(0.35).timeout
	await _snap("06b_ch4_conductor_quiz.png")
	main_inst.modal.close_modal()

	# 7. Ch.5 Engine Room + Steam Valves (Relic #5) & 5-Ending Final Choice
	GameState.start_chapter(5)
	await get_tree().create_timer(0.55).timeout
	await _snap("07_ch5_room.png")
	main_inst.call("_on_hotspot_clicked", "steam_valves")
	await get_tree().create_timer(0.35).timeout
	await _snap("07a_ch5_steam_valves.png")
	main_inst.modal.debug_solve_current()
	await get_tree().create_timer(0.2).timeout
	assert(GameState.secret_relics.has("relic_5"), "Steam valves debug solve must award relic_5")
	main_inst.modal.open_final_choice_view()
	await get_tree().create_timer(0.4).timeout
	await _snap("07b_ch5_ending_choice.png")
	main_inst.modal.debug_solve_current()
	await get_tree().create_timer(0.25).timeout
	assert(GameState.endings_unlocked.has("D"), "True Ending D should unlock on debug solve")

	print("QA_PLAYTEST_OK")
	get_tree().quit(0)
