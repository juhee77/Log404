extends Control

signal modal_closed

var panel: PanelContainer
var title_label: Label
var content_box: VBoxContainer
var close_button: Button

var dial_values: Array[int] = [0, 0, 0]
var dial_labels: Array[Label] = []
var tea_choices: Array[int] = [0, 0, 0]
var tea_buttons: Array[Button] = []
var current_mode: String = ""

const TEA_OPTIONS: Array[String] = ["선택 안 함", "🌹 로즈 티", "🫖 얼그레이", "🌼 카모마일"]


class ModalArtCanvas extends Control:
	var art_type: String = ""
	var is_wiped: bool = false

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		match art_type:
			"window":
				_draw_window_art(r)
			"clock":
				_draw_clock_art(r)
			"mirror":
				_draw_mirror_art(r)

	func _draw_window_art(r: Rect2) -> void:
		draw_polygon(
			PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
			PackedColorArray([Color("#060B1E"), Color("#060B1E"), Color("#1A2A58"), Color("#1A2A58")])
		)
		draw_rect(r, Color("#D4AF37"), false, 4.0)

		# 배경 작은 별들
		var bg_stars: Array[Vector2] = [
			Vector2(45, 32), Vector2(88, 72), Vector2(130, 28), Vector2(310, 44),
			Vector2(360, 128), Vector2(68, 148), Vector2(420, 152), Vector2(280, 162)
		]
		for p in bg_stars:
			draw_circle(p, 2.0, Color(1.0, 0.96, 0.82, 0.7))

		# 초승달
		var m := Vector2(395, 58)
		draw_circle(m, 34.0, Color(0.99, 0.9, 0.54, 0.14))
		draw_circle(m, 22.0, Color("#FEF08A"))
		draw_circle(m + Vector2(9, -5), 19.0, Color("#0C1636"))

		# 빛나는 '4' 모양 별자리
		var pts: Array[Vector2] = [
			Vector2(220, 32), Vector2(165, 118), Vector2(262, 118),
			Vector2(236, 52), Vector2(236, 168)
		]
		draw_line(pts[0], pts[1], Color("#FDE68A", 0.78), 2.5)
		draw_line(pts[1], pts[2], Color("#FDE68A", 0.78), 2.5)
		draw_line(pts[3], pts[4], Color("#FDE68A", 0.78), 2.5)
		for pt in pts:
			draw_circle(pt, 10.0, Color(0.99, 0.9, 0.54, 0.28))
			draw_circle(pt, 4.8, Color("#FFFBEB"))

	func _draw_clock_art(r: Rect2) -> void:
		var c := r.get_center()
		# 회중시계 고리 & 용두
		draw_arc(c + Vector2(0, -74), 14.0, 0.0, TAU, 24, Color("#D4AF37"), 4.0)
		draw_rect(Rect2(c.x - 10, c.y - 68, 20, 14), Color("#B8893A"))
		# 시계 외곽 황동 베젤
		draw_circle(c, 58.0, Color("#8C6226"))
		draw_circle(c, 54.0, Color("#E5C068"))
		draw_circle(c, 47.0, Color("#FFFBEB"))
		draw_arc(c, 47.0, 0.0, TAU, 48, Color("#B8893A"), 2.0)

		# 12시간 눈금
		for i in range(12):
			var a := float(i) / 12.0 * TAU - PI * 0.5
			var p1 := c + Vector2(cos(a), sin(a)) * 38.0
			var p2 := c + Vector2(cos(a), sin(a)) * 44.0
			draw_line(p1, p2, Color("#3B2322"), 2.5 if i % 3 == 0 else 1.5)

		# 04:04 시침(4시 방향) & 분침(4분 방향)
		var hour_a := (4.0 + 4.0 / 60.0) / 12.0 * TAU - PI * 0.5
		var min_a := (4.0 / 60.0) * TAU - PI * 0.5
		draw_line(c, c + Vector2(cos(hour_a), sin(hour_a)) * 24.0, Color("#1E293B"), 4.0)
		draw_line(c, c + Vector2(cos(min_a), sin(min_a)) * 34.0, Color("#334155"), 2.8)
		draw_circle(c, 4.5, Color("#B45309"))

	func _draw_mirror_art(r: Rect2) -> void:
		var m := r.grow(-8)
		draw_rect(r, Color("#A67C2E"))
		draw_rect(r.grow(-3), Color("#E5C068"))
		draw_rect(m, Color("#1E293B") if is_wiped else Color("#94A3B8"))

		if is_wiped:
			draw_colored_polygon(PackedVector2Array([
				m.position + Vector2(22, 0), m.position + Vector2(64, 0),
				m.position + Vector2(0, 92), m.position + Vector2(0, 50)
			]), Color(1, 1, 1, 0.09))
			draw_arc(m.get_center(), 52.0, 0.0, TAU, 44, Color(0.99, 0.9, 0.54, 0.25), 18.0)
			draw_arc(m.get_center(), 52.0, 0.0, TAU, 44, Color("#FEF08A"), 8.0)
		else:
			draw_circle(m.get_center() + Vector2(-42, -26), 54.0, Color(1, 1, 1, 0.26))
			draw_circle(m.get_center() + Vector2(36, 22), 60.0, Color(1, 1, 1, 0.24))
			draw_circle(m.get_center() + Vector2(-8, 44), 46.0, Color(1, 1, 1, 0.22))


