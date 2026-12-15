extends Control

# ==============================================================================
# 《유리병 테라리움 404: 작은 숲의 생태학자》 메인 컨트롤러
# ==============================================================================
@onready var bottle_renderer: BottleRenderer = $WorldLayer/BottleRenderer
@onready var hex_board: HexBoard = $WorldLayer/HexBoard

var title_screen: TitleScreen
var stage_modal: StageSelectModal
var shelf_gallery: ShelfGallery
var rotate_overlay: PanelContainer
var rotate_dismissed: bool = false

var hud_root: Control
var top_stage_lbl: Label
var top_deck_lbl: Label
var top_star_lbl: Label
var recipe_toggle_btn: Button
var mood_btn: Button
var bgm_btn: Button
var debug_btn: Button

var goal_panel: PanelContainer
var goal_title_lbl: Label
var goal_req_lbl: Label
var goal_stats_lbl: Label
var goal_stars_lbl: Label
var seal_btn: Button

var recipe_panel: PanelContainer
var recipe_list_vbox: VBoxContainer

var hand_hbox: HBoxContainer
var nxt_box: HBoxContainer
var next_tile_badge: MiniVectorBadge
var next_tile_lbl: Label
var confirm_btn: Button
var undo_btn: Button
var tweezer_btn: Button
var onetap_btn: Button

var clear_overlay: PanelContainer
var clear_title_lbl: Label
var clear_stars_lbl: Label
var clear_detail_lbl: Label
var clear_next_btn: Button

# 현재 스테이지 상태
var current_bottle: Dictionary = {}
var is_sandbox: bool = false
var valid_cells: Dictionary = {}
var deck_queue: Array[String] = []
var hand_tiles: Array[String] = []
var selected_hand_idx: int = -1
var total_score: int = 0
var evolutions_count: int = 0
var tweezer_uses_left: int = 2
var undo_stack: Array[Dictionary] = []
var stage_cleared: bool = false
var _solution_cursor: int = 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	ThemeBuilder.apply_storybook_theme(self)
	_build_hud()
	_build_overlays()

	hex_board.cell_previewed.connect(_on_cell_previewed)
	hex_board.cell_placed.connect(_on_cell_placed)
	hex_board.cell_removed.connect(_on_cell_removed)
	hex_board.preview_cleared.connect(_on_preview_cleared)
	bottle_renderer.lid_animation_finished.connect(_on_lid_finished)
	get_viewport().size_changed.connect(_check_orientation)

	_set_mode_visibility("title")
	_check_orientation()


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		var k := event as InputEventKey
		if not k.pressed or k.echo:
			return
		if k.keycode == KEY_D and k.shift_pressed and (k.ctrl_pressed or k.meta_pressed):
			get_viewport().set_input_as_handled()
			trigger_debug_solve()
		elif k.keycode == KEY_Z and (k.ctrl_pressed or k.meta_pressed):
			get_viewport().set_input_as_handled()
			_on_undo_pressed()


func _set_mode_visibility(mode: String) -> void:
	var in_game := (mode == "game")
	bottle_renderer.visible = in_game
	hex_board.visible = in_game
	hud_root.visible = in_game
	title_screen.visible = (mode == "title")
	if mode == "title":
		title_screen.refresh_status()
	if mode != "game":
		clear_overlay.visible = false


func _check_orientation() -> void:
	if rotate_overlay == null:
		return
	var vp := get_viewport_rect().size
	if vp.x >= vp.y:
		rotate_overlay.visible = false
	elif not rotate_dismissed:
		rotate_overlay.visible = true


func start_bottle(bottle_index: int, sandbox: bool = false) -> void:
	var cfg := GameData.get_bottle_by_index(bottle_index)
	if cfg.is_empty():
		cfg = GameData.get_bottle_by_index(1)
	current_bottle = cfg
	is_sandbox = sandbox
	stage_cleared = false
	clear_overlay.visible = false
	hex_board.locked = false
	hex_board.one_tap_place = GameState.one_tap_place

	valid_cells = SynergyEngine.build_valid_cells_set(cfg.get("cells", []))
	var init_board := SynergyEngine.build_initial_board(cfg.get("fixed_tiles", {}))
	var init_spirits := SynergyEngine.evaluate_spirits(init_board, GameData.spirits, GameData.tiles_by_id)

	total_score = SynergyEngine.compute_board_score(init_board, GameData.tiles_by_id)
	evolutions_count = 0
	tweezer_uses_left = 99 if sandbox else 2
	undo_stack.clear()
	_solution_cursor = 0

	var mood := str(cfg.get("default_mood", GameState.current_mood))
	GameState.set_mood(mood)
	bottle_renderer.setup_bottle(str(cfg.get("shape", "potion")), mood)
	hex_board.setup_board(
		valid_cells, init_board, GameData.tiles_by_id,
		GameData.evolutions, GameData.spirits, init_spirits
	)

	deck_queue.clear()
	hand_tiles.clear()
	if sandbox:
		hand_tiles = GameData.base_tile_ids.duplicate()
	else:
		for d in cfg.get("deck", []):
			deck_queue.append(str(d))
		_refill_hand()

	selected_hand_idx = 0 if not hand_tiles.is_empty() else -1
	_sync_selected_tile()
	_on_preview_cleared()
	_set_mode_visibility("game")
	_refresh_all_ui()


