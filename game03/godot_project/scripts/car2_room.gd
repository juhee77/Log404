extends Node2D

signal hotspot_clicked(hotspot_id: String)
signal hotspot_hovered(label_text: String)

const VECTOR_WIDTH: float = 2200.0
const ROOM_HEIGHT: float = 720.0
var ROOM_WIDTH: float = 2200.0
var bg_texture: Texture2D = null
var conductor_texture: Texture2D = null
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

var dust_motes: Array[Dictionary] = []

const HOTSPOTS: Dictionary = {
	"mail_rack": {
		"rect": Rect2(140, 145, 340, 425),
		"label": "우편물 분류 선반 (4개 객차 우편함)"
	},
	"archive_safe": {
		"rect": Rect2(620, 150, 280, 175),
		"label": "황동 소인 금고 (암호 퍼즐)"
	},
	"telegraph_desk": {
		"rect": Rect2(605, 345, 330, 255),
		"label": "은행가 램프 & 황동 전신기 책상"
	},
	"memory_jars": {
		"rect": Rect2(1055, 165, 310, 415),
		"label": "기억의 유리병 진열장"
	},
	"owl_conductor": {
		"rect": Rect2(1515, 255, 200, 345),
		"label": "안경 쓴 부엉이 차장"
	},
	"car2_door": {
		"rect": Rect2(1900, 140, 230, 465),
		"label": "2호차 출구 문 (1호차 기관실 방면)"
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
	rng.seed = 407
	dust_motes.clear()
	for i in range(48):
		dust_motes.append({
			"x": rng.randf_range(60.0, ROOM_WIDTH - 60.0),
			"y": rng.randf_range(110.0, 580.0),
			"r": rng.randf_range(1.2, 2.7),
			"phase": rng.randf_range(0.0, TAU),
			"drift": rng.randf_range(6.0, 15.0)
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
	var sway_y := sin(anim_time * 3.1) * 0.85
	draw_set_transform(Vector2(0, sway_y), 0.0, Vector2.ONE)

	if bg_texture != null:
		draw_texture_rect(bg_texture, Rect2(0, 0, ROOM_WIDTH, ROOM_HEIGHT), false)
		_draw_textured_overlays()
	else:
		_draw_archive_architecture()
		_draw_mail_rack()
		_draw_archive_safe()
		_draw_telegraph_desk()
		_draw_memory_jars_cabinet()
		_draw_owl_conductor()
		_draw_exit_door()
		_draw_tick_companion()
		_draw_ceiling_lamps_and_dust()
		if not is_zoomed:
			for id in HOTSPOTS.keys():
				RoomFX.draw_hotspot_pin(self, _get_hotspot_rect(id), _get_hotspot_status(id), hovered_hotspot == id, anim_time, str(HOTSPOTS[id]["label"]).split(" (")[0])
		RoomFX.draw_click_ripple(self, click_ripple_pos, click_ripple_age)
	_draw_hover_highlight()

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_textured_overlays() -> void:
	var sx := ROOM_WIDTH / VECTOR_WIDTH
	# 부엉이 차장 & 동행 티크 토큰 배치
	var owl_r := _get_hotspot_rect("owl_conductor")
	RoomFX.draw_npc_token(self, owl_r.get_center() + Vector2(0, -18), conductor_texture, anim_time, 52.0)
	RoomFX.draw_npc_token(self, Vector2(888.0 * sx, 412.0), tick_texture, anim_time, 30.0)

	if GameState.has_flag("ch4_door_unlocked"):
		var d := _get_hotspot_rect("car2_door")
		draw_rect(d.grow(-8), Color(1.0, 0.94, 0.65, 0.45))

	for id in HOTSPOTS.keys():
		RoomFX.draw_hotspot_pin(self, _get_hotspot_rect(id), _get_hotspot_status(id), hovered_hotspot == id, anim_time, str(HOTSPOTS[id]["label"]).split(" (")[0])
	RoomFX.draw_click_ripple(self, click_ripple_pos, click_ripple_age)

	for d in dust_motes:
		var dx := fmod(float(d["x"]), ROOM_WIDTH) + sin(anim_time * 0.7 + float(d["phase"])) * float(d["drift"])
		var dy := float(d["y"]) + cos(anim_time * 0.5 + float(d["phase"])) * 10.0
		var alpha := 0.14 + 0.18 * absf(sin(anim_time * 1.4 + float(d["phase"])))
		draw_circle(Vector2(dx, dy), float(d["r"]), Color(1.0, 0.92, 0.65, alpha))


func _get_hotspot_status(id: String) -> String:
	match id:
		"archive_safe": return "done" if GameState.has_flag("ch4_safe_solved") else "ready"
		"mail_rack": return "done" if GameState.has_flag("ch4_mail_sorted") else "ready"
		"telegraph_desk":
			if GameState.has_flag("ch4_morse_solved"): return "done"
			return "ready" if GameState.has_item("morse_chart") else "locked"
		"memory_jars":
			if GameState.has_flag("ch4_jars_matched"): return "done"
			return "ready" if GameState.has_item("noah_seal") else "locked"
		"owl_conductor":
			if GameState.has_flag("ch4_truth_seen"): return "done"
			return "ready"
		"car2_door": return "ready" if GameState.has_flag("ch4_door_unlocked") else "locked"
	return "ready"


# ==============================================================================
# 1. 빈티지 우편·보관칸 건축 (월넛 서재 벽면, 아치형 황동 프레임, 원근 바닥 & 러그)
# ==============================================================================
func _draw_archive_safe() -> void:
	var r := _get_hotspot_rect("archive_safe")
	draw_rect(r, Color("#241913"))
	draw_rect(r, Color("#D4AF37"), false, 3.0)
	draw_rect(r.grow(-10), Color("#1A120E"))
	var wheel_c := r.get_center()
	var col := Color("#4ADE80") if GameState.has_flag("ch4_safe_solved") else Color("#FDE68A")
	draw_circle(wheel_c, 34.0, Color("#452716"))
	draw_arc(wheel_c, 34.0, 0.0, TAU, 24, col, 3.0)
	for i in range(4):
		var a := float(i) * PI * 0.5
		draw_line(wheel_c, wheel_c + Vector2(cos(a), sin(a)) * 28.0, col, 3.0)


func _draw_archive_architecture() -> void:
	_draw_v_gradient_rect(Rect2(0, 0, ROOM_WIDTH, 114), Color("#17100B"), Color("#2B1C12"))
	for x in range(110, int(ROOM_WIDTH), 260):
		draw_rect(Rect2(x, 0, 18, 104), Color("#3D2618"))
		draw_rect(Rect2(x, 96, 18, 10), Color("#D4AF37"))

	draw_rect(Rect2(0, 102, ROOM_WIDTH, 14), Color("#8B6528"))
	draw_rect(Rect2(0, 105, ROOM_WIDTH, 4), Color("#E5C068"))

	# 따뜻한 세피아/앤티크 벽지
	_draw_v_gradient_rect(Rect2(0, 116, ROOM_WIDTH, 478), Color("#362319"), Color("#241610"))
	for x in range(0, int(ROOM_WIDTH), 48):
		draw_rect(Rect2(x, 116, 20, 478), Color("#422B1E", 0.28))

	# 원근 나무 바닥 & 황금 테두리 네이비 러그
	_draw_v_gradient_rect(Rect2(0, 594, ROOM_WIDTH, 126), Color("#2A1912"), Color("#160C08"))
	var cx := ROOM_WIDTH * 0.5
	for i in range(-18, 19):
		draw_line(Vector2(cx + float(i) * 74.0, 594), Vector2(cx + float(i) * 116.0, 720), Color("#120805", 0.7), 2.0)

	var rug := PackedVector2Array([
		Vector2(85, 616), Vector2(ROOM_WIDTH - 85, 616),
		Vector2(ROOM_WIDTH - 38, 704), Vector2(38, 704)
	])
	draw_colored_polygon(rug, Color("#1E2B48"))
	draw_polyline(PackedVector2Array([
		Vector2(98, 623), Vector2(ROOM_WIDTH - 98, 623),
		Vector2(ROOM_WIDTH - 54, 697), Vector2(54, 697), Vector2(98, 623)
	]), Color("#D4AF37", 0.85), 2.5)


# ==============================================================================
# 2. 좌측 우편 분류 선반 (Pigeonholes + 붉은 밀랍 봉투)
# ==============================================================================
func _draw_mail_rack() -> void:
	var r := Rect2(150, 152, 318, 412)
	draw_rect(Rect2(r.position.x + 8, r.position.y + 10, r.size.x, r.size.y), Color("#0C0604", 0.6))
	_draw_v_gradient_rect(r, Color("#593723"), Color("#3D2416"))
	draw_rect(r, Color("#D4AF37"), false, 4.0)

	# 4행 3열 우편 분류 칸
	for row in range(4):
		for col in range(3):
			var cell := Rect2(r.position.x + 18 + col * 96, r.position.y + 22 + row * 94, 84, 78)
			draw_rect(cell, Color("#24150D"))
			draw_rect(cell, Color("#8B6528"), false, 2.0)
			# 칸 안의 흰 편지 봉투 + 붉은 밀랍 인장
			var env := Rect2(cell.position.x + 12, cell.position.y + 28, 60, 40)
			draw_rect(env, Color("#FDF6E3"))
			draw_line(env.position, env.get_center(), Color("#C2B59B"), 1.5)
			draw_line(Vector2(env.end.x, env.position.y), env.get_center(), Color("#C2B59B"), 1.5)
			draw_circle(env.get_center(), 5.0, Color("#B91C1C"))

	if not GameState.has_flag("ch4_mail_sorted"):
		var p := 0.4 + 0.5 * absf(sin(anim_time * 3.0))
		draw_circle(r.get_center(), 24.0 + p * 8.0, Color(0.99, 0.9, 0.54, p * 0.25))


# ==============================================================================
# 3. 은행가 스탠드 램프 & 황동 전신기 책상
# ==============================================================================
func _draw_telegraph_desk() -> void:
	draw_ellipse_shadow(Vector2(770, 604), 160.0, 16.0)
	# 묵직한 우편국 서랍 책상
	_draw_v_gradient_rect(Rect2(620, 466, 300, 134), Color("#593622"), Color("#382014"))
	draw_rect(Rect2(612, 456, 316, 18), Color("#75482D"))
	draw_rect(Rect2(620, 466, 300, 134), Color("#D4AF37", 0.5), false, 2.0)
	for dy in [492, 542]:
		draw_rect(Rect2(638, dy, 112, 38), Color("#46291A"))
		draw_circle(Vector2(694, dy + 19), 5.0, Color("#D4AF37"))
		draw_rect(Rect2(786, dy, 112, 38), Color("#46291A"))
		draw_circle(Vector2(842, dy + 19), 5.0, Color("#D4AF37"))

	# 초록 유리 갓 은행가 스탠드 램프
	var lp := Vector2(676, 404)
	draw_rect(Rect2(lp.x - 16, 448, 32, 8), Color("#D4AF37"))
	draw_line(Vector2(lp.x, 448), lp, Color("#B8893A"), 5.0)
	draw_circle(lp + Vector2(0, 12), 78.0, Color(0.25, 0.85, 0.55, 0.12))
	draw_colored_polygon(PackedVector2Array([
		lp + Vector2(-28, 8), lp + Vector2(28, 8),
		lp + Vector2(18, -14), lp + Vector2(-18, -14)
	]), Color("#15803D"))
	draw_line(lp + Vector2(-26, 8), lp + Vector2(26, 8), Color("#86EFAC"), 3.0)

	# 황동 전신기 (모스 부호 램프 깜빡임)
	var tp := Vector2(796, 438)
	draw_rect(Rect2(tp.x - 42, tp.y, 84, 18), Color("#3D2416"))
	draw_rect(Rect2(tp.x - 28, tp.y - 16, 56, 16), Color("#D4AF37"))
	# 점·선 깜빡임 램프
	var blink := sin(anim_time * 7.0) > 0.2
	var lamp_col := Color("#4ADE80") if GameState.has_flag("ch4_morse_solved") else (Color("#FEF08A") if blink else Color("#78350F"))
	draw_circle(tp + Vector2(0, -24), 9.0, lamp_col)
	if blink or GameState.has_flag("ch4_morse_solved"):
		draw_circle(tp + Vector2(0, -24), 22.0, Color(lamp_col.r, lamp_col.g, lamp_col.b, 0.25))


# ==============================================================================
# 4. 기억의 유리병 진열장 (반짝이는 기억의 병 12개)
# ==============================================================================
func _draw_memory_jars_cabinet() -> void:
	var c := Rect2(1068, 174, 284, 404)
	draw_rect(Rect2(c.position.x + 8, c.position.y + 10, c.size.x, c.size.y), Color("#0C0604", 0.6))
	_draw_v_gradient_rect(c, Color("#4D2F1E"), Color("#2E1B11"))
	draw_rect(c, Color("#D4AF37"), false, 4.0)

	var jar_cols: Array[Color] = [Color("#FDE68A"), Color("#38BDF8"), Color("#C084FC"), Color("#FB7185")]
	for row in range(3):
		var sy := c.position.y + 118 + float(row) * 124.0
		draw_rect(Rect2(c.position.x + 14, sy, c.size.x - 28, 10), Color("#6D432A"))
		for col in range(4):
			var jx := c.position.x + 48 + float(col) * 62.0
			var jp := Vector2(jx, sy - 32)
			var jcol: Color = jar_cols[(row + col) % jar_cols.size()]
			var pulse := 0.22 + 0.18 * sin(anim_time * 2.2 + float(row * 4 + col))
			# 유리병 후광
			draw_circle(jp, 26.0, Color(jcol.r, jcol.g, jcol.b, pulse))
			# 유리병 몸통 & 코르크 마개
			draw_rect(Rect2(jp.x - 14, jp.y - 24, 28, 54), Color("#E2E8F0", 0.26))
			draw_rect(Rect2(jp.x - 14, jp.y - 24, 28, 54), Color("#F8FAFC", 0.45), false, 1.5)
			draw_rect(Rect2(jp.x - 8, jp.y - 32, 16, 10), Color("#92400E"))
			# 병 속 빛나는 기억의 불씨
			draw_circle(jp + Vector2(0, sin(anim_time * 2.5 + float(col)) * 4.0), 7.0, jcol)
			draw_circle(jp + Vector2(0, sin(anim_time * 2.5 + float(col)) * 4.0), 3.0, Color.WHITE)


# ==============================================================================
# 5. 안경 쓴 부엉이 차장 (Owl Conductor)
# ==============================================================================
func _draw_owl_conductor() -> void:
	var cx := 1615.0
	var bob := sin(anim_time * 2.2) * 2.0
	draw_ellipse_shadow(Vector2(cx, 600), 62.0, 14.0)

	# 네이비 차장 제복 코트 + 황동 단추 + 회중시계 체인
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx - 38, 405 + bob), Vector2(cx + 38, 405 + bob),
		Vector2(cx + 58, 594), Vector2(cx - 58, 594)
	]), Color("#1E293B"))
	# 흰 조끼 & 붉은 나비넥타이
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx - 18, 415 + bob), Vector2(cx + 18, 415 + bob),
		Vector2(cx + 22, 540), Vector2(cx - 22, 540)
	]), Color("#F8FAFC"))
	draw_circle(Vector2(cx, 424 + bob), 7.0, Color("#B91C1C"))
	draw_arc(Vector2(cx + 16, 488 + bob), 22.0, 0.2, 2.2, 14, Color("#D4AF37"), 2.5)
	# 황동 단추
	for by in [452, 484, 516]:
		draw_circle(Vector2(cx - 26, float(by) + bob), 4.5, Color("#E5C068"))
		draw_circle(Vector2(cx + 26, float(by) + bob), 4.5, Color("#E5C068"))

	# 부엉이 머리 & 귀깃
	var head := Vector2(cx, 368 + bob)
	draw_colored_polygon(PackedVector2Array([
		head + Vector2(-28, -18), head + Vector2(-42, -46), head + Vector2(-10, -28)
	]), Color("#78553A"))
	draw_colored_polygon(PackedVector2Array([
		head + Vector2(28, -18), head + Vector2(42, -46), head + Vector2(10, -28)
	]), Color("#78553A"))
	draw_circle(head, 38.0, Color("#8D6748"))
	_draw_ellipse(head + Vector2(0, 6), 28.0, 22.0, Color("#E7D6C1"))

	# 둥근 황금 안경 & 지혜로운 눈
	for ox in [-13.0, 13.0]:
		var ep := head + Vector2(ox, -2)
		draw_circle(ep, 11.0, Color("#FEF3C7"))
		draw_circle(ep, 5.5, Color("#0F172A"))
		draw_circle(ep + Vector2(-2, -2), 2.0, Color.WHITE)
		draw_arc(ep, 12.5, 0.0, TAU, 24, Color("#E5C068"), 2.8)
	draw_line(head + Vector2(-1, -2), head + Vector2(1, -2), Color("#E5C068"), 2.5)
	# 부리
	draw_colored_polygon(PackedVector2Array([
		head + Vector2(-7, 8), head + Vector2(7, 8), head + Vector2(0, 20)
	]), Color("#F59E0B"))

	# 차장 모자
	draw_rect(Rect2(cx - 32, 316 + bob, 64, 18), Color("#1E293B"))
	draw_rect(Rect2(cx - 36, 330 + bob, 72, 6), Color("#D4AF37"))
	draw_circle(Vector2(cx, 324 + bob), 5.0, Color("#FDE68A"))