func _ready() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_base_ui()


func _build_base_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	# 뒤에 줌인된 방 오브젝트가 은은하게 비쳐 보이도록 투명도 조절 + 바깥 탭으로 줌아웃
	dim.color = Color(0.04, 0.05, 0.10, 0.36)
	dim.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			close_modal()
	)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.offset_top = 54
	center.offset_bottom = -142
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(740, 505)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.11, 0.08, 0.14, 0.94)
	style.border_color = Color("#D4AF37")
	style.set_border_width_all(3)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 10)
	panel.add_child(root_vbox)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	root_vbox.add_child(header)

	title_label = Label.new()
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.add_theme_font_size_override("font_size", 24)
	title_label.add_theme_color_override("font_color", Color("#FDE68A"))
	header.add_child(title_label)

	var dbg_btn := Button.new()
	dbg_btn.text = "★ 정답"
	dbg_btn.tooltip_text = "디버그 정답 처리 (Ctrl+Shift+D)"
	dbg_btn.custom_minimum_size = Vector2(96, 38)
	dbg_btn.pressed.connect(func(): debug_solve_current())
	header.add_child(dbg_btn)

	close_button = Button.new()
	close_button.text = "◀ 줌아웃"
	close_button.custom_minimum_size = Vector2(110, 38)
	close_button.pressed.connect(close_modal)
	header.add_child(close_button)

	root_vbox.add_child(HSeparator.new())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_vbox.add_child(scroll)

	content_box = VBoxContainer.new()
	content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_box.add_theme_constant_override("separation", 12)
	scroll.add_child(content_box)


func _clear_content() -> void:
	for child in content_box.get_children():
		child.queue_free()
	dial_labels.clear()
	tea_buttons.clear()


func close_modal() -> void:
	visible = false
	current_mode = ""
	modal_closed.emit()


func debug_solve_current() -> bool:
	if not visible:
		return false
	for child in content_box.get_children():
		if child.has_method("debug_solve"):
			child.call("debug_solve")
			return true
	match current_mode:
		"ch1_prologue":
			GameState.set_flag("ch1_prologue_seen", true)
			close_modal()
			return true
		"mirror":
			GameState.set_flag("mirror_wiped", true)
			GameState.say("DEBUG (정답)", "거울 김 서림 닦기 완료 → 보름달 숫자 '0' 확인!")
			open_mirror_view()
			return true
		"suitcase":
			dial_values = [4, 0, 4]
			GameState.say("DEBUG (정답)", "여행가방 자물쇠 정답: [ 4 - 0 - 4 ] → 즉시 해제!")
			_try_unlock_suitcase()
			return true
	return false


