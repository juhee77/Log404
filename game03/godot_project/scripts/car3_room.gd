extends Node2D

signal hotspot_clicked(hotspot_id: String)
signal hotspot_hovered(label_text: String)

const ROOM_WIDTH: float = 2200.0
const ROOM_HEIGHT: float = 720.0

var scroll_x: float = 420.0
var target_scroll_x: float = 420.0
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
		"rect": Rect2(170, 360, 270, 235),
		"label": "물감 팔레트 테이블"
	},
	"gramophone": {
		"rect": Rect2(640, 320, 195, 275),
		"label": "빈티지 황동 축음기"
	},
	"easel_luna": {
		"rect": Rect2(1015, 240, 360, 360),
		"label": "화가 소녀 '루나' & 초상화 이젤"
	},
	"star_mirror": {
		"rect": Rect2(1525, 165, 215, 325),
		"label": "별빛 반사 거울 장치"
	},
	"car3_door": {
		"rect": Rect2(1905, 140, 225, 465),
		"label": "3호차 출구 문"
	}
}


func _ready() -> void:
	_init_particles()
	GameState.flag_changed.connect(_on_flag_changed)


func _init_particles() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 406
	stars.clear()
	for i in range(110):
		stars.append({
			"x": rng.randf_range(0.0, ROOM_WIDTH),
			"y": rng.randf_range(6.0, 265.0),
			"r": rng.randf_range(1.0, 2.8),
			"speed": rng.randf_range(6.0, 20.0),
			"phase": rng.randf_range(0.0, TAU)
		})

	petals.clear()
	for i in range(42):
		petals.append({
			"x": rng.randf_range(40.0, ROOM_WIDTH - 40.0),
			"y": rng.randf_range(100.0, 620.0),
			"r": rng.randf_range(2.2, 4.4),
			"phase": rng.randf_range(0.0, TAU),
			"col": Color("#93C5FD") if i % 2 == 0 else Color("#FDE68A")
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

	var key_dir := Input.get_axis("ui_left", "ui_right")
	if absf(key_dir) > 0.01:
		scroll_by(key_dir * 640.0 * delta)

	var max_scroll := maxf(0.0, ROOM_WIDTH - get_viewport_rect().size.x)
	target_scroll_x = clampf(target_scroll_x, 0.0, max_scroll)
	scroll_x = lerpf(scroll_x, target_scroll_x, minf(1.0, delta * 9.0))
	position.x = -scroll_x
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
				var was_click := drag_distance < 10.0
				is_dragging = false
				if was_click:
					var hit := _hit_test(get_local_mouse_position())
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


func _hit_test(local_pos: Vector2) -> String:
	for id in HOTSPOTS.keys():
		var rect: Rect2 = HOTSPOTS[id]["rect"]
		if rect.has_point(local_pos):
			return id
	return ""


func _draw() -> void:
	var sway_y := sin(anim_time * 3.0) * 0.8
	draw_set_transform(Vector2(0, sway_y), 0.0, Vector2.ONE)

	_draw_glass_greenhouse_shell()
	_draw_star_vines_and_planters()
	_draw_paint_table()
	_draw_gramophone()
	_draw_easel_and_luna()
	_draw_star_mirror()
	_draw_exit_door()
	_draw_tick_companion()
	_draw_floating_petals()
	_draw_hover_highlight()

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ==============================================================================
# 1. 유리 천장 빅토리아 온실 건축 (은하수 천장 + 철제/황동 아치 + 대리석 타일)
# ==============================================================================
func _draw_glass_greenhouse_shell() -> void:
	# 상단 유리 천장 & 대형 유리벽 너머 밤하늘
	_draw_v_gradient_rect(Rect2(0, 0, ROOM_WIDTH, 390), Color("#050A1E"), Color("#16234E"))

	# 은하수 대각선 성운
	for i in range(6):
		draw_line(
			Vector2(0, 260 - i * 24), Vector2(ROOM_WIDTH, 60 + i * 18),
			Color(0.48, 0.64, 0.98, 0.05), 34.0
		)

	# 흐르는 별빛
	for s in stars:
		var sx := fmod(float(s["x"]) - anim_time * float(s["speed"]) + ROOM_WIDTH * 4.0, ROOM_WIDTH)
		var tw := 0.4 + 0.6 * sin(anim_time * 2.5 + float(s["phase"]))
		draw_circle(Vector2(sx, float(s["y"])), float(s["r"]), Color(0.95, 0.97, 1.0, tw))

	# 빅토리아 온실 청록/황동 격자 프레임
	for x in range(0, int(ROOM_WIDTH), 220):
		draw_rect(Rect2(x, 0, 14, 440), Color("#1E3A4C"))
		draw_rect(Rect2(x + 4, 0, 4, 440), Color("#D4AF37", 0.65))
		draw_arc(Vector2(x + 110, 128), 104.0, PI, TAU, 24, Color("#264B61"), 8.0)
		draw_arc(Vector2(x + 110, 128), 104.0, PI, TAU, 24, Color("#D4AF37", 0.6), 2.0)

	# 가로 유리 프레임
	draw_rect(Rect2(0, 120, ROOM_WIDTH, 10), Color("#1E3A4C"))
	draw_rect(Rect2(0, 388, ROOM_WIDTH, 16), Color("#193242"))
	draw_rect(Rect2(0, 392, ROOM_WIDTH, 4), Color("#D4AF37"))

	# 하단 인디고 석재/목재 벽면
	_draw_v_gradient_rect(Rect2(0, 404, ROOM_WIDTH, 190), Color("#1B2845"), Color("#121B30"))
	for x in range(16, int(ROOM_WIDTH) - 16, 180):
		var p := Rect2(x + 8, 420, 152, 150)
		draw_rect(p, Color("#223254"))
		draw_rect(p, Color("#3B5282"), false, 2.0)

	# 바닥 (대리석 + 인디고 체크 원근 타일)
	_draw_v_gradient_rect(Rect2(0, 594, ROOM_WIDTH, 126), Color("#1D2D44"), Color("#0F172A"))
	var cx := ROOM_WIDTH * 0.5
	for i in range(-18, 19):
		draw_line(Vector2(cx + i * 74.0, 594), Vector2(cx + i * 114.0, 720), Color("#38BDF8", 0.14), 2.0)
	draw_line(Vector2(0, 646), Vector2(ROOM_WIDTH, 646), Color("#38BDF8", 0.14), 1.5)


# ==============================================================================
# 2. 별빛 덩굴과 발광 꽃 화분 (동화풍 온실 포인트)
# ==============================================================================
func _draw_star_vines_and_planters() -> void:
	for vx in [95.0, 520.0, 910.0, 1440.0]:
		# 바닥 테라코타 화분
		draw_ellipse_shadow(Vector2(vx, 602), 36.0, 10.0)
		draw_colored_polygon(PackedVector2Array([
			Vector2(vx - 28, 540), Vector2(vx + 28, 540),
			Vector2(vx + 20, 598), Vector2(vx - 20, 598)
		]), Color("#7C4A33"))
		draw_rect(Rect2(vx - 32, 532, 64, 10), Color("#9A5B3E"))

		# 구불구불 올라가는 별빛 덩굴
		var prev := Vector2(float(vx), 532.0)
		for step in range(1, 10):
			var ny: float = 532.0 - float(step) * 44.0
			var nx: float = float(vx) + sin(float(step) * 1.1 + float(vx)) * 24.0
			var cur := Vector2(nx, ny)
			draw_line(prev, cur, Color("#15803D"), 4.0)
			# 빛나는 별꽃 송이
			if step % 2 == 0:
				var glow := 0.25 + 0.15 * sin(anim_time * 2.4 + step)
				var fcol := Color("#38BDF8") if int(vx) % 2 == 0 else Color("#FDE68A")
				draw_circle(cur, 18.0, Color(fcol.r, fcol.g, fcol.b, glow))
				draw_circle(cur, 6.0, fcol)
				draw_circle(cur, 2.5, Color.WHITE)
			prev = cur


# ==============================================================================
# 3. 좌측 물감 팔레트 테이블 (미니게임 1)
# ==============================================================================
func _draw_paint_table() -> void:
	draw_ellipse_shadow(Vector2(305, 604), 132.0, 14.0)
	draw_rect(Rect2(195, 488, 16, 114), Color("#4A2C22"))
	draw_rect(Rect2(400, 488, 16, 114), Color("#4A2C22"))
	draw_rect(Rect2(178, 468, 254, 24), Color("#6D4130"))
	draw_rect(Rect2(178, 468, 254, 5), Color("#8E5742"))

	# 나무 팔레트 & 원색 물감 3색 (빨강, 파랑, 노랑)
	_draw_ellipse(Vector2(265, 456), 54.0, 18.0, Color("#D6B588"))
	draw_circle(Vector2(236, 454), 8.0, Color("#EF4444"))
	draw_circle(Vector2(264, 449), 8.0, Color("#3B82F6"))
	draw_circle(Vector2(292, 455), 8.0, Color("#FACC15"))

	# 유리 물감 병 3개
	var cols: Array[Color] = [Color("#F97316"), Color("#A855F7"), Color("#14B8A6")]
	for i in range(3):
		var bx := 342.0 + i * 26.0
		draw_rect(Rect2(bx, 434, 18, 34), Color("#E2E8F0", 0.35))
		draw_rect(Rect2(bx + 2, 446, 14, 20), cols[i])
		draw_rect(Rect2(bx + 4, 428, 10, 6), Color("#92400E"))

	if not GameState.has_flag("ch3_paint_mixed"):
		var p := 0.4 + 0.5 * absf(sin(anim_time * 3.0))
		draw_circle(Vector2(265, 442), 18.0 + p * 6.0, Color(0.99, 0.9, 0.54, p * 0.3))


# ==============================================================================
# 4. 중앙 좌측 빈티지 황동 축음기 (미니게임 2)
# ==============================================================================
func _draw_gramophone() -> void:
	var cx := 736.0
	draw_ellipse_shadow(Vector2(cx, 604), 76.0, 14.0)
	# 스탠드 캐비닛
	draw_rect(Rect2(cx - 58, 456, 116, 146), Color("#4A2B20"))
	draw_rect(Rect2(cx - 58, 456, 116, 146), Color("#D4AF37"), false, 2.5)
	# LP 턴테이블
	_draw_ellipse(Vector2(cx, 452), 46.0, 10.0, Color("#111827"))
	_draw_ellipse(Vector2(cx, 452), 14.0, 4.0, Color("#DC2626"))
	# 황동 나팔(혼)
	draw_line(Vector2(cx + 26, 448), Vector2(cx + 26, 396), Color("#B8893A"), 7.0)
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx + 26, 404), Vector2(cx - 46, 336),
		Vector2(cx - 32, 426), Vector2(cx + 26, 412)
	]), Color("#D4AF37"))
	_draw_ellipse(Vector2(cx - 39, 381), 16.0, 46.0, Color("#8B6528"))
	_draw_ellipse(Vector2(cx - 37, 381), 11.0, 38.0, Color("#FDE68A", 0.45))

	# 멜로디 클리어 후 황금 음표 떠다님
	if GameState.has_flag("ch3_melody_solved"):
		for i in range(3):
			var t := anim_time * 1.6 + i * 2.0
			var np := Vector2(cx - 55 + sin(t) * 18.0, 355 - fmod(t * 22.0, 65.0))
			draw_circle(np, 5.0, Color("#FDE68A", 0.8))
			draw_line(np + Vector2(4, 0), np + Vector2(4, -14), Color("#FDE68A", 0.8), 2.0)


