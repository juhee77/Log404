class_name TeaTitleScreen
extends Control

signal start_new_game
signal continue_game

var anim_time: float = 0.0
var raindrops: Array[Dictionary] = []
var continue_btn: Button
var endings_lbl: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_viewport().size_changed.connect(queue_redraw)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_init_rain()
	_build_ui()
	TeaThemeBuilder.apply_storybook_theme(self)


func _init_rain() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4047
	raindrops.clear()
	for i in range(65):
		raindrops.append({
			"x": rng.randf(),
			"y": rng.randf(),
			"len": rng.randf_range(12.0, 26.0),
			"spd": rng.randf_range(0.45, 0.9)
		})


func _process(delta: float) -> void:
	if not visible:
		return
	anim_time += delta
	queue_redraw()


func refresh_buttons() -> void:
	if continue_btn != null:
		continue_btn.visible = TeaState.has_save_file()
	if endings_lbl != null:
		var cnt := TeaState.endings_unlocked.size()
		endings_lbl.visible = cnt > 0
		endings_lbl.text = "✦ 수집한 엔딩: %d / 3 (%s) ✦" % [cnt, ", ".join(TeaState.endings_unlocked)]


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_polygon(
		PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([Color("#090C1C"), Color("#090C1C"), Color("#241421"), Color("#241421")])
	)

	# 상단 등불 후광
	var c := size * 0.5
	draw_circle(c + Vector2(0, -145), 210.0, Color(0.99, 0.85, 0.45, 0.06))
	draw_circle(c + Vector2(0, -145), 115.0, Color(0.99, 0.85, 0.45, 0.09))

	# 내리는 빗줄기
	for d in raindrops:
		var rx := float(d["x"]) * size.x
		var ry := fmod(float(d["y"]) + anim_time * float(d["spd"]), 1.0) * size.y
		draw_line(Vector2(rx, ry), Vector2(rx - 4.0, ry + float(d["len"])), Color("#93C5FD", 0.24), 1.5)

	# 하단 찻집 목재 창틀 실루엣
	draw_line(Vector2(0, size.y - 44.0), Vector2(size.x, size.y - 44.0), Color("#D4AF37", 0.45), 3.0)


func _build_ui() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(640, 390)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.11, 0.07, 0.13, 0.88)
	style.border_color = Color("#D4AF37")
	style.set_border_width_all(3)
	style.set_corner_radius_all(16)
	style.set_content_margin_all(26)
	card.add_theme_stylebox_override("panel", style)
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 12)
	card.add_child(vbox)

	var sign_lbl := Label.new()
	sign_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sign_lbl.add_theme_font_size_override("font_size", 20)
	sign_lbl.add_theme_color_override("font_color", Color("#FDE68A"))
	sign_lbl.text = "✦  04 : 04  ·  MIDNIGHT TEAHOUSE 404  ✦"
	vbox.add_child(sign_lbl)

	var title_lbl := Label.new()
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 40)
	title_lbl.add_theme_color_override("font_color", Color("#FFFBEB"))
	title_lbl.text = "심야 찻집 404"
	vbox.add_child(title_lbl)

	var sub_lbl := Label.new()
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.add_theme_font_size_override("font_size", 20)
	sub_lbl.add_theme_color_override("font_color", Color("#CBD5E1"))
	sub_lbl.text = "기억을 우리는 점술가 — 동화풍 서사 추리 & 차 블렌딩"
	vbox.add_child(sub_lbl)

	vbox.add_child(HSeparator.new())

	continue_btn = Button.new()
	continue_btn.text = "▶ 이어서 영업하기 (저장 불러오기)"
	continue_btn.custom_minimum_size = Vector2(400, 52)
	continue_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	continue_btn.pressed.connect(func():
		TeaAudio.play_bell()
		continue_game.emit()
	)
	vbox.add_child(continue_btn)

	var new_btn := Button.new()
	new_btn.text = "✦ 처음부터 영업 시작 (1일차)"
	new_btn.custom_minimum_size = Vector2(400, 52)
	new_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	new_btn.pressed.connect(func():
		TeaAudio.play_bell()
		start_new_game.emit()
	)
	vbox.add_child(new_btn)

	endings_lbl = Label.new()
	endings_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	endings_lbl.add_theme_font_size_override("font_size", 18)
	endings_lbl.add_theme_color_override("font_color", Color("#4ADE80"))
	vbox.add_child(endings_lbl)

	refresh_buttons()