func _refill_hand() -> void:
	while hand_tiles.size() < 3 and not deck_queue.is_empty():
		hand_tiles.append(deck_queue.pop_front())


func _sync_selected_tile() -> void:
	hex_board.set_tweezer_mode(false)
	if selected_hand_idx >= 0 and selected_hand_idx < hand_tiles.size():
		hex_board.set_selected_tile(hand_tiles[selected_hand_idx])
	else:
		hex_board.set_selected_tile("")


func _push_undo_snapshot() -> void:
	var max_undo := 5 if is_sandbox else 20
	if undo_stack.size() >= max_undo:
		undo_stack.pop_front()
	undo_stack.append({
		"board": hex_board.board.duplicate(),
		"hand": hand_tiles.duplicate(),
		"deck": deck_queue.duplicate(),
		"score": total_score,
		"evolutions": evolutions_count,
		"tweezer": tweezer_uses_left,
		"cursor": _solution_cursor
	})


func _on_undo_pressed() -> void:
	if not hud_root.visible or undo_stack.is_empty() or stage_cleared:
		SoundManager.play_locked()
		return
	var snap: Dictionary = undo_stack.pop_back()
	hand_tiles = snap["hand"].duplicate()
	deck_queue = snap["deck"].duplicate()
	total_score = int(snap["score"])
	evolutions_count = int(snap["evolutions"])
	tweezer_uses_left = int(snap["tweezer"])
	_solution_cursor = int(snap["cursor"])

	var restored_board: Dictionary = snap["board"].duplicate()
	var sp := SynergyEngine.evaluate_spirits(restored_board, GameData.spirits, GameData.tiles_by_id)
	hex_board.update_board_state(restored_board, sp)
	selected_hand_idx = 0 if not hand_tiles.is_empty() else -1
	_sync_selected_tile()
	SoundManager.play_undo()
	_refresh_all_ui()


func _on_cell_previewed(_cell: Vector2i, preview: Dictionary) -> void:
	confirm_btn.disabled = false
	var events: Array = preview.get("events", [])
	if not events.is_empty():
		confirm_btn.text = "놓기 확정 (진화!)"
	else:
		confirm_btn.text = "놓기 확정 (+%d)" % int(preview.get("score_delta", 1))
	SoundManager.play_glass_tap()


func _on_preview_cleared() -> void:
	confirm_btn.disabled = true
	confirm_btn.text = "놓기 확정"


func _on_cell_placed(_cell: Vector2i, res: Dictionary) -> void:
	var prev_b: Dictionary = res.get("prev_board", {})
	var max_undo := 5 if is_sandbox else 20
	if undo_stack.size() >= max_undo:
		undo_stack.pop_front()
	undo_stack.append({
		"board": prev_b.duplicate(),
		"hand": hand_tiles.duplicate(),
		"deck": deck_queue.duplicate(),
		"score": total_score,
		"evolutions": evolutions_count,
		"tweezer": tweezer_uses_left,
		"cursor": _solution_cursor
	})
	total_score += int(res.get("score_delta", 1))
	var new_evos: Array = res.get("new_evolutions", [])
	evolutions_count += new_evos.size()
	for evo_id in new_evos:
		GameState.discover_evolution(str(evo_id))

	var sp_after: Array[String] = res.get("all_spirits", [])
	for sp_id in sp_after:
		GameState.discover_spirit(str(sp_id))

	# 사운드 연출
	var placed_tile := str(res.get("placed_tile", ""))
	if new_evos.is_empty():
		if placed_tile == "water":
			SoundManager.play_water_plop()
		else:
			SoundManager.play_kalimba(0)
	else:
		for i in range(new_evos.size()):
			SoundManager.play_kalimba(i + 1)

	if not res.get("spawned_spirits", []).is_empty():
		SoundManager.play_spirit_chime()

	if not is_sandbox and selected_hand_idx >= 0 and selected_hand_idx < hand_tiles.size():
		hand_tiles.remove_at(selected_hand_idx)
		_refill_hand()
		if selected_hand_idx >= hand_tiles.size():
			selected_hand_idx = hand_tiles.size() - 1

	_sync_selected_tile()
	_refresh_all_ui()
	_check_stage_end()


