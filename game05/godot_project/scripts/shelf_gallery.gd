class_name ShelfGallery
extends Control

# ==============================================================================
# 공방 우드 선반 진열장 & 무드 포토 감상실
# ==============================================================================
signal gallery_closed
signal revisit_bottle(bottle_id: String, sandbox_mode: bool)

var grid: GridContainer
var detail_overlay: PanelContainer
var detail_preview: MiniVectorBadge
var detail_title: Label
var detail_info: Label
var active_snapshot: Dictionary = {}
var mood_lbl: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()
	ThemeBuilder.apply_storybook_theme(self)


func open_gallery() -> void:
	visible = true
	detail_overlay.visible = false
	_refresh_grid()


func close_gallery() -> void:
	visible = false
	gallery_closed.emit()


func _build_ui() -> void:
	var bg_path := "res://assets/images/backgrounds/shelf_bg.png"
	if ResourceLoader.exists(bg_path):
		var bg_tex := TextureRect.new()
		bg_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg_tex.texture = load(bg_path)
		bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		add_child(bg_tex)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("#160E09", 0.38)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 48)
	margin.add_theme_constant_override("margin_right", 48)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)

	var top_h := HBoxContainer.new()
	top_h.add_theme_constant_override("separation", 10)
	vbox.add_child(top_h)

	var title := Label.new()
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color("#FDE68A"))
	title.text = "✦ 404 공방 우드 선반 진열장 ✦"
	top_h.add_child(title)

	mood_lbl = Label.new()
	mood_lbl.add_theme_font_size_override("font_size", 17)
	mood_lbl.add_theme_color_override("font_color", Color("#A7F3D0"))
	top_h.add_child(mood_lbl)

	for m_pair in [["dawn_moon", "새벽 달빛"], ["sunset", "노을 빛"], ["firefly", "반딧불 밤"]]:
		var mb := Button.new()
		mb.text = m_pair[1]
		mb.custom_minimum_size = Vector2(104, 38)
		var m_id: String = m_pair[0]
		mb.pressed.connect(func():
			SoundManager.play_click()
			GameState.set_mood(m_id)
			_apply_mood_to_all(m_id)
		)
		top_h.add_child(mb)

	var close_btn := Button.new()
	close_btn.text = "✕ 돌아가기"
	close_btn.custom_minimum_size = Vector2(114, 38)
	close_btn.pressed.connect(func():
		SoundManager.play_click()
		close_gallery()
	)
	top_h.add_child(close_btn)

	vbox.add_child(HSeparator.new())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	grid = GridContainer.new()
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 16)
	scroll.add_child(grid)

	# 감상 포토 확대 모달
	detail_overlay = PanelContainer.new()
	detail_overlay.set_anchors_preset(Control.PRESET_CENTER)
	detail_overlay.custom_minimum_size = Vector2(560, 440)
	detail_overlay.offset_left = -280
	detail_overlay.offset_right = 280
	detail_overlay.offset_top = -220
	detail_overlay.offset_bottom = 220
	detail_overlay.add_theme_stylebox_override("panel", ThemeBuilder.make_panel_style(Color(0.08, 0.12, 0.11, 0.98), Color("#D4AF37"), 18, 20, 3))
	detail_overlay.visible = false
	add_child(detail_overlay)

	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 10)
	detail_overlay.add_child(dv)

	detail_title = Label.new()
	detail_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail_title.add_theme_font_size_override("font_size", 24)
	detail_title.add_theme_color_override("font_color", Color("#FDE68A"))
	dv.add_child(detail_title)

	detail_preview = MiniVectorBadge.new()
	detail_preview.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	detail_preview.custom_minimum_size = Vector2(280, 230)
	dv.add_child(detail_preview)

	detail_info = Label.new()
	detail_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_info.add_theme_font_size_override("font_size", 17)
	detail_info.add_theme_color_override("font_color", Color("#E2E8F0"))
	dv.add_child(detail_info)

	var dh := HBoxContainer.new()
	dh.alignment = BoxContainer.ALIGNMENT_CENTER
	dh.add_theme_constant_override("separation", 12)
	dv.add_child(dh)

	var revisit_btn := Button.new()
	revisit_btn.text = "이 유리병 다시 꾸미기"
	revisit_btn.custom_minimum_size = Vector2(200, 40)
	revisit_btn.pressed.connect(func():
		SoundManager.play_click()
		detail_overlay.visible = false
		visible = false
		revisit_bottle.emit(str(active_snapshot.get("bottle_id", "bottle_01")), bool(active_snapshot.get("is_sandbox", false)))
	)
	dh.add_child(revisit_btn)

	var dclose := Button.new()
	dclose.text = "닫기"
	dclose.custom_minimum_size = Vector2(100, 40)
	dclose.pressed.connect(func():
		SoundManager.play_click()
		detail_overlay.visible = false
	)
	dh.add_child(dclose)