# ==============================================================================
# 6. 2호차 출구 문 (1호차 별빛 오르골 기관실 직결 황동 톱니 문)
# ==============================================================================
func _draw_exit_door() -> void:
	var d := Rect2(1914, 152, 204, 444)
	var unlocked := GameState.has_flag("ch4_door_unlocked")
	draw_rect(d.grow(10), Color("#1A100B"))
	draw_rect(d.grow(6), Color("#D4AF37"))

	if unlocked:
		_draw_v_gradient_rect(d, Color("#FEF9C3"), Color("#F59E0B"))
		draw_rect(Rect2(d.position.x + 22, d.position.y + 24, d.size.x - 44, d.size.y - 36), Color("#FFFBEB", 0.9))
		draw_colored_polygon(PackedVector2Array([
			Vector2(d.position.x, d.end.y), Vector2(d.end.x, d.end.y),
			Vector2(d.end.x + 40, 720), Vector2(d.position.x - 80, 720)
		]), Color(1.0, 0.94, 0.65, 0.28))
	else:
		_draw_v_gradient_rect(d, Color("#4D321E"), Color("#2E1D12"))
		# 대형 황동 오르골 톱니바퀴 문양
		var gc := d.get_center() + Vector2(0, -40)
		draw_arc(gc, 52.0, 0.0, TAU, 36, Color("#D4AF37"), 6.0)
		draw_arc(gc, 30.0, 0.0, TAU, 24, Color("#B8893A"), 3.0)
		for i in range(8):
			var a := float(i) / 8.0 * TAU
			draw_line(gc + Vector2(cos(a), sin(a)) * 48.0, gc + Vector2(cos(a), sin(a)) * 62.0, Color("#E5C068"), 6.0)
		draw_rect(Rect2(1972, 430, 88, 32), Color("#D4AF37"))
		draw_circle(Vector2(1936, 424), 9.0, Color("#FDE68A"))