func open_ch1_prologue_view() -> void:
	current_mode = "ch1_prologue"
	_clear_content()
	title_label.text = "✦ 프롤로그 — 04:04 별빛 야간열차 ✦"

	var page_box := PanelContainer.new()
	var pstyle := StyleBoxFlat.new()
	pstyle.bg_color = Color("#FDF6E3")
	pstyle.border_color = Color("#D4AF37")
	pstyle.set_border_width_all(3)
	pstyle.set_corner_radius_all(10)
	pstyle.set_content_margin_all(22)
	page_box.add_theme_stylebox_override("panel", pstyle)
	content_box.add_child(page_box)

	var p_vbox := VBoxContainer.new()
	p_vbox.add_theme_constant_override("separation", 12)
	page_box.add_child(p_vbox)

	var sub_lbl := Label.new()
	sub_lbl.add_theme_font_size_override("font_size", 22)
	sub_lbl.add_theme_color_override("font_color", Color("#7C2D12"))
	sub_lbl.text = "Page 1 / 2 · 잠든 객실의 고동"
	p_vbox.add_child(sub_lbl)

	var story_lbl := Label.new()
	story_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story_lbl.add_theme_font_size_override("font_size", 20)
	story_lbl.add_theme_color_override("font_color", Color("#3B2322"))
	story_lbl.text = "달그락거리는 바퀴 소리 너머, 밤하늘의 은하수가 창문을 적신다.\n손에 쥔 낡은 황동 회중시계는 새벽 [ 04 : 04 ]에서 멈춰 있다.\n이름도, 어디로 가고 있었는지도 떠오르지 않는 채 나는 5호차 침대칸에서 눈을 떴다."
	p_vbox.add_child(story_lbl)

	var act_btn := Button.new()
	act_btn.text = "다음 ▶"
	act_btn.custom_minimum_size = Vector2(260, 50)
	act_btn.add_theme_font_size_override("font_size", 20)
	act_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var step := [1]
	act_btn.pressed.connect(func():
		SoundManager.play_click()
		if step[0] == 1:
			step[0] = 2
			sub_lbl.text = "Page 2 / 2 · 잃어버린 기억을 찾아서"
			story_lbl.text = "이 열차는 1호차 기관실까지 다섯 개의 객차로 이어져 있다.\n주변을 천천히 살펴 단서를 모으고, 내가 누구인지 기억의 조각을 되찾아야 한다.\n\n왼쪽에 걸린 낡은 코트 주머니가 은은하게 반짝이고 있다..."
			act_btn.text = "눈을 뜨고 일어나기 ▶"
		else:
			GameState.set_flag("ch1_prologue_seen", true)
			close_modal()
	)
	content_box.add_child(act_btn)

	visible = true


func open_window_view() -> void:
	current_mode = "window"
	_clear_content()
	title_label.text = "창밖의 별바다 — 별자리 잇기"

	var game := Ch1Expansion.ConstellationPuzzle.new()
	content_box.add_child(game)
	visible = true


func open_table_view() -> void:
	current_mode = "table"
	_clear_content()
	title_label.text = "원목 테이블 — 회중시계 04:04 동기화"

	var game := Ch1Expansion.PocketWatchPuzzle.new()
	content_box.add_child(game)
	visible = true


func open_ch1_deduction_view() -> void:
	current_mode = "ch1_deduction"
	_clear_content()
	title_label.text = "5호차 검표기 — 첫 번째 추리 확인"

	var view := Ch1Expansion.Ch1DeductionView.new()
	view.on_done = close_modal
	content_box.add_child(view)
	visible = true


func open_mirror_view() -> void:
	current_mode = "mirror"
	_clear_content()
	title_label.text = "황동 프레임 거울"

	var wiped := GameState.has_flag("mirror_wiped")
	var canvas := ModalArtCanvas.new()
	canvas.art_type = "mirror"
	canvas.is_wiped = wiped
	canvas.custom_minimum_size = Vector2(260, 190)
	canvas.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content_box.add_child(canvas)

	var desc := Label.new()
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 24)
	if wiped:
		desc.text = "김 서림을 닦아내자 둥근 보름달 모양의 숫자 '0'이 선명하게 떠올랐다."
		content_box.add_child(desc)
	else:
		desc.text = "밤공기 때문인지 거울 표면에 뽀얗게 김이 서려 있다."
		content_box.add_child(desc)
		var wipe_btn := Button.new()
		wipe_btn.text = "소매로 거울 닦기"
		wipe_btn.custom_minimum_size = Vector2(260, 50)
		wipe_btn.add_theme_font_size_override("font_size", 20)
		wipe_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		wipe_btn.pressed.connect(func():
			GameState.set_flag("mirror_wiped", true)
			GameState.add_clue("5호차 거울: 김 서림을 닦자 나타난 두 번째 숫자 [ 0 ]")
			GameState.say("티크", "와, 거울에 보름달처럼 동그란 '0'이 숨어 있었어!")
			open_mirror_view()
		)
		content_box.add_child(wipe_btn)

	visible = true


