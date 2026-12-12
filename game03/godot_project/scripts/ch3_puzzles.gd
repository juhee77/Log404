class_name Ch3Puzzles
extends RefCounted


# ==============================================================================
# 미니게임 1: 물감 팔레트 — 5색 중 3방울 정밀 조색 퍼즐 (Hard)
# ==============================================================================
class ColorMixPuzzle extends VBoxContainer:
	var on_done: Callable
	var stage: int = 0
	var picked: Array[String] = []
	var target_lbl: Label
	var swatch: ColorRect
	var mix_swatch: ColorRect
	var mix_lbl: Label

	const PAINT_COLORS: Dictionary = {
		"red": Color("#EF4444"),
		"blue": Color("#3B82F6"),
		"yellow": Color("#FACC15"),
		"white": Color("#F8FAFC"),
		"black": Color("#0F172A")
	}

	const RECIPES: Array[Dictionary] = [
		{"name": "파스텔 라벤더", "color": Color("#C4B5FD"), "need": ["blue", "red", "white"], "ans": "빨강 + 파랑 + 하양"},
		{"name": "미드나잇 딥틸", "color": Color("#0F4C5C"), "need": ["black", "blue", "yellow"], "ans": "파랑 + 노랑 + 검정"},
		{"name": "새벽 살구빛", "color": Color("#FDBA74"), "need": ["red", "white", "yellow"], "ans": "빨강 + 노랑 + 하양"}
	]

	func _ready() -> void:
		add_theme_constant_override("separation", 12)

		var desc := Label.new()
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc.add_theme_font_size_override("font_size", 19)
		desc.text = "원색과 명암(하양·검정) 중 정확히 [3가지]를 섞어 목표 별빛 물감을 완성하세요! (총 3단계)"
		add_child(desc)

		var top_row := HBoxContainer.new()
		top_row.alignment = BoxContainer.ALIGNMENT_CENTER
		top_row.add_theme_constant_override("separation", 14)
		add_child(top_row)

		swatch = ColorRect.new()
		swatch.custom_minimum_size = Vector2(44, 44)
		top_row.add_child(swatch)

		target_lbl = Label.new()
		target_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		target_lbl.add_theme_font_size_override("font_size", 24)
		target_lbl.add_theme_color_override("font_color", Color("#FDE68A"))
		top_row.add_child(target_lbl)

		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 10)
		add_child(row)

		var paints: Array[Array] = [
			["red", "🔴 빨강"],
			["blue", "🔵 파랑"],
			["yellow", "🟡 노랑"],
			["white", "⚪ 하양"],
			["black", "⚫ 검정"]
		]
		for p in paints:
			var btn := Button.new()
			btn.text = str(p[1])
			btn.custom_minimum_size = Vector2(104, 64)
			btn.add_theme_font_size_override("font_size", 19)
			btn.pressed.connect(_pick_color.bind(str(p[0])))
			row.add_child(btn)

		var preview_row := HBoxContainer.new()
		preview_row.alignment = BoxContainer.ALIGNMENT_CENTER
		preview_row.add_theme_constant_override("separation", 12)
		add_child(preview_row)

		var mix_frame := PanelContainer.new()
		var mf := StyleBoxFlat.new()
		mf.bg_color = Color("#0F172A")
		mf.border_color = Color("#D4AF37")
		mf.set_border_width_all(2)
		mf.set_corner_radius_all(6)
		mf.set_content_margin_all(2)
		mix_frame.add_theme_stylebox_override("panel", mf)
		preview_row.add_child(mix_frame)

		mix_swatch = ColorRect.new()
		mix_swatch.custom_minimum_size = Vector2(40, 32)
		mix_swatch.color = Color("#1E293B")
		mix_frame.add_child(mix_swatch)

		mix_lbl = Label.new()
		mix_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mix_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		mix_lbl.add_theme_font_size_override("font_size", 19)
		mix_lbl.add_theme_color_override("font_color", Color("#CBD5E1"))
		preview_row.add_child(mix_lbl)

		var clear_btn := Button.new()
		clear_btn.text = "팔레트 비우기"
		clear_btn.custom_minimum_size = Vector2(180, 42)
		clear_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		clear_btn.pressed.connect(func():
			SoundManager.play_click()
			picked = []
			_refresh()
		)
		add_child(clear_btn)

		_refresh()

	func _pick_color(col_id: String) -> void:
		if picked.has(col_id):
			return
		SoundManager.play_click()
		var next_p: Array[String] = picked.duplicate()
		next_p.append(col_id)
		picked = next_p

		if picked.size() < 3:
			_refresh()
			return

		var sorted_pick: Array[String] = picked.duplicate()
		sorted_pick.sort()
		var need: Array = RECIPES[stage]["need"]
		if sorted_pick == need:
			stage += 1
			picked = []
			if stage >= RECIPES.size():
				_complete()
				return
			GameState.say("티크", "정확한 조색이야! 다음 별빛 물감도 3가지 조합으로 맞춰보자!")
		else:
			picked = []
			GameState.say("티크", "탁한 색이 돼버렸어... 목표 색이 밝은지(하양), 어두운지(검정)도 같이 생각해 보자!")
		_refresh()

	func _complete() -> void:
		GameState.set_flag("ch3_paint_mixed", true)
		GameState.add_item("star_paint")
		GameState.say("티크", "세 가지 정밀 별빛 물감이 모두 완성됐어! [별빛 물감 세트]를 챙겼어!")
		if on_done.is_valid():
			on_done.call()

	func debug_solve() -> void:
		GameState.say("DEBUG (정답)", "조색 정답: 1) 라벤더=빨+파+흰 / 2) 딥틸=파+노+검 / 3) 살구=빨+노+흰 → 즉시 클리어!")
		_complete()

	func _refresh() -> void:
		target_lbl.text = "단계 %d / 3 — %s" % [stage + 1, str(RECIPES[stage]["name"])]
		swatch.color = RECIPES[stage]["color"]
		if picked.is_empty():
			mix_swatch.color = Color("#1E293B")
			mix_lbl.text = "현재 조합 (0 / 3): 물감 3가지를 골라 섞으세요"
		else:
			var avg := Color.BLACK
			for p in picked:
				var pc: Color = PAINT_COLORS.get(p, Color.GRAY)
				avg.r += pc.r
				avg.g += pc.g
				avg.b += pc.b
			avg.r /= float(picked.size())
			avg.g /= float(picked.size())
			avg.b /= float(picked.size())
			avg.a = 1.0
			mix_swatch.color = avg
			mix_lbl.text = "현재 조합 (%d / 3): %s" % [picked.size(), " + ".join(picked)]