func _on_cell_removed(cell: Vector2i, tile_id: String) -> void:
	if tweezer_uses_left <= 0 or stage_cleared:
		SoundManager.play_locked()
		return
	_push_undo_snapshot()
	var next_b: Dictionary = hex_board.board.duplicate()
	next_b.erase(SynergyEngine.cell_key(cell))
	var info := GameData.get_tile(tile_id)
	total_score = maxi(0, total_score - int(info.get("score", 1)))
	if not is_sandbox:
		tweezer_uses_left -= 1
	var sp := SynergyEngine.evaluate_spirits(next_b, GameData.spirits, GameData.tiles_by_id)
	hex_board.update_board_state(next_b, sp)
	selected_hand_idx = 0 if not hand_tiles.is_empty() else -1
	_sync_selected_tile()
	SoundManager.play_undo()
	_refresh_all_ui()


func _execute_hand_placement(cell: Vector2i) -> void:
	hex_board.preview_cell = cell
	hex_board.confirm_preview_placement()


func _check_stage_end() -> void:
	if is_sandbox or stage_cleared:
		return
	var stars := SynergyEngine.evaluate_stars(current_bottle, total_score, evolutions_count, hex_board.active_spirits.size())
	var out_of_tiles := (hand_tiles.is_empty() and deck_queue.is_empty())
	var board_full := (hex_board.board.size() >= valid_cells.size())
	if stars >= 3 or out_of_tiles or board_full:
		_trigger_seal_bottle()


func _trigger_seal_bottle() -> void:
	if stage_cleared:
		return
	stage_cleared = true
	hex_board.locked = true
	SoundManager.play_bottle_complete()
	if is_sandbox:
		GameState.save_terrarium_to_shelf(
			current_bottle, hex_board.board, hex_board.active_spirits,
			bottle_renderer.mood, total_score, 0, true
		)
	else:
		var stars := SynergyEngine.evaluate_stars(current_bottle, total_score, evolutions_count, hex_board.active_spirits.size())
		if stars >= 1:
			GameState.record_stage_clear(
				current_bottle, stars, total_score, hex_board.board,
				hex_board.active_spirits, bottle_renderer.mood
			)
	bottle_renderer.play_lid_close_animation()


func _on_lid_finished() -> void:
	var stars := SynergyEngine.evaluate_stars(current_bottle, total_score, evolutions_count, hex_board.active_spirits.size())
	if is_sandbox:
		clear_title_lbl.text = "✦ 공방 작품이 진열장에 보관되었습니다 ✦"
		clear_stars_lbl.text = "자유 공방 · %d점" % total_score
		clear_next_btn.visible = false
	elif stars >= 1:
		clear_title_lbl.text = "✦ %s 완성! ✦" % str(current_bottle.get("name", ""))
		clear_stars_lbl.text = "%s%s" % ["★".repeat(stars), "☆".repeat(3 - stars)]
		clear_next_btn.visible = int(current_bottle.get("index", 1)) < 15
	else:
		clear_title_lbl.text = "타일이 모두 소진되었어요"
		clear_stars_lbl.text = "☆☆☆  (점수 %d / 목표 ★1 미달)" % total_score
		clear_next_btn.visible = false

	var sp_names: Array[String] = []
	for sid in hex_board.active_spirits:
		sp_names.append(str(GameData.spirits_by_id.get(sid, {}).get("name", sid)))
	var sp_str := ", ".join(sp_names) if not sp_names.is_empty() else "없음"
	clear_detail_lbl.text = "생태 점수: %d점  ·  진화 횟수: %d회\n초대된 정령: %s" % [total_score, evolutions_count, sp_str]
	clear_overlay.visible = true