func open_suitcase_view() -> void:
	current_mode = "suitcase"
	_clear_content()
	title_label.text = "침대 밑 가죽 여행가방"

	if GameState.has_flag("suitcase_opened"):
		var opened_lbl := Label.new()
		opened_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		opened_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		opened_lbl.add_theme_font_size_override("font_size", 24)
		opened_lbl.text = "자물쇠(4-0-4)가 풀려 있다.\n가방 안의 물건은 이미 모두 챙겼다."
		content_box.add_child(opened_lbl)
		visible = true
		return

	var info := Label.new()
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_font_size_override("font_size", 24)
	info.text = "가죽 벨트 사이로 3자리 황동 다이얼 자물쇠가 단단히 잠겨 있다."
	content_box.add_child(info)

	var lock_plate := PanelContainer.new()
	lock_plate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var lstyle := StyleBoxFlat.new()
	lstyle.bg_color = Color("#462314")
	lstyle.border_color = Color("#D4AF37")
	lstyle.set_border_width_all(3)
	lstyle.set_corner_radius_all(12)
	lstyle.set_content_margin_all(20)
	lock_plate.add_theme_stylebox_override("panel", lstyle)
	content_box.add_child(lock_plate)

	var dial_row := HBoxContainer.new()
	dial_row.alignment = BoxContainer.ALIGNMENT_CENTER
	dial_row.add_theme_constant_override("separation", 24)
	lock_plate.add_child(dial_row)

	for idx in range(3):
		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", 8)
		dial_row.add_child(col)

		var up_btn := Button.new()
		up_btn.text = "▲"
		up_btn.custom_minimum_size = Vector2(84, 44)
		up_btn.add_theme_font_size_override("font_size", 20)
		up_btn.pressed.connect(_change_dial.bind(idx, 1))
		col.add_child(up_btn)

		var num_frame := PanelContainer.new()
		var nf := StyleBoxFlat.new()
		nf.bg_color = Color("#18120E")
		nf.border_color = Color("#E5C068")
		nf.set_border_width_all(2)
		nf.set_corner_radius_all(6)
		nf.set_content_margin_all(6)
		num_frame.add_theme_stylebox_override("panel", nf)
		col.add_child(num_frame)

		var num_lbl := Label.new()
		num_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		num_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		num_lbl.custom_minimum_size = Vector2(64, 52)
		num_lbl.add_theme_font_size_override("font_size", 42)
		num_lbl.add_theme_color_override("font_color", Color("#FDE68A"))
		num_lbl.text = str(dial_values[idx])
		num_frame.add_child(num_lbl)
		dial_labels.append(num_lbl)

		var down_btn := Button.new()
		down_btn.text = "▼"
		down_btn.custom_minimum_size = Vector2(84, 44)
		down_btn.add_theme_font_size_override("font_size", 20)
		down_btn.pressed.connect(_change_dial.bind(idx, -1))
		col.add_child(down_btn)

	var unlock_btn := Button.new()
	unlock_btn.text = "자물쇠 열어보기"
	unlock_btn.custom_minimum_size = Vector2(240, 48)
	unlock_btn.add_theme_font_size_override("font_size", 20)
	unlock_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	unlock_btn.pressed.connect(_try_unlock_suitcase)
	content_box.add_child(unlock_btn)

	visible = true


func _change_dial(index: int, delta: int) -> void:
	SoundManager.play_click()
	var next_dials: Array[int] = dial_values.duplicate()
	next_dials[index] = (next_dials[index] + delta + 10) % 10
	dial_values = next_dials
	if index < dial_labels.size():
		dial_labels[index].text = str(dial_values[index])


func _try_unlock_suitcase() -> void:
	if dial_values == [4, 0, 4]:
		GameState.set_flag("suitcase_opened", true)
		GameState.add_item("ticket_right")
		GameState.add_item("brass_key")
		GameState.add_clue("5호차 가방(4-0-4): 황동 태엽 열쇠 & 승차권 오른쪽 조각 획득")
		GameState.say("티크", "찰칵! 열렸어! 안에서 [찢어진 승차권 (우)]이랑 [황동 태엽 열쇠]를 찾았어!")
		close_modal()
	else:
		GameState.say("티크", "음, 숫자가 맞지 않는 것 같아. 테이블 위 여행일지의 힌트를 다시 확인해 볼까?")


