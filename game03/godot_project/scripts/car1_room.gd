extends Node2D

signal hotspot_clicked(hotspot_id: String)
signal hotspot_hovered(label_text: String)

const VECTOR_WIDTH: float = 2200.0
const ROOM_HEIGHT: float = 720.0
var ROOM_WIDTH: float = 2200.0
var bg_texture: Texture2D = null
var madeleine_tex: Texture2D = null
var luna_tex: Texture2D = null
var conductor_tex: Texture2D = null
var tick_tex: Texture2D = null
var click_ripple_pos: Vector2 = Vector2.ZERO
var click_ripple_age: float = 1.0

var scroll_x: float = 440.0
var target_scroll_x: float = 440.0
var is_zoomed: bool = false
var zoom_focus: Vector2 = Vector2.ZERO
var current_zoom: float = 1.0
var anim_time: float = 0.0
var gear_angle: float = 0.0
var hovered_hotspot: String = ""
var is_dragging: bool = false
var drag_start_mouse_x: float = 0.0
var drag_start_scroll_x: float = 0.0
var drag_distance: float = 0.0

var stars: Array[Dictionary] = []

const HOTSPOTS: Dictionary = {
	"reunion_guests": {
		"rect": Rect2(115, 290, 355, 310),
		"label": "재회한 승객들 (마들렌 · 루나 · 부엉이 차장)"
	},
	"memory_altar": {
		"rect": Rect2(540, 360, 270, 235),
		"label": "기억의 제단 (4개 객차 유물 보관함)"
	},
	"steam_valves": {
		"rect": Rect2(540, 145, 270, 195),
		"label": "황동 증기 밸브 (압력 조율)"
	},
	"musicbox_core": {
		"rect": Rect2(920, 175, 420, 425),
		"label": "거대한 별빛 오르골 제어판"
	},
	"brake_lever": {
		"rect": Rect2(1500, 345, 195, 255),
		"label": "황금 브레이크 레버 (최종 선택)"
	},
	"front_windshield": {
		"rect": Rect2(1745, 130, 395, 355),
		"label": "기관실 앞유리창 (은하수 철로 & 여명)"
	}
}


func _ready() -> void:
	ROOM_WIDTH = VECTOR_WIDTH
	bg_texture = null
	_init_stars()
	GameState.flag_changed.connect(_on_flag_changed)


func zoom_to_hotspot(id: String) -> void:
	if not HOTSPOTS.has(id):
		return
	zoom_focus = _get_hotspot_rect(id).get_center()
	is_zoomed = true


func zoom_out() -> void:
	is_zoomed = false


