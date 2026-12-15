class_name TitleScreen
extends Control

signal start_new_game
signal continue_game

var anim_time: float = 0.0
var stars: Array[Dictionary] = []
var continue_btn: Button
var endings_lbl: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_viewport().size_changed.connect(queue_redraw)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_init_stars()
	_build_ui()
	ThemeBuilder.apply_storybook_theme(self)


func _init_stars() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4040
	stars.clear()
	for i in range(95):
		stars.append({
			"x": rng.randf(),
			"y": rng.randf(),
			"r": rng.randf_range(1.1, 3.0),
			"phase": rng.randf_range(0.0, TAU)
		})


func _process(delta: float) -> void:
	if not visible:
		return
	anim_time += delta
	queue_redraw()


func refresh_continue_button() -> void:
	if continue_btn != null:
		continue_btn.visible = GameState.has_save_file()
	if endings_lbl != null:
		var cnt := GameState.endings_unlocked.size()
		endings_lbl.visible = cnt > 0
		endings_lbl.text = "✦ 수집한 엔딩: %d / 5 (%s) ✦" % [cnt, ", ".join(GameState.endings_unlocked)]


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_polygon(
		PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([Color("#060B1E"), Color("#060B1E"), Color("#1E1B4B"), Color("#1E1B4B")])
	)

	# 반짝이는 밤하늘 별
	for s in stars:
		var sx := fmod(float(s["x"]) * size.x - anim_time * 10.0 + size.x * 4.0, size.x)
		var sy := float(s["y"]) * size.y
		var tw := 0.4 + 0.6 * sin(anim_time * 2.4 + float(s["phase"]))
		draw_circle(Vector2(sx, sy), float(s["r"]), Color(1.0, 0.96, 0.84, tw))

	# 중앙 은은한 황금 달빛 후광
	var c := size * 0.5
	draw_circle(c + Vector2(0, -110), 190.0, Color(0.99, 0.9, 0.54, 0.06))
	draw_circle(c + Vector2(0, -110), 105.0, Color(0.99, 0.9, 0.54, 0.09))

	# 하단 은하수 철로 실루엣
	var rail_y := size.y - 46.0
	draw_line(Vector2(0, rail_y), Vector2(size.x, rail_y), Color("#D4AF37", 0.45), 3.0)
	draw_line(Vector2(0, rail_y + 12.0), Vector2(size.x, rail_y + 12.0), Color("#D4AF37", 0.28), 2.0)


func _build_ui() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(620, 380)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.07, 0.14, 0.84)
	style.border_color = Color("#D4AF37")
	style.set_border_width_all(3)
	style.set_corner_radius_all(16)
	style.set_content_margin_all(28)
	card.add_theme_stylebox_override("panel", style)
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 14)
	card.add_child(vbox)

	var clock_lbl := Label.new()
	clock_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clock_lbl.add_theme_font_size_override("font_size", 20)
	clock_lbl.add_theme_color_override("font_color", Color("#FDE68A"))
	clock_lbl.text = "✦  04 : 04  ·  NOCTURNE EXPRESS  ✦"
	vbox.add_child(clock_lbl)

	var title_lbl := Label.new()
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 42)
	title_lbl.add_theme_color_override("font_color", Color("#FFFBEB"))
	title_lbl.text = "별빛 야간열차 404호"
	vbox.add_child(title_lbl)

	var sub_lbl := Label.new()
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.add_theme_font_size_override("font_size", 20)
	sub_lbl.add_theme_color_override("font_color", Color("#CBD5E1"))
	sub_lbl.text = "기억을 잃은 여행자와 태엽 참새의 동화풍 방탈출 미스터리"
	vbox.add_child(sub_lbl)

	vbox.add_child(HSeparator.new())

	continue_btn = Button.new()
	continue_btn.text = "▶ 이어서 여행하기 (저장된 진행 불러오기)"
	continue_btn.custom_minimum_size = Vector2(400, 54)
	continue_btn.add_theme_font_size_override("font_size", 21)
	continue_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	continue_btn.visible = GameState.has_save_file()
	continue_btn.pressed.connect(func():
		SoundManager.play_success()
		continue_game.emit()
	)
	vbox.add_child(continue_btn)

	var new_btn := Button.new()
	new_btn.text = "✦ 처음부터 여행 시작 (Ch.1 — 5호차)"
	new_btn.custom_minimum_size = Vector2(400, 54)
	new_btn.add_theme_font_size_override("font_size", 21)
	new_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	new_btn.pressed.connect(func():
		SoundManager.play_success()
		start_new_game.emit()
	)
	vbox.add_child(new_btn)

	endings_lbl = Label.new()
	endings_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	endings_lbl.add_theme_font_size_override("font_size", 18)
	endings_lbl.add_theme_color_override("font_color", Color("#4ADE80"))
	vbox.add_child(endings_lbl)
	refresh_continue_button()
