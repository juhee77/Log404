class_name HexBoard
extends Node2D

# ==============================================================================
# 육각 그리드 보드: 셀 히트 테스트, 배치 프리뷰(진화 예고 + 점수), 연쇄 VFX, 정령 배회
# ==============================================================================
signal cell_previewed(cell: Vector2i, preview: Dictionary)
signal cell_placed(cell: Vector2i, result: Dictionary)
signal cell_removed(cell: Vector2i, tile_id: String)
signal preview_cleared

var valid_cells: Dictionary = {}
var board: Dictionary = {}
var tiles_db: Dictionary = {}
var evolutions: Array = []
var spirits_list: Array = []
var active_spirits: Array[String] = []

var selected_tile_id: String = ""
var tweezer_mode: bool = false
var one_tap_place: bool = false
var locked: bool = false

var hex_radius: float = 44.0
var board_origin: Vector2 = Vector2(640, 330)
var cell_centers: Dictionary = {}

var hovered_cell: Vector2i = Vector2i(999, 999)
var preview_cell: Vector2i = Vector2i(999, 999)
var preview_result: Dictionary = {}

var anim_time: float = 0.0
var _pop_anims: Dictionary = {}     # cell_key -> float (0..1)
var _fx_rings: Array[Dictionary] = []
var _fx_orbs: Array[Dictionary] = []
var _fx_labels: Array[Dictionary] = []
var _spirit_actors: Array[Dictionary] = []
var _cached_font: Font = null


func _ready() -> void:
	if ResourceLoader.exists("res://assets/fonts/storybook_theme.tres"):
		var th: Theme = load("res://assets/fonts/storybook_theme.tres")
		if th != null:
			_cached_font = th.default_font
	if _cached_font == null:
		_cached_font = ThemeDB.fallback_font
	get_viewport().size_changed.connect(_recompute_layout)


func setup_board(
	p_valid_cells: Dictionary,
	p_board: Dictionary,
	p_tiles_db: Dictionary,
	p_evolutions: Array,
	p_spirits_list: Array,
	p_active_spirits: Array[String]
) -> void:
	valid_cells = p_valid_cells
	board = p_board.duplicate()
	tiles_db = p_tiles_db
	evolutions = p_evolutions
	spirits_list = p_spirits_list
	active_spirits = p_active_spirits.duplicate()
	hovered_cell = Vector2i(999, 999)
	preview_cell = Vector2i(999, 999)
	preview_result = {}
	_pop_anims.clear()
	_fx_rings.clear()
	_fx_orbs.clear()
	_fx_labels.clear()
	_recompute_layout()
	_sync_spirit_actors(active_spirits)
	queue_redraw()


func update_board_state(p_board: Dictionary, p_active_spirits: Array[String]) -> void:
	board = p_board.duplicate()
	active_spirits = p_active_spirits.duplicate()
	clear_preview()
	_sync_spirit_actors(active_spirits)
	queue_redraw()


func set_selected_tile(tile_id: String) -> void:
	selected_tile_id = tile_id
	tweezer_mode = false
	if preview_cell.x != 999:
		_compute_preview(preview_cell)
	queue_redraw()


func set_tweezer_mode(enabled: bool) -> void:
	tweezer_mode = enabled
	if enabled:
		selected_tile_id = ""
	clear_preview()
	queue_redraw()


func clear_preview() -> void:
	if preview_cell.x != 999 or not preview_result.is_empty():
		preview_cell = Vector2i(999, 999)
		preview_result = {}
		preview_cleared.emit()
		queue_redraw()


func confirm_preview_placement() -> bool:
	if locked or preview_cell.x == 999 or selected_tile_id == "":
		return false
	return _execute_placement(preview_cell)