func _init_stars() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 408
	stars.clear()
	for i in range(90):
		stars.append({
			"x": rng.randf_range(0.0, 380.0),
			"y": rng.randf_range(0.0, 260.0),
			"r": rng.randf_range(1.2, 2.8),
			"phase": rng.randf_range(0.0, TAU)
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
	if GameState.has_flag("ch5_gears_synced"):
		gear_angle += delta * 0.9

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
		_draw_engine_room_shell()
		_draw_background_giant_gears()
		_draw_front_windshield()
		_draw_reunion_guests()
		_draw_steam_valves()
		_draw_memory_altar()
		_draw_musicbox_core()
		_draw_brake_lever()
		_draw_tick_companion()
		if not is_zoomed:
			for id in HOTSPOTS.keys():
				RoomFX.draw_hotspot_pin(self, _get_hotspot_rect(id), _get_hotspot_status(id), hovered_hotspot == id, anim_time, str(HOTSPOTS[id]["label"]).split(" (")[0])
		RoomFX.draw_click_ripple(self, click_ripple_pos, click_ripple_age)
	_draw_hover_highlight()

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_textured_overlays() -> void:
	var sx := ROOM_WIDTH / VECTOR_WIDTH
	# 재회한 승객 3명 + 티크 토큰 배치
	RoomFX.draw_npc_token(self, Vector2(180.0 * sx, 430.0), madeleine_tex, anim_time, 34.0)
	RoomFX.draw_npc_token(self, Vector2(290.0 * sx, 420.0), luna_tex, anim_time, 34.0)
	RoomFX.draw_npc_token(self, Vector2(405.0 * sx, 415.0), conductor_tex, anim_time, 38.0)
	RoomFX.draw_npc_token(self, Vector2(1385.0 * sx, 345.0), tick_tex, anim_time, 32.0)

	# 트루 엔딩 시 찬란한 아침 햇살 오버레이
	if GameState.has_flag("ch5_time_advanced"):
		draw_rect(Rect2(0, 0, ROOM_WIDTH, ROOM_HEIGHT), Color(1.0, 0.94, 0.72, 0.22))
	elif GameState.has_flag("ch5_gears_synced"):
		var lever_r := _get_hotspot_rect("brake_lever")
		var pulse := 0.3 + 0.35 * sin(anim_time * 3.5)
		draw_circle(lever_r.get_center(), 46.0, Color(1.0, 0.9, 0.48, pulse * 0.4))

	for id in HOTSPOTS.keys():
		RoomFX.draw_hotspot_pin(self, _get_hotspot_rect(id), _get_hotspot_status(id), hovered_hotspot == id, anim_time, str(HOTSPOTS[id]["label"]).split(" (")[0])
	RoomFX.draw_click_ripple(self, click_ripple_pos, click_ripple_age)


func _get_hotspot_status(id: String) -> String:
	match id:
		"steam_valves": return "done" if GameState.has_flag("ch5_valves_solved") else "ready"
		"memory_altar": return "done" if GameState.has_flag("ch5_relics_aligned") else "ready"
		"musicbox_core":
			if GameState.has_flag("ch5_gears_synced"): return "done"
			return "ready" if GameState.has_item("musicbox_winding_key") else "locked"
		"brake_lever": return "ready" if GameState.has_flag("ch5_gears_synced") else "locked"
	return "ready"


# ==============================================================================
# 1. 기관실 건축 (황동 아치 리브, 깊은 밤·여명 톤, 황금 바닥)
# ==============================================================================
func _draw_steam_valves() -> void:
	var r := _get_hotspot_rect("steam_valves")
	draw_rect(r, Color("#241914"))
	draw_rect(r, Color("#D4AF37"), false, 3.0)
	for i in range(4):
		var vc := Vector2(r.position.x + 44.0 + float(i) * 60.0, r.position.y + 92.0)
		var col := Color("#4ADE80") if GameState.has_flag("ch5_valves_solved") else Color("#FDE68A")
		draw_circle(vc, 22.0, Color("#3B2418"))
		draw_arc(vc, 22.0, 0.0, TAU, 20, col, 3.0)
		draw_line(vc - Vector2(18, 0), vc + Vector2(18, 0), col, 2.5)
		draw_line(vc - Vector2(0, 18), vc + Vector2(0, 18), col, 2.5)


func _draw_engine_room_shell() -> void:
	var dawn := GameState.has_flag("ch5_time_advanced")
	var wall_top := Color("#2B1F3A") if dawn else Color("#141226")
	var wall_bot := Color("#4A2E2B") if dawn else Color("#241B35")
	_draw_v_gradient_rect(Rect2(0, 0, ROOM_WIDTH, 594), wall_top, wall_bot)

	# 황동 기관실 아치 리브 & 증기 파이프
	for x in range(80, int(ROOM_WIDTH), 240):
		draw_rect(Rect2(x, 0, 22, 594), Color("#2C1E1A"))
		draw_rect(Rect2(x + 6, 0, 6, 594), Color("#B8893A", 0.7))
	draw_rect(Rect2(0, 96, ROOM_WIDTH, 18), Color("#8B6528"))
	draw_rect(Rect2(0, 100, ROOM_WIDTH, 5), Color("#FDE68A"))

	# 바닥 (황동 격자 & 레드/골드 카펫)
	_draw_v_gradient_rect(Rect2(0, 594, ROOM_WIDTH, 126), Color("#2B1D1A"), Color("#160E0D"))
	var cx := ROOM_WIDTH * 0.5
	for i in range(-18, 19):
		draw_line(Vector2(cx + float(i) * 76.0, 594), Vector2(cx + float(i) * 116.0, 720), Color("#D4AF37", 0.16), 2.0)


func _draw_background_giant_gears() -> void:
	_draw_gear(Vector2(980, 260), 115.0, 12, gear_angle, Color("#8B6528", 0.38))
	_draw_gear(Vector2(1210, 315), 95.0, 10, -gear_angle * 1.2, Color("#B8893A", 0.35))
	_draw_gear(Vector2(1130, 165), 68.0, 8, gear_angle * 1.5, Color("#D4AF37", 0.32))


func _draw_gear(center: Vector2, radius: float, teeth: int, angle: float, col: Color) -> void:
	draw_arc(center, radius, 0.0, TAU, 36, col, 14.0)
	draw_arc(center, radius * 0.45, 0.0, TAU, 24, col, 8.0)
	for i in range(teeth):
		var a := angle + float(i) / float(teeth) * TAU
		var p1 := center + Vector2(cos(a), sin(a)) * (radius - 4.0)
		var p2 := center + Vector2(cos(a), sin(a)) * (radius + 16.0)
		draw_line(p1, p2, col, 10.0)
	for i in range(4):
		var a := angle + float(i) * PI * 0.5
		draw_line(center - Vector2(cos(a), sin(a)) * (radius * 0.9), center + Vector2(cos(a), sin(a)) * (radius * 0.9), col, 5.0)


# ==============================================================================
# 2. 초대형 기관실 앞유리창 (은하수 철로 → 트루 엔딩 시 찬란한 여명!)
# ==============================================================================
func _draw_front_windshield() -> void:
	var w := Rect2(1755, 138, 375, 336)
	var dawn := GameState.has_flag("ch5_time_advanced")

	draw_rect(w.grow(10), Color("#1C1310"))
	draw_rect(w.grow(6), Color("#D4AF37"))

	if dawn:
		_draw_v_gradient_rect(w, Color("#3B82F6"), Color("#FDE68A"))
		draw_circle(Vector2(w.get_center().x, w.end.y - 40), 95.0, Color("#FEF08A", 0.5))
		draw_circle(Vector2(w.get_center().x, w.end.y - 40), 52.0, Color("#FFFBEB"))
	else:
		_draw_v_gradient_rect(w, Color("#05091B"), Color("#1E1B4B"))
		for s in stars:
			var tw := 0.45 + 0.55 * sin(anim_time * 2.5 + float(s["phase"]))
			draw_circle(w.position + Vector2(float(s["x"]), float(s["y"])), float(s["r"]), Color(1.0, 0.97, 0.85, tw))

	# 정면으로 뻗어가는 빛나는 은하수 철로 (원근 소실점)
	var vp := Vector2(w.get_center().x, w.end.y - 68)
	draw_line(vp, Vector2(w.position.x + 48, w.end.y), Color("#FDE68A", 0.75), 4.0)
	draw_line(vp, Vector2(w.end.x - 48, w.end.y), Color("#FDE68A", 0.75), 4.0)
	for i in range(1, 7):
		var t := float(i) / 7.0
		var y := lerpf(vp.y, w.end.y, t * t)
		var half_w := lerpf(10.0, 145.0, t * t)
		draw_line(Vector2(vp.x - half_w, y), Vector2(vp.x + half_w, y), Color("#FDE68A", 0.45), 2.5)


# ==============================================================================
# 3. 재회한 승객들 (마들렌 · 루나 · 부엉이 차장)
# ==============================================================================
func _draw_reunion_guests() -> void:
	var bob := sin(anim_time * 2.4) * 2.0

	# 마들렌 (좌)
	var mx := 178.0
	draw_ellipse_shadow(Vector2(mx, 598), 36.0, 9.0)
	draw_colored_polygon(PackedVector2Array([Vector2(mx - 20, 465 + bob), Vector2(mx + 20, 465 + bob), Vector2(mx + 34, 592), Vector2(mx - 34, 592)]), Color("#1E293B"))
	draw_rect(Rect2(mx - 14, 480 + bob, 28, 98), Color("#FFFBEB"))
	draw_circle(Vector2(mx, 440 + bob), 21.0, Color("#FEF3E2"))
	draw_circle(Vector2(mx, 408 + bob), 18.0, Color.WHITE) # 요리사 모자

	# 루나 (중앙 — 가면을 벗고 미소)
	var lx := 292.0
	draw_ellipse_shadow(Vector2(lx, 598), 36.0, 9.0)
	draw_colored_polygon(PackedVector2Array([Vector2(lx - 20, 462 + bob), Vector2(lx + 20, 462 + bob), Vector2(lx + 38, 592), Vector2(lx - 38, 592)]), Color("#312E81"))
	draw_circle(Vector2(lx, 438 + bob), 21.0, Color("#FEF3E2"))
	_draw_ellipse(Vector2(lx + 3, 418 + bob), 22.0, 9.0, Color("#6366F1")) # 베레모

	# 부엉이 차장 (우)
	var ox := 410.0
	draw_ellipse_shadow(Vector2(ox, 598), 44.0, 10.0)
	draw_colored_polygon(PackedVector2Array([Vector2(ox - 28, 435 + bob), Vector2(ox + 28, 435 + bob), Vector2(ox + 42, 592), Vector2(ox - 42, 592)]), Color("#1E293B"))
	draw_circle(Vector2(ox, 405 + bob), 28.0, Color("#8D6748"))
	draw_arc(Vector2(ox - 10, 403 + bob), 9.0, 0.0, TAU, 18, Color("#E5C068"), 2.2)
	draw_arc(Vector2(ox + 10, 403 + bob), 9.0, 0.0, TAU, 18, Color("#E5C068"), 2.2)
	draw_rect(Rect2(ox - 24, 368 + bob, 48, 14), Color("#1E293B"))


# ==============================================================================
# 4. 기억의 제단 (4개의 기억 유물 슬롯)
# ==============================================================================
func _draw_memory_altar() -> void:
	var aligned := GameState.has_flag("ch5_relics_aligned")
	var a := Rect2(552, 438, 246, 156)
	draw_ellipse_shadow(Vector2(675, 600), 132.0, 14.0)
	_draw_v_gradient_rect(a, Color("#543322"), Color("#301B12"))
	draw_rect(a, Color("#D4AF37"), false, 3.5)

	# 4개의 기억 수정 구슬 (정렬 완료 시 황금빛 점등)
	var cols: Array[Color] = [Color("#FDE68A"), Color("#FB7185"), Color("#38BDF8"), Color("#C084FC")]
	for i in range(4):
		var px := a.position.x + 38.0 + float(i) * 56.0
		var py := a.position.y - 16.0
		var col: Color = cols[i] if aligned else Color("#475569")
		if aligned:
			draw_circle(Vector2(px, py), 24.0, Color(col.r, col.g, col.b, 0.25))
		draw_circle(Vector2(px, py), 12.0, col)
		draw_rect(Rect2(px - 8, a.position.y - 4, 16, 8), Color("#D4AF37"))


# ==============================================================================
# 5. 거대한 별빛 오르골 제어판 & 대형 시계탑 (04:04 → 04:05)
# ==============================================================================
func _draw_musicbox_core() -> void:
	var synced := GameState.has_flag("ch5_gears_synced")
	var dawn := GameState.has_flag("ch5_time_advanced")
	var c := Vector2(1130, 385)

	# 거대한 황동 오르골 실린더 본체
	var body := Rect2(950, 365, 360, 228)
	_draw_v_gradient_rect(body, Color("#7A5321"), Color("#422A11"))
	draw_rect(body, Color("#E5C068"), false, 4.5)

	# 오르골 황동 원통 & 음정 핀들
	var cyl := Rect2(990, 410, 280, 74)
	_draw_v_gradient_rect(cyl, Color("#FDE68A"), Color("#B8893A"))
	for i in range(18):
		var px := cyl.position.x + 14.0 + float(i) * 14.5
		var py := cyl.position.y + 12.0 + fmod(float(i) * 19.0 + (gear_angle * 28.0 if synced else 0.0), 50.0)
		draw_circle(Vector2(px, py), 3.0, Color("#422A11"))

	# 상단 대형 황동 시계탑
	var clk := Vector2(c.x, 268)
	if synced or dawn:
		draw_circle(clk, 92.0, Color(1.0, 0.9, 0.5, 0.16))
	draw_circle(clk, 72.0, Color("#8C6226"))
	draw_circle(clk, 65.0, Color("#E5C068"))
	draw_circle(clk, 56.0, Color("#FFFBEB"))
	for i in range(12):
		var ang := float(i) / 12.0 * TAU - PI * 0.5
		draw_line(clk + Vector2(cos(ang), sin(ang)) * 45.0, clk + Vector2(cos(ang), sin(ang)) * 52.0, Color("#3B2322"), 2.5)

	# 시침/분침: 04:04 또는 04:05!
	var mins := 5.0 if dawn else 4.0
	var ha := (4.0 + mins / 60.0) / 12.0 * TAU - PI * 0.5
	var ma := (mins / 60.0) / 1.0 * TAU - PI * 0.5
	draw_line(clk, clk + Vector2(cos(ha), sin(ha)) * 30.0, Color("#1E293B"), 4.5)
	draw_line(clk, clk + Vector2(cos(ma), sin(ma)) * 42.0, Color("#B91C1C") if dawn else Color("#1E293B"), 3.0)
	draw_circle(clk, 5.0, Color("#D4AF37"))


# ==============================================================================
# 6. 황금 브레이크 레버 & 티크
# ==============================================================================
func _draw_brake_lever() -> void:
	var ready := GameState.has_flag("ch5_gears_synced")
	var pulled := GameState.has_flag("ch5_time_advanced")
	var base := Rect2(1535, 488, 125, 108)
	draw_ellipse_shadow(Vector2(1597, 600), 74.0, 12.0)
	_draw_v_gradient_rect(base, Color("#5E3B1E"), Color("#362010"))
	draw_rect(base, Color("#D4AF37"), false, 3.0)

	# 레버 손잡이 (기어 동기화 후 빛남)
	var top := Vector2(1635, 385) if pulled else Vector2(1560, 385)
	draw_line(Vector2(1597, 492), top, Color("#E5C068"), 10.0)
	if ready:
		var pulse := 0.35 + 0.35 * sin(anim_time * 3.5)
		draw_circle(top, 32.0, Color(1.0, 0.9, 0.45, pulse))
	draw_circle(top, 18.0, Color("#DC2626") if not pulled else Color("#4ADE80"))
	draw_arc(top, 18.0, 0.0, TAU, 24, Color("#FDE68A"), 3.0)


func _draw_tick_companion() -> void:
	var bob := sin(anim_time * 4.5) * 3.0
	var pos := Vector2(1385, 345 + bob)
	draw_circle(pos, 26.0, Color(1.0, 0.9, 0.5, 0.16))
	_draw_ellipse(pos, 16.0, 13.0, Color("#D4AF37"))
	_draw_ellipse(pos + Vector2(3, 1), 10.0, 6.5, Color("#FDE68A", 0.8))
	draw_circle(pos + Vector2(-11, -8), 9.5, Color("#E5C068"))
	draw_colored_polygon(PackedVector2Array([
		pos + Vector2(-19, -9), pos + Vector2(-27, -6), pos + Vector2(-18, -4)
	]), Color("#F59E0B"))
	draw_circle(pos + Vector2(-13, -10), 2.3, Color("#0F172A"))


func _draw_hover_highlight() -> void:
	if hovered_hotspot == "" or not HOTSPOTS.has(hovered_hotspot):
		return
	var rect: Rect2 = _get_hotspot_rect(hovered_hotspot)
	var alpha := 0.5 + 0.4 * sin(anim_time * 5.0)
	draw_rect(rect.grow(3), Color(1.0, 0.92, 0.54, alpha * 0.3), false, 7.0)
	draw_rect(rect, Color(1.0, 0.96, 0.78, alpha), false, 2.5)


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
	_draw_ellipse(center, rx, ry, Color(0.04, 0.02, 0.02, 0.52))

