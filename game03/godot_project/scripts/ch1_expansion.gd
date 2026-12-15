class_name Ch1Expansion
extends RefCounted


# ==============================================================================
# 5호차 추가 퍼즐 1: 창문 별자리 잇기 -> 숫자 '4' 완성 + 비밀 기억 조각 #1 해금
# ==============================================================================
class ConstellationCanvas extends Control:
	signal star_step_done(next_count: int)
	signal puzzle_completed

	# 숫자 '4'를 이루는 5개의 별 위치 (460x200 기준)
	const STARS: Array[Vector2] = [
		Vector2(248, 30),   # 1: 꼭대기
		Vector2(158, 128),  # 2: 왼쪽 꺾임
		Vector2(308, 128),  # 3: 가로선 끝
		Vector2(248, 86),   # 4: 세로 기둥 상단
		Vector2(248, 178)   # 5: 세로 기둥 하단
	]
	var connected_count: int = 0

	func _ready() -> void:
		custom_minimum_size = Vector2(460, 200)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func _gui_input(event: InputEvent) -> void:
		if connected_count >= STARS.size():
			return
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var target_pos: Vector2 = STARS[connected_count]
			if event.position.distance_to(target_pos) <= 36.0:
				SoundManager.play_note(523.25 + float(connected_count) * 72.0, 0.24)
				connected_count += 1
				queue_redraw()
				star_step_done.emit(connected_count)
				if connected_count >= STARS.size():
					puzzle_completed.emit()
			else:
				SoundManager.play_locked()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color("#0A1128"))
		draw_rect(r, Color("#D4AF37"), false, 3.0)

		# 배경 작은 별들 & 초승달
		var bg_pts: Array[Vector2] = [Vector2(54, 42), Vector2(96, 155), Vector2(360, 48), Vector2(406, 148), Vector2(124, 60)]
		for bp in bg_pts:
			draw_circle(bp, 2.0, Color("#94A3B8", 0.55))
		draw_circle(Vector2(396, 56), 18.0, Color("#FEF08A"))
		draw_circle(Vector2(404, 50), 15.0, Color("#0A1128"))

		# 이미 이어진 황금 별자리 선
		if connected_count >= 2:
			draw_line(STARS[0], STARS[1], Color("#FEF08A"), 3.5)
		if connected_count >= 3:
			draw_line(STARS[1], STARS[2], Color("#FEF08A"), 3.5)
		if connected_count >= 4:
			draw_line(STARS[0], STARS[3], Color("#FEF08A"), 3.5)
		if connected_count >= 5:
			draw_line(STARS[3], STARS[4], Color("#FEF08A"), 3.5)

		var font := ThemeDB.fallback_font
		for i in range(STARS.size()):
			var p: Vector2 = STARS[i]
			var is_done: bool = i < connected_count
			var is_next: bool = (i == connected_count)
			var col := Color("#4ADE80") if is_done else (Color("#FEF08A") if is_next else Color("#64748B"))
			if is_next:
				draw_circle(p, 16.0, Color("#FEF08A", 0.25))
			draw_circle(p, 8.0, col)
			draw_string(font, p + Vector2(12, 5), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, col)