func _apply_mood_to_all(mood_id: String) -> void:
	_update_mood_label(mood_id)
	for child in grid.get_children():
		for sub in child.find_children("*", "MiniVectorBadge", true, false):
			var b := sub as MiniVectorBadge
			var snap: Dictionary = b.bottle_snapshot.duplicate(true)
			snap["mood"] = mood_id
			b.configure_bottle(snap, GameData.tiles_by_id, Vector2(160, 145))
	if detail_overlay.visible and not active_snapshot.is_empty():
		active_snapshot["mood"] = mood_id
		detail_preview.configure_bottle(active_snapshot, GameData.tiles_by_id, Vector2(280, 230))


func _update_mood_label(mood_id: String) -> void:
	var label_map := {"dawn_moon": "새벽 달빛", "sunset": "노을 빛", "firefly": "반딧불 밤"}
	mood_lbl.text = "조명: " + str(label_map.get(mood_id, "새벽 달빛"))


func _refresh_grid() -> void:
	_update_mood_label(GameState.current_mood)
	for child in grid.get_children():
		child.queue_free()

	var keys := GameState.shelf_terrariums.keys()
	keys.sort()

	if keys.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "아직 진열된 유리병이 없습니다. 의뢰를 완료하거나 무한 공방에서 작품을 저장해 보세요!"
		empty_lbl.add_theme_color_override("font_color", Color("#CBD5E1"))
		grid.add_child(empty_lbl)
		return

	for k in keys:
		var snap: Dictionary = GameState.shelf_terrariums[k].duplicate(true)
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", ThemeBuilder.make_panel_style(Color(0.22, 0.15, 0.11, 0.94), Color("#C59B43"), 12, 10, 2))
		grid.add_child(card)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 6)
		card.add_child(cv)

		var badge := MiniVectorBadge.new()
		badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		badge.configure_bottle(snap, GameData.tiles_by_id, Vector2(160, 145))
		cv.add_child(badge)

		var name_lbl := Label.new()
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.add_theme_font_size_override("font_size", 18)
		name_lbl.add_theme_color_override("font_color", Color("#FFFBEB"))
		name_lbl.text = str(snap.get("name", "유리병"))
		cv.add_child(name_lbl)

		var stars := int(snap.get("stars", 0))
		var sub_lbl := Label.new()
		sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub_lbl.add_theme_font_size_override("font_size", 15)
		sub_lbl.add_theme_color_override("font_color", Color("#FDE047"))
		var tag := "자유 공방" if bool(snap.get("is_sandbox", false)) else ("★".repeat(stars) + "☆".repeat(3 - stars))
		sub_lbl.text = "%s · %d점" % [tag, int(snap.get("score", 0))]
		cv.add_child(sub_lbl)

		var inspect_btn := Button.new()
		inspect_btn.text = "자세히 감상"
		inspect_btn.custom_minimum_size = Vector2(0, 34)
		inspect_btn.pressed.connect(func():
			SoundManager.play_click()
			_open_detail(snap)
		)
		cv.add_child(inspect_btn)


func _open_detail(snap: Dictionary) -> void:
	active_snapshot = snap.duplicate(true)
	detail_title.text = "✦ %s ✦" % str(snap.get("name", "유리병"))
	detail_preview.configure_bottle(active_snapshot, GameData.tiles_by_id, Vector2(280, 230))
	var sp_names: Array[String] = []
	for sid in snap.get("spirits", []):
		var sp: Dictionary = GameData.spirits_by_id.get(str(sid), {})
		if not sp.is_empty():
			sp_names.append(str(sp["name"]))
	var sp_text := "함께 사는 정령: " + (", ".join(sp_names) if not sp_names.is_empty() else "없음")
	detail_info.text = "생태 점수: %d점  |  %s" % [int(snap.get("score", 0)), sp_text]
	detail_overlay.visible = true
