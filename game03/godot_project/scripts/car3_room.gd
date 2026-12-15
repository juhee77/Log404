extends Node2D

signal hotspot_clicked(hotspot_id: String)
signal hotspot_hovered(label_text: String)

const VECTOR_WIDTH: float = 2200.0
const ROOM_HEIGHT: float = 720.0
var ROOM_WIDTH: float = 2200.0
var bg_texture: Texture2D = null
var luna_texture: Texture2D = null
var tick_texture: Texture2D = null
var click_ripple_pos: Vector2 = Vector2.ZERO
var click_ripple_age: float = 1.0

var scroll_x: float = 420.0
var target_scroll_x: float = 420.0
var is_zoomed: bool = false
var zoom_focus: Vector2 = Vector2.ZERO
var current_zoom: float = 1.0
var anim_time: float = 0.0
var hovered_hotspot: String = ""
var is_dragging: bool = false
var drag_start_mouse_x: float = 0.0
var drag_start_scroll_x: float = 0.0
var drag_distance: float = 0.0

var stars: Array[Dictionary] = []
var petals: Array[Dictionary] = []

const HOTSPOTS: Dictionary = {
	"paint_table": {
		"rect": Rect2(160, 350, 290, 250),
		"label": "물감 팔레트 테이블"
	},
	"greenhouse_bed": {
		"rect": Rect2(465, 430, 150, 170),
		"label": "온실 화단 (별꽃 배열)"
	},
	"gramophone": {
		"rect": Rect2(630, 310, 210, 290),
		"label": "빈티지 황동 축음기"
	},
	"easel_luna": {
		"rect": Rect2(1005, 230, 380, 375),
		"label": "화가 소녀 '루나' & 초상화 이젤"
	},
	"star_mirror": {
		"rect": Rect2(1515, 155, 235, 345),
		"label": "별빛 반사 거울 장치"
	},
	"car3_door": {
		"rect": Rect2(1905, 140, 225, 465),
		"label": "3호차 출구 문"
	}
}


func _ready() -> void:
	ROOM_WIDTH = VECTOR_WIDTH
	bg_texture = null
	_init_particles()
	GameState.flag_changed.connect(_on_flag_changed)


func zoom_to_hotspot(id: String) -> void:
	if not HOTSPOTS.has(id):
		return
	zoom_focus = _get_hotspot_rect(id).get_center()
	is_zoomed = true


func zoom_out() -> void:
	is_zoomed = false


func _init_particles() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 406
	stars.clear()
	for i in range(135):
		stars.append({
			"x": rng.randf_range(0.0, ROOM_WIDTH),
			"y": rng.randf_range(6.0, 285.0),
			"r": rng.randf_range(1.0, 2.9),
			"speed": rng.randf_range(5.0, 18.0),
			"phase": rng.randf_range(0.0, TAU),
			"sparkle": rng.randf() > 0.78
		})

	petals.clear()
	for i in range(52):
		petals.append({
			"x": rng.randf_range(40.0, ROOM_WIDTH - 40.0),
			"y": rng.randf_range(80.0, 630.0),
			"r": rng.randf_range(2.2, 4.5),
			"phase": rng.randf_range(0.0, TAU),
			"col": Color("#A5F3FC") if i % 3 == 0 else (Color("#FDE68A") if i % 3 == 1 else Color("#DDD6FE"))
		})


func _on_flag_changed(_flag_name: String, _value: bool) -> void:
	queue_redraw()


func scroll_by(delta_x: float) -> void:
	var max_scroll := maxf(0.0, ROOM_WIDTH - get_viewport_rect().size.x)
	target_scroll_x = clampf(target_scroll_x + delta_x, 0.0, max_scroll)


func _process(delta: float) -> void:
	if not visible:
		return
	anim_time += delta
	if click_ripple_age < 1.0:
		click_ripple_age += delta

	var key_dir := Input.get_axis("ui_left", "ui_right")
	if absf(key_dir) > 0.01:
		scroll_by(key_dir * 640.0 * delta)

	var max_scroll := maxf(0.0, ROOM_WIDTH - get_viewport_rect().size.x)
	target_scroll_x = clampf(target_scroll_x, 0.0, max_scroll)
	scroll_x = lerpf(scroll_x, target_scroll_x, minf(1.0, delta * 9.0))
	current_zoom = RoomFX.apply_camera_zoom(self, delta, scroll_x, is_zoomed, zoom_focus, current_zoom)
	queue_redraw()