func _recompute_layout() -> void:
	cell_centers.clear()
	if valid_cells.is_empty():
		return
	var vp := get_viewport_rect().size
	if vp.x <= 0 or vp.y <= 0:
		vp = Vector2(1280, 720)

	var min_p := Vector2(1e9, 1e9)
	var max_p := Vector2(-1e9, -1e9)
	var unit_pos: Dictionary = {}
	for k in valid_cells.keys():
		var c := SynergyEngine.parse_cell_key(str(k))
		var u := Vector2(sqrt(3.0) * (float(c.x) + float(c.y) * 0.5), 1.5 * float(c.y))
		unit_pos[k] = u
		min_p.x = minf(min_p.x, u.x)
		min_p.y = minf(min_p.y, u.y)
		max_p.x = maxf(max_p.x, u.x)
		max_p.y = maxf(max_p.y, u.y)

	var span := max_p - min_p
	var box_w := clampf(vp.x * 0.28, 300.0, 370.0)
	var box_h := clampf(vp.y * 0.38, 240.0, 290.0)
	var rx := box_w / maxf(1.8, span.x + 2.0)
	var ry := box_h / maxf(2.0, span.y + 2.0)
	hex_radius = clampf(minf(rx, ry), 36.0, 45.0)

	var center_unit := (min_p + max_p) * 0.5
	board_origin = Vector2(vp.x * 0.50, vp.y * 0.465)

	for k in valid_cells.keys():
		var u: Vector2 = unit_pos[k]
		cell_centers[k] = board_origin + (u - center_unit) * hex_radius


func _process(delta: float) -> void:
	if not visible:
		return
	anim_time += delta

	for k in _pop_anims.keys().duplicate():
		var v := float(_pop_anims[k]) + delta * 4.5
		if v >= 1.0:
			_pop_anims.erase(k)
		else:
			_pop_anims[k] = v

	for i in range(_fx_rings.size() - 1, -1, -1):
		_fx_rings[i]["t"] = float(_fx_rings[i]["t"]) + delta * 1.8
		if float(_fx_rings[i]["t"]) >= 1.0:
			_fx_rings.remove_at(i)

	for i in range(_fx_orbs.size() - 1, -1, -1):
		_fx_orbs[i]["t"] = float(_fx_orbs[i]["t"]) + delta * 2.5
		if float(_fx_orbs[i]["t"]) >= 1.0:
			_fx_orbs.remove_at(i)

	for i in range(_fx_labels.size() - 1, -1, -1):
		_fx_labels[i]["t"] = float(_fx_labels[i]["t"]) + delta * 0.9
		if float(_fx_labels[i]["t"]) >= 1.0:
			_fx_labels.remove_at(i)

	for actor in _spirit_actors:
		var ang := float(actor["angle"]) + delta * float(actor["speed"])
		actor["angle"] = ang
		var anchor: Vector2 = actor["anchor"]
		actor["pos"] = anchor + Vector2(cos(ang) * 26.0, sin(ang * 1.3) * 16.0)

	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or locked:
		return
	if event is InputEventMouseMotion:
		var m := event as InputEventMouseMotion
		var c := _hit_test_cell(m.position)
		if c != hovered_cell:
			hovered_cell = c
			if selected_tile_id != "" and c.x != 999 and SynergyEngine.can_place(board, valid_cells, c):
				_compute_preview(c)
			queue_redraw()
	elif event is InputEventMouseButton:
		var b := event as InputEventMouseButton
		if b.pressed and b.button_index == MOUSE_BUTTON_LEFT:
			var c := _hit_test_cell(b.position)
			if c.x == 999:
				return
			get_viewport().set_input_as_handled()
			_handle_cell_tap(c)


func _hit_test_cell(pos: Vector2) -> Vector2i:
	var best_cell := Vector2i(999, 999)
	var best_dist := hex_radius * 0.96
	for k in cell_centers.keys():
		var center: Vector2 = cell_centers[k]
		var d := pos.distance_to(center)
		if d <= best_dist:
			best_dist = d
			best_cell = SynergyEngine.parse_cell_key(str(k))
	return best_cell


func _handle_cell_tap(cell: Vector2i) -> void:
	var k := SynergyEngine.cell_key(cell)
	if tweezer_mode:
		if board.has(k):
			var t_id := str(board[k])
			if not SynergyEngine.is_fixed_tile(t_id, tiles_db):
				cell_removed.emit(cell, t_id)
		return

	if selected_tile_id == "":
		return
	if not SynergyEngine.can_place(board, valid_cells, cell):
		return

	if one_tap_place or preview_cell == cell:
		_execute_placement(cell)
	else:
		_compute_preview(cell)