# ==============================================================================
# 미니게임 2: 황동 축음기 — 6음계 3라운드 멜로디 기억 퍼즐 (Hard: 4→5→6음)
# ==============================================================================
class MelodyMemoryPuzzle extends VBoxContainer:
	var on_done: Callable
	var round_idx: int = 0
	var input_pos: int = 0
	var is_playing: bool = false
	var note_btns: Array[Button] = []
	var status_lbl: Label

	const NOTES: Array[String] = ["도 ♩", "레 ♪", "미 ♫", "파 ♬", "솔 ♯", "라 ★"]
	const NOTE_FREQS: Array[float] = [523.25, 587.33, 659.25, 698.46, 783.99, 880.0]
	const PATTERNS: Array[Array] = [
		[0, 2, 4, 5],          # R1 (4음): 도 → 미 → 솔 → 라
		[5, 3, 1, 4, 2],       # R2 (5음): 라 → 파 → 레 → 솔 → 미
		[0, 4, 3, 5, 2, 0]     # R3 (6음): 도 → 솔 → 파 → 라 → 미 → 도
	]

	func _ready() -> void:
		add_theme_constant_override("separation", 14)

		var desc := Label.new()
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc.add_theme_font_size_override("font_size", 19)
		desc.text = "반짝이는 6음계 왈츠 순서를 기억해 그대로 연주하세요! (총 3라운드: 4음 → 5음 → 6음)"
		add_child(desc)

		status_lbl = Label.new()
		status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		status_lbl.add_theme_font_size_override("font_size", 24)
		status_lbl.add_theme_color_override("font_color", Color("#FDE68A"))
		add_child(status_lbl)

		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 8)
		add_child(row)

		for i in range(NOTES.size()):
			var btn := Button.new()
			btn.text = NOTES[i]
			btn.custom_minimum_size = Vector2(88, 76)
			btn.add_theme_font_size_override("font_size", 20)
			btn.pressed.connect(_on_note_pressed.bind(i))
			row.add_child(btn)
			note_btns.append(btn)

		var replay_btn := Button.new()
		replay_btn.text = "🎵 현재 라운드 다시 듣기"
		replay_btn.custom_minimum_size = Vector2(240, 44)
		replay_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		replay_btn.pressed.connect(_play_sequence)
		add_child(replay_btn)

		call_deferred("_play_sequence")

	func _play_sequence() -> void:
		if is_playing:
			return
		is_playing = true
		input_pos = 0
		status_lbl.text = "라운드 %d / 3 — 집중해서 기억하세요..." % (round_idx + 1)
		var seq: Array = PATTERNS[round_idx]
		for step_note in seq:
			var idx: int = int(step_note)
			SoundManager.play_note(NOTE_FREQS[idx], 0.28)
			note_btns[idx].modulate = Color("#FEF08A")
			note_btns[idx].text = "✨" + NOTES[idx]
			await get_tree().create_timer(0.42).timeout
			if not is_inside_tree():
				return
			note_btns[idx].modulate = Color.WHITE
			note_btns[idx].text = NOTES[idx]
			await get_tree().create_timer(0.14).timeout
			if not is_inside_tree():
				return
		is_playing = false
		status_lbl.text = "라운드 %d / 3 — 순서대로 연주하세요! (0 / %d)" % [round_idx + 1, seq.size()]

	func _on_note_pressed(idx: int) -> void:
		if is_playing:
			return
		var seq: Array = PATTERNS[round_idx]
		if idx == int(seq[input_pos]):
			SoundManager.play_note(NOTE_FREQS[idx], 0.22)
			input_pos += 1
			status_lbl.text = "라운드 %d / 3 — 정확해요! (%d / %d)" % [round_idx + 1, input_pos, seq.size()]
			if input_pos >= seq.size():
				round_idx += 1
				if round_idx >= PATTERNS.size():
					_complete()
					return
				_play_sequence()
		else:
			SoundManager.play_locked()
			input_pos = 0
			status_lbl.text = "앗, 음이 틀렸어요! 처음부터 다시 들어보세요."
			_play_sequence()

	func _complete() -> void:
		GameState.set_flag("ch3_melody_solved", true)
		GameState.add_item("prism_lens")
		GameState.say("티크", "아름다운 왈츠가 완성되며 축음기 비밀 서랍이 열렸어! [별자리 프리즘 렌즈]를 찾았어!")
		if on_done.is_valid():
			on_done.call()

	func debug_solve() -> void:
		GameState.say("DEBUG (정답)", "멜로디 정답: R1(도-미-솔-라), R2(라-파-레-솔-미), R3(도-솔-파-라-미-도) → 즉시 클리어!")
		_complete()