func handle_room_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				is_dragging = true
				drag_start_mouse_x = get_viewport().get_mouse_position().x
				drag_start_scroll_x = target_scroll_x
				drag_distance = 0.0
			else:
				var was_click := drag_distance < 22.0
				is_dragging = false
				if was_click:
					var lp := get_local_mouse_position()
					click_ripple_pos = lp
					click_ripple_age = 0.0
					var hit := _hit_test(lp)
					if hit != "":
						hotspot_clicked.emit(hit)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			scroll_by(-150.0)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			scroll_by(150.0)
	elif event is InputEventMouseMotion:
		var mouse_x := get_viewport().get_mouse_position().x
		if is_dragging:
			var dx := mouse_x - drag_start_mouse_x
			drag_distance = maxf(drag_distance, absf(dx))
			var max_scroll := maxf(0.0, ROOM_WIDTH - get_viewport_rect().size.x)
			target_scroll_x = clampf(drag_start_scroll_x - dx, 0.0, max_scroll)
		else:
			var hit := _hit_test(get_local_mouse_position())
			if hit != hovered_hotspot:
				hovered_hotspot = hit
				if hit != "":
					hotspot_hovered.emit(str(HOTSPOTS[hit]["label"]))
				else:
					hotspot_hovered.emit("")


func _get_hotspot_rect(id: String) -> Rect2:
	var r: Rect2 = HOTSPOTS[id]["rect"]
	var sx := ROOM_WIDTH / VECTOR_WIDTH
	return Rect2(r.position.x * sx, r.position.y, r.size.x * sx, r.size.y)


func _hit_test(local_pos: Vector2) -> String:
	for id in HOTSPOTS.keys():
		if _get_hotspot_rect(id).has_point(local_pos):
			return id
	return ""


func _draw() -> void:
	var sway_y := sin(anim_time * 3.0) * 0.8
	draw_set_transform(Vector2(0, sway_y), 0.0, Vector2.ONE)

	if bg_texture != null:
		draw_texture_rect(bg_texture, Rect2(0, 0, ROOM_WIDTH, ROOM_HEIGHT), false)
		_draw_textured_overlays()
	else:
		_draw_glass_greenhouse_shell()
		_draw_moonlight_shafts()
		_draw_hanging_baskets()
		_draw_star_vines_and_planters()
		_draw_greenhouse_bed()
		_draw_paint_table()
		_draw_gramophone()
		_draw_easel_and_luna()
		_draw_star_mirror()
		_draw_exit_door()
		_draw_tick_companion()
		_draw_floating_petals()
		if not is_zoomed:
			for id in HOTSPOTS.keys():
				RoomFX.draw_hotspot_pin(self, _get_hotspot_rect(id), _get_hotspot_status(id), hovered_hotspot == id, anim_time, str(HOTSPOTS[id]["label"]).split(" (")[0])
		RoomFX.draw_click_ripple(self, click_ripple_pos, click_ripple_age)
	_draw_hover_highlight()

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_textured_overlays() -> void:
	var sx := ROOM_WIDTH / VECTOR_WIDTH
	# 화가 소녀 루나 & 동행 티크 토큰 배치
	var luna_r := _get_hotspot_rect("easel_luna")
	RoomFX.draw_npc_token(self, luna_r.get_center() + Vector2(56, -24), luna_texture, anim_time, 48.0)
	RoomFX.draw_npc_token(self, Vector2(822.0 * sx, 420.0), tick_texture, anim_time, 30.0)

	if GameState.has_flag("ch3_door_unlocked"):
		var d := _get_hotspot_rect("car3_door")
		draw_rect(d.grow(-8), Color(1.0, 0.9, 0.58, 0.42))

	for id in HOTSPOTS.keys():
		RoomFX.draw_hotspot_pin(self, _get_hotspot_rect(id), _get_hotspot_status(id), hovered_hotspot == id, anim_time, str(HOTSPOTS[id]["label"]).split(" (")[0])
	RoomFX.draw_click_ripple(self, click_ripple_pos, click_ripple_age)

	for p in petals:
		var px := fmod(float(p["x"]), ROOM_WIDTH) + sin(anim_time * 0.9 + float(p["phase"])) * 22.0
		var py := fmod(float(p["y"]) + anim_time * 14.0, 560.0) + 60.0
		var col: Color = p["col"]
		var a := 0.28 + 0.28 * absf(sin(anim_time * 1.6 + float(p["phase"])))
		draw_circle(Vector2(px, py), float(p["r"]), Color(col.r, col.g, col.b, a))


