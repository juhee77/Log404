class_name Ch3Puzzles
extends RefCounted


# ==============================================================================
# 미니게임 1: 물감 팔레트 테이블 — 3단계 별빛 물감 조색 퍼즐
# ==============================================================================
class ColorMixPuzzle extends VBoxContainer:
	var on_done: Callable
	var stage: int = 0
	var picked: Array[String] = []
	var target_lbl: Label
	var mix_lbl: Label

	const RECIPES: Array[Dictionary] = [
		{"name": "🟠 노을빛 주황", "need": ["red", "yellow"]},
		{"name": "🟣 밤하늘 보라", "need": ["blue", "red"]},
		{"name": "🟢 별꽃 청록", "need": ["blue", "yellow"]}
	]

	func _ready() -> void:
		add_theme_constant_override("separation", 14)

		var desc := Label.new()
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc.add_theme_font_size_override("font_size", 16)
		desc.text = "원색 물감 2가지를 골라 목표 별빛 물감을 순서대로 만들어 보세요! (총 3단계)"
		add_child(desc)

		target_lbl = Label.new()
		target_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		target_lbl.add_theme_font_size_override("font_size", 24)
		target_lbl.add_theme_color_override("font_color", Color("#FDE68A"))
		add_child(target_lbl)

		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 18)
		add_child(row)

		var primaries: Array[Array] = [
			["red", "🔴 빨강"],
			["blue", "🔵 파랑"],
			["yellow", "🟡 노랑"]
		]
		for p in primaries:
			var btn := Button.new()
			btn.text = str(p[1])
			btn.custom_minimum_size = Vector2(130, 64)
			btn.pressed.connect(_pick_color.bind(str(p[0])))
			row.add_child(btn)

		mix_lbl = Label.new()
		mix_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mix_lbl.add_theme_font_size_override("font_size", 16)
		mix_lbl.add_theme_color_override("font_color", Color("#CBD5E1"))
		add_child(mix_lbl)

		_refresh()

	func _pick_color(col_id: String) -> void:
		if picked.has(col_id):
			return
		var next_p: Array[String] = picked.duplicate()
		next_p.append(col_id)
		picked = next_p

		if picked.size() < 2:
			_refresh()
			return

		var sorted_pick: Array[String] = picked.duplicate()
		sorted_pick.sort()
		var need: Array = RECIPES[stage]["need"]
		if sorted_pick == need:
			stage += 1
			picked = []
			if stage >= RECIPES.size():
				GameState.set_flag("ch3_paint_mixed", true)
				GameState.add_item("star_paint")
				GameState.say("티크", "우와—! 세 가지 영롱한 색이 모두 완성됐어! [별빛 물감 세트]를 챙겼어!")
				if on_done.is_valid():
					on_done.call()
				return
			GameState.say("티크", "완벽한 색이야! 다음 별빛 물감도 섞어보자!")
		else:
			picked = []
			GameState.say("티크", "으음, 이 두 색은 다른 색이 돼버렸어. 다시 골라볼까?")
		_refresh()

	func _refresh() -> void:
		target_lbl.text = "단계 %d / 3  —  목표: %s" % [stage + 1, str(RECIPES[stage]["name"])]
		if picked.is_empty():
			mix_lbl.text = "팔레트: (첫 번째 원색을 선택하세요)"
		else:
			mix_lbl.text = "팔레트: [%s] + (두 번째 원색을 선택하세요)" % picked[0]


