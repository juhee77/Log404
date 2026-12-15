class_name StageSelectModal
extends Control

# ==============================================================================
# 유리병 의뢰 선택(15종) · 정령 도감(12종) · 진화 도감(12종) 모달
# ==============================================================================
signal bottle_selected(bottle_index: int, sandbox_mode: bool)
signal modal_closed

var current_tab: String = "stages" # "stages" | "spirits" | "evolutions"
var selected_chapter: int = 1
var content_vbox: VBoxContainer
var tab_btns: Dictionary = {}
var chapter_row: HBoxContainer
var chapter_btns: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_shell()
	ThemeBuilder.apply_storybook_theme(self)


func open_modal(tab: String = "stages") -> void:
	current_tab = tab
	visible = true
	_refresh_view()


func close_modal() -> void:
	visible = false
	modal_closed.emit()


func _build_shell() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.04, 0.04, 0.74)
	add_child(dim)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 52)
	margin.add_theme_constant_override("margin_right", 52)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 28)
	add_child(margin)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", ThemeBuilder.make_panel_style(Color(0.09, 0.14, 0.12, 0.97), Color("#D4AF37"), 16, 18, 2))
	margin.add_child(panel)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 10)
	panel.add_child(root_v)

	# 상단 탭 & 닫기 바
	var top_h := HBoxContainer.new()
	top_h.add_theme_constant_override("separation", 8)
	root_v.add_child(top_h)

	for pair in [
		["stages", "의뢰 유리병 (15)"],
		["spirits", "정령 도감 (12)"],
		["evolutions", "지형 진화 (12)"]
	]:
		var btn := Button.new()
		btn.text = pair[1]
		btn.custom_minimum_size = Vector2(180, 40)
		var key: String = pair[0]
		btn.pressed.connect(func():
			SoundManager.play_click()
			current_tab = key
			_refresh_view()
		)
		top_h.add_child(btn)
		tab_btns[key] = btn

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_h.add_child(spacer)

	var close_btn := Button.new()
	close_btn.text = "✕ 닫기"
	close_btn.custom_minimum_size = Vector2(96, 40)
	close_btn.pressed.connect(func():
		SoundManager.play_click()
		close_modal()
	)
	top_h.add_child(close_btn)

	# 챕터 선택 바 (의뢰 탭 전용)
	chapter_row = HBoxContainer.new()
	chapter_row.add_theme_constant_override("separation", 8)
	root_v.add_child(chapter_row)

	for ch in [
		[1, "Ch.1 숲의 시작 (1~5)"],
		[2, "Ch.2 밤빛의 비밀 (6~10)"],
		[3, "Ch.3 404 공방 걸작 (11~15)"]
	]:
		var ch_btn := Button.new()
		ch_btn.text = ch[1]
		ch_btn.custom_minimum_size = Vector2(215, 36)
		var ch_num: int = ch[0]
		ch_btn.pressed.connect(func():
			SoundManager.play_click()
			selected_chapter = ch_num
			_refresh_view()
		)
		chapter_row.add_child(ch_btn)
		chapter_btns[ch_num] = ch_btn

	root_v.add_child(HSeparator.new())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_v.add_child(scroll)

	content_vbox = VBoxContainer.new()
	content_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_vbox.add_theme_constant_override("separation", 10)
	scroll.add_child(content_vbox)


func _refresh_view() -> void:
	for k in tab_btns.keys():
		var b: Button = tab_btns[k]
		b.modulate = Color("#FDE68A") if k == current_tab else Color(0.8, 0.85, 0.82)

	chapter_row.visible = (current_tab == "stages")
	for ch in chapter_btns.keys():
		var cb: Button = chapter_btns[ch]
		cb.modulate = Color("#86EFAC") if int(ch) == selected_chapter else Color(0.8, 0.85, 0.82)

	for child in content_vbox.get_children():
		child.queue_free()

	if current_tab == "stages":
		_populate_stages()
	elif current_tab == "spirits":
		_populate_spirits()
	else:
		_populate_evolutions()