func _compute_preview(cell: Vector2i) -> void:
	if selected_tile_id == "" or not SynergyEngine.can_place(board, valid_cells, cell):
		clear_preview()
		return
	preview_cell = cell
	preview_result = SynergyEngine.simulate_placement(
		board, valid_cells, cell, selected_tile_id, tiles_db, evolutions, spirits_list
	)
	cell_previewed.emit(cell, preview_result)
	queue_redraw()


func _execute_placement(cell: Vector2i) -> bool:
	var res := SynergyEngine.simulate_placement(
		board, valid_cells, cell, selected_tile_id, tiles_db, evolutions, spirits_list
	)
	if not bool(res.get("ok", false)):
		return false

	var prev_board := board.duplicate()
	board = res["next_board"].duplicate()
	res["prev_board"] = prev_board
	active_spirits = res["all_spirits"].duplicate()
	preview_cell = Vector2i(999, 999)
	preview_result = {}
	preview_cleared.emit()

	var pk := SynergyEngine.cell_key(cell)
	_pop_anims[pk] = 0.0

	var events: Array = res.get("events", [])
	for ev in events:
		var focal: Vector2i = ev["focal"]
		var fk := SynergyEngine.cell_key(focal)
		_pop_anims[fk] = 0.0
		var fpos: Vector2 = cell_centers.get(fk, board_origin)
		_fx_rings.append({"pos": fpos, "t": 0.0, "color": Color("#FDE68A")})
		for c in ev.get("consumed", []):
			var ck := SynergyEngine.cell_key(c)
			var cpos: Vector2 = cell_centers.get(ck, fpos)
			_fx_orbs.append({"from": cpos, "to": fpos, "t": 0.0, "color": Color("#A7F3D0")})
		var combo := int(ev.get("step", 1))
		var txt := "✦ %s! (+%d)" % [str(ev.get("to_name", "")), int(ev.get("bonus", 2))]
		if combo >= 2:
			txt = "%d연쇄! " % combo + txt
		_fx_labels.append({"pos": fpos - Vector2(0, hex_radius * 0.8), "text": txt, "t": 0.0, "color": Color("#FEF08A")})

	if events.is_empty():
		var ppos: Vector2 = cell_centers.get(pk, board_origin)
		_fx_labels.append({
			"pos": ppos - Vector2(0, hex_radius * 0.7),
			"text": "+%d" % int(res.get("score_delta", 1)),
			"t": 0.0,
			"color": Color("#E2E8F0")
		})

	_sync_spirit_actors(active_spirits)
	for sp_id in res.get("spawned_spirits", []):
		_fx_labels.append({
			"pos": board_origin - Vector2(0, 120),
			"text": "♪ 정령 출현!",
			"t": 0.0,
			"color": Color("#86EFAC")
		})
		break

	cell_placed.emit(cell, res)
	queue_redraw()
	return true


func _sync_spirit_actors(spirit_ids: Array[String]) -> void:
	var kept: Array[Dictionary] = []
	for a in _spirit_actors:
		if spirit_ids.has(str(a["id"])):
			kept.append(a)
	var existing_ids: Array[String] = []
	for a in kept:
		existing_ids.append(str(a["id"]))

	var keys := cell_centers.keys()
	for i in range(spirit_ids.size()):
		var sid := spirit_ids[i]
		if existing_ids.has(sid):
			continue
		var anchor := board_origin
		if not keys.is_empty():
			anchor = cell_centers[keys[(i * 3 + 1) % keys.size()]]
		kept.append({
			"id": sid,
			"anchor": anchor,
			"pos": anchor,
			"angle": float(i) * 1.4,
			"speed": 1.1 + float(i % 3) * 0.35
		})
	_spirit_actors = kept