func _get_hotspot_status(id: String) -> String:
	match id:
		"greenhouse_bed": return "done" if GameState.has_flag("ch3_flowers_solved") else "ready"
		"paint_table": return "done" if GameState.has_flag("ch3_paint_mixed") else "ready"
		"gramophone": return "done" if GameState.has_flag("ch3_melody_solved") else "ready"
		"star_mirror":
			if GameState.has_flag("ch3_mirror_solved"): return "done"
			return "ready" if GameState.has_item("prism_lens") else "locked"
		"easel_luna":
			if GameState.has_flag("ch3_portrait_done"): return "done"
			return "ready"
		"car3_door": return "ready" if GameState.has_flag("ch3_door_unlocked") else "locked"
	return "ready"


# ==============================================================================
# 1. 아르누보 빅토리아 유리 온실 (은하수 · 오로라 · 유성 · 로즈 아치 · 대리석 바닥)
# ==============================================================================
func _draw_greenhouse_bed() -> void:
	var r := _get_hotspot_rect("greenhouse_bed")
	draw_rect(r, Color("#1A2E22"))
	draw_rect(r, Color("#D4AF37"), false, 2.5)
	draw_rect(Rect2(r.position.x + 8, r.position.y + 42, r.size.x - 16, r.size.y - 50), Color("#3F2A1D"))
	var cols: Array[Color] = [Color("#93C5FD"), Color("#FACC15"), Color("#38BDF8")]
	for i in range(3):
		var fx := r.position.x + 32.0 + float(i) * 42.0
		var fy := r.position.y + 62.0
		draw_line(Vector2(fx, fy + 38), Vector2(fx, fy), Color("#22C55E"), 3.0)
		draw_circle(Vector2(fx, fy), 11.0, Color("#4ADE80") if GameState.has_flag("ch3_flowers_solved") else cols[i])


