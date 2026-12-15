extends Control

@onready var room5: Node2D = $RoomLayer/Car5Room
@onready var room4: Node2D = $RoomLayer/Car4Room
@onready var room3: Node2D = $RoomLayer/Car3Room
@onready var room2: Node2D = $RoomLayer/Car2Room
@onready var room1: Node2D = $RoomLayer/Car1Room
@onready var modal: Control = $UILayer/PuzzleModal

var title_lbl: Label
var hover_label: Label
var tick_hint_btn: Button
var portrait_frame: PanelContainer
var portrait_rect: TextureRect
var speaker_label: Label
var dialogue_label: Label
var inventory_box: HBoxContainer
var item_desc_label: Label
var portraits: Dictionary = {}
var rotate_overlay: PanelContainer
var rotate_dismissed: bool = false
var title_screen: TitleScreen
var fade_rect: ColorRect
var type_tween: Tween
var bgm_btn: Button
var hud_nodes: Array[Control] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	ThemeBuilder.apply_storybook_theme(self)
	ThemeBuilder.apply_storybook_theme(modal)
	_build_hud()

	modal.modal_closed.connect(_on_modal_closed)

	room5.hotspot_clicked.connect(_on_hotspot_clicked)
	room5.hotspot_hovered.connect(_on_hotspot_hovered)
	room4.hotspot_clicked.connect(_on_hotspot_clicked)
	room4.hotspot_hovered.connect(_on_hotspot_hovered)
	room3.hotspot_clicked.connect(_on_hotspot_clicked)
	room3.hotspot_hovered.connect(_on_hotspot_hovered)
	room2.hotspot_clicked.connect(_on_hotspot_clicked)
	room2.hotspot_hovered.connect(_on_hotspot_hovered)
	room1.hotspot_clicked.connect(_on_hotspot_clicked)
	room1.hotspot_hovered.connect(_on_hotspot_hovered)

	GameState.inventory_changed.connect(_refresh_inventory)
	GameState.selection_changed.connect(_on_selection_changed)
	GameState.flag_changed.connect(_on_flag_changed)
	GameState.dialogue_requested.connect(_show_dialogue)
	GameState.chapter_changed.connect(_on_chapter_changed)

	# 게임 시작 시 동화풍 타이틀 화면 표시 (기존 세이브 파일 보존!)
	_set_title_visible(true)
	get_viewport().size_changed.connect(_check_orientation)
	_check_orientation()


func _set_title_visible(show_title: bool) -> void:
	if title_screen != null:
		title_screen.visible = show_title
		if show_title:
			title_screen.refresh_continue_button()
	for node in hud_nodes:
		if node != null:
			node.visible = not show_title


func _check_orientation() -> void:
	if rotate_overlay == null:
		return
	var vp := get_viewport_rect().size
	if vp.x >= vp.y:
		rotate_overlay.visible = false
	elif not rotate_dismissed:
		rotate_overlay.visible = true


func _load_portraits() -> void:
	var paths: Dictionary = {
		"티크": "res://assets/images/characters/tick.png",
		"마들렌": "res://assets/images/characters/madeleine.png",
		"루나": "res://assets/images/characters/luna.png",
		"부엉이 차장": "res://assets/images/characters/conductor.png"
	}
	for k in paths.keys():
		if ResourceLoader.exists(paths[k]):
			portraits[k] = load(paths[k])


func _get_active_room() -> Node2D:
	if GameState.current_chapter == 1:
		return room5
	if GameState.current_chapter == 2:
		return room4
	if GameState.current_chapter == 3:
		return room3
	if GameState.current_chapter == 4:
		return room2
	return room1


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and k.keycode == KEY_D and k.shift_pressed and (k.ctrl_pressed or k.meta_pressed):
			get_viewport().set_input_as_handled()
			_trigger_debug_solve()


func _trigger_debug_solve() -> void:
	if modal.visible:
		if modal.debug_solve_current():
			return
		modal.close_modal()
	_debug_advance_chapter()