# ==============================================================================
# 5. 이젤 & 초상화 + 종이 가면 화가 소녀 '루나' (미니게임 4)
# ==============================================================================
func _draw_easel_and_luna() -> void:
	var done := GameState.has_flag("ch3_portrait_done")

	# --- 목재 이젤 ---
	var ex := 1125.0
	draw_ellipse_shadow(Vector2(ex, 604), 68.0, 12.0)
	draw_line(Vector2(ex, 260), Vector2(ex - 52, 600), Color("#5E3626"), 10.0)
	draw_line(Vector2(ex, 260), Vector2(ex + 52, 600), Color("#5E3626"), 10.0)
	draw_rect(Rect2(ex - 76, 462, 152, 14), Color("#6E402D"))

	# 캔버스
	var cv := Rect2(ex - 64, 294, 128, 168)
	draw_rect(cv.grow(6), Color("#D4AF37"))
	draw_rect(cv, Color("#FDF6E3"))
	if done:
		# 완성된 주인공 어린 시절 웃는 초상화 + 빛나는 오라
		_draw_v_gradient_rect(cv, Color("#1E3A8A"), Color("#4C1D95"))
		draw_circle(cv.get_center() + Vector2(0, -14), 28.0, Color("#FDE68A", 0.25))
		draw_circle(cv.get_center() + Vector2(0, -14), 22.0, Color("#FEF3E2"))
		draw_circle(cv.get_center() + Vector2(-8, -16), 3.0, Color("#1E293B"))
		draw_circle(cv.get_center() + Vector2(8, -16), 3.0, Color("#1E293B"))
		draw_arc(cv.get_center() + Vector2(0, -8), 8.0, 0.1, PI - 0.1, 12, Color("#B91C1C"), 2.2)
		draw_colored_polygon(PackedVector2Array([
			cv.get_center() + Vector2(-24, 10), cv.get_center() + Vector2(24, 10),
			cv.get_center() + Vector2(36, 78), cv.get_center() + Vector2(-36, 78)
		]), Color("#2563EB"))
	else:
		# 얼굴이 비어 있는 미완성 스케치
		_draw_v_gradient_rect(cv, Color("#CBD5E1"), Color("#94A3B8"))
		draw_arc(cv.get_center() + Vector2(0, -14), 22.0, 0.0, TAU, 24, Color("#475569"), 2.0)

	# --- 종이 가면을 쓴 화가 소녀 '루나' ---
	var lx := 1290.0
	var bob := sin(anim_time * 2.4) * 2.0
	draw_ellipse_shadow(Vector2(lx, 600), 46.0, 12.0)

	# 화가 드레스 & 물감 묻은 앞치마
	draw_colored_polygon(PackedVector2Array([
		Vector2(lx - 24, 434 + bob), Vector2(lx + 24, 434 + bob),
		Vector2(lx + 48, 596), Vector2(lx - 48, 596)
	]), Color("#312E81"))
	draw_colored_polygon(PackedVector2Array([
		Vector2(lx - 18, 456 + bob), Vector2(lx + 18, 456 + bob),
		Vector2(lx + 30, 588), Vector2(lx - 30, 588)
	]), Color("#E2E8F0"))

	# 긴 은빛 머리카락 & 베레모
	var head := Vector2(lx, 398 + bob)
	draw_circle(head + Vector2(0, 6), 30.0, Color("#94A3B8"))
	draw_circle(head, 25.0, Color("#FEF3E2"))
	# 종이 가면 (초상화 완성 전엔 얼굴을 가리고, 완성 후엔 살짝 벗어 미소)
	if not done:
		_draw_ellipse(head, 22.0, 26.0, Color("#FDF6E3"))
		draw_circle(head + Vector2(-8, -2), 3.0, Color("#334155"))
		draw_circle(head + Vector2(8, -2), 3.0, Color("#334155"))
		draw_circle(head + Vector2(0, -14), 4.0, Color("#60A5FA"))
	else:
		draw_circle(head + Vector2(-8, -2), 3.2, Color("#1E293B"))
		draw_circle(head + Vector2(8, -2), 3.2, Color("#1E293B"))
		draw_arc(head + Vector2(0, 6), 7.0, 0.1, PI - 0.1, 10, Color("#BE123C"), 2.2)

	# 화가 베레모
	_draw_ellipse(head + Vector2(4, -24), 28.0, 12.0, Color("#6366F1"))