# ==============================================================================
# 미니게임 2: 황동 축음기 — 멜로디 패턴 기억 퍼즐 (2라운드)
# ==============================================================================
class MelodyMemoryPuzzle extends VBoxContainer:
	var on_done: Callable
	var round_idx: int = 0
	var input_pos: int = 0
	var is_playing: bool = false
	var note_btns: Array[Button] = []
	var status_lbl: Label

	const NOTES: Array[String] = ["도 ♩", "레 ♪", "미 ♫", "솔 ♬", "라 ★"]
	const PATTERNS: Array[Array] = [
		[0, 2, 3],       # Round 1: 도 → 미 → 솔
		[4, 2, 0, 3]     # Round 2: 라 → 미 → 도 → 솔
	]

	func _ready() -> void:
		add_theme_constant_override("separation", 14)

		var desc := Label.new()
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc.add_theme_font_size_override("font_size", 16)
		desc.text = "황금빛으로 반짝이는 음표 순서를 기억해 그대로 연주하세요! (총 2라운드)"
		add_child(desc)

		status_lbl = Label.new()
		status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		status_lbl.add_theme_font_size_override("font_size", 18)
		status_lbl.add_theme_color_override("font_color", Color("#FDE68A"))
		add_child(status_lbl)

		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 10)
		add_child(row)

		for i in range(NOTES.size()):
			var btn := Button.new()
			btn.text = NOTES[i]
			btn.custom_minimum_size = Vector2(88, 72)
			btn.pressed.connect(_on_note_pressed.bind(i))
			row.add_child(btn)
			note_btns.append(btn)

		var replay_btn := Button.new()
		replay_btn.text = "🎵 멜로디 다시 보기"
		replay_btn.custom_minimum_size = Vector2(200, 40)
		replay_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		replay_btn.pressed.connect(_play_sequence)
		add_child(replay_btn)

		call_deferred("_play_sequence")

	func _play_sequence() -> void:
		if is_playing:
			return
		is_playing = true
		input_pos = 0
		status_lbl.text = "라운드 %d / 2 — 잘 보고 기억하세요..." % (round_idx + 1)
		var seq: Array = PATTERNS[round_idx]
		for step_note in seq:
			var idx: int = int(step_note)
			note_btns[idx].modulate = Color("#FEF08A")
			note_btns[idx].text = "✨ " + NOTES[idx]
			await get_tree().create_timer(0.55).timeout
			if not is_inside_tree():
				return
			note_btns[idx].modulate = Color.WHITE
			note_btns[idx].text = NOTES[idx]
			await get_tree().create_timer(0.18).timeout
			if not is_inside_tree():
				return
		is_playing = false
		status_lbl.text = "라운드 %d / 2 — 이제 순서대로 눌러보세요! (0 / %d)" % [round_idx + 1, seq.size()]

	func _on_note_pressed(idx: int) -> void:
		if is_playing:
			return
		var seq: Array = PATTERNS[round_idx]
		if idx == int(seq[input_pos]):
			input_pos += 1
			status_lbl.text = "라운드 %d / 2 — 좋아요! (%d / %d)" % [round_idx + 1, input_pos, seq.size()]
			if input_pos >= seq.size():
				round_idx += 1
				if round_idx >= PATTERNS.size():
					GameState.set_flag("ch3_melody_solved", true)
					GameState.add_item("prism_lens")
					GameState.say("티크", "아름다운 왈츠가 흘러나오면서 축음기 비밀 서랍이 열렸어! [별자리 프리즘 렌즈]를 찾았어!")
					if on_done.is_valid():
						on_done.call()
					return
				_play_sequence()
		else:
			input_pos = 0
			status_lbl.text = "앗, 음이 틀렸어요! 다시 보고 도전해 보세요."
			_play_sequence()


# ==============================================================================
# 미니게임 3: 별빛 반사 거울 — 거울 속 다른 그림 찾기 (3곳)
# ==============================================================================
class MirrorSceneCanvas extends Control:
	signal spot_found(spot_id: int)
	var is_mirror_side: bool = false
	var found_spots: Array[int] = []

	const DIFF_RECTS: Array[Rect2] = [
		Rect2(20, 12, 62, 54),   # 0: 달 위치 (거울 속 왼쪽 보름달)
		Rect2(20, 108, 72, 74),  # 1: 화분 꽃 색깔 (거울 속 빨간 꽃)
		Rect2(132, 100, 78, 82)  # 2: 테이블 촛불 개수 (거울 속 촛불 2개)
	]

	func _ready() -> void:
		custom_minimum_size = Vector2(226, 194)
		if is_mirror_side:
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func _gui_input(event: InputEvent) -> void:
		if not is_mirror_side:
			return
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			for i in range(DIFF_RECTS.size()):
				if DIFF_RECTS[i].has_point(event.position) and not found_spots.has(i):
					var next_f: Array[int] = found_spots.duplicate()
					next_f.append(i)
					found_spots = next_f
					queue_redraw()
					spot_found.emit(i)
					return

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color("#0F172A"))
		draw_rect(r, Color("#D4AF37"), false, 3.0)

		# 창밖 달 (차이 1: 현실은 우측 초승달, 거울은 좌측 보름달)
		if is_mirror_side:
			draw_circle(Vector2(50, 38), 16.0, Color("#FEF08A"))
		else:
			draw_circle(Vector2(174, 38), 16.0, Color("#FEF08A"))
			draw_circle(Vector2(181, 34), 14.0, Color("#0F172A"))

		# 바닥선
		draw_rect(Rect2(3, 152, size.x - 6, 39), Color("#1E293B"))

		# 화분 & 꽃 (차이 2: 현실은 파란 별꽃, 거울은 빨간 꽃)
		draw_rect(Rect2(38, 146, 36, 30), Color("#9A5B3E"))
		draw_line(Vector2(56, 146), Vector2(56, 120), Color("#22C55E"), 4.0)
		var flower_col := Color("#EF4444") if is_mirror_side else Color("#38BDF8")
		draw_circle(Vector2(56, 118), 14.0, flower_col)
		draw_circle(Vector2(56, 118), 5.0, Color("#FEF08A"))

		# 테이블 & 촛불 (차이 3: 현실은 1개, 거울은 2개)
		draw_rect(Rect2(138, 144, 68, 34), Color("#6D4130"))
		draw_rect(Rect2(158, 122, 8, 22), Color("#FDF6E3"))
		draw_circle(Vector2(162, 116), 5.0, Color("#FACC15"))
		if is_mirror_side:
			draw_rect(Rect2(180, 122, 8, 22), Color("#FDF6E3"))
			draw_circle(Vector2(184, 116), 5.0, Color("#FACC15"))

		# 찾은 차이점 초록 원 표시
		for idx in found_spots:
			draw_arc(DIFF_RECTS[idx].get_center(), 28.0, 0.0, TAU, 28, Color("#4ADE80"), 3.5)