class ConstellationPuzzle extends VBoxContainer:
	var on_done: Callable
	var canvas: ConstellationCanvas
	var status_lbl: Label

	func _ready() -> void:
		add_theme_constant_override("separation", 10)

		var desc := Label.new()
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.add_theme_font_size_override("font_size", 19)
		desc.text = "밤하늘에서 반짝이는 5개의 별을 [1 → 2 → 3 → 4 → 5] 순서대로 이어 별자리 숫자를 확인하세요!"
		add_child(desc)

		canvas = ConstellationCanvas.new()
		canvas.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		if GameState.has_flag("ch1_constellation_done"):
			canvas.connected_count = 5
		canvas.star_step_done.connect(_on_step)
		canvas.puzzle_completed.connect(_complete)
		add_child(canvas)

		status_lbl = Label.new()
		status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		status_lbl.add_theme_font_size_override("font_size", 20)
		status_lbl.add_theme_color_override("font_color", Color("#FDE68A"))
		_update_status(canvas.connected_count)
		add_child(status_lbl)

	func _on_step(cnt: int) -> void:
		_update_status(cnt)

	func _update_status(cnt: int) -> void:
		if cnt >= 5 or GameState.has_flag("ch1_constellation_done"):
			status_lbl.add_theme_color_override("font_color", Color("#4ADE80"))
			status_lbl.text = "✦ 별자리가 숫자 '4'로 빛납니다! 창틀 틈에서 [부러진 별빛 만년필]을 찾았습니다!"
		else:
			status_lbl.text = "이어진 별: %d / 5  (빛나는 %d번 별을 눌러주세요)" % [cnt, cnt + 1]

	func _complete() -> void:
		GameState.set_flag("ch1_constellation_done", true)
		GameState.add_clue("5호차 창문: 밤하늘 별자리가 가리키는 첫 번째 숫자 [ 4 ]")
		GameState.add_secret_relic("relic_1")
		_update_status(5)
		GameState.say("티크", "와! 별들이 숫자 '4' 모양으로 이어지더니 창틀 틈이 열렸어! 비밀 기억 조각 [부러진 별빛 만년필]을 찾았어!")
		if on_done.is_valid():
			on_done.call()

	func debug_solve() -> void:
		canvas.connected_count = 5
		canvas.queue_redraw()
		GameState.say("DEBUG (정답)", "별자리 1→5 연결 완료: 첫째 숫자 '4' & 비밀 조각 #1 획득!")
		_complete()


# ==============================================================================
# 5호차 추가 퍼즐 2: 원목 테이블 회중시계 04:04 동기화 + 뒷면 각인 해금
# ==============================================================================
class WatchDialCanvas extends Control:
	var hour_val: int = 3
	var min_val: int = 2

	func _ready() -> void:
		custom_minimum_size = Vector2(146, 146)

	func _draw() -> void:
		var c := size * 0.5
		draw_circle(c, 58.0, Color("#D4AF37"))
		draw_circle(c, 50.0, Color("#FEF9E7"))
		draw_circle(c, 50.0, Color("#78350F"), false, 2.5)
		for i in range(12):
			var a := -PI * 0.5 + float(i) * TAU / 12.0
			draw_line(c + Vector2(cos(a), sin(a)) * 41.0, c + Vector2(cos(a), sin(a)) * 47.0, Color("#451A03"), 2.0)
		var ha := -PI * 0.5 + float(hour_val % 12) * TAU / 12.0
		var ma := -PI * 0.5 + float(min_val % 60) * TAU / 60.0
		draw_line(c, c + Vector2(cos(ha), sin(ha)) * 27.0, Color("#1E293B"), 4.5)
		draw_line(c, c + Vector2(cos(ma), sin(ma)) * 40.0, Color("#991B1B"), 3.2)
		draw_circle(c, 4.5, Color("#B45309"))