func _draw() -> void:
	# 1. 빈 육각 소켓 그리기
	var show_valid := (selected_tile_id != "" and not tweezer_mode and not locked)
	for k in valid_cells.keys():
		if board.has(k):
			continue
		var c := SynergyEngine.parse_cell_key(str(k))
		var center: Vector2 = cell_centers.get(k, board_origin)
		var is_hov := (c == hovered_cell or c == preview_cell)
		TileArtwork.draw_hex_socket(self, center, hex_radius, show_valid, is_hov, anim_time)

	# 2. 배치된 타일 그리기
	for k in board.keys():
		var center: Vector2 = cell_centers.get(k, board_origin)
		var t_id := str(board[k])
		var pop := float(_pop_anims.get(k, 1.0))
		var scale_m := 1.0 if pop >= 1.0 else lerpf(0.55, 1.08, sin(pop * PI * 0.5))
		TileArtwork.draw_hex_tile(self, center, hex_radius, t_id, tiles_db, anim_time, scale_m, 1.0)
		if tweezer_mode and not SynergyEngine.is_fixed_tile(t_id, tiles_db):
			var c := SynergyEngine.parse_cell_key(str(k))
			var col := Color("#FCA5A5") if c == hovered_cell else Color("#F87171", 0.55)
			draw_arc(center, hex_radius * 0.85, 0, TAU, 24, col, 2.5)

	# 3. 배치 전 시너지 프리뷰
	if preview_cell.x != 999 and selected_tile_id != "" and not preview_result.is_empty():
		var pk := SynergyEngine.cell_key(preview_cell)
		var pcenter: Vector2 = cell_centers.get(pk, board_origin)
		var pulse_a := 0.55 + 0.25 * sin(anim_time * 5.0)
		TileArtwork.draw_hex_tile(self, pcenter, hex_radius, selected_tile_id, tiles_db, anim_time, 0.96, pulse_a)

		var events: Array = preview_result.get("events", [])
		for ev in events:
			var focal: Vector2i = ev["focal"]
			var fcenter: Vector2 = cell_centers.get(SynergyEngine.cell_key(focal), pcenter)
			for partner in ev.get("partners", []):
				var ppos: Vector2 = cell_centers.get(SynergyEngine.cell_key(partner), fcenter)
				draw_line(fcenter, ppos, Color("#FEF08A", 0.85), 3.0)
				draw_circle(ppos, 5.0, Color("#FDE68A"))

		var badge_txt := ""
		if events.is_empty():
			badge_txt = "+%d (탭 한 번 더: 놓기)" % int(preview_result.get("score_delta", 1))
		else:
			var last_ev: Dictionary = events[events.size() - 1]
			var prefix := "%d연쇄! " % events.size() if events.size() >= 2 else ""
			badge_txt = "%s→ %s (+%d)" % [prefix, str(last_ev["to_name"]), int(preview_result.get("score_delta", 2))]
		_draw_floating_pill(pcenter - Vector2(0, hex_radius * 1.15), badge_txt, Color("#FDE68A"))

	# 4. 연쇄 파티클 링 / 오브
	for orb in _fx_orbs:
		var t := float(orb["t"])
		var op: Vector2 = orb["from"].lerp(orb["to"], t)
		draw_circle(op, 7.0 * (1.0 - t * 0.5), Color(orb["color"].r, orb["color"].g, orb["color"].b, 1.0 - t))

	for ring in _fx_rings:
		var t := float(ring["t"])
		var rr := lerpf(hex_radius * 0.4, hex_radius * 1.75, t)
		draw_arc(ring["pos"], rr, 0.0, TAU, 32, Color(ring["color"].r, ring["color"].g, ring["color"].b, 1.0 - t), 3.5 * (1.0 - t))

	# 5. 유리병 안 정령들
	for actor in _spirit_actors:
		TileArtwork.draw_spirit(self, actor["pos"], str(actor["id"]), anim_time, 1.0)

	# 6. 플로팅 점수/진화 라벨
	for lbl in _fx_labels:
		var t := float(lbl["t"])
		var lp: Vector2 = lbl["pos"] - Vector2(0, t * 34.0)
		var col: Color = lbl["color"]
		col.a = clampf(1.2 - t * 1.2, 0.0, 1.0)
		_draw_floating_pill(lp, str(lbl["text"]), col)


func _draw_floating_pill(pos: Vector2, text: String, text_col: Color) -> void:
	if _cached_font == null:
		return
	var fsize := 17
	var tsize := _cached_font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, fsize)
	var pad := Vector2(14, 6)
	var rect := Rect2(pos - (tsize + pad * 2.0) * 0.5, tsize + pad * 2.0)
	draw_rect(rect, Color(0.08, 0.12, 0.10, 0.88 * text_col.a), true)
	draw_rect(rect, Color("#D4AF37", 0.75 * text_col.a), false, 1.8)
	draw_string(
		_cached_font,
		Vector2(rect.position.x + pad.x, rect.position.y + pad.y + fsize * 0.82),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		fsize,
		text_col
	)
