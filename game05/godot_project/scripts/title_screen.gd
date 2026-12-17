class_name TitleScreen
extends Control

# ==============================================================================
# 동화풍 공방 타이틀 화면 — 《유리병 테라리움 404: 작은 숲의 생태학자》
# ==============================================================================
signal continue_requested
signal start_story_requested
signal start_sandbox_requested
signal open_shelf_requested
signal open_codex_requested

var anim_time: float = 0.0
var fireflies: Array[Dictionary] = []
var continue_btn: Button
var progress_lbl: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	get_viewport().size_changed.connect(queue_redraw)
	_init_fireflies()
	_build_ui()
	ThemeBuilder.apply_storybook_theme(self)
	refresh_status()


func _init_fireflies() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4041
	for _i in range(72):
		fireflies.append({
			"x": rng.randf(),
			"y": rng.randf(),
			"r": rng.randf_range(1.4, 3.6),
			"phase": rng.randf_range(0.0, TAU)
		})


func _process(delta: float) -> void:
	if not visible:
		return
	anim_time += delta
	queue_redraw()


func refresh_status() -> void:
	if continue_btn != null:
		continue_btn.visible = GameState.has_save_file() and GameState.get_total_stars() > 0
	if progress_lbl != null:
		var stars := GameState.get_total_stars()
		var sp := GameState.discovered_spirits.size()
		var ev := GameState.discovered_evolutions.size()
		progress_lbl.text = "✦ 수집 별 %d / 45  ·  정령 도감 %d / 12  ·  지형 진화 %d / 12 ✦" % [stars, sp, ev]


func _draw() -> void:
	var vp := size
	if vp.x <= 0 or vp.y <= 0:
		return
	var bg_tex := BottleRenderer.get_bg_texture("workshop_firefly")
	if bg_tex != null:
		BottleRenderer.draw_aspect_covered(self, bg_tex, Rect2(Vector2.ZERO, vp), Color(0.75, 0.80, 0.82, 1.0))
		draw_rect(Rect2(Vector2.ZERO, vp), Color(0.03, 0.06, 0.05, 0.35))
	else:
		draw_polygon(
			PackedVector2Array([Vector2.ZERO, Vector2(vp.x, 0), vp, Vector2(0, vp.y)]),
			PackedColorArray([Color("#09151B"), Color("#09151B"), Color("#1D2E25"), Color("#1D2E25")])
		)

	# 은은한 숲속 달빛 후광
	var c := vp * 0.5
	draw_circle(c - Vector2(0, 70), 230.0, Color("#A7F3D0", 0.06))
	draw_circle(c - Vector2(0, 70), 130.0, Color("#FDE68A", 0.07))

	# 좌/우 장식용 테라리움 실루엣
	BottleRenderer.draw_bottle_silhouette(
		self, Vector2(vp.x * 0.16, vp.y * 0.56), Vector2(170, 210),
		"crescent_lantern", "firefly", 1.0, anim_time
	)
	BottleRenderer.draw_bottle_silhouette(
		self, Vector2(vp.x * 0.84, vp.y * 0.56), Vector2(170, 210),
		"bell_jar", "sunset", 1.0, anim_time
	)

	for f in fireflies:
		var fx := fmod(float(f["x"]) * vp.x + anim_time * 9.0, vp.x)
		var fy := float(f["y"]) * vp.y + sin(anim_time * 1.9 + float(f["phase"])) * 10.0
		var tw := 0.3 + 0.65 * (0.5 + 0.5 * sin(anim_time * 2.5 + float(f["phase"])))
		draw_circle(Vector2(fx, fy), float(f["r"]), Color(0.99, 0.94, 0.65, tw))


func _build_ui() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(620, 440)
	card.add_theme_stylebox_override("panel", ThemeBuilder.make_panel_style(Color(0.08, 0.13, 0.11, 0.90), Color("#D4AF37"), 18, 28, 3))
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 12)
	card.add_child(vbox)

	var badge := Label.new()
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_theme_font_size_override("font_size", 18)
	badge.add_theme_color_override("font_color", Color("#FDE68A"))
	badge.text = "✦  04 : 04  ·  TERRARIUM 404 WORKSHOP  ✦"
	vbox.add_child(badge)

	var title := Label.new()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", Color("#FFFBEB"))
	title.text = "유리병 테라리움 404"
	vbox.add_child(title)

	var sub := Label.new()
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 20)
	sub.add_theme_color_override("font_color", Color("#A7F3D0"))
	sub.text = "작은 숲의 생태학자 — 인접 시너지 힐링 퍼즐"
	vbox.add_child(sub)

	progress_lbl = Label.new()
	progress_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	progress_lbl.add_theme_font_size_override("font_size", 16)
	progress_lbl.add_theme_color_override("font_color", Color("#E2E8F0"))
	vbox.add_child(progress_lbl)

	vbox.add_child(HSeparator.new())

	continue_btn = Button.new()
	continue_btn.text = "이어하기 (다음 미해결 의뢰)"
	continue_btn.custom_minimum_size = Vector2(360, 44)
	continue_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	continue_btn.pressed.connect(func():
		SoundManager.play_click()
		continue_requested.emit()
	)
	vbox.add_child(continue_btn)

	var story_btn := Button.new()
	story_btn.text = "스토리 의뢰 시작 (15개의 유리병)"
	story_btn.custom_minimum_size = Vector2(360, 44)
	story_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	story_btn.pressed.connect(func():
		SoundManager.play_click()
		start_story_requested.emit()
	)
	vbox.add_child(story_btn)

	var sandbox_btn := Button.new()
	sandbox_btn.text = "무한 공방 (샌드박스 힐링 모드)"
	sandbox_btn.custom_minimum_size = Vector2(360, 44)
	sandbox_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	sandbox_btn.pressed.connect(func():
		SoundManager.play_click()
		start_sandbox_requested.emit()
	)
	vbox.add_child(sandbox_btn)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	vbox.add_child(row)

	var shelf_btn := Button.new()
	shelf_btn.text = "공방 진열장"
	shelf_btn.custom_minimum_size = Vector2(174, 42)
	shelf_btn.pressed.connect(func():
		SoundManager.play_click()
		open_shelf_requested.emit()
	)
	row.add_child(shelf_btn)

	var codex_btn := Button.new()
	codex_btn.text = "의뢰 목록 & 도감"
	codex_btn.custom_minimum_size = Vector2(174, 42)
	codex_btn.pressed.connect(func():
		SoundManager.play_click()
		open_codex_requested.emit()
	)
	row.add_child(codex_btn)