func open_chapter_clear_view() -> void:
	current_mode = "clear"
	_clear_content()
	title_label.text = "Chapter 1 Clear — 5호차 탈출!"

	var story := Label.new()
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	story.add_theme_font_size_override("font_size", 24)
	story.text = "황동 문이 부드럽게 열리며 따뜻한 홍차 향기가 흘러들어온다.\n\n스피커 너머로 부엉이 차장의 목소리가 울린다.\n\"404번 승객님, 첫 번째 문을 통과하셨군요.\n다음 칸은 '끝없는 티타임의 4호차 식당칸'입니다.\""
	content_box.add_child(story)

	var next_btn := Button.new()
	next_btn.text = "4호차 (에피소드 2)로 이동하기 ▶"
	next_btn.custom_minimum_size = Vector2(320, 52)
	next_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	next_btn.pressed.connect(func():
		close_modal()
		GameState.start_chapter(2)
	)
	content_box.add_child(next_btn)

	visible = true


# ==============================================================================
# Chapter 2 (4호차 — 끝없는 티타임의 식당칸) 모달 & 4종 미니게임
# ==============================================================================
func open_menu_view() -> void:
	current_mode = "menu"
	_clear_content()
	title_label.text = "벽면 주문서 게시판 (논리 추리 단서)"

	var note_panel := PanelContainer.new()
	var nstyle := StyleBoxFlat.new()
	nstyle.bg_color = Color("#FDF6E3")
	nstyle.border_color = Color("#C2B59B")
	nstyle.set_border_width_all(2)
	nstyle.set_corner_radius_all(8)
	nstyle.set_content_margin_all(18)
	note_panel.add_theme_stylebox_override("panel", nstyle)
	content_box.add_child(note_panel)

	var note_lbl := Label.new()
	note_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note_lbl.add_theme_font_size_override("font_size", 19)
	note_lbl.add_theme_color_override("font_color", Color("#3B2322"))
	note_lbl.text = "[ 오늘의 티타임 예약 주문서 ]\n\n세 자리(A: 창가 · B: 중앙 · C: 시계 옆)에 각기 다른 홍차와 디저트를 올릴 것.\n\n  1. 🌹 로즈 티는 시계 옆(C)도, 중앙(B)도 아니다.\n  2. 🫖 얼그레이는 창가(A)도, 시계 옆(C)도 아니다.\n  3. 🥐 스콘은 반드시 얼그레이와 함께 나간다.\n  4. 🥧 타르트는 창가(A) 자리에 놓지 않는다.\n  5. 🍬 마카롱은 남은 자리에 예쁘게 올린다."
	note_panel.add_child(note_lbl)

	var hint := Label.new()
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 19)
	hint.add_theme_color_override("font_color", Color("#CBD5E1"))
	hint.text = "먼저 [황동 티 바]에서 4oz 홍차를 우려낸 뒤, [티테이블 A·B·C]에 세팅하자."
	content_box.add_child(hint)

	visible = true


func open_water_jug_view() -> void:
	current_mode = "water_jug"
	_clear_content()
	title_label.text = "황동 티 바 — 4oz 홍차 계량 퍼즐"

	if GameState.has_flag("ch2_tea_brewed"):
		var done := Label.new()
		done.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		done.add_theme_font_size_override("font_size", 24)
		done.text = "이미 완벽한 4oz 황금 비율로 홍차를 우려냈다!"
		content_box.add_child(done)
		visible = true
		return

	var game := Ch2Puzzles.WaterJugPuzzle.new()
	game.on_done = close_modal
	content_box.add_child(game)
	visible = true


func open_tea_puzzle_view() -> void:
	current_mode = "tea_puzzle"
	_clear_content()
	title_label.text = "티테이블 A · B · C — 홍차 & 디저트 추리"

	if GameState.has_flag("ch2_tea_solved"):
		var done_lbl := Label.new()
		done_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		done_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		done_lbl.add_theme_font_size_override("font_size", 24)
		done_lbl.text = "세 테이블에 홍차와 디저트가 완벽하게 서빙되어 있다.\n(A: 로즈+마카롱 · B: 얼그레이+스콘 · C: 카모마일+타르트)"
		content_box.add_child(done_lbl)
		visible = true
		return

	var game := Ch2Puzzles.TeaLogicPuzzle.new()
	game.on_done = close_modal
	content_box.add_child(game)
	visible = true


