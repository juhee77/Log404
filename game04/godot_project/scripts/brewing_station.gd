class_name BrewingStation
extends Control

signal brew_submitted(base_id: String, herbs: Array[String], topping_id: String, temp_id: String)
signal open_herbarium_requested
signal closed

class CupPreviewCanvas extends Control:
	var tea_color: Color = Color("#8B3A2B")
	var anim_time: float = 0.0

	func _ready() -> void:
		custom_minimum_size = Vector2(78, 74)

	func _process(delta: float) -> void:
		if visible:
			anim_time += delta
			queue_redraw()

	func _draw() -> void:
		var c := size * 0.5 + Vector2(0, 6)
		draw_rect(Rect2(c.x - 24, c.y - 16, 48, 30), Color("#FFFBEB"))
		draw_rect(Rect2(c.x - 24, c.y - 16, 48, 30), Color("#D4AF37"), false, 2.0)
		draw_rect(Rect2(c.x - 20, c.y - 14, 40, 12), tea_color)
		draw_arc(Vector2(c.x + 24, c.y - 2), 9.0, -PI * 0.5, PI * 0.5, 8, Color("#FFFBEB"), 3.0)
		for i in range(3):
			var sy := c.y - 22.0 - fmod(anim_time * 16.0 + float(i) * 10.0, 22.0)
			draw_circle(Vector2(c.x - 8 + float(i) * 8, sy), 3.0, Color(1.0, 0.98, 0.85, 0.45))


var selected_base: String = "black"
var selected_herbs: Array[String] = []
var selected_topping: String = "honey"
var selected_temp: String = "mid"

var cup_preview: CupPreviewCanvas
var summary_lbl: Label
var base_btns: Dictionary = {}
var herb_btns: Dictionary = {}
var top_btns: Dictionary = {}
var temp_btns: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.02, 0.06, 0.55)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.offset_top = 56
	center.offset_bottom = -142
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(820, 495)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.11, 0.07, 0.13, 0.96)
	style.border_color = Color("#D4AF37")
	style.set_border_width_all(3)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	panel.add_child(root)

	# 상단 헤더 + 실시간 찻잔 미리보기
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	root.add_child(head)

	cup_preview = CupPreviewCanvas.new()
	head.add_child(cup_preview)

	summary_lbl = Label.new()
	summary_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary_lbl.add_theme_font_size_override("font_size", 19)
	summary_lbl.add_theme_color_override("font_color", Color("#FDE68A"))
	head.add_child(summary_lbl)

	var dict_btn := Button.new()
	dict_btn.text = "도감 보기"
	dict_btn.custom_minimum_size = Vector2(106, 40)
	dict_btn.pressed.connect(func():
		TeaAudio.play_click()
		open_herbarium_requested.emit()
	)
	head.add_child(dict_btn)

	var dbg_btn := Button.new()
	dbg_btn.text = "★ 정답"
	dbg_btn.custom_minimum_size = Vector2(96, 40)
	dbg_btn.pressed.connect(debug_solve)
	head.add_child(dbg_btn)

	var close_btn := Button.new()
	close_btn.text = "카운터로"
	close_btn.custom_minimum_size = Vector2(102, 40)
	close_btn.pressed.connect(func():
		TeaAudio.play_click()
		visible = false
		closed.emit()
	)
	head.add_child(close_btn)

	root.add_child(HSeparator.new())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)

	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	scroll.add_child(body)

	# STEP 1: 베이스 찻잎 (4종)
	body.add_child(_sec_title("1. 베이스 찻잎 (1개 선택)"))
	var base_row := HBoxContainer.new()
	base_row.alignment = BoxContainer.ALIGNMENT_CENTER
	base_row.add_theme_constant_override("separation", 8)
	body.add_child(base_row)
	for b in TeaData.BASES:
		var bid := str(b["id"])
		var btn := Button.new()
		btn.text = "%s\n(%s)" % [str(b["name"]), str(b["tag"])]
		btn.custom_minimum_size = Vector2(184, 56)
		btn.add_theme_font_size_override("font_size", 17)
		btn.pressed.connect(func():
			TeaAudio.play_click()
			selected_base = bid
			_refresh()
		)
		base_row.add_child(btn)
		base_btns[bid] = btn

	# STEP 2: 동화 허브 (8종 중 최대 2개)
	body.add_child(_sec_title("2. 비밀 허브 (최대 2개 조합)"))
	var herb_grid := GridContainer.new()
	herb_grid.columns = 4
	herb_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	herb_grid.add_theme_constant_override("h_separation", 8)
	herb_grid.add_theme_constant_override("v_separation", 8)
	body.add_child(herb_grid)
	for h in TeaData.HERBS:
		var hid := str(h["id"])
		var btn := Button.new()
		btn.text = "✦ %s\n(%s)" % [str(h["name"]), str(h["tag"])]
		btn.custom_minimum_size = Vector2(184, 54)
		btn.add_theme_font_size_override("font_size", 17)
		btn.pressed.connect(func(): _toggle_herb(hid))
		herb_grid.add_child(btn)
		herb_btns[hid] = btn

	# STEP 3: 별빛 토핑 & 물 온도
	var row3 := HBoxContainer.new()
	row3.alignment = BoxContainer.ALIGNMENT_CENTER
	row3.add_theme_constant_override("separation", 18)
	body.add_child(row3)

	var top_col := VBoxContainer.new()
	top_col.add_theme_constant_override("separation", 6)
	row3.add_child(top_col)
	top_col.add_child(_sec_title("3-A. 별빛 토핑"))
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 6)
	top_col.add_child(top_row)
	for tp in TeaData.TOPPINGS:
		var tid := str(tp["id"])
		var btn := Button.new()
		btn.text = "%s\n(%s)" % [str(tp["name"]), str(tp["tag"])]
		btn.custom_minimum_size = Vector2(118, 52)
		btn.add_theme_font_size_override("font_size", 16)
		btn.pressed.connect(func():
			TeaAudio.play_click()
			selected_topping = tid
			_refresh()
		)
		top_row.add_child(btn)
		top_btns[tid] = btn

	var tmp_col := VBoxContainer.new()
	tmp_col.add_theme_constant_override("separation", 6)
	row3.add_child(tmp_col)
	tmp_col.add_child(_sec_title("3-B. 물 온도"))
	var tmp_row := HBoxContainer.new()
	tmp_row.add_theme_constant_override("separation", 6)
	tmp_col.add_child(tmp_row)
	for tm in TeaData.TEMPS:
		var mid := str(tm["id"])
		var btn := Button.new()
		btn.text = str(tm["name"])
		btn.custom_minimum_size = Vector2(118, 52)
		btn.add_theme_font_size_override("font_size", 16)
		btn.pressed.connect(func():
			TeaAudio.play_click()
			selected_temp = mid
			_refresh()
		)
		tmp_row.add_child(btn)
		temp_btns[mid] = btn

	# 하단 액션 바
	var act := HBoxContainer.new()
	act.alignment = BoxContainer.ALIGNMENT_CENTER
	act.add_theme_constant_override("separation", 14)
	root.add_child(act)

	var clear_btn := Button.new()
	clear_btn.text = "허브 비우기"
	clear_btn.custom_minimum_size = Vector2(150, 44)
	clear_btn.pressed.connect(func():
		TeaAudio.play_click()
		selected_herbs.clear()
		_refresh()
	)
	act.add_child(clear_btn)

	var serve_btn := Button.new()
	serve_btn.text = "☕ 차 우려내어 대접하기 ▶"
	serve_btn.custom_minimum_size = Vector2(300, 44)
	serve_btn.pressed.connect(func():
		TeaAudio.play_pour()
		visible = false
		brew_submitted.emit(selected_base, selected_herbs.duplicate(), selected_topping, selected_temp)
	)
	act.add_child(serve_btn)

	TeaThemeBuilder.apply_storybook_theme(self)
	_refresh()


