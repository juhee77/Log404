class_name BottleRenderer
extends Node2D

# ==============================================================================
# 유리병 실루엣 · 공방 배경 · 무드 조명 · 마개 닫기 연출 렌더러
# ==============================================================================
signal lid_animation_finished

var shape: String = "potion"
var mood: String = "dawn_moon"
var lid_progress: float = 0.0
var anim_time: float = 0.0
var _motes: Array[Dictionary] = []
var _lid_tween: Tween = null
static var _bg_tex_cache: Dictionary = {}


static func get_bg_texture(bg_key: String) -> Texture2D:
	if _bg_tex_cache.has(bg_key):
		return _bg_tex_cache[bg_key]
	var path := "res://assets/images/backgrounds/%s.png" % bg_key
	var tex: Texture2D = load(path) if ResourceLoader.exists(path) else null
	_bg_tex_cache[bg_key] = tex
	return tex


static func draw_aspect_covered(canvas: CanvasItem, tex: Texture2D, rect: Rect2, tint: Color = Color.WHITE) -> void:
	if tex == null:
		return
	var tsize := tex.get_size()
	if tsize.x <= 0 or tsize.y <= 0 or rect.size.x <= 0 or rect.size.y <= 0:
		return
	var scale_f := maxf(rect.size.x / tsize.x, rect.size.y / tsize.y)
	var draw_size := tsize * scale_f
	var draw_pos := rect.position + (rect.size - draw_size) * 0.5
	canvas.draw_texture_rect(tex, Rect2(draw_pos, draw_size), false, tint)


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4045
	for _i in range(48):
		_motes.append({
			"x": rng.randf(),
			"y": rng.randf(),
			"r": rng.randf_range(1.4, 3.6),
			"phase": rng.randf_range(0.0, TAU),
			"speed": rng.randf_range(0.35, 1.1)
		})


func _process(delta: float) -> void:
	if not visible:
		return
	anim_time += delta
	queue_redraw()


func setup_bottle(new_shape: String, new_mood: String) -> void:
	shape = new_shape
	mood = new_mood
	lid_progress = 0.0
	if _lid_tween != null and _lid_tween.is_valid():
		_lid_tween.kill()
	queue_redraw()


func set_mood(new_mood: String) -> void:
	mood = new_mood
	queue_redraw()


func play_lid_close_animation() -> void:
	if _lid_tween != null and _lid_tween.is_valid():
		_lid_tween.kill()
	lid_progress = 0.0
	_lid_tween = create_tween()
	_lid_tween.tween_property(self, "lid_progress", 1.0, 0.55).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_lid_tween.finished.connect(func(): lid_animation_finished.emit())


func get_bottle_rect() -> Rect2:
	var vp := get_viewport_rect().size
	var center := Vector2(vp.x * 0.50, vp.y * 0.45)
	var b_w := clampf(vp.x * 0.43, 470.0, 560.0)
	var b_h := clampf(vp.y * 0.60, 390.0, 445.0)
	return Rect2(center - Vector2(b_w * 0.5, b_h * 0.5), Vector2(b_w, b_h))


func _draw() -> void:
	var vp := get_viewport_rect().size
	if vp.x <= 0 or vp.y <= 0:
		return

	_draw_atelier_backdrop(vp)

	var brect := get_bottle_rect()
	var center := brect.get_center()
	# 공방 책상 그림자
	draw_circle(center + Vector2(0, brect.size.y * 0.48), brect.size.x * 0.42, Color(0.02, 0.03, 0.03, 0.42))

	draw_bottle_silhouette(self, center, brect.size, shape, mood, lid_progress, anim_time)