func _populate_stages() -> void:
	for raw_b in GameData.bottles:
		var b: Dictionary = raw_b
		if int(b.get("chapter", 1)) != selected_chapter:
			continue
		var idx := int(b.get("index", 1))
		var b_id := str(b.get("id", ""))
		var stars := GameState.get_bottle_stars(b_id)
		var unlocked := GameState.is_bottle_unlocked(idx)

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", ThemeBuilder.make_panel_style(Color(0.13, 0.19, 0.17, 0.92), Color("#C59B43") if unlocked else Color("#475569"), 10, 12, 2))
		content_vbox.add_child(card)

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 14)
		card.add_child(hbox)

		var star_lbl := Label.new()
		star_lbl.custom_minimum_size = Vector2(96, 0)
		star_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		star_lbl.add_theme_font_size_override("font_size", 22)
		star_lbl.add_theme_color_override("font_color", Color("#FDE047") if stars > 0 else Color("#64748B"))
		star_lbl.text = "%s%s" % ["★".repeat(stars), "☆".repeat(3 - stars)]
		hbox.add_child(star_lbl)

		var info_v := VBoxContainer.new()
		info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hbox.add_child(info_v)

		var name_lbl := Label.new()
		name_lbl.add_theme_font_size_override("font_size", 20)
		name_lbl.add_theme_color_override("font_color", Color("#FFFBEB") if unlocked else Color("#94A3B8"))
		name_lbl.text = "#%d %s  ·  의뢰인: %s" % [idx, str(b.get("name", "")), str(b.get("client", ""))]
		info_v.add_child(name_lbl)

		var req_lbl := Label.new()
		req_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		req_lbl.add_theme_font_size_override("font_size", 16)
		req_lbl.add_theme_color_override("font_color", Color("#CBD5E1"))
		req_lbl.text = str(b.get("request_text", ""))
		info_v.add_child(req_lbl)

		var btn_play := Button.new()
		btn_play.text = "의뢰 시작" if unlocked else "잠김"
		btn_play.disabled = not unlocked
		btn_play.custom_minimum_size = Vector2(118, 42)
		btn_play.pressed.connect(func():
			SoundManager.play_click()
			visible = false
			bottle_selected.emit(idx, false)
		)
		hbox.add_child(btn_play)

		var btn_sb := Button.new()
		btn_sb.text = "자유 공방"
		btn_sb.custom_minimum_size = Vector2(112, 42)
		btn_sb.pressed.connect(func():
			SoundManager.play_click()
			visible = false
			bottle_selected.emit(idx, true)
		)
		hbox.add_child(btn_sb)


func _populate_spirits() -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	content_vbox.add_child(grid)

	for raw_s in GameData.spirits:
		var sp: Dictionary = raw_s
		var sp_id := str(sp.get("id", ""))
		var found := GameState.discovered_spirits.has(sp_id)

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", ThemeBuilder.make_panel_style(Color(0.12, 0.18, 0.16, 0.92), Color("#86EFAC") if found else Color("#475569"), 10, 12, 2))
		grid.add_child(card)

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 12)
		card.add_child(hbox)

		var badge := MiniVectorBadge.new()
		badge.configure_spirit(sp_id, Vector2(56, 56), true)
		badge.modulate = Color.WHITE if found else Color(0.25, 0.28, 0.30, 0.65)
		hbox.add_child(badge)

		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hbox.add_child(v)

		var title := Label.new()
		title.add_theme_font_size_override("font_size", 19)
		title.add_theme_color_override("font_color", Color("#FEF08A") if found else Color("#94A3B8"))
		title.text = str(sp.get("name", "")) if found else ("??? (미발견 정령)")
		v.add_child(title)

		var cond := Label.new()
		cond.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cond.add_theme_font_size_override("font_size", 15)
		cond.add_theme_color_override("font_color", Color("#A7F3D0"))
		cond.text = "조건: " + str(sp.get("condition_text", ""))
		v.add_child(cond)

		var desc := Label.new()
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.add_theme_font_size_override("font_size", 15)
		desc.add_theme_color_override("font_color", Color("#E2E8F0"))
		desc.text = str(sp.get("flavor", "")) if found else "조건을 맞춰 유리병에 초대해 보세요."
		v.add_child(desc)


func _populate_evolutions() -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	content_vbox.add_child(grid)

	for raw_e in GameData.evolutions:
		var ev: Dictionary = raw_e
		var ev_id := str(ev.get("id", ""))
		var found := GameState.discovered_evolutions.has(ev_id)
		var tile_info := GameData.get_tile(ev_id)

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", ThemeBuilder.make_panel_style(Color(0.12, 0.18, 0.16, 0.92), Color("#FDE68A") if found else Color("#475569"), 10, 12, 2))
		grid.add_child(card)

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 12)
		card.add_child(hbox)

		var badge := MiniVectorBadge.new()
		badge.configure_tile(ev_id, GameData.tiles_by_id, Vector2(56, 56))
		badge.modulate = Color.WHITE if found else Color(0.45, 0.48, 0.50, 0.75)
		hbox.add_child(badge)

		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hbox.add_child(v)

		var title := Label.new()
		title.add_theme_font_size_override("font_size", 19)
		title.add_theme_color_override("font_color", Color("#FFFBEB"))
		var status_tag := "✦ 발견" if found else "조합 힌트"
		title.text = "%s (%d점 · %s)" % [str(ev.get("name", "")), int(tile_info.get("score", 4)), status_tag]
		v.add_child(title)

		var formula := Label.new()
		formula.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		formula.add_theme_font_size_override("font_size", 15)
		formula.add_theme_color_override("font_color", Color("#FDE68A"))
		formula.text = str(ev.get("formula_text", ""))
		v.add_child(formula)