func open_pipe_puzzle_view() -> void:
	current_mode = "pipe_puzzle"
	_clear_content()
	title_label.text = "주방 덤웨이터 — 3×3 황동 파이프 수리"

	var game := Ch2Puzzles.PipePuzzle.new()
	game.on_done = close_modal
	content_box.add_child(game)
	visible = true


func open_candle_puzzle_view() -> void:
	current_mode = "candle_puzzle"
	_clear_content()
	title_label.text = "생일 케이크 — 5개 별빛 촛불 점화"

	var game := Ch2Puzzles.CandleLightsPuzzle.new()
	game.on_done = open_ch2_deduction_view
	content_box.add_child(game)
	visible = true


func open_silver_scale_view() -> void:
	current_mode = "silver_scale"
	_clear_content()
	title_label.text = "은기 수납장 — 5개 은찻잔 양팔 저울 추리"

	if GameState.has_flag("ch2_scale_solved"):
		var done := Label.new()
		done.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		done.add_theme_font_size_override("font_size", 22)
		done.text = "4번 은찻잔에서 비밀 기억 조각 [금이 간 생일 초대장]을 이미 찾았습니다."
		content_box.add_child(done)
		visible = true
		return

	var game := ExpansionPuzzles.SilverwareScalePuzzle.new()
	game.on_done = close_modal
	content_box.add_child(game)
	visible = true


func open_ch2_deduction_view() -> void:
	current_mode = "ch2_deduction"
	_clear_content()
	title_label.text = "4호차 진실 확인 — 생일 케이크의 기억"

	var view := ExpansionPuzzles.Ch2DeductionView.new()
	view.on_done = close_modal
	content_box.add_child(view)
	visible = true


func open_ch2_clear_view() -> void:
	current_mode = "ch2_clear"
	_clear_content()
	title_label.text = "Chapter 2 Clear — 4호차 통과!"

	var story := Label.new()
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	story.add_theme_font_size_override("font_size", 24)
	story.text = "생일 케이크의 따뜻한 촛불 너머로,\n오래전 누군가와 함께 웃으며 박수 치던 기억이 스쳐 지나갔다.\n\n4호차의 문이 열리고, 푸른 별빛과 꽃향기가 감도는\n'3호차 — 별이 자라는 온실·화실칸'이 모습을 드러낸다."
	content_box.add_child(story)

	var next_btn := Button.new()
	next_btn.text = "3호차 (에피소드 3)로 이동하기 ▶"
	next_btn.custom_minimum_size = Vector2(320, 52)
	next_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	next_btn.pressed.connect(func():
		close_modal()
		GameState.start_chapter(3)
	)
	content_box.add_child(next_btn)

	visible = true


# ==============================================================================
# Chapter 3 (3호차 — 별이 자라는 온실·화실칸) 모달 & 4종 미니게임
# ==============================================================================
func open_color_mix_view() -> void:
	current_mode = "color_mix"
	_clear_content()
	title_label.text = "물감 팔레트 — 별빛 조색 퍼즐"

	if GameState.has_flag("ch3_paint_mixed"):
		var done := Label.new()
		done.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		done.add_theme_font_size_override("font_size", 24)
		done.text = "세 가지 별빛 물감(주황·보라·청록)은 이미 모두 완성했다!"
		content_box.add_child(done)
		visible = true
		return

	var game := Ch3Puzzles.ColorMixPuzzle.new()
	game.on_done = close_modal
	content_box.add_child(game)
	visible = true


func open_melody_view() -> void:
	current_mode = "melody"
	_clear_content()
	title_label.text = "황동 축음기 — 왈츠 멜로디 기억 퍼즐"

	if GameState.has_flag("ch3_melody_solved"):
		var done := Label.new()
		done.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		done.add_theme_font_size_override("font_size", 24)
		done.text = "축음기에서 부드러운 별빛 왈츠가 흘러나오고 있다."
		content_box.add_child(done)
		visible = true
		return

	var game := Ch3Puzzles.MelodyMemoryPuzzle.new()
	game.on_done = close_modal
	content_box.add_child(game)
	visible = true


func open_mirror_diff_view() -> void:
	current_mode = "mirror_diff"
	_clear_content()
	title_label.text = "별빛 반사 거울 — 거울 속 다른 그림 찾기"

	var game := Ch3Puzzles.MirrorDiffPuzzle.new()
	game.on_done = close_modal
	content_box.add_child(game)
	visible = true