func _draw_atelier_backdrop(vp: Vector2) -> void:
	var bg_key := "workshop_dawn"
	var glow_col := Color("#93C5FD", 0.11)
	var mote_col := Color("#E0F2FE")

	if mood == "sunset":
		bg_key = "workshop_sunset"
		glow_col = Color("#FDBA74", 0.14)
		mote_col = Color("#FDE68A")
	elif mood == "firefly":
		bg_key = "workshop_firefly"
		glow_col = Color("#86EFAC", 0.13)
		mote_col = Color("#FEF08A")

	var bg_tex := get_bg_texture(bg_key)
	if bg_tex != null:
		draw_aspect_covered(self, bg_tex, Rect2(Vector2.ZERO, vp), Color(0.92, 0.94, 0.95, 1.0))
		# 중앙 유리병 가독성을 위한 은은한 비네팅 & 무드 광채
		var c := Vector2(vp.x * 0.50, vp.y * 0.45)
		draw_circle(c, vp.y * 0.42, Color(0.03, 0.06, 0.06, 0.28))
		draw_circle(c, vp.y * 0.30, glow_col)
	else:
		var top_col := Color("#0B161E")
		var bot_col := Color("#1C2D27")
		draw_polygon(
			PackedVector2Array([Vector2.ZERO, Vector2(vp.x, 0), vp, Vector2(0, vp.y)]),
			PackedColorArray([top_col, top_col, bot_col, bot_col])
		)
		var table_y := vp.y * 0.67
		draw_rect(Rect2(0, table_y, vp.x, vp.y - table_y), Color("#2A1D16"))
		draw_line(Vector2(0, table_y), Vector2(vp.x, table_y), Color("#5B3F2D"), 3.0)

	# 떠다니는 반딧불 / 먼지 입자
	for m in _motes:
		var mx := fmod(float(m["x"]) * vp.x + anim_time * 8.0 * float(m["speed"]), vp.x)
		var my := float(m["y"]) * vp.y * 0.78 + sin(anim_time * 1.6 + float(m["phase"])) * 10.0
		var tw := 0.28 + 0.55 * (0.5 + 0.5 * sin(anim_time * 2.5 + float(m["phase"])))
		draw_circle(Vector2(mx, my), float(m["r"]), Color(mote_col.r, mote_col.g, mote_col.b, tw))


static func draw_bottle_silhouette(
	canvas: CanvasItem,
	center: Vector2,
	b_size: Vector2,
	b_shape: String,
	b_mood: String,
	p_lid: float,
	t: float
) -> void:
	var w := b_size.x
	var h := b_size.y
	var body_pts := _build_body_polygon(center, w, h, b_shape)

	# 유리병 내부 은은한 그라데이션 바탕
	var glass_tint := Color(0.75, 0.90, 0.96, 0.16)
	if b_mood == "sunset":
		glass_tint = Color(0.98, 0.83, 0.70, 0.15)
	elif b_mood == "firefly":
		glass_tint = Color(0.76, 0.96, 0.82, 0.14)
	canvas.draw_colored_polygon(body_pts, glass_tint)

	# 바닥 자갈 · 배양토 · 이끼 쿠션 단면 레이어 (테라리움 감성)
	var floor_y := center.y + h * 0.34
	var soil_pts := PackedVector2Array([
		Vector2(center.x - w * 0.36, floor_y),
		Vector2(center.x + w * 0.36, floor_y),
		Vector2(center.x + w * 0.28, center.y + h * 0.44),
		Vector2(center.x - w * 0.28, center.y + h * 0.44)
	])
	canvas.draw_colored_polygon(soil_pts, Color("#3A271C", 0.84))
	# 하단 작은 강돌 층
	for i in range(7):
		var px := lerpf(center.x - w * 0.26, center.x + w * 0.26, float(i) / 6.0)
		var py := center.y + h * 0.415
		canvas.draw_circle(Vector2(px, py), maxf(2.5, w * 0.022), Color("#7D8A96", 0.68))
	canvas.draw_line(
		Vector2(center.x - w * 0.35, floor_y),
		Vector2(center.x + w * 0.35, floor_y),
		Color("#6B9E5E", 0.72),
		maxf(2.5, h * 0.01)
	)

	# 유리병 외곽 잉크 테두리 + 반투명 유리 림 + 이중 반사광
	var rim_col := Color(0.86, 0.96, 0.99, 0.78)
	var closed := PackedVector2Array(body_pts)
	closed.append(body_pts[0])
	canvas.draw_polyline(closed, Color(0.04, 0.08, 0.09, 0.65), maxf(5.0, w * 0.016), true)
	canvas.draw_polyline(closed, rim_col, maxf(2.2, w * 0.008), true)

	# 왼쪽 곡선 유리 반사광
	var hl_pts := PackedVector2Array()
	for i in range(7):
		var s := float(i) / 6.0
		var ang := lerpf(-0.65, 0.55, s)
		hl_pts.append(center + Vector2(-w * 0.38 - cos(ang) * w * 0.02, sin(ang) * h * 0.30))
	canvas.draw_polyline(hl_pts, Color(1, 1, 1, 0.34), maxf(2.8, w * 0.015), true)
	canvas.draw_circle(center + Vector2(-w * 0.34, -h * 0.24), maxf(2.2, w * 0.013), Color(1, 1, 1, 0.55))

	# 오른쪽 따뜻한 황금 림 하이라이트
	var hr_pts := PackedVector2Array()
	for i in range(6):
		var s := float(i) / 5.0
		var ang := lerpf(-0.45, 0.45, s)
		hr_pts.append(center + Vector2(w * 0.38 + cos(ang) * w * 0.015, sin(ang) * h * 0.26))
	canvas.draw_polyline(hr_pts, Color("#FDE68A", 0.25), maxf(2.0, w * 0.01), true)

	# 병목 & 마개 / 뚜껑 / 장식
	_draw_bottle_top(canvas, center, w, h, b_shape, p_lid, t)