func _draw_glass_greenhouse_shell() -> void:
	_draw_v_gradient_rect(Rect2(0, 0, ROOM_WIDTH, 392), Color("#05091B"), Color("#182756"))

	# 부드러운 오로라/은하수 성운 커튼
	for i in range(7):
		var wave := sin(anim_time * 0.5 + float(i) * 0.8) * 14.0
		var col := Color(0.45, 0.72, 0.98, 0.045) if i % 2 == 0 else Color(0.66, 0.52, 0.98, 0.04)
		draw_line(
			Vector2(0, 235 - float(i) * 24.0 + wave),
			Vector2(ROOM_WIDTH, 55 + float(i) * 20.0 - wave),
			col, 38.0
		)

	# 큰 달 & 후광 (중앙 유리돔 너머)
	var moon := Vector2(1135, 92)
	draw_circle(moon, 95.0, Color(0.99, 0.95, 0.75, 0.06))
	draw_circle(moon, 56.0, Color(0.99, 0.95, 0.75, 0.12))
	draw_circle(moon, 34.0, Color("#FEF9C3"))
	draw_circle(moon + Vector2(12, -8), 29.0, Color("#0A1332"))

	# 흐르는 별빛 & 십자 스파클
	for s in stars:
		var sx := fmod(float(s["x"]) - anim_time * float(s["speed"]) + ROOM_WIDTH * 4.0, ROOM_WIDTH)
		var sy := float(s["y"])
		var tw := 0.4 + 0.6 * sin(anim_time * 2.5 + float(s["phase"]))
		var pos := Vector2(sx, sy)
		var r := float(s["r"])
		draw_circle(pos, r, Color(0.96, 0.98, 1.0, tw))
		if bool(s["sparkle"]):
			draw_line(pos - Vector2(r * 3.0, 0), pos + Vector2(r * 3.0, 0), Color(0.8, 0.94, 1.0, tw * 0.75), 1.0)
			draw_line(pos - Vector2(0, r * 3.0), pos + Vector2(0, r * 3.0), Color(0.8, 0.94, 1.0, tw * 0.75), 1.0)

	# 간헐적 유성
	var mt := fmod(anim_time, 5.8)
	if mt < 0.7:
		var p := mt / 0.7
		var head := Vector2(lerpf(1720.0, 1240.0, p), lerpf(28.0, 150.0, p))
		draw_line(head, head + Vector2(68, -18), Color(0.9, 0.97, 1.0, (1.0 - p) * 0.85), 2.4)
		draw_circle(head, 3.0, Color.WHITE)

	# 빅토리아 유리 온실 아치 & 장미창(로즈) 원형 장식
	for x in range(0, int(ROOM_WIDTH), 220):
		draw_rect(Rect2(x, 0, 16, 405), Color("#183244"))
		draw_rect(Rect2(x + 5, 0, 4, 405), Color("#D4AF37", 0.75))
		# 2중 아치 리브
		draw_arc(Vector2(x + 110, 134), 104.0, PI, TAU, 28, Color("#1F4157"), 10.0)
		draw_arc(Vector2(x + 110, 134), 104.0, PI, TAU, 28, Color("#E5C068", 0.75), 2.2)
		# 상단 작은 로즈 원형 장식
		draw_arc(Vector2(x + 110, 56), 22.0, 0.0, TAU, 20, Color("#D4AF37", 0.5), 2.0)

	# 가로 유리 프레임 & 황동 장식 레일
	draw_rect(Rect2(0, 128, ROOM_WIDTH, 10), Color("#183244"))
	draw_rect(Rect2(0, 131, ROOM_WIDTH, 3), Color("#D4AF37", 0.6))
	draw_rect(Rect2(0, 388, ROOM_WIDTH, 18), Color("#162D3D"))
	draw_rect(Rect2(0, 393, ROOM_WIDTH, 5), Color("#E5C068"))

	# 하단 인디고 & 황동 몰딩 웨인스코팅
	_draw_v_gradient_rect(Rect2(0, 406, ROOM_WIDTH, 188), Color("#1C2C4B"), Color("#111B30"))
	for x in range(16, int(ROOM_WIDTH) - 16, 180):
		var panel := Rect2(x + 10, 422, 150, 150)
		draw_rect(panel, Color("#24375C"))
		draw_rect(panel, Color("#476496"), false, 2.0)
		draw_rect(panel.grow(-10), Color("#192744"))
		draw_rect(panel.grow(-10), Color("#D4AF37", 0.25), false, 1.5)

	# 원근 대리석 체크무늬 바닥
	_draw_v_gradient_rect(Rect2(0, 594, ROOM_WIDTH, 126), Color("#243652"), Color("#111B2E"))
	var cx := ROOM_WIDTH * 0.5
	for i in range(-18, 19):
		var tx := cx + float(i) * 74.0
		var bx := cx + float(i) * 116.0
		if i % 2 == 0:
			draw_colored_polygon(PackedVector2Array([
				Vector2(tx, 594), Vector2(tx + 74.0, 594),
				Vector2(bx + 116.0, 720), Vector2(bx, 720)
			]), Color("#38BDF8", 0.06))
		draw_line(Vector2(tx, 594), Vector2(bx, 720), Color("#7DD3FC", 0.16), 1.8)
	draw_line(Vector2(0, 646), Vector2(ROOM_WIDTH, 646), Color("#7DD3FC", 0.16), 1.5)


func _draw_moonlight_shafts() -> void:
	# 유리 천장에서 대각선으로 내려오는 신비로운 달빛 빛줄기
	for sx in [360.0, 1080.0, 1660.0]:
		draw_colored_polygon(PackedVector2Array([
			Vector2(sx, 0), Vector2(sx + 130, 0),
			Vector2(sx - 60, 620), Vector2(sx - 190, 620)
		]), Color(0.75, 0.88, 1.0, 0.045))


# ==============================================================================
# 2. 천장 행잉 플랜트(꽃바구니) + 잎사귀·5잎 별꽃 덩굴 화분
# ==============================================================================
func _draw_hanging_baskets() -> void:
	for bx in [440.0, 960.0, 1490.0]:
		var sway := sin(anim_time * 1.4 + bx * 0.01) * 4.0
		var bp := Vector2(bx + sway, 186.0)
		draw_line(Vector2(bx, 130), bp + Vector2(-18, -8), Color("#D4AF37", 0.7), 2.0)
		draw_line(Vector2(bx, 130), bp + Vector2(18, -8), Color("#D4AF37", 0.7), 2.0)
		# 황동 바구니
		draw_colored_polygon(PackedVector2Array([
			bp + Vector2(-26, -8), bp + Vector2(26, -8),
			bp + Vector2(16, 16), bp + Vector2(-16, 16)
		]), Color("#8C6226"))
		# 넘쳐흐르는 잎과 발광 꽃
		for ox in [-20.0, -6.0, 10.0, 22.0]:
			_draw_ellipse(bp + Vector2(ox, -10), 12.0, 7.0, Color("#15803D"))
		_draw_star_flower(bp + Vector2(-14, -16), 8.0, Color("#38BDF8"))
		_draw_star_flower(bp + Vector2(12, -14), 7.0, Color("#FDE68A"))
		_draw_star_flower(bp + Vector2(0, -22), 9.0, Color("#C4B5FD"))