func open_portrait_swap_view() -> void:
	current_mode = "portrait_swap"
	_clear_content()
	title_label.text = "루나의 이젤 — 3×3 초상화 조각 맞추기"

	var game := Ch3Puzzles.PortraitSwapPuzzle.new()
	game.on_done = open_ch3_deduction_view
	content_box.add_child(game)
	visible = true


func open_flower_logic_view() -> void:
	current_mode = "flower_logic"
	_clear_content()
	title_label.text = "온실 화단 — 3×3 별꽃 배열 퍼즐"

	var game := ExpansionPuzzles.StarFlowerLogicPuzzle.new()
	content_box.add_child(game)
	visible = true


func open_ch3_deduction_view() -> void:
	current_mode = "ch3_deduction"
	_clear_content()
	title_label.text = "3호차 진실 확인 — 잊혀진 얼굴과 온실"

	var view := ExpansionPuzzles.Ch3DeductionView.new()
	view.on_done = close_modal
	content_box.add_child(view)
	visible = true


func open_ch3_clear_view() -> void:
	current_mode = "ch3_clear"
	_clear_content()
	title_label.text = "Chapter 3 Clear — 3호차 통과!"

	var story := Label.new()
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	story.add_theme_font_size_override("font_size", 24)
	story.text = "초상화 속 환하게 웃는 아이는 바로 어린 시절의 나 자신이었다.\n\n루나가 손을 흔들며 배웅하는 뒤로 3호차 문이 열리고,\n수천 통의 편지와 기억의 유리병이 쌓인\n'2호차 — 부치지 못한 편지의 보관칸'이 모습을 드러낸다."
	content_box.add_child(story)

	var next_btn := Button.new()
	next_btn.text = "2호차 (에피소드 4)로 이동하기 ▶"
	next_btn.custom_minimum_size = Vector2(320, 52)
	next_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	next_btn.pressed.connect(func():
		close_modal()
		GameState.start_chapter(4)
	)
	content_box.add_child(next_btn)

	visible = true


# ==============================================================================
# Chapter 4 (2호차 — 부치지 못한 편지의 보관칸) 모달 & 진실 스토리 컷신
# ==============================================================================
func open_mail_sort_view() -> void:
	current_mode = "mail_sort"
	_clear_content()
	title_label.text = "우편 분류 선반 — 4개 객차 편지 분류"

	if GameState.has_flag("ch4_mail_sorted"):
		var done := Label.new()
		done.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		done.add_theme_font_size_override("font_size", 24)
		done.text = "4통의 분실 편지가 모두 제자리에 정갈하게 분류되어 있다."
		content_box.add_child(done)
		visible = true
		return

	var game := Ch4Puzzles.MailSortPuzzle.new()
	game.on_done = close_modal
	content_box.add_child(game)
	visible = true


func open_morse_view() -> void:
	current_mode = "morse"
	_clear_content()
	title_label.text = "황동 전신기 — 모스 부호 해독"

	if GameState.has_flag("ch4_morse_solved"):
		var done := Label.new()
		done.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		done.add_theme_font_size_override("font_size", 24)
		done.text = "전신기가 조용히 'NOAH'라는 이름을 되풀이하며 빛나고 있다."
		content_box.add_child(done)
		visible = true
		return

	var game := Ch4Puzzles.MorseDecodePuzzle.new()
	game.on_done = close_modal
	content_box.add_child(game)
	visible = true


func open_jar_match_view() -> void:
	current_mode = "jar_match"
	_clear_content()
	title_label.text = "기억의 유리병 진열장 — 8개 유리병 짝 맞추기"

	var game := Ch4Puzzles.MemoryJarMatchPuzzle.new()
	game.on_done = close_modal
	content_box.add_child(game)
	visible = true


func open_truth_cutscene_view() -> void:
	current_mode = "truth_cutscene"
	_clear_content()
	title_label.text = "부치지 못한 편지와 야간열차의 진실"

	var cut := Ch4Puzzles.TruthStoryCutscene.new()
	cut.on_done = open_conductor_interrogation_view
	content_box.add_child(cut)
	visible = true


func open_archive_safe_view() -> void:
	current_mode = "archive_safe"
	_clear_content()
	title_label.text = "황동 소인 금고 — 연대기 4자리 암호"

	if GameState.has_flag("ch4_safe_solved"):
		var done := Label.new()
		done.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		done.add_theme_font_size_override("font_size", 22)
		done.text = "금고 [1204]는 이미 열려 있으며 [에리의 마지막 엽서]를 회수했습니다."
		content_box.add_child(done)
		visible = true
		return

	var game := Ch4Expansion.ArchiveSafePuzzle.new()
	game.on_done = close_modal
	content_box.add_child(game)
	visible = true


