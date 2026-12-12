class_name RoomFX
extends RefCounted

# ==============================================================================
# 공통 2.5D 인터랙션 핀, 클릭 리플 파동, NPC 황금 메달 스프라이트 렌더러
# ==============================================================================

static var _cached_font: Font = null

static func _get_font() -> Font:
	if _cached_font == null and ResourceLoader.exists("res://assets/fonts/GowunBatang-Bold.ttf"):
		_cached_font = load("res://assets/fonts/GowunBatang-Bold.ttf")
	if _cached_font == null and ResourceLoader.exists("res://assets/fonts/PretendardVariable.ttf"):
		_cached_font = load("res://assets/fonts/PretendardVariable.ttf")
	return _cached_font if _cached_font != null else ThemeDB.fallback_font


static func apply_camera_zoom(room: Node2D, delta: float, scroll_x: float, is_zoomed: bool, focus_world: Vector2, current_zoom: float) -> float:
	var target_z := 2.15 if is_zoomed else 1.0
	var next_z := lerpf(current_zoom, target_z, minf(1.0, delta * 8.5))
	var vp := room.get_viewport_rect().size
	var normal_pos := Vector2(-scroll_x, 0.0)
	var zoom_pos := vp * 0.5 - focus_world * target_z
	var t := clampf((next_z - 1.0) / (2.15 - 1.0), 0.0, 1.0)
	room.scale = Vector2(next_z, next_z)
	room.position = normal_pos.lerp(zoom_pos, t)
	return next_z


static func draw_hotspot_pin(canvas: CanvasItem, rect: Rect2, status: String, is_hovered: bool, anim_time: float, short_label: String = "") -> void:
	var c := rect.get_center()
	var pulse := 0.5 + 0.5 * sin(anim_time * 3.8 + c.x * 0.01)

	# 상태별 색상: ready(황금), locked(은빛 블루), done(에메랄드)
	var ring_col := Color("#FDE68A")
	var core_col := Color("#F59E0B")
	if status == "locked":
		ring_col = Color("#93C5FD")
		core_col = Color("#3B82F6")
	elif status == "done":
		ring_col = Color("#86EFAC")
		core_col = Color("#10B981")

	# 은은한 외곽 펄스 링 (모바일 터치 & PC 탐색 시 상호작용 가능 지점을 명확히 표시)
	var outer_r := (22.0 if is_hovered else 16.0) + pulse * 7.0
	canvas.draw_circle(c, outer_r, Color(ring_col.r, ring_col.g, ring_col.b, 0.22 if is_hovered else 0.14))
	canvas.draw_arc(c, 15.0 + pulse * 3.0, 0.0, TAU, 24, Color(ring_col.r, ring_col.g, ring_col.b, 0.85 if is_hovered else 0.55), 2.2)

	# 중앙 원형 핀
	canvas.draw_circle(c, 11.0 if is_hovered else 9.0, Color("#1A1324", 0.88))
	canvas.draw_circle(c, 7.0 if is_hovered else 5.5, core_col)

	# 상태 심볼 (ready: 별빛 십자, done: 체크, locked: 작은 점)
	if status == "ready":
		canvas.draw_line(c - Vector2(5, 0), c + Vector2(5, 0), Color.WHITE, 1.8)
		canvas.draw_line(c - Vector2(0, 5), c + Vector2(0, 5), Color.WHITE, 1.8)
	elif status == "done":
		canvas.draw_line(c + Vector2(-4, 0), c + Vector2(-1, 3), Color.WHITE, 2.0)
		canvas.draw_line(c + Vector2(-1, 3), c + Vector2(4, -3), Color.WHITE, 2.0)
	else:
		canvas.draw_circle(c, 2.4, Color.WHITE)

	# 모바일 터치 친화: 호버 없이도 핀 근처에 깔끔한 미니 라벨 배지 표시 (하단 HUD 겹침 방지)
	if short_label != "":
		var font := _get_font()
		var fsize := 18
		var tsize := font.get_string_size(short_label, HORIZONTAL_ALIGNMENT_CENTER, -1, fsize)
		var pill_w := tsize.x + 24.0
		var pill_y := (c.y - 48.0) if c.y > 475.0 else (c.y + 18.0)
		var pill_x := maxf(14.0, c.x - pill_w * 0.5)
		var pill := Rect2(pill_x, pill_y, pill_w, 30.0)
		canvas.draw_rect(pill, Color(0.08, 0.06, 0.13, 0.88))
		canvas.draw_rect(pill, Color(ring_col.r, ring_col.g, ring_col.b, 0.82), false, 1.8)
		canvas.draw_string(font, Vector2(pill.position.x + 12.0, pill.position.y + 21.0), short_label, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color("#FFFBEB"))


static func draw_click_ripple(canvas: CanvasItem, pos: Vector2, age: float) -> void:
	if age < 0.0 or age > 0.55:
		return
	var prog := age / 0.55
	var r := lerpf(10.0, 74.0, prog)
	var a := (1.0 - prog) * 0.85
	canvas.draw_arc(pos, r, 0.0, TAU, 32, Color(1.0, 0.93, 0.62, a), 3.5 * (1.0 - prog * 0.6))
	canvas.draw_circle(pos, r * 0.35, Color(1.0, 0.95, 0.72, a * 0.25))


static func draw_npc_token(canvas: CanvasItem, pos: Vector2, tex: Texture2D, anim_time: float, radius: float = 42.0) -> void:
	if tex == null:
		return
	var bob := sin(anim_time * 2.6 + pos.x * 0.01) * 4.0
	var p := pos + Vector2(0, bob)

	# 부드러운 후광 & 그림자
	canvas.draw_circle(p + Vector2(0, radius + 12.0), radius * 0.55, Color(0.04, 0.02, 0.06, 0.35))
	canvas.draw_circle(p, radius + 12.0, Color(1.0, 0.9, 0.55, 0.16 + 0.08 * sin(anim_time * 3.0)))
	# 황금 액자 테두리
	canvas.draw_circle(p, radius + 4.0, Color("#D4AF37"))
	canvas.draw_circle(p, radius + 1.5, Color("#FEF08A"))

	# 사각 텍스처를 액자 안에 정갈하게 배치
	var box := Rect2(p - Vector2(radius - 3.0, radius - 3.0), Vector2((radius - 3.0) * 2.0, (radius - 3.0) * 2.0))
	canvas.draw_texture_rect(tex, box, false)
	canvas.draw_rect(box, Color("#D4AF37"), false, 2.5)