# ==============================================================================
# 7. 티크 & 천장 램프 & 금빛 먼지
# ==============================================================================
func _draw_tick_companion() -> void:
	var bob := sin(anim_time * 4.2) * 2.4
	var pos := Vector2(888, 434 + bob)
	draw_ellipse_shadow(Vector2(888, 454), 14.0, 4.0)
	_draw_ellipse(pos, 15.0, 12.0, Color("#D4AF37"))
	_draw_ellipse(pos + Vector2(3, 1), 9.0, 6.0, Color("#FDE68A", 0.75))
	draw_circle(pos + Vector2(-11, -8), 9.0, Color("#E5C068"))
	draw_colored_polygon(PackedVector2Array([
		pos + Vector2(-19, -9), pos + Vector2(-26, -6), pos + Vector2(-18, -4)
	]), Color("#F59E0B"))
	draw_circle(pos + Vector2(-13, -10), 2.3, Color("#0F172A"))


func _draw_ceiling_lamps_and_dust() -> void:
	var flicker := 0.92 + 0.08 * sin(anim_time * 5.8)
	for lx in [540.0, 1460.0]:
		var p := Vector2(lx, 156)
		draw_line(Vector2(lx, 102), p, Color("#B8893A"), 3.0)
		draw_circle(p, 165.0 * flicker, Color(1.0, 0.8, 0.35, 0.06))
		draw_circle(p, 40.0 * flicker, Color(1.0, 0.9, 0.55, 0.22))
		draw_circle(p, 12.0, Color("#FFFBEB"))

	for d in dust_motes:
		var dx := float(d["x"]) + sin(anim_time * 0.7 + float(d["phase"])) * float(d["drift"])
		var dy := float(d["y"]) + cos(anim_time * 0.5 + float(d["phase"])) * 10.0
		var alpha := 0.14 + 0.18 * absf(sin(anim_time * 1.4 + float(d["phase"])))
		draw_circle(Vector2(dx, dy), float(d["r"]), Color(1.0, 0.92, 0.65, alpha))


func _draw_hover_highlight() -> void:
	if hovered_hotspot == "" or not HOTSPOTS.has(hovered_hotspot):
		return
	var rect: Rect2 = _get_hotspot_rect(hovered_hotspot)
	var alpha := 0.5 + 0.4 * sin(anim_time * 5.0)
	draw_rect(rect.grow(3), Color(0.99, 0.9, 0.54, alpha * 0.28), false, 7.0)
	draw_rect(rect, Color(1.0, 0.95, 0.7, alpha), false, 2.5)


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

