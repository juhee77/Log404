class_name TeahouseCounter
extends Control

const LOGICAL_W: float = 400.0
const LOGICAL_H: float = 180.0
const COUNTER_Y: float = 106.0

var guest_id: String = "domino"
var expression: String = "neutral" # neutral | happy | weird
var served_cup_visible: bool = false
var served_cup_color: Color = Color("#8B3A2B")
var anim_time: float = 0.0
var raindrops: Array[Dictionary] = []
var dust_motes: Array[Dictionary] = []

var tex_bg: Texture2D
var tex_fg: Texture2D
var tex_kettle: Texture2D
var tex_cup_base: Texture2D
var tex_cup_mask: Texture2D
var guest_tex_cache: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	tex_bg = _load_tex("res://assets/pixel/bg_teahouse.png")
	tex_fg = _load_tex("res://assets/pixel/fg_counter.png")
	tex_kettle = _load_tex("res://assets/pixel/prop_kettle.png")
	tex_cup_base = _load_tex("res://assets/pixel/prop_cup_base.png")
	tex_cup_mask = _load_tex("res://assets/pixel/prop_cup_liquid_mask.png")

	for gid in ["domino", "eve", "gear", "bella", "noah", "sera"]:
		for expr in ["neutral", "happy", "weird"]:
			var key := "%s_%s" % [gid, expr]
			var path := "res://assets/pixel/guests/guest_%s.png" % key
			var t := _load_tex(path)
			if t != null:
				guest_tex_cache[key] = t

	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	for i in range(42):
		raindrops.append({
			"x": rng.randf(),
			"y": rng.randf(),
			"len": rng.randi_range(3, 6),
			"spd": rng.randf_range(0.55, 1.05)
		})
	for i in range(18):
		dust_motes.append({
			"x": rng.randf_range(125.0, 275.0),
			"y": rng.randf(),
			"spd": rng.randf_range(0.05, 0.14),
			"phase": rng.randf() * TAU
		})


func _load_tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


func _process(delta: float) -> void:
	if not visible:
		return
	anim_time += delta
	queue_redraw()


func set_guest(gid: String, expr: String = "neutral") -> void:
	guest_id = gid
	expression = expr
	served_cup_visible = false
	queue_redraw()


func show_served_cup(col: Color, expr: String) -> void:
	served_cup_color = col
	expression = expr
	served_cup_visible = true
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	var px := maxf(h / LOGICAL_H, w / LOGICAL_W)
	var ox := floorf((w - LOGICAL_W * px) * 0.5)
	var oy := floorf((h - LOGICAL_H * px) * 0.5)

	# 1. 픽셀 찻집 배경 (1600x720 비율로 중앙 정렬 -> 16:9 및 19.5:9 모두 꽉 채움)
	if tex_bg != null:
		draw_texture_rect(tex_bg, Rect2(ox, oy, LOGICAL_W * px, LOGICAL_H * px), false)
	else:
		draw_rect(Rect2(0, 0, w, h), Color("#1A1018"))

	# 2. 중앙 아치형 창문 내부의 픽셀 빗방울 (x=145..254, y=19..86)
	for d in raindrops:
		var lx := 146.0 + floorf(fmod(float(d["x"]), 1.0) * 106.0)
		var ly := 19.0 + floorf(fmod(float(d["y"]) + anim_time * float(d["spd"]), 1.0) * 63.0)
		var segs := int(d["len"])
		for s in range(segs):
			if ly + float(s) < 89.0:
				draw_rect(Rect2(ox + (lx - float(s) * 0.5) * px, oy + (ly + float(s)) * px, px, px), Color("#93C5FD", 0.50))

	# 천장 황동 램프 미세한 픽셀 깜빡임 글로우 & 부유하는 금빛 먼지 도트
	var flicker := 0.05 + 0.03 * sin(anim_time * 3.1)
	draw_rect(Rect2(ox + 195.0 * px, oy + 12.0 * px, 10.0 * px, 3.0 * px), Color("#FEF08A", flicker + 0.15))
	for m in dust_motes:
		var mx := floorf(float(m["x"]) + sin(anim_time * 0.9 + float(m["phase"])) * 4.0)
		var my := floorf(16.0 + fmod(float(m["y"]) + anim_time * float(m["spd"]), 1.0) * 86.0)
		var alpha := 0.22 + 0.18 * sin(anim_time * 2.1 + float(m["phase"]))
		draw_rect(Rect2(ox + mx * px, oy + my * px, px, px), Color("#FDE68A", clampf(alpha, 0.08, 0.45)))

	# 3. 손님 픽셀 포트레이트 (카운터 뒤편 중앙, 1px 스냅 호흡)
	var bob_px := roundf(sin(anim_time * 2.2)) * 1.0
	var g_key := "%s_%s" % [guest_id, expression]
	var g_tex: Texture2D = guest_tex_cache.get(g_key, guest_tex_cache.get("%s_neutral" % guest_id, null))
	if g_tex != null:
		var gx := ox + (200.0 - 32.0) * px
		var gy := oy + (40.0 + bob_px) * px
		draw_texture_rect(g_tex, Rect2(gx, gy, 64.0 * px, 76.0 * px), false)

	# 4. 전경 2.5D 마호가니 원목 카운터 바 (y=106..180)
	if tex_fg != null:
		draw_texture_rect(tex_fg, Rect2(ox, oy + COUNTER_Y * px, LOGICAL_W * px, 74.0 * px), false)
	else:
		draw_rect(Rect2(0, oy + COUNTER_Y * px, w, h - oy - COUNTER_Y * px), Color("#321A15"))

	# 5. 카운터 우측 코스터 위의 완성 찻잔 (또는 브루잉 주전자) + 도트 김 효과
	if served_cup_visible:
		var cx := ox + 241.0 * px
		var cy := oy + 89.0 * px
		if tex_cup_base != null:
			draw_texture_rect(tex_cup_base, Rect2(cx, cy, 32.0 * px, 28.0 * px), false)
		if tex_cup_mask != null:
			draw_texture_rect(tex_cup_mask, Rect2(cx, cy, 32.0 * px, 28.0 * px), false, served_cup_color)
		# 도트 김 파티클
		for s in range(4):
			var phase := fmod(anim_time * 0.9 + float(s) * 0.25, 1.0)
			var sx := ox + (252.0 + float(s % 2) * 5.0 + roundf(sin(anim_time * 3.0 + float(s)) * 2.0)) * px
			var sy := oy + floorf(95.0 - phase * 14.0) * px
			var alpha := (1.0 - phase) * 0.55
			draw_rect(Rect2(sx, sy, px * 2.0, px), Color(1.0, 0.98, 0.88, alpha))
	else:
		var kx := ox + 260.0 * px
		var ky := oy + 86.0 * px
		if tex_kettle != null:
			draw_texture_rect(tex_kettle, Rect2(kx, ky, 36.0 * px, 32.0 * px), false)
		# 주전자 주둥이에서 올라오는 도트 김
		for s in range(2):
			var phase := fmod(anim_time * 0.7 + float(s) * 0.5, 1.0)
			var sx := ox + (264.0 + roundf(sin(anim_time * 2.5 + float(s)))) * px
			var sy := oy + floorf(96.0 - phase * 9.0) * px
			draw_rect(Rect2(sx, sy, px, px), Color(1.0, 0.98, 0.88, (1.0 - phase) * 0.4))