# ==============================================================================
# 미니게임 3: 별빛 반사 거울 — 정밀 다른 그림 찾기 (5곳)
# ==============================================================================
class MirrorSceneCanvas extends Control:
	signal spot_found(spot_id: int)
	var is_mirror_side: bool = false
	var found_spots: Array[int] = []

	const DIFF_RECTS: Array[Rect2] = [
		Rect2(16, 10, 56, 50),    # 0: 달 (보름달 vs 초승달)
		Rect2(86, 12, 68, 44),    # 1: 하늘 별 개수 (4개 vs 2개)
		Rect2(86, 66, 56, 52),    # 2: 벽면 액자 그림 (파도 vs 황금별)
		Rect2(20, 112, 64, 70),   # 3: 화분 꽃 색깔 (빨강 vs 파랑)
		Rect2(142, 104, 74, 78)   # 4: 테이블 촛불 개수 (2개 vs 1개)
	]

	func _ready() -> void:
		custom_minimum_size = Vector2(250, 208)
		if is_mirror_side:
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func _gui_input(event: InputEvent) -> void:
		if not is_mirror_side:
			return
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var scaled_pos := Vector2(event.position.x * 236.0 / maxf(1.0, size.x), event.position.y * 198.0 / maxf(1.0, size.y))
			for i in range(DIFF_RECTS.size()):
				if DIFF_RECTS[i].has_point(scaled_pos) and not found_spots.has(i):
					SoundManager.play_item()
					var next_f: Array[int] = found_spots.duplicate()
					next_f.append(i)
					found_spots = next_f
					queue_redraw()
					spot_found.emit(i)
					return
			SoundManager.play_locked()

	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, 0.0, size / Vector2(236.0, 198.0))
		var r := Rect2(Vector2.ZERO, Vector2(236.0, 198.0))
		draw_rect(r, Color("#0C1532"))
		draw_rect(r, Color("#D4AF37"), false, 3.0)

		# 0. 달 (현실: 우측 초승달 / 거울: 좌측 보름달)
		if is_mirror_side:
			draw_circle(Vector2(44, 34), 15.0, Color("#FEF08A"))
		else:
			draw_circle(Vector2(186, 34), 15.0, Color("#FEF08A"))
			draw_circle(Vector2(193, 30), 13.0, Color("#0C1532"))

		# 1. 하늘 별 (현실: 2개 / 거울: 4개)
		draw_circle(Vector2(102, 26), 3.0, Color("#FFFBEB"))
		draw_circle(Vector2(132, 42), 3.0, Color("#FFFBEB"))
		if is_mirror_side:
			draw_circle(Vector2(118, 22), 3.2, Color("#93C5FD"))
			draw_circle(Vector2(140, 26), 2.8, Color("#FDE68A"))

		# 2. 벽면 작은 액자 (현실: 황금 별 / 거울: 푸른 물결)
		var fr := Rect2(92, 70, 44, 42)
		draw_rect(fr, Color("#1E293B"))
		draw_rect(fr, Color("#D4AF37"), false, 2.5)
		if is_mirror_side:
			draw_arc(Vector2(106, 94), 8.0, PI, TAU, 10, Color("#38BDF8"), 2.5)
			draw_arc(Vector2(122, 94), 8.0, 0.0, PI, 10, Color("#38BDF8"), 2.5)
		else:
			draw_circle(fr.get_center(), 8.0, Color("#FACC15"))

		# 바닥
		draw_rect(Rect2(3, 156, 236 - 6, 39), Color("#1E293B"))

		# 3. 화분 꽃 (현실: 파란 별꽃 / 거울: 빨간 장미)
		draw_rect(Rect2(36, 148, 34, 30), Color("#9A5B3E"))
		draw_line(Vector2(53, 148), Vector2(53, 124), Color("#22C55E"), 3.5)
		var fcol := Color("#EF4444") if is_mirror_side else Color("#38BDF8")
		draw_circle(Vector2(53, 122), 13.0, fcol)
		draw_circle(Vector2(53, 122), 4.5, Color("#FEF08A"))

		# 4. 테이블 & 촛불 (현실: 1개 / 거울: 2개)
		draw_rect(Rect2(146, 148, 68, 32), Color("#6D4130"))
		draw_rect(Rect2(164, 124, 8, 24), Color("#FDF6E3"))
		draw_circle(Vector2(168, 118), 4.8, Color("#FACC15"))
		if is_mirror_side:
			draw_rect(Rect2(186, 124, 8, 24), Color("#FDF6E3"))
			draw_circle(Vector2(190, 118), 4.8, Color("#FACC15"))

		for idx in found_spots:
			draw_arc(DIFF_RECTS[idx].get_center(), 24.0, 0.0, TAU, 24, Color("#4ADE80"), 3.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


class MirrorDiffPuzzle extends VBoxContainer:
	var on_done: Callable
	var found_count: int = 0
	var status_lbl: Label

	func _ready() -> void:
		add_theme_constant_override("separation", 10)

		var desc := Label.new()
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc.add_theme_font_size_override("font_size", 19)
		desc.text = "오른쪽 [거울 속 화실]에서 왼쪽 [현실 화실]과 다른 부분 [5곳]을 모두 찾아 클릭하세요!"
		add_child(desc)

		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 18)
		add_child(row)

		var left_box := VBoxContainer.new()
		var ll := Label.new()
		ll.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ll.text = "현실의 화실"
		left_box.add_child(ll)
		var left_c := MirrorSceneCanvas.new()
		left_c.is_mirror_side = false
		left_box.add_child(left_c)
		row.add_child(left_box)

		var right_box := VBoxContainer.new()
		var rl := Label.new()
		rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rl.add_theme_color_override("font_color", Color("#FDE68A"))
		rl.text = "거울 속 화실 (여기를 클릭!)"
		right_box.add_child(rl)
		var right_c := MirrorSceneCanvas.new()
		right_c.is_mirror_side = true
		right_c.spot_found.connect(_on_spot_found)
		right_box.add_child(right_c)
		row.add_child(right_box)

		status_lbl = Label.new()
		status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		status_lbl.add_theme_font_size_override("font_size", 19)
		status_lbl.add_theme_color_override("font_color", Color("#4ADE80"))
		status_lbl.text = "발견한 차이점: 0 / 5"
		add_child(status_lbl)

	func _on_spot_found(_spot_id: int) -> void:
		found_count += 1
		status_lbl.text = "발견한 차이점: %d / 5" % found_count
		if found_count >= 5:
			_complete()

	func _complete() -> void:
		GameState.remove_item("prism_lens")
		GameState.set_flag("ch3_mirror_solved", true)
		GameState.add_item("memory_brush")
		GameState.say("티크", "5곳을 모두 찾았어! 거울 뒤 비밀 칸이 열리며 [기억의 붓]이 나타났어! 물감과 합쳐보자!")
		if on_done.is_valid():
			on_done.call()

	func debug_solve() -> void:
		GameState.say("DEBUG (정답)", "다른 그림 5곳: 1) 달 위치 2) 별 개수 3) 벽 액자 그림 4) 화분 꽃 색 5) 촛불 개수 → 즉시 클리어!")
		_complete()


