extends Node2D

var counter: TeahouseCounter
var title_screen: TeaTitleScreen
var brewing: BrewingStation
var herbarium: HerbariumModal
var ending_modal: Control
var fade_rect: ColorRect

var hud_nodes: Array[Control] = []
var title_lbl: Label
var speaker_lbl: Label
var dialogue_lbl: Label
var primary_btn: Button
var clue_btn: Button
var bgm_btn: Button

var type_tween: Tween = null
var phase: String = "talk" # talk | brew | tasted | ending
var dialog_idx: int = 0

var ending_art: TextureRect
var ending_title_lbl: Label
var ending_body_lbl: Label
var ending_stats_lbl: Label


func _ready() -> void:
	_build_ui()
	_set_title_visible(true)


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and k.keycode == KEY_D and k.shift_pressed and (k.ctrl_pressed or k.meta_pressed):
			get_viewport().set_input_as_handled()
			_trigger_debug_solve()


func _build_ui() -> void:
	var ui := CanvasLayer.new()
	ui.name = "UILayer"
	add_child(ui)

	counter = TeahouseCounter.new()
	ui.add_child(counter)

	# 상단 바 (iPhone Safe Area 여백 44px)
	var top_bar := HBoxContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 44
	top_bar.offset_right = -44
	top_bar.offset_top = 12
	top_bar.offset_bottom = 58
	top_bar.add_theme_constant_override("separation", 8)
	TeaThemeBuilder.apply_storybook_theme(top_bar)
	ui.add_child(top_bar)

	var tbadge := PanelContainer.new()
	tbadge.add_theme_stylebox_override("panel", TeaThemeBuilder.make_pixel_panel(false, 10))
	top_bar.add_child(tbadge)

	title_lbl = Label.new()
	title_lbl.add_theme_font_size_override("font_size", 17)
	title_lbl.add_theme_color_override("font_color", Color("#FDE68A"))
	tbadge.add_child(title_lbl)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(spacer)

	var book_btn := Button.new()
	book_btn.text = "도감"
	book_btn.custom_minimum_size = Vector2(72, 40)
	book_btn.pressed.connect(func(): herbarium.open_book(0))
	top_bar.add_child(book_btn)

	var hint_btn := Button.new()
	hint_btn.text = "★ 힌트"
	hint_btn.custom_minimum_size = Vector2(96, 40)
	hint_btn.pressed.connect(func():
		TeaAudio.play_click()
		var n := TeaData.get_night(TeaState.current_night)
		_show_dialogue("세라의 직감 (힌트)", str(n["hint"]))
	)
	top_bar.add_child(hint_btn)

	var dbg_btn := Button.new()
	dbg_btn.text = "정답"
	dbg_btn.custom_minimum_size = Vector2(62, 40)
	dbg_btn.pressed.connect(_trigger_debug_solve)
	top_bar.add_child(dbg_btn)

	bgm_btn = Button.new()
	bgm_btn.text = "음악"
	bgm_btn.custom_minimum_size = Vector2(68, 40)
	bgm_btn.pressed.connect(func():
		var on := TeaAudio.toggle_bgm()
		bgm_btn.text = "음악" if on else "음소거"
	)
	top_bar.add_child(bgm_btn)

	var home_btn := Button.new()
	home_btn.text = "홈"
	home_btn.custom_minimum_size = Vector2(54, 40)
	home_btn.pressed.connect(func():
		TeaAudio.play_click()
		brewing.visible = false
		herbarium.visible = false
		ending_modal.visible = false
		_set_title_visible(true)
	)
	top_bar.add_child(home_btn)

	# 하단 대화창 & 액션 패널 (iPhone 홈바 Safe Area -18px)
	var bottom_panel := PanelContainer.new()
	bottom_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_panel.offset_left = 44
	bottom_panel.offset_right = -44
	bottom_panel.offset_top = -146
	bottom_panel.offset_bottom = -18
	bottom_panel.add_theme_stylebox_override("panel", TeaThemeBuilder.make_pixel_panel(false, 12))
	bottom_panel.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_finish_typewriter()
	)
	TeaThemeBuilder.apply_storybook_theme(bottom_panel)
	ui.add_child(bottom_panel)
	hud_nodes = [top_bar, bottom_panel]

	var b_hbox := HBoxContainer.new()
	b_hbox.add_theme_constant_override("separation", 14)
	bottom_panel.add_child(b_hbox)

	var text_col := VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.add_theme_constant_override("separation", 4)
	b_hbox.add_child(text_col)

	speaker_lbl = Label.new()
	speaker_lbl.add_theme_font_size_override("font_size", 18)
	speaker_lbl.add_theme_color_override("font_color", Color("#FDE68A"))
	text_col.add_child(speaker_lbl)

	var d_scroll := ScrollContainer.new()
	d_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	d_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	text_col.add_child(d_scroll)

	dialogue_lbl = Label.new()
	dialogue_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dialogue_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_lbl.add_theme_font_size_override("font_size", 18)
	dialogue_lbl.add_theme_color_override("font_color", Color("#F8FAFC"))
	d_scroll.add_child(dialogue_lbl)

	var act_col := VBoxContainer.new()
	act_col.custom_minimum_size = Vector2(236, 0)
	act_col.alignment = BoxContainer.ALIGNMENT_CENTER
	act_col.add_theme_constant_override("separation", 8)
	b_hbox.add_child(act_col)

	primary_btn = Button.new()
	primary_btn.custom_minimum_size = Vector2(232, 48)
	primary_btn.pressed.connect(_on_primary_pressed)
	act_col.add_child(primary_btn)

	clue_btn = Button.new()
	clue_btn.custom_minimum_size = Vector2(232, 42)
	clue_btn.pressed.connect(func(): herbarium.open_book(1))
	act_col.add_child(clue_btn)

	# 조제 작업대
	brewing = BrewingStation.new()
	brewing.visible = false
	brewing.brew_submitted.connect(_on_brew_submitted)
	brewing.open_herbarium_requested.connect(func(): herbarium.open_book(0))
	brewing.closed.connect(func():
		if phase == "brew":
			phase = "talk"
			_update_action_buttons()
	)
	ui.add_child(brewing)

	# 허브 백과 & 단서 수첩
	herbarium = HerbariumModal.new()
	herbarium.visible = false
	ui.add_child(herbarium)

	# 엔딩 결과 카드 오버레이
	_build_ending_modal(ui)

	# 타이틀 화면
	title_screen = TeaTitleScreen.new()
	title_screen.start_new_game.connect(func():
		TeaState.start_new_run()
		_set_title_visible(false)
		_begin_night(1)
	)
	title_screen.continue_game.connect(func():
		if not TeaState.load_progress():
			TeaState.start_new_run()
		_set_title_visible(false)
		_begin_night(TeaState.current_night)
	)
	ui.add_child(title_screen)

	# 암전 페이드
	fade_rect = ColorRect.new()
	fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_rect.color = Color(0.03, 0.02, 0.05, 0.0)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(fade_rect)