func trigger_debug_solve() -> void:
	if not hud_root.visible or stage_cleared:
		return
	if is_sandbox:
		_trigger_seal_bottle()
		return
	var moves: Array = current_bottle.get("solution_moves", [])
	# 현재 보드가 솔루션과 달라졌으면 깔끔하게 초기 보드에서 1수씩 또는 즉시 ★3 배치
	if _solution_cursor >= moves.size():
		_trigger_seal_bottle()
		return

	var mv: Dictionary = moves[_solution_cursor]
	var tile_id := str(mv.get("tile", ""))
	var cell := Vector2i(int(mv.get("q", 0)), int(mv.get("r", 0)))
	var idx_in_hand := hand_tiles.find(tile_id)
	if idx_in_hand == -1 or not SynergyEngine.can_place(hex_board.board, valid_cells, cell):
		# 플레이어가 임의로 다른 곳에 둔 경우: 리셋 후 정답 루트를 처음부터 끝까지 자동 배치!
		debug_instant_solve_all()
		return

	selected_hand_idx = idx_in_hand
	_sync_selected_tile()
	hex_board.preview_cell = cell
	if hex_board.confirm_preview_placement():
		_solution_cursor += 1


func debug_instant_solve_all() -> void:
	var idx := int(current_bottle.get("index", 1))
	start_bottle(idx, false)
	var moves: Array = current_bottle.get("solution_moves", [])
	for mv in moves:
		if stage_cleared:
			break
		var tile_id := str(mv.get("tile", ""))
		var cell := Vector2i(int(mv.get("q", 0)), int(mv.get("r", 0)))
		var idx_in_hand := hand_tiles.find(tile_id)
		if idx_in_hand == -1:
			break
		selected_hand_idx = idx_in_hand
		_sync_selected_tile()
		_solution_cursor += 1
		hex_board.preview_cell = cell
		hex_board.confirm_preview_placement()


func _refresh_all_ui() -> void:
	var idx := int(current_bottle.get("index", 1))
	var b_name := str(current_bottle.get("name", ""))
	top_stage_lbl.text = "#%d %s%s" % [idx, b_name, " (자유 공방)" if is_sandbox else ""]

	var rem := hand_tiles.size() + deck_queue.size()
	top_deck_lbl.text = "무한 타일" if is_sandbox else "남은 타일: %d" % rem

	var stars := SynergyEngine.evaluate_stars(current_bottle, total_score, evolutions_count, hex_board.active_spirits.size())
	top_star_lbl.text = "자유 창작" if is_sandbox else ("%s%s" % ["★".repeat(stars), "☆".repeat(3 - stars)])

	goal_title_lbl.text = "의뢰인: " + str(current_bottle.get("client", ""))
	goal_req_lbl.text = str(current_bottle.get("request_text", ""))
	goal_stats_lbl.text = "점수: %d  ·  진화: %d회  ·  정령: %d종" % [total_score, evolutions_count, hex_board.active_spirits.size()]

	if is_sandbox:
		goal_stars_lbl.text = "턴 제한 없이 자유롭게 생태계를 조합해 보세요."
		seal_btn.visible = true
		seal_btn.text = "진열장에 작품 보관"
	else:
		var st_cfg: Dictionary = current_bottle.get("stars", {})
		var lines: Array[String] = []
		for s_i in [1, 2, 3]:
			var prefix := "★" if stars >= s_i else "☆"
			var desc := str(st_cfg.get("star%d" % s_i, {}).get("desc", ""))
			lines.append("%s%d %s" % [prefix, s_i, desc])
		goal_stars_lbl.text = "\n".join(lines)
		seal_btn.visible = (stars >= 1 and not stage_cleared)
		seal_btn.text = "병뚜껑 닫기 (%s)" % ("★".repeat(stars))

	# 하단 손패 카드 갱신
	for child in hand_hbox.get_children():
		child.queue_free()

	for i in range(hand_tiles.size()):
		var t_id := hand_tiles[i]
		var t_info := GameData.get_tile(t_id)
		var is_sel := (i == selected_hand_idx and not hex_board.tweezer_mode)
		var card_btn := Button.new()
		card_btn.custom_minimum_size = Vector2(96, 82) if is_sandbox else Vector2(114, 82)
		var border_col := Color("#FEF08A") if is_sel else Color("#C59B43", 0.65)
		var bg_col := Color("#354F42") if is_sel else Color("#202D27")
		card_btn.add_theme_stylebox_override("normal", ThemeBuilder.make_button_style(bg_col, border_col, 10, 6))
		card_btn.add_theme_stylebox_override("hover", ThemeBuilder.make_button_style(Color("#3C594A"), Color("#FEF08A"), 10, 6))
		var card_idx := i
		card_btn.pressed.connect(func():
			SoundManager.play_click()
			selected_hand_idx = card_idx
			_sync_selected_tile()
			_refresh_all_ui()
		)
		hand_hbox.add_child(card_btn)

		var cv := VBoxContainer.new()
		cv.set_anchors_preset(Control.PRESET_FULL_RECT)
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.add_theme_constant_override("separation", 2)
		card_btn.add_child(cv)

		var badge := MiniVectorBadge.new()
		badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		badge.configure_tile(t_id, GameData.tiles_by_id, Vector2(44, 44))
		cv.add_child(badge)

		var lbl := Label.new()
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 15)
		lbl.add_theme_color_override("font_color", Color("#FFFBEB"))
		lbl.text = str(t_info.get("short_name", t_id))
		cv.add_child(lbl)

	# 다음 타일 미리보기 (자유 공방에서는 숨겨 6종 타일 전체 공간 확보)
	nxt_box.visible = not is_sandbox
	if not is_sandbox and not deck_queue.is_empty():
		var nxt := deck_queue[0]
		next_tile_badge.visible = true
		next_tile_badge.configure_tile(nxt, GameData.tiles_by_id, Vector2(38, 38))
		next_tile_lbl.text = "다음\n" + str(GameData.get_tile(nxt).get("short_name", nxt))
	else:
		next_tile_badge.visible = false
		next_tile_lbl.text = "다음\n없음" if not is_sandbox else "자유\n선택"

	undo_btn.disabled = undo_stack.is_empty()
	undo_btn.text = "↺ 되돌리기 (%d)" % undo_stack.size()
	tweezer_btn.disabled = (tweezer_uses_left <= 0)
	tweezer_btn.text = "핀셋 (∞)" if is_sandbox else "핀셋 (%d)" % tweezer_uses_left
	tweezer_btn.modulate = Color("#FCA5A5") if hex_board.tweezer_mode else Color.WHITE
	onetap_btn.text = "원탭: ON" if GameState.one_tap_place else "원탭: OFF"

	_refresh_recipe_panel()