# ==============================================================================
# 미니게임 4: 루나의 이젤 — 번호 없는 실제 3×3 초상화 조각 스왑 퍼즐 (Hard)
# ==============================================================================
class PortraitTile extends Control:
	signal tile_clicked(slot_idx: int)
	var slot_idx: int = 0
	var piece_id: int = 0 # 0..8 (실제 그려질 초상화 영역)
	var is_selected: bool = false

	func _ready() -> void:
		custom_minimum_size = Vector2(88, 88)
		clip_contents = true
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			tile_clicked.emit(slot_idx)

	func _draw() -> void:
		# 전체 264x264 초상화에서 piece_id(col, row) 영역만 오프셋/스케일 이동해서 그림!
		var col := piece_id % 3
		var row := piece_id / 3
		var ox := -float(col) * 88.0
		var oy := -float(row) * 88.0
		var sc := 88.0 / 78.0

		draw_set_transform(Vector2(ox, oy), 0.0, Vector2(sc, sc))
		# --- 234x234 전체 초상화 일러스트 ---
		draw_rect(Rect2(0, 0, 234, 234), Color("#1E3A8A"))
		draw_rect(Rect2(0, 130, 234, 104), Color("#312E81"))
		# 좌상단 별 & 우상단 초승달
		draw_circle(Vector2(34, 34), 10.0, Color("#FDE68A"))
		draw_circle(Vector2(198, 36), 16.0, Color("#FEF08A"))
		draw_circle(Vector2(206, 30), 14.0, Color("#1E3A8A"))
		# 후광 & 머리/머리카락
		draw_circle(Vector2(117, 102), 62.0, Color("#FDE68A", 0.22))
		draw_circle(Vector2(117, 94), 50.0, Color("#334155"))
		draw_circle(Vector2(117, 104), 44.0, Color("#FEF3E2"))
		# 두 눈 & 볼터치 & 웃는 입
		draw_circle(Vector2(98, 98), 6.0, Color("#0F172A"))
		draw_circle(Vector2(136, 98), 6.0, Color("#0F172A"))
		draw_circle(Vector2(86, 112), 7.0, Color("#FDA4AF", 0.65))
		draw_circle(Vector2(148, 112), 7.0, Color("#FDA4AF", 0.65))
		draw_arc(Vector2(117, 112), 14.0, 0.15, PI - 0.15, 16, Color("#BE123C"), 3.5)
		# 파란 코트 & 황금 스카프
		draw_colored_polygon(PackedVector2Array([
			Vector2(66, 152), Vector2(168, 152), Vector2(198, 234), Vector2(36, 234)
		]), Color("#2563EB"))
		draw_rect(Rect2(88, 148, 58, 16), Color("#F59E0B"))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# 선택/테두리 표시
		var border_col := Color("#FEF08A") if is_selected else Color("#D4AF37", 0.7)
		draw_rect(Rect2(Vector2.ZERO, size), border_col, false, 4.0 if is_selected else 1.5)