func _debug_advance_chapter() -> void:
	var ch := GameState.current_chapter
	if ch == 1:
		if not GameState.has_flag("coat_searched"):
			GameState.set_flag("coat_searched", true)
			GameState.set_flag("tick_joined", true)
			GameState.add_item("ticket_left")
			_show_dialogue("DEBUG (Ch.1)", "1단계 완료: 코트 조사 → 티크 합류 + 승차권(좌) 지급")
		elif not GameState.has_flag("suitcase_opened"):
			GameState.set_flag("mirror_wiped", true)
			GameState.set_flag("suitcase_opened", true)
			GameState.add_item("ticket_right")
			GameState.add_item("brass_key")
			_show_dialogue("DEBUG (Ch.1)", "2단계 완료: 거울('0') & 가방 암호 [4-0-4] 해제 → 승차권(우) + 황동 열쇠 지급")
		elif not GameState.has_flag("door_unlocked"):
			GameState.remove_item("ticket_left")
			GameState.remove_item("ticket_right")
			GameState.remove_item("ticket_full")
			GameState.remove_item("brass_key")
			GameState.set_flag("validator_wound", true)
			GameState.set_flag("ch1_constellation_done", true)
			GameState.set_flag("ch1_watch_aligned", true)
			GameState.add_secret_relic("relic_1")
			GameState.record_choice("empathy")
			GameState.set_flag("ch1_deduction_done", true)
			GameState.set_flag("door_unlocked", true)
			_show_dialogue("DEBUG (Ch.1)", "3단계 완료: 승차권 복원 & 추리 검증 + 비밀 조각 #1 → 5호차 출구 문 개방!")
		else:
			modal.open_chapter_clear_view()
	elif ch == 2:
		if not GameState.has_flag("ch2_tea_brewed"):
			GameState.set_flag("ch2_tea_brewed", true)
			GameState.add_item("golden_tea_pot")
			_show_dialogue("DEBUG (Ch.2)", "1단계 완료: 4oz 계량(8→5,5→3,3→8,5→3,8→5,5→3) → 황금 홍차 포트 지급")
		elif not GameState.has_flag("ch2_tea_solved"):
			GameState.remove_item("golden_tea_pot")
			GameState.set_flag("ch2_tea_solved", true)
			GameState.add_item("dumbwaiter_handle")
			_show_dialogue("DEBUG (Ch.2)", "2단계 완료: A(로즈+마카롱), B(얼그레이+스콘), C(카모마일+타르트) → 덤웨이터 핸들 지급")
		elif not GameState.has_flag("ch2_dumbwaiter_used"):
			GameState.remove_item("dumbwaiter_handle")
			GameState.set_flag("ch2_dumbwaiter_used", true)
			GameState.add_item("lit_cake")
			_show_dialogue("DEBUG (Ch.2)", "3단계 완료: 3×3 파이프 연결 & 케이크+성냥 조합 → 촛불 켜진 케이크 지급")
		elif not GameState.has_flag("ch2_door_unlocked"):
			GameState.remove_item("lit_cake")
			GameState.set_flag("ch2_scale_solved", true)
			GameState.add_secret_relic("relic_2")
			GameState.set_flag("ch2_cake_served", true)
			GameState.record_choice("empathy")
			GameState.set_flag("ch2_deduction_done", true)
			GameState.set_flag("ch2_door_unlocked", true)
			_show_dialogue("DEBUG (Ch.2)", "4단계 완료: 5-촛불 & 저울(비밀 조각 #2) & 추리 → 4호차 출구 문 개방!")
		else:
			modal.open_ch2_clear_view()
	elif ch == 3:
		if not GameState.has_flag("ch3_paint_mixed"):
			GameState.set_flag("ch3_paint_mixed", true)
			GameState.add_item("star_paint")
			_show_dialogue("DEBUG (Ch.3)", "1단계 완료: 조색(라벤더=빨+파+흰, 딥틸=파+노+검, 살구=빨+노+흰) → 별빛 물감 세트 지급")
		elif not GameState.has_flag("ch3_melody_solved"):
			GameState.set_flag("ch3_melody_solved", true)
			GameState.add_item("prism_lens")
			_show_dialogue("DEBUG (Ch.3)", "2단계 완료: 3라운드 왈츠 멜로디 클리어 → 별자리 프리즘 렌즈 지급")
		elif not GameState.has_flag("ch3_mirror_solved"):
			GameState.remove_item("prism_lens")
			GameState.set_flag("ch3_mirror_solved", true)
			GameState.remove_item("star_paint")
			GameState.add_item("star_art_kit")
			_show_dialogue("DEBUG (Ch.3)", "3단계 완료: 거울 다른 그림 5곳 발견 & 화구 조합 → 별빛이 깃든 화구 지급")
		elif not GameState.has_flag("ch3_door_unlocked"):
			GameState.remove_item("star_art_kit")
			GameState.set_flag("ch3_flowers_solved", true)
			GameState.add_secret_relic("relic_3")
			GameState.set_flag("ch3_portrait_done", true)
			GameState.record_choice("empathy")
			GameState.set_flag("ch3_deduction_done", true)
			GameState.set_flag("ch3_door_unlocked", true)
			_show_dialogue("DEBUG (Ch.3)", "4단계 완료: 3×3 초상화 & 별꽃 화단(비밀 조각 #3) & 추리 → 3호차 출구 문 개방!")
		else:
			modal.open_ch3_clear_view()
	elif ch == 4:
		if not GameState.has_flag("ch4_mail_sorted"):
			GameState.set_flag("ch4_mail_sorted", true)
			GameState.add_item("morse_chart")
			_show_dialogue("DEBUG (Ch.4)", "1단계 완료: 우편 분류(5=시계,4=촛불,3=물감,1=오르골) → 모스 암호 해독표 지급")
		elif not GameState.has_flag("ch4_morse_solved"):
			GameState.remove_item("morse_chart")
			GameState.set_flag("ch4_morse_solved", true)
			GameState.add_item("noah_seal")
			_show_dialogue("DEBUG (Ch.4)", "2단계 완료: 모스 부호 해독 [NOAH] → 노아의 황동 인장 지급")
		elif not GameState.has_flag("ch4_jars_matched"):
			GameState.remove_item("noah_seal")
			GameState.set_flag("ch4_jars_matched", true)
			GameState.add_item("true_ticket")
			_show_dialogue("DEBUG (Ch.4)", "3단계 완료: 기억의 유리병 4쌍 매칭 & 편지+설계도 조합 → 진짜 승차권(노아) 지급")
		elif not GameState.has_flag("ch4_door_unlocked"):
			GameState.set_flag("ch4_safe_solved", true)
			GameState.add_secret_relic("relic_4")
			if not GameState.has_flag("ch4_truth_seen"):
				modal.open_truth_cutscene_view()
			else:
				modal.open_conductor_interrogation_view()
		else:
			modal.open_ch4_clear_view()
	else:
		if not GameState.has_flag("ch5_relics_aligned"):
			GameState.set_flag("ch5_relics_aligned", true)
			GameState.add_item("musicbox_winding_key")
			_show_dialogue("DEBUG (Ch.5)", "1단계 완료: 기억 연대기(시계→촛불→초상화→편지) → 황금 오르골 태엽 키 지급")
		elif not GameState.has_flag("ch5_gears_synced"):
			GameState.remove_item("musicbox_winding_key")
			GameState.set_flag("ch5_valves_solved", true)
			GameState.add_secret_relic("relic_5")
			GameState.set_flag("ch5_gears_synced", true)
			_show_dialogue("DEBUG (Ch.5)", "2단계 완료: 증기 밸브(비밀 조각 #5) & 4연동 기어 동기화 → 브레이크 잠금 해제!")
		else:
			modal.open_final_choice_view()