func _refresh_recipe_panel() -> void:
	if not recipe_panel.visible:
		return
	for c in recipe_list_vbox.get_children():
		c.queue_free()

	for raw_e in GameData.evolutions:
		var ev: Dictionary = raw_e
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		recipe_list_vbox.add_child(row)

		var badge := MiniVectorBadge.new()
		badge.configure_tile(str(ev["id"]), GameData.tiles_by_id, Vector2(30, 30))
		row.add_child(badge)

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", Color("#FDE68A") if int(ev.get("tier", 1)) >= 2 else Color("#E2E8F0"))
		lbl.text = str(ev.get("formula_text", ""))
		row.add_child(lbl)


func _build_hud() -> void:
	var ui := $UILayer
	hud_root = Control.new()
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(hud_root)

	# 상단 HUD 바 (노치 세이프에어리어 44px)
	var top_bar := HBoxContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 44
	top_bar.offset_right = -44
	top_bar.offset_top = 10
	top_bar.offset_bottom = 54
	top_bar.add_theme_constant_override("separation", 6)
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(top_bar)

	var title_badge := PanelContainer.new()
	title_badge.add_theme_stylebox_override("panel", ThemeBuilder.make_panel_style(Color(0.09, 0.14, 0.12, 0.90), Color("#D4AF37"), 10, 6, 2))
	top_bar.add_child(title_badge)

	var tb_h := HBoxContainer.new()
	tb_h.add_theme_constant_override("separation", 12)
	title_badge.add_child(tb_h)

	top_stage_lbl = Label.new()
	top_stage_lbl.add_theme_font_size_override("font_size", 18)
	top_stage_lbl.add_theme_color_override("font_color", Color("#FFFBEB"))
	tb_h.add_child(top_stage_lbl)

	top_deck_lbl = Label.new()
	top_deck_lbl.add_theme_font_size_override("font_size", 16)
	top_deck_lbl.add_theme_color_override("font_color", Color("#A7F3D0"))
	tb_h.add_child(top_deck_lbl)

	top_star_lbl = Label.new()
	top_star_lbl.add_theme_font_size_override("font_size", 19)
	top_star_lbl.add_theme_color_override("font_color", Color("#FDE047"))
	tb_h.add_child(top_star_lbl)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(sp)

	recipe_toggle_btn = Button.new()
	recipe_toggle_btn.text = "조합표"
	recipe_toggle_btn.custom_minimum_size = Vector2(78, 38)
	recipe_toggle_btn.pressed.connect(func():
		SoundManager.play_click()
		recipe_panel.visible = not recipe_panel.visible
		_refresh_recipe_panel()
	)
	top_bar.add_child(recipe_toggle_btn)

	mood_btn = Button.new()
	mood_btn.text = "조명"
	mood_btn.custom_minimum_size = Vector2(64, 38)
	mood_btn.pressed.connect(func():
		SoundManager.play_click()
		var order := ["dawn_moon", "sunset", "firefly"]
		var next_m: String = order[(order.find(bottle_renderer.mood) + 1) % order.size()]
		bottle_renderer.set_mood(next_m)
		GameState.set_mood(next_m)
	)
	top_bar.add_child(mood_btn)

	var shelf_btn := Button.new()
	shelf_btn.text = "진열장"
	shelf_btn.custom_minimum_size = Vector2(78, 38)
	shelf_btn.pressed.connect(func():
		SoundManager.play_click()
		shelf_gallery.open_gallery()
	)
	top_bar.add_child(shelf_btn)

	var codex_btn := Button.new()
	codex_btn.text = "도감"
	codex_btn.custom_minimum_size = Vector2(64, 38)
	codex_btn.pressed.connect(func():
		SoundManager.play_click()
		stage_modal.open_modal("stages")
	)
	top_bar.add_child(codex_btn)

	debug_btn = Button.new()
	debug_btn.text = "★ 정답"
	debug_btn.tooltip_text = "디버그: 최적 수 배치 / 클리어 (Ctrl+Shift+D)"
	debug_btn.custom_minimum_size = Vector2(82, 38)
	debug_btn.pressed.connect(trigger_debug_solve)
	top_bar.add_child(debug_btn)

	bgm_btn = Button.new()
	bgm_btn.text = "♪"
	bgm_btn.custom_minimum_size = Vector2(42, 38)
	bgm_btn.pressed.connect(func():
		var on := SoundManager.toggle_bgm()
		bgm_btn.text = "♪" if on else "✕♪"
	)
	top_bar.add_child(bgm_btn)

	var home_btn := Button.new()
	home_btn.text = "⌂"
	home_btn.custom_minimum_size = Vector2(42, 38)
	home_btn.pressed.connect(func():
		SoundManager.play_click()
		_set_mode_visibility("title")
	)
	top_bar.add_child(home_btn)

	# 좌측 의뢰 목표 카드
	goal_panel = PanelContainer.new()
	goal_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	goal_panel.offset_left = 44
	goal_panel.offset_top = 66
	goal_panel.offset_right = 292
	goal_panel.offset_bottom = 350
	goal_panel.add_theme_stylebox_override("panel", ThemeBuilder.make_panel_style(Color(0.09, 0.14, 0.12, 0.88), Color("#C59B43"), 12, 12, 2))
	hud_root.add_child(goal_panel)

	var gv := VBoxContainer.new()
	gv.add_theme_constant_override("separation", 6)
	goal_panel.add_child(gv)

	goal_title_lbl = Label.new()
	goal_title_lbl.add_theme_font_size_override("font_size", 17)
	goal_title_lbl.add_theme_color_override("font_color", Color("#FDE68A"))
	gv.add_child(goal_title_lbl)

	goal_req_lbl = Label.new()
	goal_req_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	goal_req_lbl.add_theme_font_size_override("font_size", 15)
	goal_req_lbl.add_theme_color_override("font_color", Color("#E2E8F0"))
	gv.add_child(goal_req_lbl)

	gv.add_child(HSeparator.new())

	goal_stats_lbl = Label.new()
	goal_stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	goal_stats_lbl.add_theme_font_size_override("font_size", 15)
	goal_stats_lbl.add_theme_color_override("font_color", Color("#A7F3D0"))
	gv.add_child(goal_stats_lbl)

	goal_stars_lbl = Label.new()
	goal_stars_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	goal_stars_lbl.add_theme_font_size_override("font_size", 14)
	goal_stars_lbl.add_theme_color_override("font_color", Color("#FEF08A"))
	gv.add_child(goal_stars_lbl)

	seal_btn = Button.new()
	seal_btn.custom_minimum_size = Vector2(0, 36)
	seal_btn.pressed.connect(_trigger_seal_bottle)
	gv.add_child(seal_btn)

	# 우측 인라인 조합표 카드 (1탭 접기/펴기)
	recipe_panel = PanelContainer.new()
	recipe_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	recipe_panel.offset_left = -318
	recipe_panel.offset_right = -44
	recipe_panel.offset_top = 66
	recipe_panel.offset_bottom = 510
	recipe_panel.visible = false
	recipe_panel.add_theme_stylebox_override("panel", ThemeBuilder.make_panel_style(Color(0.08, 0.12, 0.11, 0.92), Color("#D4AF37"), 12, 10, 2))
	hud_root.add_child(recipe_panel)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 6)
	recipe_panel.add_child(rv)

	var rhead := Label.new()
	rhead.text = "✦ 인접 시너지 조합표 ✦"
	rhead.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rhead.add_theme_font_size_override("font_size", 17)
	rhead.add_theme_color_override("font_color", Color("#FDE68A"))
	rv.add_child(rhead)

	var rscroll := ScrollContainer.new()
	rscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rv.add_child(rscroll)

	recipe_list_vbox = VBoxContainer.new()
	recipe_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	recipe_list_vbox.add_theme_constant_override("separation", 5)
	rscroll.add_child(recipe_list_vbox)

	# 하단 카드 트레이 (Safe Area bottom -18px 이상)
	var tray := PanelContainer.new()
	tray.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	tray.offset_left = 44
	tray.offset_right = -44
	tray.offset_top = -124
	tray.offset_bottom = -18
	tray.add_theme_stylebox_override("panel", ThemeBuilder.make_panel_style(Color(0.09, 0.13, 0.11, 0.94), Color("#C59B43"), 14, 10, 2))
	hud_root.add_child(tray)

	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 10)
	tray.add_child(th)

	var hand_scroll := ScrollContainer.new()
	hand_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hand_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	th.add_child(hand_scroll)

	hand_hbox = HBoxContainer.new()
	hand_hbox.add_theme_constant_override("separation", 10)
	hand_scroll.add_child(hand_hbox)

	nxt_box = HBoxContainer.new()
	nxt_box.custom_minimum_size = Vector2(106, 0)
	nxt_box.add_theme_constant_override("separation", 6)
	th.add_child(nxt_box)

	next_tile_badge = MiniVectorBadge.new()
	next_tile_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nxt_box.add_child(next_tile_badge)

	next_tile_lbl = Label.new()
	next_tile_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	next_tile_lbl.add_theme_font_size_override("font_size", 14)
	next_tile_lbl.add_theme_color_override("font_color", Color("#CBD5E1"))
	nxt_box.add_child(next_tile_lbl)

	th.add_child(VSeparator.new())

	confirm_btn = Button.new()
	confirm_btn.text = "놓기 확정"
	confirm_btn.disabled = true
	confirm_btn.custom_minimum_size = Vector2(144, 72)
	confirm_btn.pressed.connect(func():
		if hex_board.preview_cell.x != 999:
			_execute_hand_placement(hex_board.preview_cell)
	)
	th.add_child(confirm_btn)

	var tools_grid := GridContainer.new()
	tools_grid.columns = 2
	tools_grid.add_theme_constant_override("h_separation", 8)
	tools_grid.add_theme_constant_override("v_separation", 6)
	th.add_child(tools_grid)

	undo_btn = Button.new()
	undo_btn.custom_minimum_size = Vector2(142, 36)
	undo_btn.pressed.connect(_on_undo_pressed)
	tools_grid.add_child(undo_btn)

	tweezer_btn = Button.new()
	tweezer_btn.custom_minimum_size = Vector2(114, 36)
	tweezer_btn.pressed.connect(func():
		SoundManager.play_click()
		hex_board.set_tweezer_mode(not hex_board.tweezer_mode)
		_refresh_all_ui()
	)
	tools_grid.add_child(tweezer_btn)

	onetap_btn = Button.new()
	onetap_btn.custom_minimum_size = Vector2(142, 36)
	onetap_btn.pressed.connect(func():
		SoundManager.play_click()
		hex_board.one_tap_place = GameState.toggle_one_tap_place()
		_refresh_all_ui()
	)
	tools_grid.add_child(onetap_btn)

	var retry_btn := Button.new()
	retry_btn.text = "다시 시작"
	retry_btn.custom_minimum_size = Vector2(114, 36)
	retry_btn.pressed.connect(func():
		SoundManager.play_click()
		start_bottle(int(current_bottle.get("index", 1)), is_sandbox)
	)
	tools_grid.add_child(retry_btn)


