class_name TeahouseCounter
extends Control

var guest_id: String = "domino"
var expression: String = "neutral" # neutral | happy | weird
var served_cup_visible: bool = false
var served_cup_color: Color = Color("#8B3A2B")
var anim_time: float = 0.0
var raindrops: Array[Dictionary] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	for i in range(45):
		raindrops.append({
			"x": rng.randf(),
			"y": rng.randf(),
			"len": rng.randf_range(10.0, 22.0),
			"spd": rng.randf_range(0.55, 1.05)
		})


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
	# 1. 따뜻한 찻집 벽면 배경
	draw_rect(Rect2(0, 0, w, h), Color("#1E1216"))
	for x in range(0, int(w), 64):
		draw_rect(Rect2(x, 0, 28, h), Color("#26171C", 0.45))

	# 2. 가운데 비 오는 아치형 야간 창문
	var win_w := minf(420.0, w * 0.36)
	var win_r := Rect2((w - win_w) * 0.5, 68.0, win_w, 290.0)
	draw_rect(win_r.grow(8), Color("#4A2C22"))
	draw_rect(win_r, Color("#0A132B"))
	draw_circle(Vector2(win_r.position.x + win_w * 0.78, win_r.position.y + 62.0), 22.0, Color("#FEF08A"))
	draw_circle(Vector2(win_r.position.x + win_w * 0.78 + 8.0, win_r.position.y + 56.0), 18.0, Color("#0A132B"))

	# 창밖 빗방울
	for d in raindrops:
		var rx := win_r.position.x + fmod(float(d["x"]), 1.0) * win_r.size.x
		var ry := win_r.position.y + fmod(float(d["y"]) + anim_time * float(d["spd"]), 1.0) * (win_r.size.y - 24.0)
		draw_line(Vector2(rx, ry), Vector2(rx - 4.0, ry + float(d["len"])), Color("#93C5FD", 0.38), 1.6)
	draw_rect(win_r, Color("#D4AF37"), false, 3.0)
	draw_line(Vector2(win_r.get_center().x, win_r.position.y), Vector2(win_r.get_center().x, win_r.end.y), Color("#5C372A"), 6.0)
	draw_line(Vector2(win_r.position.x, win_r.get_center().y), Vector2(win_r.end.x, win_r.get_center().y), Color("#5C372A"), 5.0)

	# 3. 왼쪽 허브 약장 선반 (8가지 반짝이는 허브 병)
	var shelf_r := Rect2(maxf(52.0, w * 0.05), 96.0, 220.0, 240.0)
	draw_rect(shelf_r, Color("#291714"))
	draw_rect(shelf_r, Color("#B8893A"), false, 3.0)
	for row in range(2):
		var sy := shelf_r.position.y + 102.0 + float(row) * 112.0
		draw_rect(Rect2(shelf_r.position.x + 8, sy, shelf_r.size.x - 16, 8), Color("#5C372A"))
		for col_i in range(4):
			var idx := row * 4 + col_i
			var hcol: Color = TeaData.HERBS[idx]["color"]
			var jx := shelf_r.position.x + 26.0 + float(col_i) * 46.0
			draw_rect(Rect2(jx, sy - 44.0, 28.0, 44.0), Color("#E2E8F0", 0.18))
			draw_rect(Rect2(jx + 4, sy - 30.0, 20.0, 28.0), Color(hcol.r, hcol.g, hcol.b, 0.85))
			draw_rect(Rect2(jx + 6, sy - 50.0, 16.0, 6.0), Color("#D4AF37"))

	# 4. 오른쪽 장식 시계 (04:04) & 황동 주전자 실루엣
	var right_x := minf(w - 170.0, w * 0.84)
	draw_circle(Vector2(right_x, 164.0), 46.0, Color("#D4AF37"))
	draw_circle(Vector2(right_x, 164.0), 38.0, Color("#FEF9E7"))
	draw_line(Vector2(right_x, 164.0), Vector2(right_x + 16.0, 148.0), Color("#1E293B"), 3.5)
	draw_line(Vector2(right_x, 164.0), Vector2(right_x + 24.0, 174.0), Color("#991B1B"), 2.5)
	# 황동 램프 후광
	draw_circle(Vector2(w * 0.5, 42.0), 85.0, Color(0.99, 0.88, 0.52, 0.08))

	# 5. 손님 캐릭터 (카운터 뒤편 중앙)
	_draw_guest(Vector2(w * 0.5, minf(425.0, h * 0.61)))

	# 6. 2.5D 마호가니 원목 카운터 바
	var bar_y := minf(425.0, h * 0.61)
	draw_rect(Rect2(0, bar_y, w, h - bar_y), Color("#341E17"))
	draw_rect(Rect2(0, bar_y, w, 16.0), Color("#5D3828"))
	draw_line(Vector2(0, bar_y + 16.0), Vector2(w, bar_y + 16.0), Color("#D4AF37"), 2.5)

	# 7. 완성된 찻잔 서빙 (또는 따뜻한 주전자)
	if served_cup_visible:
		var cup_c := Vector2(w * 0.5 + 145.0, bar_y + 4.0)
		draw_ellipse(cup_c + Vector2(0, 8), Vector2(46, 10), Color("#E2E8F0"))
		draw_rect(Rect2(cup_c.x - 28, cup_c.y - 32, 56, 36), Color("#FFFBEB"))
		draw_ellipse(cup_c + Vector2(0, -32), Vector2(28, 8), served_cup_color)
		draw_arc(Vector2(cup_c.x + 28, cup_c.y - 14), 12.0, -PI * 0.5, PI * 0.5, 10, Color("#FFFBEB"), 3.5)
		for s in range(3):
			var sy := cup_c.y - 48.0 - fmod(anim_time * 18.0 + float(s) * 14.0, 36.0)
			var sx := cup_c.x + sin(anim_time * 3.0 + float(s)) * 7.0
			draw_circle(Vector2(sx, sy), 4.0, Color(1.0, 0.98, 0.9, 0.35))
	else:
		var ket_c := Vector2(w * 0.5 + 165.0, bar_y - 26.0)
		draw_circle(ket_c, 26.0, Color("#B45309"))
		draw_circle(ket_c, 26.0, Color("#FDE68A"), false, 2.0)
		draw_line(ket_c + Vector2(-22, -6), ket_c + Vector2(-38, -22), Color("#B45309"), 5.0)