# ==============================================================================
# 6. 우측 별빛 반사 거울 장치 (미니게임 3)
# ==============================================================================
func _draw_star_mirror() -> void:
	var m := Rect2(1542, 184, 182, 286)
	var solved := GameState.has_flag("ch3_mirror_solved")
	draw_rect(m.grow(10), Color("#1E293B"))
	draw_rect(m.grow(6), Color("#D4AF37"))
	_draw_v_gradient_rect(m, Color("#0F172A"), Color("#1E3A8A") if solved else Color("#334155"))

	# 상단 프리즘 렌즈 소켓
	var sock := Vector2(m.get_center().x, m.position.y - 16)
	draw_circle(sock, 16.0, Color("#D4AF37"))
	draw_circle(sock, 9.0, Color("#38BDF8") if solved else Color("#1E293B"))
	if solved:
		draw_circle(m.get_center(), 60.0, Color(0.38, 0.78, 1.0, 0.16))


# ==============================================================================
# 7. 3호차 출구 문 (열리면 2호차 편지 보관칸의 따뜻한 호박빛이 쏟아짐)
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


# ==============================================================================
# 8. 티크 동행 (축음기 옆) & 흩날리는 별빛 꽃잎
# ==============================================================================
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
		var px := float(p["x"]) + sin(anim_time * 0.9 + float(p["phase"])) * 22.0
		var py := fmod(float(p["y"]) + anim_time * 14.0, 560.0) + 60.0
		var col: Color = p["col"]
		var a := 0.25 + 0.25 * absf(sin(anim_time * 1.6 + float(p["phase"])))
		draw_circle(Vector2(px, py), float(p["r"]), Color(col.r, col.g, col.b, a))


func _draw_hover_highlight() -> void:
	if hovered_hotspot == "" or not HOTSPOTS.has(hovered_hotspot):
		return
	var rect: Rect2 = HOTSPOTS[hovered_hotspot]["rect"]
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
