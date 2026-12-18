class_name HerbariumModal
extends Control

var active_tab: int = 0
var tab_btns: Array[Button] = []
var body_box: VBoxContainer

const ENDINGS_INFO: Array[Dictionary] = [
	{"code": "A", "title": "✦ Ending A — 안개의 수호자", "cond": "기본 엔딩 (안개 낀 04:04 찻집의 영원한 주인으로 남기)"},
	{"code": "B", "title": "★ True Ending B — 새벽 04:05의 문", "cond": "조건: 7밤 중 5밤 이상 완벽한 차(Perfect) 대접 후 최종 밤 완료"},
	{"code": "C", "title": "✦ Hidden Ending C — 유쾌한 연금술사", "cond": "조건: '기이한 차'를 2회 이상 만들어 색다른 심야 아지트 완성"}
]


func _load_icon(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.02, 0.06, 0.65)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.offset_top = 56
	center.offset_bottom = -142
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(800, 495)
	panel.add_theme_stylebox_override("panel", TeaThemeBuilder.make_pixel_panel(false, 16))
	center.add_child(panel)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	panel.add_child(root)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	root.add_child(head)

	var tl := Label.new()
	tl.text = "세라의 허브 백과 & 추리 수첩"
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tl.add_theme_font_size_override("font_size", 24)
	tl.add_theme_color_override("font_color", Color("#FDE68A"))
	head.add_child(tl)

	var close_btn := Button.new()
	close_btn.text = "닫기"
	close_btn.custom_minimum_size = Vector2(96, 38)
	close_btn.pressed.connect(func():
		TeaAudio.play_click()
		visible = false
	)
	head.add_child(close_btn)

	var tab_row := HBoxContainer.new()
	tab_row.alignment = BoxContainer.ALIGNMENT_CENTER
	tab_row.add_theme_constant_override("separation", 10)
	root.add_child(tab_row)

	var tab_specs := [
		{"title": "허브 · 찻잎 도감", "icon": "res://assets/pixel/icons/ui_book.png"},
		{"title": "손님 단서 메모", "icon": "res://assets/pixel/icons/ui_note.png"},
		{"title": "엔딩 & 기이한 차", "icon": "res://assets/pixel/icons/ui_star.png"},
	]
	for i in range(3):
		var btn := Button.new()
		btn.text = str(tab_specs[i]["title"])
		btn.icon = _load_icon(str(tab_specs[i]["icon"]))
		btn.custom_minimum_size = Vector2(226, 40)
		btn.pressed.connect(_select_tab.bind(i))
		tab_row.add_child(btn)
		tab_btns.append(btn)

	root.add_child(HSeparator.new())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)

	body_box = VBoxContainer.new()
	body_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_box.add_theme_constant_override("separation", 8)
	scroll.add_child(body_box)

	TeaThemeBuilder.apply_storybook_theme(self)


func open_book(tab_idx: int = 0) -> void:
	visible = true
	_select_tab(tab_idx)


func _select_tab(idx: int) -> void:
	TeaAudio.play_click()
	active_tab = idx
	for i in range(tab_btns.size()):
		tab_btns[i].modulate = Color("#FEF08A") if i == idx else Color.WHITE
	for c in body_box.get_children():
		c.queue_free()

	if idx == 0:
		_build_herb_encyclopedia()
	elif idx == 1:
		_build_clues_page()
	else:
		_build_endings_page()


func _card(is_dark: bool = false) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", TeaThemeBuilder.make_pixel_panel(not is_dark, 10))
	return p


func _add_icon_row(card: PanelContainer, icon_path: String, text: String, text_col: Color) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	card.add_child(hb)

	var tex := _load_icon(icon_path)
	if tex != null:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.custom_minimum_size = Vector2(32, 32)
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hb.add_child(tr)

	var lbl := Label.new()
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", text_col)
	lbl.text = text
	hb.add_child(lbl)


func _build_herb_encyclopedia() -> void:
	var sec1 := _card(true)
	var l1 := Label.new()
	l1.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l1.add_theme_font_size_override("font_size", 17)
	l1.add_theme_color_override("font_color", Color("#FDE68A"))
	l1.text = "● 베이스 찻잎 4종 & 물 온도 주의사항"
	sec1.add_child(l1)
	body_box.add_child(sec1)

	for b in TeaData.BASES:
		var c := _card()
		_add_icon_row(c, "res://assets/pixel/icons/base_%s.png" % str(b["id"]), "%s [%s] — %s" % [str(b["name"]), str(b["tag"]), str(b["desc"])], Color("#291811"))
		body_box.add_child(c)

	var sec2 := _card(true)
	var l2 := Label.new()
	l2.add_theme_font_size_override("font_size", 17)
	l2.add_theme_color_override("font_color", Color("#86EFAC"))
	l2.text = "● 동화 허브 8종 (효능과 향기)"
	sec2.add_child(l2)
	body_box.add_child(sec2)

	for h in TeaData.HERBS:
		var c := _card()
		_add_icon_row(c, "res://assets/pixel/icons/herb_%s.png" % str(h["id"]), "%s [%s] — %s" % [str(h["name"]), str(h["tag"]), str(h["desc"])], Color("#291811"))
		body_box.add_child(c)


func _build_clues_page() -> void:
	var top := _card(true)
	var tl := Label.new()
	tl.add_theme_font_size_override("font_size", 17)
	tl.add_theme_color_override("font_color", Color("#FDE68A"))
	tl.text = "현재 영업: %d일차 / 7일차   ·   완벽한 한 잔: %d잔" % [TeaState.current_night, TeaState.perfect_count]
	top.add_child(tl)
	body_box.add_child(top)

	var p := _card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	p.add_child(col)
	for clue in TeaState.clues_collected:
		var lbl := Label.new()
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 16)
		lbl.add_theme_color_override("font_color", Color("#291811"))
		lbl.text = "• %s" % clue
		col.add_child(lbl)
	body_box.add_child(p)


func _build_endings_page() -> void:
	var sum_c := _card(true)
	var sl := Label.new()
	sl.add_theme_font_size_override("font_size", 17)
	sl.add_theme_color_override("font_color", Color("#FDE68A"))
	sl.text = "해금한 엔딩: %d / 3   |   수집한 기이한 차: %d종" % [TeaState.endings_unlocked.size(), TeaState.weird_drinks.size()]
	sum_c.add_child(sl)
	body_box.add_child(sum_c)

	for e in ENDINGS_INFO:
		var code := str(e["code"])
		var ok := TeaState.endings_unlocked.has(code)
		var c := _card(not ok)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		c.add_child(hb)

		var art_path := "res://assets/pixel/endings/ending_%s.png" % code.to_lower()
		var tex := _load_icon(art_path)
		if tex != null:
			var tr := TextureRect.new()
			tr.texture = tex
			tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tr.custom_minimum_size = Vector2(96, 54)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.modulate = Color.WHITE if ok else Color(0.25, 0.25, 0.35, 0.7)
			hb.add_child(tr)

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 16)
		lbl.add_theme_color_override("font_color", Color("#166534") if ok else Color("#CBD5E1"))
		lbl.text = ("✓ %s — 해금 완료!" % str(e["title"])) if ok else ("[잠김] %s\n   %s" % [str(e["title"]), str(e["cond"])])
		hb.add_child(lbl)
		body_box.add_child(c)