class MirrorDiffPuzzle extends VBoxContainer:
	var on_done: Callable
	var found_count: int = 0
	var status_lbl: Label

	func _ready() -> void:
		add_theme_constant_override("separation", 12)

		var desc := Label.new()
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc.add_theme_font_size_override("font_size", 16)
		desc.text = "오른쪽 [거울 속 화실]에서 왼쪽 [현실 화실]과 다른 부분 3곳을 찾아 클릭하세요!"
		add_child(desc)

		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 20)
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
		status_lbl.add_theme_font_size_override("font_size", 16)
		status_lbl.add_theme_color_override("font_color", Color("#4ADE80"))
		status_lbl.text = "발견한 차이점: 0 / 3"
		add_child(status_lbl)

	func _on_spot_found(_spot_id: int) -> void:
		found_count += 1
		status_lbl.text = "발견한 차이점: %d / 3" % found_count
		if found_count >= 3:
			GameState.remove_item("prism_lens")
			GameState.set_flag("ch3_mirror_solved", true)
			GameState.add_item("memory_brush")
			GameState.say("티크", "찰칵—! 거울 뒤 숨겨진 밀실이 열렸어! 안에서 [기억의 붓]을 찾았어! 물감과 합쳐보자!")
			if on_done.is_valid():
				on_done.call()


# ==============================================================================
# 미니게임 4: 루나의 이젤 — 3×3 초상화 조각 스왑 퍼즐
# ==============================================================================
class PortraitSwapPuzzle extends VBoxContainer:
	var on_done: Callable
	var order: Array[int] = [1, 0, 2, 3, 5, 4, 6, 8, 7] # 3번만 스왑하면 바로 완성되는 직관적 초기 배치
	var selected_pos: int = -1
	var btns: Array[Button] = []

	const PIECE_LABELS: Array[String] = [
		"1. 별빛 밤하늘", "2. 빛나는 이마", "3. 초승달 장식",
		"4. 왼쪽 눈동자", "5. 다정한 코", "6. 오른쪽 눈동자",
		"7. 코트 깃(좌)", "8. 따뜻한 미소", "9. 코트 깃(우)"
	]

	func _ready() -> void:
		add_theme_constant_override("separation", 12)

		var desc := Label.new()
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc.add_theme_font_size_override("font_size", 16)
		desc.text = "두 조각을 차례로 눌러 위치를 바꾸어 1~9번 순서대로 초상화를 완성하세요!"
		add_child(desc)

		var grid := GridContainer.new()
		grid.columns = 3
		grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		add_child(grid)

		for i in range(9):
			var btn := Button.new()
			btn.custom_minimum_size = Vector2(146, 66)
			btn.pressed.connect(_on_tile_clicked.bind(i))
			grid.add_child(btn)
			btns.append(btn)

		_refresh()

	func _on_tile_clicked(pos: int) -> void:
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
			GameState.remove_item("star_art_kit")
			GameState.set_flag("ch3_portrait_done", true)
			GameState.set_flag("ch3_door_unlocked", true)
			GameState.say("루나", "\"...완성되었어요. 그림 속 웃는 아이는 바로 당신이에요. 이 열차의 승객들은 모두 당신이 잃어버린 기억의 조각이랍니다. 3호차 문을 열어드릴게요.\"")
			if on_done.is_valid():
				on_done.call()

	func _refresh() -> void:
		for i in range(9):
			var piece_id := order[i]
			var ok := (piece_id == i)
			var prefix := "▶ " if selected_pos == i else ("✓ " if ok else "")
			btns[i].text = prefix + PIECE_LABELS[piece_id]
			btns[i].modulate = Color("#FDE68A") if selected_pos == i else (Color("#BBF7D0") if ok else Color.WHITE)
