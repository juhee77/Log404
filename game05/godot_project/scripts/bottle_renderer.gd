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
	var top_col := Color("#0B161E")
	var bot_col := Color("#1C2D27")
	var glow_col := Color("#93C5FD", 0.10)
	var mote_col := Color("#E0F2FE")

	if mood == "sunset":
		top_col = Color("#241428")
		bot_col = Color("#3B2421")
		glow_col = Color("#FDBA74", 0.14)
		mote_col = Color("#FDE68A")
	elif mood == "firefly":
		top_col = Color("#081512")
		bot_col = Color("#162820")
		glow_col = Color("#86EFAC", 0.12)
		mote_col = Color("#FEF08A")

	draw_polygon(
		PackedVector2Array([Vector2.ZERO, Vector2(vp.x, 0), vp, Vector2(0, vp.y)]),
		PackedColorArray([top_col, top_col, bot_col, bot_col])
	)

	# 중앙 무드 후광
	var center := Vector2(vp.x * 0.50, vp.y * 0.46)
	draw_circle(center, vp.y * 0.45, glow_col)
	draw_circle(center, vp.y * 0.28, Color(glow_col.r, glow_col.g, glow_col.b, glow_col.a * 1.25))

	# 아틀리에 창문 아치 실루엣
	draw_circle(Vector2(vp.x * 0.16, vp.y * 0.28), 78.0, Color(1, 1, 1, 0.03))
	draw_circle(Vector2(vp.x * 0.84, vp.y * 0.28), 78.0, Color(1, 1, 1, 0.03))

	# 나무 작업대 (하단 트레이 뒤쪽 원목 테이블)
	var table_y := vp.y * 0.67
	draw_rect(Rect2(0, table_y, vp.x, vp.y - table_y), Color("#2A1D16"))
	draw_line(Vector2(0, table_y), Vector2(vp.x, table_y), Color("#5B3F2D"), 3.0)
	draw_line(Vector2(0, table_y + 18), Vector2(vp.x, table_y + 18), Color("#1E130E", 0.6), 2.0)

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

	# 바닥 자갈 & 흙 단면 레이어 (테라리움 감성)
	var floor_y := center.y + h * 0.34
	var soil_pts := PackedVector2Array([
		Vector2(center.x - w * 0.34, floor_y),
		Vector2(center.x + w * 0.34, floor_y),
		Vector2(center.x + w * 0.28, center.y + h * 0.44),
		Vector2(center.x - w * 0.28, center.y + h * 0.44)
	])
	canvas.draw_colored_polygon(soil_pts, Color("#3B2A1F", 0.72))
	canvas.draw_line(
		Vector2(center.x - w * 0.33, floor_y),
		Vector2(center.x + w * 0.33, floor_y),
		Color("#6B8E63", 0.55),
		3.0
	)

	# 유리병 테두리 + 반사광 하이라이트
	var rim_col := Color(0.84, 0.94, 0.98, 0.72)
	var closed := PackedVector2Array(body_pts)
	closed.append(body_pts[0])
	canvas.draw_polyline(closed, Color(0.05, 0.10, 0.12, 0.55), 7.0, true)
	canvas.draw_polyline(closed, rim_col, 3.2, true)

	# 왼쪽 2.5D 유리 반사광 곡선
	var hl_x := center.x - w * 0.36
	canvas.draw_line(
		Vector2(hl_x, center.y - h * 0.20),
		Vector2(hl_x - w * 0.02, center.y + h * 0.18),
		Color(1, 1, 1, 0.30),
		maxf(3.0, w * 0.015)
	)
	canvas.draw_circle(Vector2(hl_x + w * 0.02, center.y - h * 0.25), maxf(2.5, w * 0.012), Color(1, 1, 1, 0.45))

	# 오른쪽 황금 림 하이라이트
	var hr_x := center.x + w * 0.36
	canvas.draw_line(
		Vector2(hr_x, center.y - h * 0.14),
		Vector2(hr_x, center.y + h * 0.14),
		Color("#FDE68A", 0.22),
		maxf(2.0, w * 0.01)
	)

	# 병목 & 마개 / 뚜껑 / 장식
	_draw_bottle_top(canvas, center, w, h, b_shape, p_lid, t)


static func _build_body_polygon(c: Vector2, w: float, h: float, b_shape: String) -> PackedVector2Array:
	match b_shape:
		"teacup":
			return PackedVector2Array([
				c + Vector2(-w * 0.48, -h * 0.34), c + Vector2(w * 0.48, -h * 0.34),
				c + Vector2(w * 0.43, h * 0.22), c + Vector2(w * 0.26, h * 0.44),
				c + Vector2(-w * 0.26, h * 0.44), c + Vector2(-w * 0.43, h * 0.22)
			])
		"hourglass":
			return PackedVector2Array([
				c + Vector2(-w * 0.36, -h * 0.42), c + Vector2(w * 0.36, -h * 0.42),
				c + Vector2(w * 0.38, -h * 0.18), c + Vector2(w * 0.14, 0.0),
				c + Vector2(w * 0.38, h * 0.18), c + Vector2(w * 0.36, h * 0.44),
				c + Vector2(-w * 0.36, h * 0.44), c + Vector2(-w * 0.38, h * 0.18),
				c + Vector2(-w * 0.14, 0.0), c + Vector2(-w * 0.38, -h * 0.18)
			])
		"two_tier_tank", "ship_bottle":
			return PackedVector2Array([
				c + Vector2(-w * 0.44, -h * 0.34), c + Vector2(w * 0.44, -h * 0.34),
				c + Vector2(w * 0.48, -h * 0.12), c + Vector2(w * 0.48, h * 0.28),
				c + Vector2(w * 0.36, h * 0.44), c + Vector2(-w * 0.36, h * 0.44),
				c + Vector2(-w * 0.48, h * 0.28), c + Vector2(-w * 0.48, -h * 0.12)
			])
		"pocket_watch", "flask", "star_vial":
			var pts := PackedVector2Array()
			for i in range(16):
				var ang := TAU * float(i) / 16.0
				pts.append(c + Vector2(cos(ang) * w * 0.44, sin(ang) * h * 0.43 + h * 0.03))
			return pts
		_:
			# potion, jam_jar, bell_jar, crescent_lantern, inkwell, teapot, greenhouse_dome, starlight_train_bottle
			return PackedVector2Array([
				c + Vector2(-w * 0.21, -h * 0.45), c + Vector2(w * 0.21, -h * 0.45),
				c + Vector2(w * 0.46, -h * 0.26), c + Vector2(w * 0.48, h * 0.16),
				c + Vector2(w * 0.36, h * 0.45), c + Vector2(-w * 0.36, h * 0.45),
				c + Vector2(-w * 0.48, h * 0.16), c + Vector2(-w * 0.46, -h * 0.26)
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