func _unhandled_input(event: InputEvent) -> void:
	if modal.visible or (title_screen != null and title_screen.visible):
		return
	_get_active_room().handle_room_input(event)


func _build_hud() -> void:
	var ui_layer := $UILayer

	# 상단 바 (아이폰 노치/다이나믹 아일랜드 Safe Area 여백 확보)
	var top_bar := HBoxContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 44
	top_bar.offset_right = -44
	top_bar.offset_top = 12
	top_bar.offset_bottom = 58
	top_bar.add_theme_constant_override("separation", 8)
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(top_bar)
	ui_layer.move_child(top_bar, 0)

	var title_badge := PanelContainer.new()
	var tstyle := StyleBoxFlat.new()
	tstyle.bg_color = Color(0.11, 0.08, 0.16, 0.86)
	tstyle.border_color = Color("#D4AF37")
	tstyle.set_border_width_all(2)
	tstyle.set_corner_radius_all(10)
	tstyle.set_content_margin_all(10)
	title_badge.add_theme_stylebox_override("panel", tstyle)
	top_bar.add_child(title_badge)

	title_lbl = Label.new()
	title_lbl.add_theme_font_size_override("font_size", 20)
	title_lbl.add_theme_color_override("font_color", Color("#FDE68A"))
	title_badge.add_child(title_lbl)

	hover_label = Label.new()
	hover_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hover_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hover_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hover_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hover_label.add_theme_font_size_override("font_size", 20)
	hover_label.add_theme_color_override("font_color", Color("#FFFBEB"))
	hover_label.text = ""
	top_bar.add_child(hover_label)

	var casebook_btn := Button.new()
	casebook_btn.text = "수첩"
	casebook_btn.tooltip_text = "단서 수첩 · 비밀 조각 · 엔딩 도감"
	casebook_btn.custom_minimum_size = Vector2(66, 40)
	casebook_btn.pressed.connect(func():
		SoundManager.play_click()
		modal.open_casebook_view()
	)
	top_bar.add_child(casebook_btn)

	tick_hint_btn = Button.new()
	tick_hint_btn.text = "★ 힌트"
	tick_hint_btn.custom_minimum_size = Vector2(98, 40)
	tick_hint_btn.visible = false
	tick_hint_btn.pressed.connect(_on_tick_hint_pressed)
	top_bar.add_child(tick_hint_btn)

	# 모바일에서도 터치 한 번으로 디버그 정답/스킵 테스트 가능
	var mobile_dbg_btn := Button.new()
	mobile_dbg_btn.text = "정답"
	mobile_dbg_btn.tooltip_text = "디버그: 정답 & 다음 단계 (Ctrl+Shift+D)"
	mobile_dbg_btn.custom_minimum_size = Vector2(58, 40)
	mobile_dbg_btn.pressed.connect(_trigger_debug_solve)
	top_bar.add_child(mobile_dbg_btn)

	bgm_btn = Button.new()
	bgm_btn.text = "♪"
	bgm_btn.tooltip_text = "오르골 BGM 켜기/끄기"
	bgm_btn.custom_minimum_size = Vector2(44, 40)
	bgm_btn.pressed.connect(func():
		var on := SoundManager.toggle_bgm()
		bgm_btn.text = "♪" if on else "✕♪"
	)
	top_bar.add_child(bgm_btn)

	var home_btn := Button.new()
	home_btn.text = "⌂"
	home_btn.tooltip_text = "타이틀 화면으로"
	home_btn.custom_minimum_size = Vector2(44, 40)
	home_btn.pressed.connect(func():
		SoundManager.play_click()
		modal.close_modal()
		_set_title_visible(true)
	)
	top_bar.add_child(home_btn)

	# 좌/우 객차 탐색 화살표 버튼 (노치/다이나믹 아일랜드 Safe Area 안쪽 배치)
	var left_btn := Button.new()
	left_btn.text = "◀"
	left_btn.custom_minimum_size = Vector2(40, 74)
	left_btn.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	left_btn.offset_left = 44
	left_btn.offset_right = 84
	left_btn.offset_top = -56
	left_btn.offset_bottom = 18
	left_btn.pressed.connect(func(): _get_active_room().scroll_by(-420.0))
	ui_layer.add_child(left_btn)
	ui_layer.move_child(left_btn, 1)

	var right_btn := Button.new()
	right_btn.text = "▶"
	right_btn.custom_minimum_size = Vector2(40, 74)
	right_btn.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	right_btn.offset_right = -44
	right_btn.offset_left = -84
	right_btn.offset_top = -56
	right_btn.offset_bottom = 18
	right_btn.pressed.connect(func(): _get_active_room().scroll_by(420.0))
	ui_layer.add_child(right_btn)
	ui_layer.move_child(right_btn, 2)

	# 하단 HUD (아이폰 홈바/노치 Safe Area 확보 + 3줄 대사 무잘림 + 탭하여 스킵)
	var bottom_panel := PanelContainer.new()
	bottom_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_panel.offset_left = 44
	bottom_panel.offset_right = -44
	bottom_panel.offset_top = -140
	bottom_panel.offset_bottom = -18
	var bstyle := StyleBoxFlat.new()
	bstyle.bg_color = Color(0.1, 0.08, 0.15, 0.92)
	bstyle.border_color = Color("#C59B43")
	bstyle.set_border_width_all(2)
	bstyle.set_corner_radius_all(12)
	bstyle.set_content_margin_all(8)
	bottom_panel.add_theme_stylebox_override("panel", bstyle)
	bottom_panel.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_finish_typewriter()
	)
	ui_layer.add_child(bottom_panel)
	ui_layer.move_child(bottom_panel, 3)
	hud_nodes = [top_bar, left_btn, right_btn, bottom_panel]

	var bottom_hbox := HBoxContainer.new()
	bottom_hbox.add_theme_constant_override("separation", 16)
	bottom_panel.add_child(bottom_hbox)

	# 캐릭터 포트레이트 황금 액자 (화자에 따라 자동 표시)
	portrait_frame = PanelContainer.new()
	portrait_frame.custom_minimum_size = Vector2(96, 96)
	portrait_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pstyle := StyleBoxFlat.new()
	pstyle.bg_color = Color("#1A1424")
	pstyle.border_color = Color("#D4AF37")
	pstyle.set_border_width_all(2)
	pstyle.set_corner_radius_all(8)
	pstyle.set_content_margin_all(3)
	portrait_frame.add_theme_stylebox_override("panel", pstyle)
	portrait_frame.visible = false
	bottom_hbox.add_child(portrait_frame)

	portrait_rect = TextureRect.new()
	portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait_rect.custom_minimum_size = Vector2(90, 90)
	portrait_frame.add_child(portrait_rect)

	var dlg_vbox := VBoxContainer.new()
	dlg_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dlg_vbox.add_theme_constant_override("separation", 2)
	bottom_hbox.add_child(dlg_vbox)

	speaker_label = Label.new()
	speaker_label.add_theme_font_size_override("font_size", 18)
	speaker_label.add_theme_color_override("font_color", Color("#FDE68A"))
	dlg_vbox.add_child(speaker_label)

	var dlg_scroll := ScrollContainer.new()
	dlg_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dlg_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dlg_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dlg_vbox.add_child(dlg_scroll)

	dialogue_label = Label.new()
	dialogue_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_label.add_theme_font_size_override("font_size", 19)
	dialogue_label.add_theme_color_override("font_color", Color("#F8FAFC"))
	dlg_scroll.add_child(dialogue_label)

	bottom_hbox.add_child(VSeparator.new())

	var inv_vbox := VBoxContainer.new()
	inv_vbox.custom_minimum_size = Vector2(370, 0)
	inv_vbox.add_theme_constant_override("separation", 6)
	bottom_hbox.add_child(inv_vbox)

	item_desc_label = Label.new()
	item_desc_label.add_theme_font_size_override("font_size", 16)
	item_desc_label.add_theme_color_override("font_color", Color("#CBD5E1"))
	item_desc_label.text = "소지품 (아이템을 선택해 사용하거나 서로 조합하세요)"
	inv_vbox.add_child(item_desc_label)

	var inv_scroll := ScrollContainer.new()
	inv_scroll.custom_minimum_size = Vector2(360, 52)
	inv_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inv_vbox.add_child(inv_scroll)

	inventory_box = HBoxContainer.new()
	inventory_box.add_theme_constant_override("separation", 8)
	inv_scroll.add_child(inventory_box)

	# UILayer 직속 컨트롤에도 통일된 동화풍 황동·마호가니 테마 적용
	for ctrl in [top_bar, left_btn, right_btn, bottom_panel]:
		ThemeBuilder.apply_storybook_theme(ctrl)

	# 세로 화면 감지 안내 오버레이 (모바일 가로 플레이 권장)
	rotate_overlay = PanelContainer.new()
	rotate_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	rotate_overlay.visible = false
	var rstyle := StyleBoxFlat.new()
	rstyle.bg_color = Color(0.06, 0.05, 0.11, 0.94)
	rotate_overlay.add_theme_stylebox_override("panel", rstyle)
	ui_layer.add_child(rotate_overlay)
	ThemeBuilder.apply_storybook_theme(rotate_overlay)

	var r_center := CenterContainer.new()
	r_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	rotate_overlay.add_child(r_center)

	var r_vbox := VBoxContainer.new()
	r_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	r_vbox.add_theme_constant_override("separation", 18)
	r_center.add_child(r_vbox)

	var r_lbl := Label.new()
	r_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	r_lbl.add_theme_font_size_override("font_size", 24)
	r_lbl.add_theme_color_override("font_color", Color("#FDE68A"))
	r_lbl.text = "📱↻\n\n화면을 가로로 돌려주세요\n《별빛 야간열차 404호》는 가로 화면에 최적화되어 있습니다."
	r_vbox.add_child(r_lbl)

	var r_skip := Button.new()
	r_skip.text = "세로로 계속 보기"
	r_skip.custom_minimum_size = Vector2(200, 44)
	r_skip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	r_skip.pressed.connect(func():
		rotate_dismissed = true
		rotate_overlay.visible = false
	)
	r_vbox.add_child(r_skip)

	# 모달이 하단 HUD보다 항상 위에 뜨도록 순서 보장
	ui_layer.move_child(modal, ui_layer.get_child_count() - 2)

	# 동화풍 타이틀 화면
	title_screen = TitleScreen.new()
	title_screen.start_new_game.connect(func():
		_set_title_visible(false)
		GameState.start_chapter(1)
	)
	title_screen.continue_game.connect(func():
		_set_title_visible(false)
		if not GameState.load_progress():
			GameState.start_chapter(1)
	)
	ui_layer.add_child(title_screen)

	# 챕터 전환 부드러운 암전 페이드 오버레이
	fade_rect = ColorRect.new()
	fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_rect.color = Color(0.03, 0.03, 0.08, 0.0)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(fade_rect)

	# 세로 화면 안내는 항상 최상단 유지
	ui_layer.move_child(rotate_overlay, ui_layer.get_child_count() - 1)