func _draw_star_vines_and_planters() -> void:
	for vx in [90.0, 525.0, 915.0, 1445.0]:
		var fvx: float = float(vx)
		draw_ellipse_shadow(Vector2(fvx, 602), 38.0, 10.0)
		# 장식 테라코타 화분
		draw_colored_polygon(PackedVector2Array([
			Vector2(fvx - 30, 536), Vector2(fvx + 30, 536),
			Vector2(fvx + 22, 598), Vector2(fvx - 22, 598)
		]), Color("#7C4A33"))
		draw_rect(Rect2(fvx - 34, 526, 68, 12), Color("#9A5B3E"))
		draw_rect(Rect2(fvx - 34, 530, 68, 3), Color("#D4AF37", 0.65))

		var prev := Vector2(fvx, 526.0)
		for step in range(1, 10):
			var ny: float = 526.0 - float(step) * 44.0
			var nx: float = fvx + sin(float(step) * 1.1 + fvx) * 24.0
			var cur := Vector2(nx, ny)
			draw_line(prev, cur, Color("#15803D"), 4.2)
			# 나뭇잎 페어
			_draw_ellipse(cur + Vector2(-10, 4), 10.0, 4.5, Color("#22C55E", 0.85))
			_draw_ellipse(cur + Vector2(10, -4), 10.0, 4.5, Color("#16A34A", 0.85))
			if step % 2 == 0:
				var fcol := Color("#38BDF8") if int(fvx) % 2 == 0 else (Color("#FDE68A") if step % 4 == 0 else Color("#C4B5FD"))
				_draw_star_flower(cur, 9.5, fcol)
			prev = cur


func _draw_star_flower(center: Vector2, radius: float, col: Color) -> void:
	var glow := 0.22 + 0.14 * sin(anim_time * 2.5 + center.x * 0.02)
	draw_circle(center, radius * 2.2, Color(col.r, col.g, col.b, glow))
	for i in range(5):
		var a := float(i) / 5.0 * TAU + anim_time * 0.2
		var p := center + Vector2(cos(a), sin(a)) * (radius * 0.72)
		draw_circle(p, radius * 0.45, col)
	draw_circle(center, radius * 0.35, Color("#FFFBEB"))


# ==============================================================================
# 3. 물감 팔레트 테이블 (5색 원색·명암 튜브 + 붓통 + 발광 물감병)
# ==============================================================================
func _draw_paint_table() -> void:
	draw_ellipse_shadow(Vector2(305, 604), 136.0, 14.0)
	draw_rect(Rect2(190, 488, 16, 114), Color("#4A2C22"))
	draw_rect(Rect2(406, 488, 16, 114), Color("#4A2C22"))
	draw_rect(Rect2(174, 468, 264, 24), Color("#6D4130"))
	draw_rect(Rect2(174, 468, 264, 5), Color("#945A44"))
	draw_rect(Rect2(174, 488, 264, 4), Color("#D4AF37", 0.55))

	# 나무 팔레트 + 5색 물감 (빨·파·노·흰·검)
	_draw_ellipse(Vector2(256, 456), 58.0, 18.0, Color("#DFC092"))
	draw_circle(Vector2(222, 456), 7.5, Color("#EF4444"))
	draw_circle(Vector2(240, 448), 7.5, Color("#3B82F6"))
	draw_circle(Vector2(260, 447), 7.5, Color("#FACC15"))
	draw_circle(Vector2(280, 450), 7.0, Color("#F8FAFC"))
	draw_circle(Vector2(294, 458), 7.0, Color("#1E293B"))

	# 도자기 붓통 + 붓 3자루
	draw_rect(Rect2(326, 434, 24, 34), Color("#E2E8F0"))
	draw_line(Vector2(332, 434), Vector2(324, 404), Color("#78350F"), 3.0)
	draw_line(Vector2(338, 434), Vector2(338, 398), Color("#92400E"), 3.0)
	draw_line(Vector2(344, 434), Vector2(352, 406), Color("#78350F"), 3.0)

	# 발광 별빛 물감 유리병 3개
	var cols: Array[Color] = [Color("#C084FC"), Color("#0F766E"), Color("#FB7185")]
	for i in range(3):
		var bx := 362.0 + float(i) * 24.0
		draw_rect(Rect2(bx, 432, 18, 36), Color("#E2E8F0", 0.35))
		draw_rect(Rect2(bx + 2, 444, 14, 22), cols[i])
		draw_rect(Rect2(bx + 4, 426, 10, 6), Color("#92400E"))

	if not GameState.has_flag("ch3_paint_mixed"):
		var p := 0.4 + 0.5 * absf(sin(anim_time * 3.0))
		draw_circle(Vector2(256, 442), 20.0 + p * 6.0, Color(0.99, 0.9, 0.54, p * 0.32))