func open_conductor_interrogation_view() -> void:
	current_mode = "ch4_interrogation"
	_clear_content()
	title_label.text = "부엉이 차장 — 2호차 최종 진실 심문"

	var view := Ch4Expansion.ConductorInterrogationView.new()
	view.on_done = close_modal
	content_box.add_child(view)
	visible = true


func open_ch4_clear_view() -> void:
	current_mode = "ch4_clear"
	_clear_content()
	title_label.text = "Chapter 4 Clear — 진실의 문 너머로"

	var story := Label.new()
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	story.add_theme_font_size_override("font_size", 24)
	story.text = "내 이름 '노아', 부치지 못한 편지, 그리고 오르골 속 황동 새 티크까지—\n모든 기억의 조각이 하나로 이어졌다.\n\n황동 톱니 문이 열리고, 드디어 마지막 칸\n'1호차 — 별빛 오르골 기관실 (최종장)'이 눈앞에 펼쳐진다!"
	content_box.add_child(story)

	var next_btn := Button.new()
	next_btn.text = "1호차 (최종장 Ch.5)로 이동하기 ▶"
	next_btn.custom_minimum_size = Vector2(290, 48)
	next_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	next_btn.pressed.connect(func():
		close_modal()
		GameState.start_chapter(5)
	)
	content_box.add_child(next_btn)

	visible = true


# ==============================================================================
# Chapter 5 (1호차 — 별빛 오르골 기관실: 최종장 & 멀티 엔딩 2종)
# ==============================================================================
func open_chronicle_view() -> void:
	current_mode = "chronicle"
	_clear_content()
	title_label.text = "기억의 제단 — 4개 객차 기억 연대기"

	if GameState.has_flag("ch5_relics_aligned"):
		var done := Label.new()
		done.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		done.add_theme_font_size_override("font_size", 24)
		done.text = "네 개의 기억 유물이 황금빛으로 조화롭게 빛나고 있다."
		content_box.add_child(done)
		visible = true
		return

	var game := Ch5Puzzles.MemoryChroniclePuzzle.new()
	game.on_done = close_modal
	content_box.add_child(game)
	visible = true


func open_gear_sync_view() -> void:
	current_mode = "gear_sync"
	_clear_content()
	title_label.text = "별빛 오르골 제어판 — 4연동 톱니바퀴 동기화"

	if GameState.has_flag("ch5_gears_synced"):
		var done := Label.new()
		done.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		done.add_theme_font_size_override("font_size", 24)
		done.text = "네 개의 황동 톱니바퀴가 완벽하게 맞물려 오르골 선율을 연주하고 있다."
		content_box.add_child(done)
		visible = true
		return

	var game := Ch5Puzzles.MusicBoxGearPuzzle.new()
	game.on_done = close_modal
	content_box.add_child(game)
	visible = true


func open_steam_valves_view() -> void:
	current_mode = "steam_valves"
	_clear_content()
	title_label.text = "황동 증기 밸브 — 기관실 압력 조율"

	var game := EndingsView.ConstellationValvePuzzle.new()
	game.on_done = close_modal
	content_box.add_child(game)
	visible = true


func open_final_truth_view() -> void:
	current_mode = "final_truth"
	_clear_content()
	title_label.text = "다섯 개의 비밀 조각 — 최종 진실 추리"

	var view := EndingsView.FinalTruthDeductionView.new()
	view.on_done = open_final_choice_view
	content_box.add_child(view)
	visible = true


func open_final_choice_view() -> void:
	current_mode = "final_choice"
	_clear_content()
	title_label.text = "새벽 04:04 — 마지막 선택 (멀티 엔딩 5종)"

	var view := EndingsView.FiveEndingChoiceView.new()
	view.on_done = close_modal
	view.on_open_casebook = open_casebook_view
	view.on_open_truth = open_final_truth_view
	content_box.add_child(view)
	visible = true


func open_casebook_view() -> void:
	current_mode = "casebook"
	_clear_content()
	title_label.text = "노아의 추리 수첩 & 비밀 기억 도감"

	var view := CasebookView.new()
	content_box.add_child(view)
	visible = true