func _build_ending_modal(ui: CanvasLayer) -> void:
	ending_modal = Control.new()
	ending_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	ending_modal.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	TeaThemeBuilder.apply_storybook_theme(ending_modal)
	ending_modal.visible = false
	ui.add_child(ending_modal)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.02, 0.05, 0.72)
	ending_modal.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	ending_modal.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(760, 560)
	card.add_theme_stylebox_override("panel", TeaThemeBuilder.make_pixel_panel(true, 18))
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 10)
	card.add_child(vbox)

	var art_frame := PanelContainer.new()
	art_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	art_frame.add_theme_stylebox_override("panel", TeaThemeBuilder.make_pixel_box(Color("#120A18"), Color("#78350F"), 4, 4))
	vbox.add_child(art_frame)

	ending_art = TextureRect.new()
	ending_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ending_art.custom_minimum_size = Vector2(384, 210)
	ending_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ending_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art_frame.add_child(ending_art)

	ending_title_lbl = Label.new()
	ending_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ending_title_lbl.add_theme_font_size_override("font_size", 24)
	ending_title_lbl.add_theme_color_override("font_color", Color("#92400E"))
	vbox.add_child(ending_title_lbl)

	ending_body_lbl = Label.new()
	ending_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ending_body_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ending_body_lbl.add_theme_font_size_override("font_size", 17)
	ending_body_lbl.add_theme_color_override("font_color", Color("#291811"))
	vbox.add_child(ending_body_lbl)

	ending_stats_lbl = Label.new()
	ending_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ending_stats_lbl.add_theme_font_size_override("font_size", 15)
	ending_stats_lbl.add_theme_color_override("font_color", Color("#475569"))
	vbox.add_child(ending_stats_lbl)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	vbox.add_child(row)

	var book_btn := Button.new()
	book_btn.text = "★ 엔딩 도감 보기"
	book_btn.custom_minimum_size = Vector2(200, 46)
	book_btn.pressed.connect(func():
		ending_modal.visible = false
		herbarium.open_book(2)
	)
	row.add_child(book_btn)

	var again_btn := Button.new()
	again_btn.text = "✦ 1일차부터 새 영업"
	again_btn.custom_minimum_size = Vector2(220, 46)
	again_btn.pressed.connect(func():
		ending_modal.visible = false
		TeaState.start_new_run()
		_begin_night(1)
	)
	row.add_child(again_btn)