# ==============================================================================
# 4. 빈티지 황동 축음기
# ==============================================================================
func _draw_gramophone() -> void:
	var cx := 736.0
	draw_ellipse_shadow(Vector2(cx, 604), 78.0, 14.0)
	_draw_v_gradient_rect(Rect2(cx - 58, 456, 116, 146), Color("#5B3427"), Color("#381F17"))
	draw_rect(Rect2(cx - 58, 456, 116, 146), Color("#D4AF37"), false, 2.5)
	draw_rect(Rect2(cx - 44, 474, 88, 110), Color("#46271D"))
	draw_rect(Rect2(cx - 44, 474, 88, 110), Color("#D4AF37", 0.45), false, 1.5)

	_draw_ellipse(Vector2(cx, 452), 48.0, 11.0, Color("#0F172A"))
	_draw_ellipse(Vector2(cx, 452), 16.0, 4.5, Color("#DC2626"))
	draw_line(Vector2(cx + 28, 448), Vector2(cx + 28, 392), Color("#B8893A"), 7.5)
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx + 28, 404), Vector2(cx - 48, 330),
		Vector2(cx - 32, 428), Vector2(cx + 28, 412)
	]), Color("#D4AF37"))
	_draw_ellipse(Vector2(cx - 40, 379), 17.0, 49.0, Color("#8B6528"))
	_draw_ellipse(Vector2(cx - 38, 379), 12.0, 40.0, Color("#FDE68A", 0.48))

	if GameState.has_flag("ch3_melody_solved"):
		for i in range(4):
			var t := anim_time * 1.7 + float(i) * 1.6
			var np := Vector2(cx - 58 + sin(t) * 20.0, 355 - fmod(t * 24.0, 72.0))
			draw_circle(np, 5.0, Color("#FDE68A", 0.85))
			draw_line(np + Vector2(4, 0), np + Vector2(4, -14), Color("#FDE68A", 0.85), 2.0)


