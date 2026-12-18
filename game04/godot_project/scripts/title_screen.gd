class_name TeaTitleScreen
extends Control

signal start_new_game
signal continue_game

const LOGICAL_W: float = 400.0
const LOGICAL_H: float = 180.0

var anim_time: float = 0.0
var raindrops: Array[Dictionary] = []
var continue_btn: Button
var endings_lbl: Label
var tex_bg_title: Texture2D
var tex_ui_cup: Texture2D


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_viewport().size_changed.connect(queue_redraw)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists("res://assets/pixel/bg_title.png"):
		tex_bg_title = load("res://assets/pixel/bg_title.png") as Texture2D
	if ResourceLoader.exists("res://assets/pixel/icons/ui_cup.png"):
		tex_ui_cup = load("res://assets/pixel/icons/ui_cup.png") as Texture2D
	_init_rain()
	_build_ui()
	TeaThemeBuilder.apply_storybook_theme(self)


func _init_rain() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4047
	raindrops.clear()
	for i in range(60):
		raindrops.append({
			"x": rng.randf(),
			"y": rng.randf(),
			"len": rng.randi_range(3, 6),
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
	var w := size.x
	var h := size.y
	var px := maxf(h / LOGICAL_H, w / LOGICAL_W)
	var ox := floorf((w - LOGICAL_W * px) * 0.5)
	var oy := floorf((h - LOGICAL_H * px) * 0.5)

	if tex_bg_title != null:
		draw_texture_rect(tex_bg_title, Rect2(ox, oy, LOGICAL_W * px, LOGICAL_H * px), false)
	else:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#090C1C"))

	# 창문 불빛 미세한 맥동 글로우
	var pulse := 0.06 + 0.04 * sin(anim_time * 2.4)
	draw_rect(Rect2(ox + 168.0 * px, oy + 66.0 * px, 114.0 * px, 48.0 * px), Color("#FEF08A", pulse))

	# 픽셀 스냅 빗줄기
	for d in raindrops:
		var rx := ox + floorf(float(d["x"]) * LOGICAL_W) * px
		var ry := oy + floorf(fmod(float(d["y"]) + anim_time * float(d["spd"]), 1.0) * LOGICAL_H) * px
		var segs := int(d["len"])
		for s in range(segs):
			draw_rect(Rect2(rx - float(s) * px * 0.5, ry + float(s) * px, px, px), Color("#93C5FD", 0.30))


func _build_ui() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(650, 396)
	card.add_theme_stylebox_override("panel", TeaThemeBuilder.make_pixel_box(Color(0.09, 0.05, 0.12, 0.91), Color("#D4AF37"), 26, 6))
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 12)
	card.add_child(vbox)

	if tex_ui_cup != null:
		var emblem := TextureRect.new()
		emblem.texture = tex_ui_cup
		emblem.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		emblem.custom_minimum_size = Vector2(48, 48)
		emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		emblem.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		vbox.add_child(emblem)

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
	sub_lbl.text = "기억을 우리는 점술가 — 도트 감성 서사 추리 & 차 블렌딩"
	vbox.add_child(sub_lbl)

	vbox.add_child(HSeparator.new())

	continue_btn = Button.new()
	continue_btn.text = "▶ 이어서 영업하기 (저장 불러오기)"
	continue_btn.custom_minimum_size = Vector2(420, 52)
	continue_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	continue_btn.pressed.connect(func():
		TeaAudio.play_bell()
		continue_game.emit()
	)
	vbox.add_child(continue_btn)

	var new_btn := Button.new()
	new_btn.text = "✦ 처음부터 영업 시작 (1일차)"
	new_btn.custom_minimum_size = Vector2(420, 52)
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