func _build_overlays() -> void:
	var ui := $UILayer

	clear_overlay = PanelContainer.new()
	clear_overlay.set_anchors_preset(Control.PRESET_CENTER)
	clear_overlay.custom_minimum_size = Vector2(540, 320)
	clear_overlay.offset_left = -270
	clear_overlay.offset_right = 270
	clear_overlay.offset_top = -160
	clear_overlay.offset_bottom = 160
	clear_overlay.visible = false
	clear_overlay.add_theme_stylebox_override("panel", ThemeBuilder.make_panel_style(Color(0.08, 0.13, 0.11, 0.97), Color("#D4AF37"), 16, 22, 3))
	ui.add_child(clear_overlay)

	var cv := VBoxContainer.new()
	cv.alignment = BoxContainer.ALIGNMENT_CENTER
	cv.add_theme_constant_override("separation", 12)
	clear_overlay.add_child(cv)

	clear_title_lbl = Label.new()
	clear_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clear_title_lbl.add_theme_font_size_override("font_size", 26)
	clear_title_lbl.add_theme_color_override("font_color", Color("#FFFBEB"))
	cv.add_child(clear_title_lbl)

	clear_stars_lbl = Label.new()
	clear_stars_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clear_stars_lbl.add_theme_font_size_override("font_size", 34)
	clear_stars_lbl.add_theme_color_override("font_color", Color("#FDE047"))
	cv.add_child(clear_stars_lbl)

	clear_detail_lbl = Label.new()
	clear_detail_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clear_detail_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	clear_detail_lbl.add_theme_font_size_override("font_size", 17)
	clear_detail_lbl.add_theme_color_override("font_color", Color("#E2E8F0"))
	cv.add_child(clear_detail_lbl)

	var ch := HBoxContainer.new()
	ch.alignment = BoxContainer.ALIGNMENT_CENTER
	ch.add_theme_constant_override("separation", 10)
	cv.add_child(ch)

	clear_next_btn = Button.new()
	clear_next_btn.text = "다음 유리병 의뢰"
	clear_next_btn.custom_minimum_size = Vector2(165, 42)
	clear_next_btn.pressed.connect(func():
		SoundManager.play_click()
		start_bottle(int(current_bottle.get("index", 1)) + 1, false)
	)
	ch.add_child(clear_next_btn)

	var c_shelf := Button.new()
	c_shelf.text = "진열장 보기"
	c_shelf.custom_minimum_size = Vector2(130, 42)
	c_shelf.pressed.connect(func():
		SoundManager.play_click()
		clear_overlay.visible = false
		shelf_gallery.open_gallery()
	)
	ch.add_child(c_shelf)

	var c_retry := Button.new()
	c_retry.text = "다시 꾸미기"
	c_retry.custom_minimum_size = Vector2(126, 42)
	c_retry.pressed.connect(func():
		SoundManager.play_click()
		start_bottle(int(current_bottle.get("index", 1)), is_sandbox)
	)
	ch.add_child(c_retry)

	title_screen = TitleScreen.new()
	title_screen.continue_requested.connect(func():
		start_bottle(GameState.get_next_unsolved_bottle_index(), false)
	)
	title_screen.start_story_requested.connect(func():
		start_bottle(1, false)
	)
	title_screen.start_sandbox_requested.connect(func():
		start_bottle(1, true)
	)
	title_screen.open_shelf_requested.connect(func():
		shelf_gallery.open_gallery()
	)
	title_screen.open_codex_requested.connect(func():
		stage_modal.open_modal("stages")
	)
	ui.add_child(title_screen)

	stage_modal = StageSelectModal.new()
	stage_modal.bottle_selected.connect(func(idx: int, sb: bool):
		start_bottle(idx, sb)
	)
	ui.add_child(stage_modal)

	shelf_gallery = ShelfGallery.new()
	shelf_gallery.revisit_bottle.connect(func(b_id: String, sb: bool):
		var cfg: Dictionary = GameData.bottles_by_id.get(b_id, {})
		start_bottle(int(cfg.get("index", 1)), sb)
	)
	ui.add_child(shelf_gallery)

	rotate_overlay = PanelContainer.new()
	rotate_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	rotate_overlay.visible = false
	rotate_overlay.add_theme_stylebox_override("panel", ThemeBuilder.make_panel_style(Color(0.05, 0.08, 0.07, 0.96), Color("#D4AF37"), 0, 24, 0))
	ui.add_child(rotate_overlay)

	var rv := VBoxContainer.new()
	rv.alignment = BoxContainer.ALIGNMENT_CENTER
	rv.add_theme_constant_override("separation", 14)
	rotate_overlay.add_child(rv)

	var rl := Label.new()
	rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rl.text = "가로 화면으로 회전해 주세요\n(유리병 테라리움 404는 가로 화면에 최적화되어 있습니다)"
	rv.add_child(rl)

	var rbtn := Button.new()
	rbtn.text = "이대로 계속하기"
	rbtn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rbtn.pressed.connect(func():
		rotate_dismissed = true
		rotate_overlay.visible = false
	)
	rv.add_child(rbtn)