# ==============================================================================
# 5. 이젤 & 초상화 + 종이 가면 화가 소녀 '루나'
# ==============================================================================
func _draw_easel_and_luna() -> void:
	var done := GameState.has_flag("ch3_portrait_done")

	var ex := 1125.0
	draw_ellipse_shadow(Vector2(ex, 604), 72.0, 12.0)
	draw_line(Vector2(ex, 256), Vector2(ex - 54, 600), Color("#5E3626"), 10.0)
	draw_line(Vector2(ex, 256), Vector2(ex + 54, 600), Color("#5E3626"), 10.0)
	draw_rect(Rect2(ex - 78, 464, 156, 14), Color("#6E402D"))

	var cv := Rect2(ex - 66, 290, 132, 174)
	draw_rect(cv.grow(8), Color("#B8893A"))
	draw_rect(cv.grow(4), Color("#FDE68A"))
	if done:
		_draw_v_gradient_rect(cv, Color("#1E3A8A"), Color("#4C1D95"))
		draw_circle(cv.get_center() + Vector2(0, -14), 34.0, Color("#FDE68A", 0.28))
		draw_circle(cv.get_center() + Vector2(0, -14), 24.0, Color("#FEF3E2"))
		draw_circle(cv.get_center() + Vector2(-8, -16), 3.2, Color("#1E293B"))
		draw_circle(cv.get_center() + Vector2(8, -16), 3.2, Color("#1E293B"))
		draw_arc(cv.get_center() + Vector2(0, -8), 8.0, 0.1, PI - 0.1, 12, Color("#B91C1C"), 2.4)
		draw_colored_polygon(PackedVector2Array([
			cv.get_center() + Vector2(-26, 12), cv.get_center() + Vector2(26, 12),
			cv.get_center() + Vector2(38, 82), cv.get_center() + Vector2(-38, 82)
		]), Color("#2563EB"))
	else:
		_draw_v_gradient_rect(cv, Color("#CBD5E1"), Color("#94A3B8"))
		draw_arc(cv.get_center() + Vector2(0, -14), 24.0, 0.0, TAU, 24, Color("#475569"), 2.0)

	# --- 화가 소녀 '루나' ---
	var lx := 1295.0
	var bob := sin(anim_time * 2.4) * 2.0
	draw_ellipse_shadow(Vector2(lx, 600), 48.0, 12.0)

	# 풍성한 남보라 드레스 + 레이스 밑단
	draw_colored_polygon(PackedVector2Array([
		Vector2(lx - 24, 434 + bob), Vector2(lx + 24, 434 + bob),
		Vector2(lx + 54, 596), Vector2(lx - 54, 596)
	]), Color("#312E81"))
	draw_line(Vector2(lx - 52, 592), Vector2(lx + 52, 592), Color("#E0E7FF"), 4.0)
	# 화가 앞치마 + 물감 얼룩
	draw_colored_polygon(PackedVector2Array([
		Vector2(lx - 18, 456 + bob), Vector2(lx + 18, 456 + bob),
		Vector2(lx + 32, 586), Vector2(lx - 32, 586)
	]), Color("#F1F5F9"))
	draw_circle(Vector2(lx - 10, 540), 4.0, Color("#38BDF8", 0.7))
	draw_circle(Vector2(lx + 12, 554), 4.5, Color("#C084FC", 0.7))
	draw_circle(Vector2(lx + 4, 526), 3.5, Color("#FACC15", 0.7))

	# 은빛 긴 머리카락
	var head := Vector2(lx, 396 + bob)
	_draw_ellipse(head + Vector2(0, 18), 32.0, 36.0, Color("#CBD5E1"))
	draw_circle(head, 25.0, Color("#FEF3E2"))
	if not done:
		_draw_ellipse(head, 22.0, 26.0, Color("#FDF6E3"))
		draw_circle(head + Vector2(-8, -2), 3.0, Color("#334155"))
		draw_circle(head + Vector2(8, -2), 3.0, Color("#334155"))
		draw_circle(head + Vector2(0, -14), 4.5, Color("#60A5FA"))
	else:
		draw_circle(head + Vector2(-8, -2), 3.2, Color("#1E293B"))
		draw_circle(head + Vector2(8, -2), 3.2, Color("#1E293B"))
		draw_circle(head + Vector2(-13, 5), 4.0, Color("#FDA4AF", 0.55))
		draw_circle(head + Vector2(13, 5), 4.0, Color("#FDA4AF", 0.55))
		draw_arc(head + Vector2(0, 6), 7.0, 0.1, PI - 0.1, 10, Color("#BE123C"), 2.2)

	# 베레모 & 손에 든 붓
	_draw_ellipse(head + Vector2(4, -24), 30.0, 13.0, Color("#6366F1"))
	draw_line(Vector2(lx - 26, 488 + bob), Vector2(lx - 66, 456 + bob), Color("#92400E"), 3.5)


# ==============================================================================
# 6. 아르누보 별빛 반사 거울 장치
# ==============================================================================
func _draw_star_mirror() -> void:
	var m := Rect2(1538, 180, 188, 294)
	var solved := GameState.has_flag("ch3_mirror_solved")
	draw_rect(m.grow(12), Color("#0F172A", 0.65))
	draw_rect(m.grow(8), Color("#B8893A"))
	draw_rect(m.grow(4), Color("#FDE68A"))
	_draw_v_gradient_rect(m, Color("#0C1938"), Color("#1E3A8A") if solved else Color("#334155"))

	# 거울 유리 반사광
	draw_colored_polygon(PackedVector2Array([
		m.position + Vector2(24, 0), m.position + Vector2(72, 0),
		m.position + Vector2(0, 118), m.position + Vector2(0, 62)
	]), Color(1, 1, 1, 0.08))

	# 상단 아르누보 프리즘 소켓 & 꽃 장식
	var sock := Vector2(m.get_center().x, m.position.y - 18)
	draw_circle(sock, 18.0, Color("#D4AF37"))
	draw_circle(sock, 10.0, Color("#38BDF8") if solved else Color("#1E293B"))
	_draw_star_flower(sock + Vector2(-34, 8), 7.5, Color("#38BDF8"))
	_draw_star_flower(sock + Vector2(34, 8), 7.5, Color("#38BDF8"))
	if solved:
		draw_circle(m.get_center(), 66.0, Color(0.38, 0.78, 1.0, 0.18))


