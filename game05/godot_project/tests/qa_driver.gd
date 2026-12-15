extends Node

# ==============================================================================
# 16:9 (1280x720) & 19.5:9 (1560x720) 자동 스크린샷 QA 드라이버
# ==============================================================================
const SHOT_DIR_16X9: String = "/Users/juhee/.gemini/antigravity/brain/e11bb3c1-9a68-44d4-8961-1601aa81c860/scratch/qa_shots_16x9"
const SHOT_DIR_IPHONE: String = "/Users/juhee/.gemini/antigravity/brain/e11bb3c1-9a68-44d4-8961-1601aa81c860/scratch/qa_shots_iphone"
var active_shot_dir: String = SHOT_DIR_16X9


func _ready() -> void:
	await get_tree().process_frame
	var vp_size := get_viewport().get_visible_rect().size
	active_shot_dir = SHOT_DIR_IPHONE if vp_size.x > 1400.0 else SHOT_DIR_16X9
	DirAccess.make_dir_recursive_absolute(active_shot_dir)

	SoundManager.bgm_enabled = false
	SoundManager.sfx_enabled = false
	GameState.save_path = "/tmp/qa_terrarium404_save.json"
	GameState.reset_all_progress()

	var main_scene: PackedScene = load("res://scenes/main.tscn")
	var main_inst := main_scene.instantiate()
	add_child(main_inst)
	await _run_qa(main_inst)


func _snap(filename: String) -> void:
	for _i in range(5):
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(active_shot_dir + "/" + filename)
	if err != OK:
		push_error("Failed to save screenshot: %s (%d)" % [filename, err])


func _run_qa(main_inst: Node) -> void:
	await get_tree().create_timer(0.25).timeout

	# 1. 타이틀 화면
	assert(main_inst.title_screen.visible, "Title screen must be visible")
	await _snap("01_title.png")

	# 2. 1번 유리병 시작
	main_inst.start_bottle(1, false)
	await get_tree().create_timer(0.25).timeout
	await _snap("02_bottle01_start.png")

	# 3. 물방울 2개 배치 후 이끼(0,0) 프리뷰 상태
	main_inst.trigger_debug_solve()
	main_inst.trigger_debug_solve()
	await get_tree().create_timer(0.15).timeout
	main_inst.selected_hand_idx = main_inst.hand_tiles.find("moss")
	main_inst._sync_selected_tile()
	main_inst.hex_board.call("_compute_preview", Vector2i(0, 0))
	await _snap("03_bottle01_preview.png")

	# 4. ★3 즉시 클리어 + 병뚜껑 닫기 연출
	main_inst.debug_instant_solve_all()
	await get_tree().create_timer(0.75).timeout
	assert(main_inst.clear_overlay.visible, "Clear overlay should be visible")
	await _snap("04_bottle01_clear.png")

	# 5. 6번 유리병 + 인라인 조합표 펼치기
	main_inst.start_bottle(6, false)
	main_inst.recipe_panel.visible = true
	main_inst._refresh_recipe_panel()
	await get_tree().create_timer(0.2).timeout
	await _snap("05_recipe_sheet.png")
	main_inst.recipe_panel.visible = false

	# 6. 정령 도감 모달
	main_inst.stage_modal.open_modal("spirits")
	await get_tree().create_timer(0.2).timeout
	await _snap("06_stage_select_codex.png")
	main_inst.stage_modal.close_modal()

	# 7. 15번 별빛 열차 모형 병 (고정 유물 + 9수 진행으로 세계수/정령 표시)
	main_inst.start_bottle(15, false)
	for _i in range(9):
		main_inst.trigger_debug_solve()
	await get_tree().create_timer(0.35).timeout
	await _snap("07_bottle15_relic.png")

	# 8. 공방 진열장 (병 1 + 병 15 진열)
	main_inst.debug_instant_solve_all()
	await get_tree().create_timer(0.7).timeout
	main_inst.clear_overlay.visible = false
	main_inst.shelf_gallery.open_gallery()
	await get_tree().create_timer(0.25).timeout
	await _snap("08_shelf_gallery.png")
	main_inst.shelf_gallery.close_gallery()

	# 9. 무한 공방 샌드박스 모드 (3번 도자기 찻잔)
	main_inst.start_bottle(3, true)
	await get_tree().create_timer(0.25).timeout
	await _snap("09_sandbox_mode.png")

	if FileAccess.file_exists(GameState.save_path):
		DirAccess.remove_absolute(GameState.save_path)
	print("QA_PLAYTEST_OK")
	get_tree().quit(0)