static func _smooth_symmetric_profile(c: Vector2, w: float, h: float, half_profile: Array[Vector2]) -> PackedVector2Array:
	var pts := PackedVector2Array()
	# 오른쪽 위 -> 아래 -> 왼쪽 아래 -> 위
	for p in half_profile:
		pts.append(c + Vector2(p.x * w, p.y * h))
	for i in range(half_profile.size() - 1, -1, -1):
		var p: Vector2 = half_profile[i]
		pts.append(c + Vector2(-p.x * w, p.y * h))
	return pts


static func _build_body_polygon(c: Vector2, w: float, h: float, b_shape: String) -> PackedVector2Array:
	match b_shape:
		"teacup":
			return _smooth_symmetric_profile(c, w, h, [
				Vector2(0.49, -0.34), Vector2(0.48, -0.14), Vector2(0.44, 0.08),
				Vector2(0.36, 0.28), Vector2(0.26, 0.42), Vector2(0.22, 0.45)
			])
		"hourglass":
			return _smooth_symmetric_profile(c, w, h, [
				Vector2(0.36, -0.43), Vector2(0.40, -0.30), Vector2(0.35, -0.14),
				Vector2(0.14, 0.0), Vector2(0.35, 0.14), Vector2(0.40, 0.30), Vector2(0.36, 0.44)
			])
		"two_tier_tank", "ship_bottle":
			return _smooth_symmetric_profile(c, w, h, [
				Vector2(0.42, -0.36), Vector2(0.48, -0.24), Vector2(0.50, 0.04),
				Vector2(0.48, 0.28), Vector2(0.38, 0.43), Vector2(0.32, 0.45)
			])
		"pocket_watch", "flask", "star_vial":
			var pts := PackedVector2Array()
			for i in range(28):
				var ang := TAU * float(i) / 28.0
				pts.append(c + Vector2(cos(ang) * w * 0.46, sin(ang) * h * 0.43 + h * 0.03))
			return pts
		_:
			# potion, jam_jar, bell_jar, crescent_lantern, inkwell, teapot, greenhouse_dome, starlight_train_bottle
			return _smooth_symmetric_profile(c, w, h, [
				Vector2(0.20, -0.45), Vector2(0.26, -0.38), Vector2(0.42, -0.26),
				Vector2(0.48, -0.08), Vector2(0.48, 0.14), Vector2(0.42, 0.34),
				Vector2(0.32, 0.44), Vector2(0.24, 0.45)
			])


static func _draw_bottle_top(
	canvas: CanvasItem,
	c: Vector2,
	w: float,
	h: float,
	b_shape: String,
	p_lid: float,
	_t: float
) -> void:
	# 병 특유의 손잡이 / 받침 / 돔
	if b_shape == "teacup" or b_shape == "teapot":
		canvas.draw_arc(c + Vector2(w * 0.44, 0.0), w * 0.10, -PI * 0.45, PI * 0.45, 12, Color("#E2E8F0", 0.72), maxf(3.0, w * 0.022))
	if b_shape == "crescent_lantern":
		canvas.draw_arc(c + Vector2(0, -h * 0.44), w * 0.20, PI, TAU, 16, Color("#D4AF37", 0.85), maxf(2.5, w * 0.015))
	if b_shape == "pocket_watch":
		canvas.draw_arc(c + Vector2(0, -h * 0.48), w * 0.09, 0.0, TAU, 16, Color("#D4AF37", 0.9), maxf(3.0, w * 0.018))

	# 목 테두리 (황동 링)
	var neck_y := c.y - h * 0.44
	var neck_w := w * 0.38 if b_shape != "teacup" else w * 0.88
	if b_shape != "teacup":
		canvas.draw_rect(
			Rect2(Vector2(c.x - neck_w * 0.5, neck_y - h * 0.04), Vector2(neck_w, h * 0.05)),
			Color("#C59B43", 0.78)
		)

	# 코르크 / 황동 마개 (클리어 시 아래로 닫힘!)
	var lid_drop := lerpf(-h * 0.11, 0.0, p_lid)
	var lid_alpha := 0.28 + 0.72 * p_lid
	var cork_rect := Rect2(
		Vector2(c.x - w * 0.14, neck_y - h * 0.09 + lid_drop),
		Vector2(w * 0.28, h * 0.08)
	)
	var cork_col := Color("#A47148") if (b_shape != "pocket_watch" and b_shape != "crescent_lantern") else Color("#D4AF37")
	cork_col.a = lid_alpha
	canvas.draw_rect(cork_rect, cork_col)
	if p_lid > 0.05:
		canvas.draw_rect(cork_rect, Color("#FDE68A", 0.65 * p_lid), false, 2.0)