func _set_title_visible(show_title: bool) -> void:
	if title_screen != null:
		title_screen.visible = show_title
		if show_title:
			title_screen.refresh_buttons()
	for n in hud_nodes:
		n.visible = not show_title
	if counter != null:
		counter.visible = not show_title


func _play_fade() -> void:
	if fade_rect == null:
		return
	fade_rect.color.a = 0.85
	var tw := create_tween()
	tw.tween_property(fade_rect, "color:a", 0.0, 0.4).set_trans(Tween.TRANS_SINE)


func _begin_night(night_num: int) -> void:
	_play_fade()
	brewing.visible = false
	herbarium.visible = false
	ending_modal.visible = false
	brewing.reset_selection()
	phase = "talk"
	dialog_idx = 0

	var n := TeaData.get_night(night_num)
	title_lbl.text = "✦ %s (04:04)" % str(n["title"])
	counter.set_guest(str(n["guest_id"]), "neutral")
	var lines: Array = n["dialogue"]
	_show_dialogue(str(n["guest_name"]), str(lines[0]))
	_update_action_buttons()


func _update_action_buttons() -> void:
	clue_btn.text = "단서 메모 (%d)" % TeaState.clues_collected.size()
	if ResourceLoader.exists("res://assets/pixel/icons/ui_note.png"):
		clue_btn.icon = load("res://assets/pixel/icons/ui_note.png") as Texture2D
	var n := TeaData.get_night(TeaState.current_night)
	var lines: Array = n["dialogue"]
	if phase == "talk":
		if dialog_idx < lines.size() - 1:
			primary_btn.icon = null
			primary_btn.text = "다음 이야기 (%d/%d) ▶" % [dialog_idx + 1, lines.size()]
		else:
			if ResourceLoader.exists("res://assets/pixel/icons/ui_cup.png"):
				primary_btn.icon = load("res://assets/pixel/icons/ui_cup.png") as Texture2D
			primary_btn.text = "차 조제하기 ▶"
	elif phase == "brew":
		primary_btn.icon = null
		primary_btn.text = "조제대 열림..."
	elif phase == "tasted":
		primary_btn.icon = null
		primary_btn.text = "★ 결말 확인하기 ▶" if TeaState.current_night >= 7 else "다음 밤으로 (%d일차) ▶" % (TeaState.current_night + 1)
	else:
		primary_btn.icon = null
		primary_btn.text = "✦ 새 영업 시작"


func _on_primary_pressed() -> void:
	TeaAudio.play_click()
	if phase == "talk":
		var n := TeaData.get_night(TeaState.current_night)
		var lines: Array = n["dialogue"]
		if dialog_idx < lines.size() - 1:
			dialog_idx += 1
			_show_dialogue(str(n["guest_name"]), str(lines[dialog_idx]))
			_update_action_buttons()
		else:
			phase = "brew"
			brewing.visible = true
			_update_action_buttons()
	elif phase == "tasted":
		if TeaState.current_night >= 7:
			_show_ending()
		else:
			TeaState.advance_night()
			_begin_night(TeaState.current_night)