class PocketWatchPuzzle extends VBoxContainer:
	var on_done: Callable
	var hour_val: int = 3
	var min_val: int = 2
	var watch_canvas: WatchDialCanvas
	var time_lbl: Label
	var engraving_lbl: Label

	func _ready() -> void:
		add_theme_constant_override("separation", 10)
		if GameState.has_flag("ch1_watch_aligned"):
			hour_val = 4
			min_val = 4

		var top_row := HBoxContainer.new()
		top_row.alignment = BoxContainer.ALIGNMENT_CENTER
		top_row.add_theme_constant_override("separation", 18)
		add_child(top_row)

		watch_canvas = WatchDialCanvas.new()
		top_row.add_child(watch_canvas)

		var ctrl_col := VBoxContainer.new()
		ctrl_col.alignment = BoxContainer.ALIGNMENT_CENTER
		ctrl_col.add_theme_constant_override("separation", 8)
		top_row.add_child(ctrl_col)

		time_lbl = Label.new()
		time_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		time_lbl.add_theme_font_size_override("font_size", 26)
		time_lbl.add_theme_color_override("font_color", Color("#FDE68A"))
		ctrl_col.add_child(time_lbl)

		var btn_row := HBoxContainer.new()
		btn_row.add_theme_constant_override("separation", 8)
		ctrl_col.add_child(btn_row)

		var h_btn := Button.new()
		h_btn.text = "시 +1"
		h_btn.custom_minimum_size = Vector2(92, 44)
		h_btn.pressed.connect(_step_hour)
		btn_row.add_child(h_btn)

		var m_btn := Button.new()
		m_btn.text = "분 +1"
		m_btn.custom_minimum_size = Vector2(92, 44)
		m_btn.pressed.connect(_step_min)
		btn_row.add_child(m_btn)

		engraving_lbl = Label.new()
		engraving_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		engraving_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		engraving_lbl.add_theme_font_size_override("font_size", 18)
		engraving_lbl.add_theme_color_override("font_color", Color("#CBD5E1"))
		add_child(engraving_lbl)

		var note_panel := PanelContainer.new()
		var nstyle := StyleBoxFlat.new()
		nstyle.bg_color = Color("#FDF6E3")
		nstyle.border_color = Color("#C2B59B")
		nstyle.set_border_width_all(2)
		nstyle.set_corner_radius_all(8)
		nstyle.set_content_margin_all(12)
		note_panel.add_theme_stylebox_override("panel", nstyle)
		add_child(note_panel)

		var note_lbl := Label.new()
		note_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note_lbl.add_theme_font_size_override("font_size", 18)
		note_lbl.add_theme_color_override("font_color", Color("#3B2322"))
		note_lbl.text = "[ 낡은 여행일지의 메모 ]\n\"가방 자물쇠의 첫째는 창밖의 별, 둘째는 거울 속 보름달, 셋째는 열차가 멈춘 새벽 시각(04:04)의 숫자.\""
		note_panel.add_child(note_lbl)

		_refresh()

	func _step_hour() -> void:
		if GameState.has_flag("ch1_watch_aligned"):
			return
		SoundManager.play_click()
		hour_val = (hour_val + 1) % 12
		_check_sync()

	func _step_min() -> void:
		if GameState.has_flag("ch1_watch_aligned"):
			return
		SoundManager.play_click()
		min_val = (min_val + 1) % 12
		_check_sync()

	func _check_sync() -> void:
		_refresh()
		if hour_val == 4 and min_val == 4:
			_complete()

	func _complete() -> void:
		GameState.set_flag("ch1_watch_aligned", true)
		GameState.add_clue("회중시계 [04:04] 뒷면 각인: 'To N. — from E. (우리의 새벽)'")
		_refresh()
		GameState.say("나레이션", "시계 바늘을 04:04에 맞추자 딸깍— 뒷면 뚜껑이 열리며 [To N. — from E.]라는 각인이 드러났다!")

	func debug_solve() -> void:
		hour_val = 4
		min_val = 4
		_complete()
		if on_done.is_valid():
			on_done.call()

	func _refresh() -> void:
		watch_canvas.hour_val = hour_val
		watch_canvas.min_val = min_val
		watch_canvas.queue_redraw()
		time_lbl.text = "%02d : %02d" % [hour_val, min_val]
		if GameState.has_flag("ch1_watch_aligned"):
			engraving_lbl.add_theme_color_override("font_color", Color("#4ADE80"))
			engraving_lbl.text = "✨ 뒷면 각인 해금: \"To N. — from E. (우리가 멈춘 04:04의 기억)\""
		else:
			engraving_lbl.text = "어긋난 시계 바늘을 열차가 멈춘 시각 [ 04 : 04 ]에 맞추면 뒷면이 열릴 것 같다."