func draw_ellipse(center: Vector2, radii: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(20):
		var a := float(i) * TAU / 20.0
		pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	draw_colored_polygon(pts, col)


func _draw_guest(base_pos: Vector2) -> void:
	var bob := sin(anim_time * 2.2) * 3.0
	var p := base_pos + Vector2(0, bob)

	# 공통 어깨/망토 실루엣
	var cloak_col := Color("#1E3A5F")
	if guest_id == "domino": cloak_col = Color("#1E3A5F")
	elif guest_id == "eve": cloak_col = Color("#166534")
	elif guest_id == "gear": cloak_col = Color("#451A03")
	elif guest_id == "bella": cloak_col = Color("#6B1D3A")
	elif guest_id == "noah": cloak_col = Color("#1D4ED8")
	elif guest_id == "sera": cloak_col = Color("#4C1D95")

	draw_colored_polygon(PackedVector2Array([
		p + Vector2(-62, 0), p + Vector2(62, 0), p + Vector2(44, -96), p + Vector2(-44, -96)
	]), cloak_col)
	draw_circle(p + Vector2(0, -140), 44.0, Color("#FDE6D2"))

	# 캐릭터별 특색 머리/소품
	if guest_id == "domino":
		# 여우 귀 & 우체부 모자
		draw_colored_polygon(PackedVector2Array([p + Vector2(-42, -162), p + Vector2(-20, -210), p + Vector2(-6, -172)]), Color("#EA580C"))
		draw_colored_polygon(PackedVector2Array([p + Vector2(42, -162), p + Vector2(20, -210), p + Vector2(6, -172)]), Color("#EA580C"))
		draw_rect(Rect2(p.x - 32, p.y - 190, 64, 18), Color("#1E293B"))
	elif guest_id == "eve":
		draw_circle(p + Vector2(0, -155), 48.0, Color("#3F6212"))
		draw_circle(p + Vector2(0, -138), 40.0, Color("#FDE6D2"))
		draw_circle(p + Vector2(32, -174), 9.0, Color("#4ADE80"))
	elif guest_id == "gear":
		draw_circle(p + Vector2(0, -160), 46.0, Color("#94A3B8"))
		draw_circle(p + Vector2(0, -138), 40.0, Color("#FDE6D2"))
		draw_arc(p + Vector2(16, -142), 11.0, 0.0, TAU, 16, Color("#D4AF37"), 2.5)
	elif guest_id == "bella":
		draw_circle(p + Vector2(0, -152), 48.0, Color("#31102F"))
		draw_circle(p + Vector2(0, -138), 40.0, Color("#FDE6D2"))
		draw_circle(p + Vector2(-34, -172), 10.0, Color("#F43F5E"))
	elif guest_id == "noah":
		draw_circle(p + Vector2(0, -156), 47.0, Color("#334155"))
		draw_circle(p + Vector2(0, -138), 40.0, Color("#FEF3E2"))
		draw_rect(Rect2(p.x - 24, p.y - 96, 48, 14), Color("#F59E0B"))
		# 어깨 위 작은 황동 태엽 참새 티크!
		var tp := p + Vector2(-48, -104)
		draw_circle(tp, 12.0, Color("#FACC15"))
		draw_colored_polygon(PackedVector2Array([tp + Vector2(10, -2), tp + Vector2(20, 0), tp + Vector2(10, 4)]), Color("#EA580C"))
	elif guest_id == "sera":
		# 점술가 베일 & 초승달 머리핀
		draw_circle(p + Vector2(0, -152), 50.0, Color("#1E1B4B"))
		draw_circle(p + Vector2(0, -138), 40.0, Color("#FEF3E2"))
		draw_circle(p + Vector2(0, -184), 8.0, Color("#FEF08A"))

	# 표정 (눈 + 입)
	var eye_col := Color("#0F172A")
	if expression == "happy":
		draw_arc(p + Vector2(-15, -140), 7.0, PI, TAU, 10, eye_col, 2.5)
		draw_arc(p + Vector2(15, -140), 7.0, PI, TAU, 10, eye_col, 2.5)
		draw_arc(p + Vector2(0, -124), 10.0, 0.1, PI - 0.1, 12, Color("#BE123C"), 2.8)
	elif expression == "weird":
		draw_circle(p + Vector2(-15, -142), 7.0, Color.WHITE)
		draw_circle(p + Vector2(15, -142), 7.0, Color.WHITE)
		draw_circle(p + Vector2(-15, -142), 3.0, eye_col)
		draw_circle(p + Vector2(15, -142), 3.0, eye_col)
		draw_circle(p + Vector2(0, -118), 6.0, Color("#BE123C"))
	else:
		draw_circle(p + Vector2(-15, -142), 5.0, eye_col)
		draw_circle(p + Vector2(15, -142), 5.0, eye_col)
		draw_line(p + Vector2(-8, -120), p + Vector2(8, -120), Color("#991B1B"), 2.5)