func _play_fade_in() -> void:
	if fade_rect == null:
		return
	fade_rect.color.a = 0.85
	var tw := create_tween()
	tw.tween_property(fade_rect, "color:a", 0.0, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _on_modal_closed() -> void:
	for r in [room5, room4, room3, room2, room1]:
		if r.has_method("zoom_out"):
			r.call("zoom_out")


func _on_chapter_changed(chapter_num: int) -> void:
	_on_modal_closed()
	_play_fade_in()
	hover_label.text = ""
	room5.visible = (chapter_num == 1)
	room4.visible = (chapter_num == 2)
	room3.visible = (chapter_num == 3)
	room2.visible = (chapter_num == 4)
	room1.visible = (chapter_num == 5)
	if chapter_num == 1:
		title_lbl.text = "✦ Ch.1  5호차 — 잠든 침대칸 (04:04)"
		tick_hint_btn.visible = GameState.has_flag("tick_joined")
		_show_dialogue("나레이션", "눈을 뜨자 별빛이 흐르는 야간열차의 침대칸이다. 내가 누구인지 기억나지 않는다... 왼쪽에 걸린 코트가 반짝이고 있다.")
		if not GameState.has_flag("ch1_prologue_seen") and (title_screen == null or not title_screen.visible):
			modal.open_ch1_prologue_view()
	elif chapter_num == 2:
		title_lbl.text = "✦ Ch.2  4호차 — 끝없는 티타임의 식당칸 (04:04)"
		tick_hint_btn.visible = true
		_show_dialogue("티크", "와, 향긋한 홍차 냄새! 여긴 4호차 식당칸이야. 왼쪽 [황동 티 바]에서 홍차를 계량하거나 요리사 마들렌에게 말을 걸어보자!")
	elif chapter_num == 3:
		title_lbl.text = "✦ Ch.3  3호차 — 별이 자라는 온실·화실칸 (04:04)"
		tick_hint_btn.visible = true
		_show_dialogue("티크", "우와, 유리 천장 너머로 은하수가 쏟아져! 저기 종이 가면을 쓴 화가 소녀 루나가 그림을 그리고 있어. 왼쪽 [물감 팔레트]부터 살펴볼까?")
	elif chapter_num == 4:
		title_lbl.text = "✦ Ch.4  2호차 — 부치지 못한 편지의 보관칸 (04:04)"
		tick_hint_btn.visible = true
		_show_dialogue("부엉이 차장", "\"어서 오십시오, 404번 승객님. 이곳은 주인을 잃은 편지와 기억이 모이는 2호차입니다. 왼쪽 [우편 분류 선반]부터 살펴보시겠습니까?\"")
	else:
		title_lbl.text = "✦ Ch.5 [최종장]  1호차 — 별빛 오르골 기관실 (04:04)"
		tick_hint_btn.visible = true
		_show_dialogue("티크", "드디어 마지막 1호차 기관실이야, 노아! 마들렌이랑 루나, 차장님도 모두 와 있어. 왼쪽 [기억의 제단]에 네 개의 기억을 모아보자!")


func _on_hotspot_hovered(label_text: String) -> void:
	hover_label.text = label_text


func _on_flag_changed(flag_name: String, value: bool) -> void:
	if flag_name == "tick_joined":
		tick_hint_btn.visible = value
	elif flag_name == "ch5_time_advanced" and GameState.current_chapter == 5:
		title_lbl.text = "✦ Ch.5 [최종장]  1호차 — 별빛 오르골 기관실 (%s)" % ("04:05" if value else "04:04")


func _on_tick_hint_pressed() -> void:
	var hint := GameState.get_tick_hint()
	if hint != "":
		_show_dialogue("티크 (힌트)", hint)


func _finish_typewriter() -> void:
	if type_tween != null and type_tween.is_running():
		type_tween.kill()
	if dialogue_label != null:
		dialogue_label.visible_ratio = 1.0


func _show_dialogue(speaker: String, text: String) -> void:
	speaker_label.text = "【 %s 】" % speaker
	dialogue_label.text = text
	dialogue_label.visible_ratio = 0.0
	if type_tween != null and type_tween.is_running():
		type_tween.kill()
	var dur := clampf(float(text.length()) * 0.014, 0.25, 0.85)
	type_tween = create_tween()
	type_tween.tween_property(dialogue_label, "visible_ratio", 1.0, dur)

	var matched_tex: Texture2D = null
	for key in portraits.keys():
		if speaker.contains(str(key)):
			matched_tex = portraits[key]
			break
	if matched_tex != null:
		portrait_rect.texture = matched_tex
		portrait_frame.visible = true
	else:
		portrait_frame.visible = false


func _refresh_inventory(items: Array[String]) -> void:
	for child in inventory_box.get_children():
		child.queue_free()

	if items.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "(아직 가진 물건이 없습니다)"
		empty_lbl.add_theme_color_override("font_color", Color("#64748B"))
		inventory_box.add_child(empty_lbl)
		return

	for item_id in items:
		var info := GameState.get_item_info(item_id)
		var btn := Button.new()
		btn.text = "%s %s" % [str(info.get("symbol", "")), str(info.get("name", item_id))]
		btn.custom_minimum_size = Vector2(130, 48)
		btn.toggle_mode = true
		btn.button_pressed = (GameState.selected_item_id == item_id)
		btn.pressed.connect(func(): GameState.select_item(item_id))
		inventory_box.add_child(btn)


func _on_selection_changed(selected_id: String) -> void:
	_refresh_inventory(GameState.inventory)
	if selected_id == "":
		item_desc_label.text = "소지품 (아이템을 선택해 장치에 사용하거나 서로 조합하세요)"
	else:
		var info := GameState.get_item_info(selected_id)
		item_desc_label.text = "선택됨: %s — %s" % [str(info.get("name", "")), str(info.get("desc", ""))]


func _on_hotspot_clicked(hotspot_id: String) -> void:
	SoundManager.play_click()
	_dispatch_hotspot(hotspot_id)
	# 모달(퍼즐/확대 뷰)이 열렸다면 방 카메라를 해당 오브젝트로 부드럽게 줌인!
	if modal.visible:
		var r := _get_active_room()
		if r.has_method("zoom_to_hotspot"):
			r.call("zoom_to_hotspot", hotspot_id)


func _dispatch_hotspot(hotspot_id: String) -> void:
	match hotspot_id:
		# ---------------- Chapter 1 (5호차) ----------------
		"coat":
			if not GameState.has_flag("coat_searched"):
				GameState.set_flag("coat_searched", true)
				GameState.set_flag("tick_joined", true)
				GameState.add_item("ticket_left")
				_show_dialogue("티크", "짹! 드디어 깨어났구나! 나는 태엽 참새 티크야. 주머니에서 [찢어진 승차권 (좌)]을 찾았어! 막히면 오른쪽 위 내 버튼을 눌러줘!")
			else:
				_show_dialogue("나레이션", "내 몸보다 조금 큰 오래된 남색 코트다. 주머니는 이제 비어 있다.")
		"window":
			modal.open_window_view()
		"table":
			modal.open_table_view()
		"mirror":
			modal.open_mirror_view()
		"suitcase":
			modal.open_suitcase_view()
		"validator":
			_handle_validator_click()
		"door":
			if GameState.has_flag("door_unlocked"):
				GameState.set_flag("chapter_cleared", true)
				modal.open_chapter_clear_view()
			else:
				_show_dialogue("부엉이 차장 (방송)", "\"표에 목적지가 없는 승객은 내릴 수 없습니다. 먼저 옆의 황동 검표기에 승차권을 확인받으세요.\"")

		# ---------------- Chapter 2 (4호차) ----------------
		"menu_board":
			modal.open_menu_view()
		"silver_cabinet":
			modal.open_silver_scale_view()
		"tea_bar":
			modal.open_water_jug_view()
		"tea_tables":
			if not GameState.has_flag("ch2_tea_brewed"):
				_show_dialogue("티크", "아직 우려낸 홍차가 없어! 먼저 왼쪽 [황동 티 바]에서 4oz 홍차를 완벽하게 계량해 우려오자!")
			else:
				modal.open_tea_puzzle_view()
		"chef_madeleine":
			_handle_madeleine_click()
		"dumbwaiter":
			_handle_dumbwaiter_click()
		"car4_door":
			if GameState.has_flag("ch2_door_unlocked"):
				GameState.set_flag("ch2_cleared", true)
				modal.open_ch2_clear_view()
			else:
				_show_dialogue("마들렌", "\"잠시만요 손님! 생일 케이크에 촛불이 켜지기 전까지는 다음 칸으로 보내드릴 수 없어요.\"")

		# ---------------- Chapter 3 (3호차) ----------------
		"greenhouse_bed":
			modal.open_flower_logic_view()
		"paint_table":
			modal.open_color_mix_view()
		"gramophone":
			modal.open_melody_view()
		"star_mirror":
			_handle_star_mirror_click()
		"easel_luna":
			_handle_luna_click()
		"car3_door":
			if GameState.has_flag("ch3_door_unlocked"):
				GameState.set_flag("ch3_cleared", true)
				modal.open_ch3_clear_view()
			else:
				_show_dialogue("루나", "\"초상화의 얼굴이 아직 비어 있어요... 그림이 완성되면 3호차 문이 열릴 거예요.\"")

		# ---------------- Chapter 4 (2호차) ----------------
		"archive_safe":
			modal.open_archive_safe_view()
		"mail_rack":
			modal.open_mail_sort_view()
		"telegraph_desk":
			_handle_telegraph_click()
		"memory_jars":
			_handle_memory_jars_click()
		"owl_conductor":
			_handle_owl_conductor_click()
		"car2_door":
			if GameState.has_flag("ch4_door_unlocked"):
				GameState.set_flag("ch4_cleared", true)
				modal.open_ch4_clear_view()
			else:
				_show_dialogue("부엉이 차장", "\"진짜 이름과 목적지가 담긴 승차권을 확인받기 전에는 1호차 기관실로 들어가실 수 없습니다.\"")

		# ---------------- Chapter 5 (1호차 — 최종장) ----------------
		"reunion_guests":
			_show_dialogue("승객들", "마들렌: \"생일 촛불을 잊지 말아요!\" · 루나: \"당신의 미소는 정말 따뜻했어요.\" · 부엉이 차장: \"어떤 선택을 하시든, 당신의 여행을 축복합니다, 노아 님.\"")
		"steam_valves":
			modal.open_steam_valves_view()
		"memory_altar":
			modal.open_chronicle_view()
		"musicbox_core":
			_handle_musicbox_core_click()
		"brake_lever":
			if GameState.has_flag("ch5_gears_synced"):
				modal.open_final_choice_view()
			else:
				_show_dialogue("티크", "아직 중앙의 거대한 별빛 오르골이 멈춰 있어! 먼저 태엽 키로 톱니바퀴를 맞춰야 브레이크를 움직일 수 있어.")
		"front_windshield":
			if GameState.has_flag("ch5_time_advanced"):
				_show_dialogue("나레이션", "은하수 철로 너머로 찬란한 새벽 4시 05분의 아침 햇살이 쏟아져 들어온다.")
			else:
				_show_dialogue("나레이션", "끝없는 은하수 철로가 밤하늘을 향해 뻗어 있다. 지평선 너머로 아주 희미한 여명이 비친다.")


func _handle_validator_click() -> void:
	if GameState.has_flag("door_unlocked"):
		_show_dialogue("티크", "검표기 불빛이 초록색으로 켜졌어! 이제 오른쪽 문으로 나가자!")
		return

	if not GameState.has_flag("validator_wound"):
		if GameState.selected_item_id == "brass_key" or GameState.has_item("brass_key"):
			GameState.remove_item("brass_key")
			GameState.set_flag("validator_wound", true)
			_show_dialogue("티크", "끼릭끼릭—! [황동 태엽 열쇠]로 태엽을 감았더니 부엉이 검표기 눈에 노란 불이 들어왔어! 이제 복원된 승차권을 넣어보자!")
		else:
			_show_dialogue("나레이션", "황동 부엉이 모양의 검표기다. 태엽이 풀려 있어 움직이지 않는다. 아래에 작은 열쇠 구멍이 보인다.")
		return

	if GameState.selected_item_id == "ticket_full" or GameState.has_item("ticket_full"):
		modal.open_ch1_deduction_view()
	else:
		_show_dialogue("티크", "검표기가 승차권을 기다리고 있어! 소지품에서 승차권 두 조각을 합쳐 [복원된 승차권]을 만들어 넣어보자.")


func _handle_madeleine_click() -> void:
	if GameState.has_flag("ch2_cake_served") and not GameState.has_flag("ch2_deduction_done"):
		modal.open_ch2_deduction_view()
		return
	if GameState.has_flag("ch2_cake_served"):
		_show_dialogue("마들렌", "\"따뜻한 촛불을 보니 잊었던 웃음소리가 떠오르는 것 같아요. 오른쪽 4호차 문을 열어두었답니다!\"")
		return

	if GameState.selected_item_id == "lit_cake" or GameState.has_item("lit_cake"):
		modal.open_candle_puzzle_view()
		return

	if not GameState.has_flag("ch2_tea_brewed"):
		_show_dialogue("마들렌", "\"어서 오세요! 생일 손님을 위한 티타임을 준비 중인데... 먼저 왼쪽 [황동 티 바]에서 정확히 4oz 홍차를 우려주시겠어요?\"")
	elif not GameState.has_flag("ch2_tea_solved"):
		_show_dialogue("마들렌", "\"우려낸 홍차 향이 정말 좋네요! 이제 왼쪽 주문서대로 세 테이블에 홍차와 디저트를 놓아주시겠어요?\"")
	else:
		_show_dialogue("마들렌", "\"드린 핸들로 오른쪽 덤웨이터 파이프를 고쳐 케이크를 올리고, 촛불을 켜서 가져다주시겠어요?\"")


func _handle_dumbwaiter_click() -> void:
	if GameState.has_flag("ch2_dumbwaiter_used"):
		_show_dialogue("나레이션", "덤웨이터 승강기가 열려 있다. 케이크와 성냥은 이미 꺼냈다.")
		return

	if GameState.selected_item_id == "dumbwaiter_handle" or GameState.has_item("dumbwaiter_handle"):
		modal.open_pipe_puzzle_view()
	else:
		_show_dialogue("나레이션", "주방으로 연결된 음식 승강기(덤웨이터)다. 오른쪽 소켓에 손잡이가 빠져 있고 내부 파이프도 꼬여 있는 것 같다.")


func _handle_star_mirror_click() -> void:
	if GameState.has_flag("ch3_mirror_solved"):
		_show_dialogue("나레이션", "별빛 반사 거울이 푸르게 빛나고 있다. 뒤쪽 밀실의 [기억의 붓]은 이미 꺼냈다.")
		return

	if GameState.selected_item_id == "prism_lens" or GameState.has_item("prism_lens"):
		modal.open_mirror_diff_view()
	else:
		_show_dialogue("나레이션", "거울 상단에 수정 렌즈를 끼우는 홈이 비어 있다. 먼저 축음기 쪽을 살펴봐야 할 것 같다.")


func _handle_luna_click() -> void:
	if GameState.has_flag("ch3_portrait_done") and not GameState.has_flag("ch3_deduction_done"):
		modal.open_ch3_deduction_view()
		return
	if GameState.has_flag("ch3_portrait_done"):
		_show_dialogue("루나", "\"따뜻한 미소가 돌아왔어요. 2호차 편지 보관칸에서 부엉이 차장님이 기다리고 있을 거예요.\"")
		return

	if GameState.selected_item_id == "star_art_kit" or GameState.has_item("star_art_kit"):
		modal.open_portrait_swap_view()
		return

	_show_dialogue("루나", "\"이 초상화의 얼굴이 도무지 떠오르지 않아요... [별빛 물감 세트]와 거울 너머에 숨겨진 [기억의 붓]이 있다면 완성할 수 있을 텐데.\"")


func _handle_telegraph_click() -> void:
	if GameState.has_flag("ch4_morse_solved"):
		modal.open_morse_view()
		return
	if GameState.selected_item_id == "morse_chart" or GameState.has_item("morse_chart"):
		modal.open_morse_view()
	else:
		_show_dialogue("나레이션", "황동 전신기가 점(·)과 선(—) 신호를 반복해 깜빡이고 있다. 먼저 왼쪽 [우편 분류 선반]에서 암호 해독표를 찾아야 할 것 같다.")


func _handle_memory_jars_click() -> void:
	if GameState.has_flag("ch4_jars_matched"):
		_show_dialogue("나레이션", "기억의 유리병 진열장 봉인이 풀려 있다. [부치지 못한 편지]와 [부서진 오르골 설계도]는 이미 챙겼다.")
		return
	if GameState.selected_item_id == "noah_seal" or GameState.has_item("noah_seal"):
		modal.open_jar_match_view()
	else:
		_show_dialogue("나레이션", "반짝이는 기억의 유리병들이 잠긴 유리 진열장 안에 놓여 있다. 열쇠 구멍에 '이름 인장'을 끼우는 자리가 보인다.")


func _handle_owl_conductor_click() -> void:
	if GameState.has_flag("ch4_truth_seen") and not GameState.has_flag("ch4_interrogation_done"):
		modal.open_conductor_interrogation_view()
		return
	if GameState.has_flag("ch4_truth_seen"):
		_show_dialogue("부엉이 차장", "\"이제 마지막 1호차 [별빛 오르골 기관실]이 기다리고 있습니다, 노아 님. 오른쪽 문으로 나아가십시오.\"")
		return
	if GameState.selected_item_id == "true_ticket" or GameState.has_item("true_ticket"):
		modal.open_truth_cutscene_view()
		return
	_show_dialogue("부엉이 차장", "\"모든 분실물에는 주인의 이름이 깃들어 있습니다. 당신의 진짜 이름과 부치지 못한 편지를 되찾아 저에게 보여주시겠습니까?\"")


func _handle_musicbox_core_click() -> void:
	if GameState.has_flag("ch5_gears_synced"):
		modal.open_gear_sync_view()
		return
	if GameState.selected_item_id == "musicbox_winding_key" or GameState.has_item("musicbox_winding_key"):
		modal.open_gear_sync_view()
	else:
		_show_dialogue("나레이션", "거대한 황동 오르골 제어판이 멈춰 있다. 왼쪽 [기억의 제단]에서 네 개의 기억을 모아 [황금 오르골 태엽 키]를 먼저 만들어야 한다.")