# ==============================================================================
# 5호차 추리 검증: 검표기 작동 후 5호차 요약 추리 & 첫 번째 마음의 선택
# ==============================================================================
class Ch1DeductionView extends VBoxContainer:
	var on_done: Callable
	var step: int = 0
	var q_lbl: Label
	var opt_box: VBoxContainer

	func _ready() -> void:
		add_theme_constant_override("separation", 12)

		var card := PanelContainer.new()
		var cs := StyleBoxFlat.new()
		cs.bg_color = Color("#FDF6E3")
		cs.border_color = Color("#D4AF37")
		cs.set_border_width_all(3)
		cs.set_corner_radius_all(10)
		cs.set_content_margin_all(18)
		card.add_theme_stylebox_override("panel", cs)
		add_child(card)

		q_lbl = Label.new()
		q_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		q_lbl.add_theme_font_size_override("font_size", 20)
		q_lbl.add_theme_color_override("font_color", Color("#291811"))
		card.add_child(q_lbl)

		opt_box = VBoxContainer.new()
		opt_box.add_theme_constant_override("separation", 10)
		add_child(opt_box)

		_show_step()

	func _clear_opts() -> void:
		for c in opt_box.get_children():
			c.queue_free()

	func _show_step() -> void:
		_clear_opts()
		if step == 0:
			q_lbl.text = "[ 5호차 검표 확인 1 / 3 ]\n여행일지가 말한 '두 번째 숫자 0'인 보름달이 숨어 있던 곳은 어디였나요?"
			_add_opt("황동 프레임 거울", true)
			_add_opt("아치형 밤하늘 창문", false)
			_add_opt("오버사이즈 남색 코트", false)
		elif step == 1:
			q_lbl.text = "[ 5호차 검표 확인 2 / 3 ]\n승차권의 왼쪽 조각과 함께 깨어나 우리의 길잡이가 되어준 존재는 누구인가요?"
			_add_opt("안경 쓴 부엉이 차장", false)
			_add_opt("황동 태엽 참새 '티크'", true)
			_add_opt("고양이 요리사", false)
		else:
			q_lbl.text = "[ 5호차 마지막 질문 — 마음의 선택 ]\n회중시계에 적힌 누군가의 이니셜 'E'를 마주한 지금, 어떤 마음으로 다음 객차에 오를까요?"
			_add_choice_btn("💛 이니셜 'E'의 기억을 소중히 품고 알아보자 (공감 +1)", "empathy")
			_add_choice_btn("🫧 아직 낯설고 두렵다... 당장은 모른 척 접어두자 (망각 +1)", "oblivion")

	func _add_opt(label_txt: String, is_correct: bool) -> void:
		var btn := Button.new()
		btn.text = label_txt
		btn.custom_minimum_size = Vector2(440, 46)
		btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		btn.pressed.connect(func():
			if is_correct:
				SoundManager.play_item()
				step += 1
				_show_step()
			else:
				SoundManager.play_locked()
				GameState.say("티크", "어라? 5호차 안에서 우리가 겪었던 단서를 다시 떠올려 보자!")
		)
		opt_box.add_child(btn)

	func _add_choice_btn(label_txt: String, kind: String) -> void:
		var btn := Button.new()
		btn.text = label_txt
		btn.custom_minimum_size = Vector2(490, 48)
		btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		btn.pressed.connect(func():
			GameState.record_choice(kind)
			_finish_deduction()
		)
		opt_box.add_child(btn)

	func _finish_deduction() -> void:
		GameState.remove_item("ticket_full")
		GameState.set_flag("ch1_deduction_done", true)
		GameState.set_flag("door_unlocked", true)
		GameState.say("티크", "찰칵—! 검표기가 승차권에 별 구멍을 뚫었어! 이제 5호차 출구 문으로 나가 4호차를 살펴보자!")
		if on_done.is_valid():
			on_done.call()

	func debug_solve() -> void:
		GameState.record_choice("empathy")
		_finish_deduction()