func _on_brew_submitted(base_id: String, herbs: Array[String], topping_id: String, temp_id: String) -> void:
	var n := TeaData.get_night(TeaState.current_night)
	var res := TeaData.evaluate_brew(TeaState.current_night, base_id, herbs, topping_id, temp_id)
	TeaState.record_brew_result(TeaState.current_night, res)

	var grade := str(res["grade"])
	var col := TeaData.blend_tea_color(base_id, herbs)
	var expr := "happy" if grade == "perfect" else ("weird" if grade == "unexpected" else "neutral")
	counter.show_served_cup(col, expr)
	if grade == "perfect":
		TeaAudio.play_success()
	elif grade == "unexpected":
		TeaAudio.play_weird()
	else:
		TeaAudio.play_cup()

	var badge := "[완벽한 한 잔!]" if grade == "perfect" else ("[색다른 한 잔]" if grade == "partial" else "[기이한 레시피!]")
	_show_dialogue(str(n["guest_name"]), "%s <%s>\n%s" % [badge, str(res["drink_name"]), str(res["reaction"])])
	phase = "tasted"
	_update_action_buttons()


func _show_ending() -> void:
	_finish_typewriter()
	phase = "ending"
	var code := TeaState.determine_ending()
	TeaState.unlock_ending(code)
	TeaAudio.play_bell()

	var art_path := "res://assets/pixel/endings/ending_%s.png" % code.to_lower()
	if ending_art != null and ResourceLoader.exists(art_path):
		ending_art.texture = load(art_path) as Texture2D

	if code == "B":
		ending_title_lbl.text = "★ TRUE ENDING B — 새벽 04:05의 문"
		ending_body_lbl.text = "일곱 밤 동안 손님들의 마음을 녹인 차향과 기억이 하나로 모여, 찻집을 감싸던 짙은 안개가 걷혔다.\n시계탑이 마침내 [04:05] 종을 울리고, 세라는 잃어버렸던 어린 시절의 이름을 품은 채 따스한 아침 햇살 속으로 찻집 문을 열어젖혔다."
	elif code == "C":
		ending_title_lbl.text = "✦ HIDDEN ENDING C — 유쾌한 심야 연금술사"
		ending_body_lbl.text = "기상천외한 차들을 맛본 손님들이 하나둘씩 웃음을 터뜨리며 단골이 되었다!\n비록 안개는 아직 남아 있지만, 심야 찻집 404호는 새벽마다 기묘한 웃음과 실험적인 차향이 끊이지 않는 사랑스러운 아지트가 되었다."
	else:
		ending_title_lbl.text = "✦ ENDING A — 안개의 수호자 (04:04)"
		ending_body_lbl.text = "오늘 밤도 찻집 밖에는 잔잔한 비가 내리고, 종소리와 함께 지친 누군가가 문을 연다.\n세라는 자신의 과거를 조용히 안개 속에 남겨둔 채, 오늘도 길 잃은 이들을 위해 따뜻한 찻주전자를 올린다."

	ending_stats_lbl.text = "완벽한 한 잔: %d/7  ·  기이한 차: %d종  ·  수집 엔딩: %d/3 (%s)" % [
		TeaState.perfect_count, TeaState.weird_drinks.size(), TeaState.endings_unlocked.size(), ", ".join(TeaState.endings_unlocked)
	]
	ending_modal.visible = true
	_update_action_buttons()


func _trigger_debug_solve() -> void:
	if title_screen.visible:
		return
	if herbarium.visible:
		herbarium.visible = false
	if brewing.visible:
		brewing.debug_solve()
		return
	if phase == "talk":
		var n := TeaData.get_night(TeaState.current_night)
		dialog_idx = n["dialogue"].size() - 1
		phase = "brew"
		brewing.visible = true
		brewing.debug_solve()
	elif phase == "tasted":
		_on_primary_pressed()


func _finish_typewriter() -> void:
	if type_tween != null and type_tween.is_running():
		type_tween.kill()
	if dialogue_lbl != null:
		dialogue_lbl.visible_ratio = 1.0


func _show_dialogue(speaker: String, text: String) -> void:
	speaker_lbl.text = "【 %s 】" % speaker
	dialogue_lbl.text = text
	dialogue_lbl.visible_ratio = 0.0
	if type_tween != null and type_tween.is_running():
		type_tween.kill()
	type_tween = create_tween()
	type_tween.tween_property(dialogue_lbl, "visible_ratio", 1.0, clampf(float(text.length()) * 0.012, 0.2, 0.75))