func reset_selection() -> void:
	selected_base = "black"
	selected_herbs = []
	selected_topping = "honey"
	selected_temp = "mid"
	_refresh()


func debug_solve() -> void:
	var n := TeaData.get_night(TeaState.current_night)
	selected_base = str(n["perfect_base"])
	selected_herbs = []
	for hid in n["perfect_herbs"]:
		selected_herbs.append(str(hid))
	selected_topping = str(n["perfect_topping"])
	selected_temp = str(n["perfect_temp"])
	_refresh()
	TeaAudio.play_pour()
	visible = false
	brew_submitted.emit(selected_base, selected_herbs.duplicate(), selected_topping, selected_temp)


func _sec_title(txt: String) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_color_override("font_color", Color("#CBD5E1"))
	return l


func _toggle_herb(hid: String) -> void:
	TeaAudio.play_click()
	if selected_herbs.has(hid):
		selected_herbs.erase(hid)
	else:
		if selected_herbs.size() >= 2:
			selected_herbs.remove_at(0)
		selected_herbs.append(hid)
	_refresh()


func _refresh() -> void:
	for bid in base_btns.keys():
		base_btns[bid].modulate = Color("#FEF08A") if bid == selected_base else Color.WHITE
	for hid in herb_btns.keys():
		herb_btns[hid].modulate = Color("#86EFAC") if selected_herbs.has(hid) else Color.WHITE
	for tid in top_btns.keys():
		top_btns[tid].modulate = Color("#FEF08A") if tid == selected_topping else Color.WHITE
	for mid in temp_btns.keys():
		temp_btns[mid].modulate = Color("#FEF08A") if mid == selected_temp else Color.WHITE

	var b_name := str(TeaData.get_base(selected_base).get("name", ""))
	var h_names: Array[String] = []
	for hid in selected_herbs:
		h_names.append(str(TeaData.get_herb(hid).get("name", hid)))
	var h_str := ", ".join(h_names) if not h_names.is_empty() else "없음"
	summary_lbl.text = "조제 중인 차: %s + [%s] (%d/2)" % [b_name, h_str, selected_herbs.size()]
	if cup_preview != null:
		cup_preview.tea_color = TeaData.blend_tea_color(selected_base, selected_herbs)
		cup_preview.queue_redraw()