# ==============================================================================
# 7. 3호차 출구 문 & 티크 & 별빛 꽃잎
# ==============================================================================
func _draw_exit_door() -> void:
	var d := Rect2(1918, 152, 196, 444)
	var unlocked := GameState.has_flag("ch3_door_unlocked")
	draw_rect(d.grow(10), Color("#0F172A"))
	draw_rect(d.grow(6), Color("#D4AF37"))

	if unlocked:
		_draw_v_gradient_rect(d, Color("#FEF3C7"), Color("#D97706"))
		draw_rect(Rect2(d.position.x + 22, d.position.y + 24, d.size.x - 44, d.size.y - 36), Color("#FFFBEB", 0.85))
		draw_colored_polygon(PackedVector2Array([
			Vector2(d.position.x, d.end.y), Vector2(d.end.x, d.end.y),
			Vector2(d.end.x + 40, 720), Vector2(d.position.x - 80, 720)
		]), Color(1.0, 0.88, 0.55, 0.24))
	else:
		_draw_v_gradient_rect(d, Color("#1E293B"), Color("#0F172A"))
		var g := Rect2(1950, 190, 132, 162)
		_draw_v_gradient_rect(g, Color("#0C1938"), Color("#312E81"))
		draw_rect(g, Color("#D4AF37"), false, 4.0)
		draw_rect(Rect2(1972, 376, 88, 32), Color("#D4AF37"))
		draw_rect(Rect2(1946, 434, 140, 132), Color("#172540"))
		draw_circle(Vector2(1938, 424), 9.0, Color("#FDE68A"))


func _draw_tick_companion() -> void:
	var bob := sin(anim_time * 4.2) * 2.4
	var pos := Vector2(822, 440 + bob)
	draw_ellipse_shadow(Vector2(822, 460), 14.0, 4.0)
	_draw_ellipse(pos, 15.0, 12.0, Color("#D4AF37"))
	_draw_ellipse(pos + Vector2(3, 1), 9.0, 6.0, Color("#FDE68A", 0.75))
	draw_circle(pos + Vector2(-11, -8), 9.0, Color("#E5C068"))
	draw_colored_polygon(PackedVector2Array([
		pos + Vector2(-19, -9), pos + Vector2(-26, -6), pos + Vector2(-18, -4)
	]), Color("#F59E0B"))
	draw_circle(pos + Vector2(-13, -10), 2.3, Color("#0F172A"))


func _draw_floating_petals() -> void:
	for p in petals:
		var px := float(p["x"]) + sin(anim_time * 0.9 + float(p["phase"])) * 24.0
		var py := fmod(float(p["y"]) + anim_time * 14.0, 560.0) + 60.0
		var col: Color = p["col"]
		var a := 0.28 + 0.28 * absf(sin(anim_time * 1.6 + float(p["phase"])))
		draw_circle(Vector2(px, py), float(p["r"]), Color(col.r, col.g, col.b, a))


func _draw_hover_highlight() -> void:
	if hovered_hotspot == "" or not HOTSPOTS.has(hovered_hotspot):
		return
	var rect: Rect2 = _get_hotspot_rect(hovered_hotspot)
	var alpha := 0.5 + 0.4 * sin(anim_time * 5.0)
	draw_rect(rect.grow(3), Color(0.58, 0.82, 1.0, alpha * 0.28), false, 7.0)
	draw_rect(rect, Color(0.95, 0.96, 1.0, alpha), false, 2.5)


func _draw_v_gradient_rect(rect: Rect2, top_col: Color, bot_col: Color) -> void:
	draw_polygon(
		PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]),
		PackedColorArray([top_col, top_col, bot_col, bot_col])
	)


func _draw_ellipse(center: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(24):
		var a := float(i) / 24.0 * TAU
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)


func draw_ellipse_shadow(center: Vector2, rx: float, ry: float) -> void:
	_draw_ellipse(center, rx, ry, Color(0.03, 0.04, 0.08, 0.52))