class PortraitSwapPuzzle extends VBoxContainer:
	var on_done: Callable
	# 9조각 전체가 섞인 하드 배치
	var order: Array[int] = [4, 8, 1, 6, 0, 5, 2, 7, 3]
	var selected_pos: int = -1
	var tiles: Array[PortraitTile] = []

	func _ready() -> void:
		add_theme_constant_override("separation", 12)

		var desc := Label.new()
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc.add_theme_font_size_override("font_size", 19)
		desc.text = "두 조각을 차례로 눌러 위치를 바꾸어 [어린 시절의 초상화]를 완성하세요!"
		add_child(desc)

		var grid := GridContainer.new()
		grid.columns = 3
		grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		grid.add_theme_constant_override("h_separation", 4)
		grid.add_theme_constant_override("v_separation", 4)
		add_child(grid)

		for i in range(9):
			var t := PortraitTile.new()
			t.slot_idx = i
			t.tile_clicked.connect(_on_tile_clicked)
			grid.add_child(t)
			tiles.append(t)

		_refresh()

	func _on_tile_clicked(pos: int) -> void:
		SoundManager.play_click()
		if selected_pos == -1:
			selected_pos = pos
			_refresh()
			return
		if selected_pos == pos:
			selected_pos = -1
			_refresh()
			return

		var next_ord: Array[int] = order.duplicate()
		var tmp := next_ord[selected_pos]
		next_ord[selected_pos] = next_ord[pos]
		next_ord[pos] = tmp
		order = next_ord
		selected_pos = -1
		_refresh()

		if order == [0, 1, 2, 3, 4, 5, 6, 7, 8]:
			_complete()

	func _complete() -> void:
		GameState.remove_item("star_art_kit")
		GameState.set_flag("ch3_portrait_done", true)
		GameState.set_flag("ch3_door_unlocked", true)
		GameState.say("루나", "\"...완성되었어요. 그림 속 웃는 아이는 바로 당신이에요. 이 열차의 승객들은 모두 당신이 잃어버린 기억의 조각이랍니다. 3호차 문을 열어드릴게요.\"")
		if on_done.is_valid():
			on_done.call()

	func debug_solve() -> void:
		order = [0, 1, 2, 3, 4, 5, 6, 7, 8]
		_refresh()
		GameState.say("DEBUG (정답)", "3×3 초상화 조각 정렬 완료 (좌상단 별 · 우상단 달 · 중앙 얼굴 · 하단 코트) → 즉시 클리어!")
		_complete()

	func _refresh() -> void:
		for i in range(9):
			tiles[i].piece_id = order[i]
			tiles[i].is_selected = (selected_pos == i)
			tiles[i].queue_redraw()
