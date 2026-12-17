class_name TileArtwork
extends RefCounted

# ==============================================================================
# 2.5D 동화풍 아트워크: 수채화·잉크 일러스트 텍스처 + 프로시저럴 2.5D 폴백
# ==============================================================================
static var _tile_tex_cache: Dictionary = {}
static var _spirit_tex_cache: Dictionary = {}


static func get_tile_texture(tile_id: String) -> Texture2D:
	if _tile_tex_cache.has(tile_id):
		return _tile_tex_cache[tile_id]
	var path := "res://assets/images/tiles/%s.png" % tile_id
	var tex: Texture2D = load(path) if ResourceLoader.exists(path) else null
	_tile_tex_cache[tile_id] = tex
	return tex


static func get_spirit_texture(spirit_id: String) -> Texture2D:
	if _spirit_tex_cache.has(spirit_id):
		return _spirit_tex_cache[spirit_id]
	var path := "res://assets/images/spirits/%s.png" % spirit_id
	var tex: Texture2D = load(path) if ResourceLoader.exists(path) else null
	_spirit_tex_cache[spirit_id] = tex
	return tex

static func make_hex_points(center: Vector2, radius: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(6):
		var angle := deg_to_rad(60.0 * float(i) - 30.0)
		pts.append(center + Vector2(cos(angle), sin(angle)) * radius)
	return pts


static func draw_hex_socket(
	canvas: CanvasItem,
	center: Vector2,
	radius: float,
	highlighted: bool,
	hovered: bool,
	anim_time: float
) -> void:
	var pts := make_hex_points(center, radius * 0.94)
	var fill := Color(0.11, 0.16, 0.14, 0.42)
	var border := Color(0.56, 0.67, 0.58, 0.28)
	if highlighted:
		var pulse := 0.55 + 0.35 * sin(anim_time * 4.2)
		fill = Color(0.18, 0.26, 0.21, 0.58)
		border = Color(0.95, 0.80, 0.38, pulse)
	if hovered:
		fill = Color(0.24, 0.34, 0.26, 0.72)
		border = Color("#FDE68A")
	canvas.draw_colored_polygon(pts, fill)
	_draw_closed_polyline(canvas, pts, border, 2.2 if hovered else (1.8 if highlighted else 1.2))


static func draw_hex_tile(
	canvas: CanvasItem,
	center: Vector2,
	radius: float,
	tile_id: String,
	tiles_db: Dictionary,
	anim_time: float,
	scale_mult: float = 1.0,
	alpha: float = 1.0
) -> void:
	var r := radius * 0.92 * scale_mult
	if r <= 2.0:
		return
	var info: Dictionary = tiles_db.get(tile_id, {})
	var base_col := Color(str(info.get("color", "#4F9D69")))
	var accent_col := Color(str(info.get("accent_color", "#A7F3D0")))
	var tier := int(info.get("tier", 0))
	var is_fixed := bool(info.get("fixed", false))

	# 2.5D 깊이감 그림자 및 흙/받침 테두리
	var depth_offset := Vector2(0, maxf(3.0, r * 0.11))
	var shadow_pts := make_hex_points(center + depth_offset + Vector2(0, 2), r)
	canvas.draw_colored_polygon(shadow_pts, Color(0.03, 0.05, 0.04, 0.42 * alpha))

	var rim_pts := make_hex_points(center + depth_offset * 0.65, r)
	var rim_col := base_col.darkened(0.45)
	rim_col.a = alpha
	canvas.draw_colored_polygon(rim_pts, rim_col)

	var top_pts := make_hex_points(center, r)
	var tex := get_tile_texture(tile_id)
	if tex != null:
		var draw_r := r * (128.0 / 122.0)
		var rect := Rect2(center - Vector2(draw_r, draw_r), Vector2(draw_r * 2.0, draw_r * 2.0))
		canvas.draw_texture_rect(tex, rect, false, Color(1, 1, 1, alpha))
		# 상단 유리광 미세 하이라이트 & 등급별 테두리
		var border_col := Color("#EAB308", 0.95 * alpha) if (tier >= 2 or is_fixed) else (
			Color("#86EFAC", 0.85 * alpha) if tier == 1 else Color("#FDE68A", 0.38 * alpha)
		)
		_draw_closed_polyline(canvas, top_pts, border_col, 2.4 if tier >= 1 or is_fixed else 1.5)
		if tier >= 1 or is_fixed:
			var glint := 0.45 + 0.45 * sin(t_safe(anim_time) * 3.0 + center.x * 0.03)
			canvas.draw_circle(center + Vector2(-r * 0.42, -r * 0.42), maxf(2.0, r * 0.08), Color(1.0, 0.97, 0.78, glint * alpha))
		return

	var top_col := base_col.darkened(0.18)
	top_col.a = alpha
	canvas.draw_colored_polygon(top_pts, top_col)

	# 상단 반사 하이라이트 면
	var inner_pts := make_hex_points(center - Vector2(0, r * 0.04), r * 0.86)
	var inner_col := base_col.lightened(0.06)
	inner_col.a = 0.92 * alpha
	canvas.draw_colored_polygon(inner_pts, inner_col)

	var border_col := Color("#D4AF37", 0.9 * alpha) if (tier >= 2 or is_fixed) else (
		Color("#A7F3D0", 0.72 * alpha) if tier == 1 else Color(1, 1, 1, 0.25 * alpha)
	)
	_draw_closed_polyline(canvas, top_pts, border_col, 2.2 if tier >= 1 or is_fixed else 1.5)

	# 개별 타일 아이콘 벡터 드로잉
	_draw_tile_emblem(canvas, center, r, tile_id, base_col, accent_col, anim_time, alpha)


static func t_safe(v: float) -> float:
	return v


static func _draw_tile_emblem(
	canvas: CanvasItem,
	c: Vector2,
	r: float,
	tile_id: String,
	base_col: Color,
	accent_col: Color,
	t: float,
	a: float
) -> void:
	match tile_id:
		"moss":
			for off in [Vector2(-0.28, 0.08), Vector2(0.24, 0.10), Vector2(0.0, -0.14), Vector2(-0.12, 0.22), Vector2(0.15, -0.08)]:
				canvas.draw_circle(c + off * r, r * 0.23, Color("#6EE7B7", 0.85 * a))
			canvas.draw_circle(c + Vector2(-0.08, -0.05) * r, r * 0.18, Color("#A7F3D0", 0.9 * a))
		"water":
			canvas.draw_circle(c + Vector2(0, 0.05) * r, r * 0.42, Color("#0284C7", 0.85 * a))
			canvas.draw_circle(c + Vector2(-0.06, -0.02) * r, r * 0.30, Color("#7DD3FC", 0.8 * a))
			canvas.draw_circle(c + Vector2(-0.16, -0.14) * r, r * 0.10, Color(1, 1, 1, 0.9 * a))
			var ripple := 0.36 + 0.08 * sin(t * 3.0)
			canvas.draw_arc(c + Vector2(0, 0.05) * r, r * ripple, 0.2, 2.3, 12, Color(1, 1, 1, 0.45 * a), 1.6)
		"mushroom":
			_draw_mushroom_unit(canvas, c + Vector2(0, 0.06) * r, r * 0.48, Color("#E11D48", a), a)
		"pebble":
			_draw_pebble_unit(canvas, c + Vector2(-0.14, 0.10) * r, r * 0.26, Color("#94A3B8", a), a)
			_draw_pebble_unit(canvas, c + Vector2(0.18, 0.12) * r, r * 0.22, Color("#CBD5E1", a), a)
			_draw_pebble_unit(canvas, c + Vector2(0.02, -0.12) * r, r * 0.24, Color("#64748B", a), a)
		"crystal":
			_draw_crystal_shard(canvas, c + Vector2(-0.14, 0.08) * r, r * 0.36, -0.25, Color("#A855F7", a), a)
			_draw_crystal_shard(canvas, c + Vector2(0.15, 0.10) * r, r * 0.30, 0.3, Color("#C084FC", a), a)
			_draw_crystal_shard(canvas, c + Vector2(0.0, -0.06) * r, r * 0.46, 0.0, Color("#E879F9", a), a)
		"wood":
			var log_pts := PackedVector2Array([
				c + Vector2(-0.42, 0.12) * r, c + Vector2(0.32, -0.24) * r,
				c + Vector2(0.42, -0.06) * r, c + Vector2(-0.32, 0.28) * r
			])
			canvas.draw_colored_polygon(log_pts, Color("#78350F", a))
			canvas.draw_circle(c + Vector2(0.36, -0.15) * r, r * 0.12, Color("#FDE68A", a))
			canvas.draw_circle(c + Vector2(-0.08, -0.04) * r, r * 0.15, Color("#4ADE80", 0.85 * a))
		"dew_pond":
			canvas.draw_circle(c, r * 0.56, Color("#0369A1", 0.92 * a))
			canvas.draw_circle(c + Vector2(-0.05, -0.05) * r, r * 0.42, Color("#38BDF8", 0.78 * a))
			canvas.draw_circle(c + Vector2(0.18, 0.12) * r, r * 0.18, Color("#4ADE80", a))
			canvas.draw_circle(c + Vector2(-0.20, -0.16) * r, r * 0.12, Color("#F9A8D4", a))
		"wildflower_meadow":
			for off in [Vector2(-0.24, 0.06), Vector2(0.24, 0.08), Vector2(0.0, -0.16)]:
				canvas.draw_circle(c + off * r, r * 0.24, Color("#22C55E", 0.85 * a))
			_draw_flower(canvas, c + Vector2(-0.22, -0.04) * r, r * 0.17, Color("#FDE047", a), a)
			_draw_flower(canvas, c + Vector2(0.22, 0.05) * r, r * 0.16, Color("#F472B6", a), a)
			_draw_flower(canvas, c + Vector2(0.02, -0.22) * r, r * 0.15, Color("#FFFFFF", a), a)
		"mushroom_grove":
			_draw_mushroom_unit(canvas, c + Vector2(-0.22, 0.12) * r, r * 0.34, Color("#DC2626", a), a)
			_draw_mushroom_unit(canvas, c + Vector2(0.22, 0.12) * r, r * 0.32, Color("#EA580C", a), a)
			_draw_mushroom_unit(canvas, c + Vector2(0.0, -0.12) * r, r * 0.42, Color("#E11D48", a), a)
		"glow_lantern_mushroom":
			var glow_r := r * (0.58 + 0.07 * sin(t * 3.5))
			canvas.draw_circle(c, glow_r, Color("#FEF08A", 0.30 * a))
			_draw_mushroom_unit(canvas, c + Vector2(0, 0.06) * r, r * 0.46, Color("#F59E0B", a), a)
			canvas.draw_circle(c + Vector2(-0.14, -0.16) * r, r * 0.08, Color("#FFFBEB", a))
			canvas.draw_circle(c + Vector2(0.14, -0.12) * r, r * 0.07, Color("#FFFBEB", a))
		"starlight_cave":
			var arch := PackedVector2Array([
				c + Vector2(-0.48, 0.34) * r, c + Vector2(-0.34, -0.24) * r,
				c + Vector2(0.0, -0.44) * r, c + Vector2(0.34, -0.24) * r,
				c + Vector2(0.48, 0.34) * r
			])
			canvas.draw_colored_polygon(arch, Color("#475569", a))
			canvas.draw_circle(c + Vector2(0.0, 0.10) * r, r * 0.28, Color("#1E1B4B", a))
			_draw_crystal_shard(canvas, c + Vector2(0.0, 0.10) * r, r * 0.30, 0.0, Color("#E879F9", a), a)
		"mossy_arch":
			canvas.draw_arc(c + Vector2(0, 0.24) * r, r * 0.44, PI, TAU, 16, Color("#94A3B8", a), r * 0.22)
			canvas.draw_arc(c + Vector2(0, 0.24) * r, r * 0.44, PI + 0.25, TAU - 0.25, 14, Color("#4ADE80", 0.9 * a), r * 0.10)
			canvas.draw_circle(c + Vector2(0.0, 0.28) * r, r * 0.18, Color("#38BDF8", 0.75 * a))
		"hollow_oak":
			canvas.draw_rect(Rect2(c + Vector2(-0.24, -0.28) * r, Vector2(0.48, 0.62) * r), Color("#5C4033", a))
			canvas.draw_circle(c + Vector2(0, 0.08) * r, r * 0.14, Color("#1C1917", a))
			canvas.draw_circle(c + Vector2(-0.18, -0.28) * r, r * 0.24, Color("#22C55E", a))
			canvas.draw_circle(c + Vector2(0.18, -0.26) * r, r * 0.22, Color("#4ADE80", a))
		"moon_blossom":
			canvas.draw_circle(c, r * 0.50, Color("#312E81", 0.55 * a))
			_draw_flower(canvas, c + Vector2(-0.20, 0.04) * r, r * 0.20, Color("#E879F9", a), a)
			_draw_flower(canvas, c + Vector2(0.20, -0.06) * r, r * 0.19, Color("#A5B4FC", a), a)
			_draw_flower(canvas, c + Vector2(0.0, 0.18) * r, r * 0.18, Color("#FEF08A", a), a)
		"fairy_cottage":
			canvas.draw_rect(Rect2(c + Vector2(-0.28, -0.04) * r, Vector2(0.56, 0.40) * r), Color("#FDE68A", a))
			var roof := PackedVector2Array([
				c + Vector2(-0.42, 0.0) * r, c + Vector2(0.0, -0.44) * r, c + Vector2(0.42, 0.0) * r
			])
			canvas.draw_colored_polygon(roof, Color("#B45309", a))
			canvas.draw_circle(c + Vector2(0.0, 0.16) * r, r * 0.12, Color("#F59E0B", a))
			canvas.draw_circle(c + Vector2(-0.18, 0.12) * r, r * 0.08, Color("#FEF08A", a))
		"galaxy_mirror_lake":
			canvas.draw_circle(c, r * 0.58, Color("#0F172A", a))
			canvas.draw_circle(c, r * 0.45, Color("#312E81", 0.8 * a))
			for i in range(5):
				var ang := t * 0.8 + float(i) * 1.25
				var sp := c + Vector2(cos(ang), sin(ang) * 0.65) * (r * 0.28)
				canvas.draw_circle(sp, r * 0.06, Color("#FDE68A", a))
			canvas.draw_circle(c + Vector2(0.14, -0.14) * r, r * 0.09, Color("#E879F9", a))
		"aurora_sanctuary":
			canvas.draw_circle(c, r * 0.58, Color("#134E4A", 0.85 * a))
			canvas.draw_arc(c + Vector2(0, 0.15) * r, r * 0.46, PI + 0.2, TAU - 0.2, 14, Color("#5EEAD4", 0.8 * a), 4.0)
			canvas.draw_arc(c + Vector2(0, 0.25) * r, r * 0.36, PI + 0.3, TAU - 0.3, 14, Color("#E879F9", 0.75 * a), 3.0)
			_draw_crystal_shard(canvas, c + Vector2(0.0, 0.12) * r, r * 0.32, 0.0, Color("#A7F3D0", a), a)
		"heart_tree":
			canvas.draw_circle(c, r * 0.62, Color("#FEF08A", 0.24 * a))
			canvas.draw_rect(Rect2(c + Vector2(-0.12, -0.06) * r, Vector2(0.24, 0.42) * r), Color("#78350F", a))
			canvas.draw_circle(c + Vector2(-0.20, -0.16) * r, r * 0.24, Color("#10B981", a))
			canvas.draw_circle(c + Vector2(0.20, -0.16) * r, r * 0.24, Color("#34D399", a))
			canvas.draw_circle(c + Vector2(0.0, -0.32) * r, r * 0.26, Color("#6EE7B7", a))
			canvas.draw_circle(c + Vector2(0.0, -0.18) * r, r * 0.10, Color("#FDE047", a))
		"relic_clock":
			canvas.draw_circle(c, r * 0.46, Color("#B45309", a))
			canvas.draw_circle(c, r * 0.36, Color("#FFFBEB", a))
			canvas.draw_line(c, c + Vector2(0.0, -0.22) * r, Color("#1E293B", a), 2.2)
			canvas.draw_line(c, c + Vector2(0.18, 0.08) * r, Color("#1E293B", a), 2.2)
			canvas.draw_circle(c + Vector2(0, -0.48) * r, r * 0.10, Color("#FDE68A", a))
		"relic_train":
			canvas.draw_rect(Rect2(c + Vector2(-0.36, -0.10) * r, Vector2(0.72, 0.34) * r), Color("#1E293B", a))
			canvas.draw_rect(Rect2(c + Vector2(-0.30, -0.28) * r, Vector2(0.32, 0.22) * r), Color("#334155", a))
			canvas.draw_rect(Rect2(c + Vector2(0.14, -0.28) * r, Vector2(0.12, 0.20) * r), Color("#D4AF37", a))
			canvas.draw_circle(c + Vector2(-0.18, 0.28) * r, r * 0.11, Color("#FDE68A", a))
			canvas.draw_circle(c + Vector2(0.18, 0.28) * r, r * 0.11, Color("#FDE68A", a))
		"relic_stone":
			var stone := PackedVector2Array([
				c + Vector2(-0.40, 0.28) * r, c + Vector2(-0.28, -0.28) * r,
				c + Vector2(0.10, -0.38) * r, c + Vector2(0.40, 0.20) * r
			])
			canvas.draw_colored_polygon(stone, Color("#64748B", a))
			canvas.draw_circle(c + Vector2(-0.08, -0.20) * r, r * 0.16, Color("#4ADE80", 0.9 * a))
			canvas.draw_circle(c + Vector2(0.16, -0.08) * r, r * 0.12, Color("#86EFAC", 0.9 * a))
		_:
			canvas.draw_circle(c, r * 0.32, Color(accent_col.r, accent_col.g, accent_col.b, a))


static func _draw_mushroom_unit(canvas: CanvasItem, pos: Vector2, sz: float, cap_col: Color, a: float) -> void:
	canvas.draw_rect(Rect2(pos + Vector2(-sz * 0.18, 0), Vector2(sz * 0.36, sz * 0.56)), Color("#FEF3C7", a))
	var cap := PackedVector2Array([
		pos + Vector2(-sz * 0.72, 0.05 * sz),
		pos + Vector2(-sz * 0.45, -sz * 0.52),
		pos + Vector2(0.0, -sz * 0.68),
		pos + Vector2(sz * 0.45, -sz * 0.52),
		pos + Vector2(sz * 0.72, 0.05 * sz)
	])
	canvas.draw_colored_polygon(cap, cap_col)
	canvas.draw_circle(pos + Vector2(-sz * 0.24, -sz * 0.28), sz * 0.12, Color(1, 1, 1, 0.9 * a))
	canvas.draw_circle(pos + Vector2(sz * 0.22, -sz * 0.22), sz * 0.10, Color(1, 1, 1, 0.9 * a))


static func _draw_pebble_unit(canvas: CanvasItem, pos: Vector2, r: float, col: Color, a: float) -> void:
	canvas.draw_circle(pos, r, col)
	canvas.draw_circle(pos + Vector2(-r * 0.28, -r * 0.28), r * 0.35, Color(1, 1, 1, 0.35 * a))


static func _draw_crystal_shard(canvas: CanvasItem, pos: Vector2, h: float, tilt: float, col: Color, a: float) -> void:
	var w := h * 0.36
	var pts := PackedVector2Array([
		pos + Vector2(0, -h * 0.7).rotated(tilt),
		pos + Vector2(w, 0).rotated(tilt),
		pos + Vector2(w * 0.6, h * 0.45).rotated(tilt),
		pos + Vector2(-w * 0.6, h * 0.45).rotated(tilt),
		pos + Vector2(-w, 0).rotated(tilt)
	])
	canvas.draw_colored_polygon(pts, col)
	canvas.draw_line(pts[0], pos + Vector2(0, h * 0.4).rotated(tilt), Color(1, 1, 1, 0.55 * a), 1.4)


static func _draw_flower(canvas: CanvasItem, pos: Vector2, r: float, col: Color, a: float) -> void:
	for i in range(5):
		var ang := TAU * float(i) / 5.0
		canvas.draw_circle(pos + Vector2(cos(ang), sin(ang)) * r * 0.55, r * 0.44, col)
	canvas.draw_circle(pos, r * 0.35, Color("#F59E0B", a))


static func _draw_closed_polyline(canvas: CanvasItem, pts: PackedVector2Array, col: Color, width: float) -> void:
	if pts.size() < 2:
		return
	var closed := PackedVector2Array(pts)
	closed.append(pts[0])
	canvas.draw_polyline(closed, col, width, true)


static func draw_spirit(
	canvas: CanvasItem,
	pos: Vector2,
	spirit_id: String,
	t: float,
	scale_mult: float = 1.0
) -> void:
	var s := 13.0 * scale_mult
	var bob := Vector2(0, sin(t * 3.4) * 2.5 * scale_mult)
	var p := pos + bob
	canvas.draw_circle(pos + Vector2(0, s * 0.9), s * 0.75, Color(0, 0, 0, 0.28))

	var sp_tex := get_spirit_texture(spirit_id)
	if sp_tex != null:
		var med_r := 18.0 * scale_mult
		canvas.draw_circle(p, med_r * 1.28, Color("#FEF08A", 0.20 + 0.12 * sin(t * 3.0)))
		canvas.draw_texture_rect(
			sp_tex,
			Rect2(p - Vector2(med_r, med_r), Vector2(med_r * 2.0, med_r * 2.0)),
			false
		)
		var sp_ang := t * 2.2
		canvas.draw_circle(p + Vector2(cos(sp_ang), sin(sp_ang)) * med_r * 1.05, maxf(1.8, 2.2 * scale_mult), Color("#FFFBEB", 0.85))
		return

	match spirit_id:
		"dew_snail":
			canvas.draw_circle(p + Vector2(-s * 0.15, 0), s * 0.55, Color("#4ADE80"))
			canvas.draw_circle(p + Vector2(-s * 0.15, 0), s * 0.30, Color("#FDE68A"))
			canvas.draw_circle(p + Vector2(s * 0.45, s * 0.22), s * 0.34, Color("#A7F3D0"))
		"firefly_trio":
			for i in range(3):
				var ang := t * 2.6 + float(i) * 2.1
				var fp := p + Vector2(cos(ang) * s * 0.7, sin(ang * 1.3) * s * 0.45)
				canvas.draw_circle(fp, s * 0.42, Color("#FEF08A", 0.35))
				canvas.draw_circle(fp, s * 0.20, Color("#FFFBEB"))
		"acorn_squirrel":
			canvas.draw_circle(p + Vector2(-s * 0.5, -s * 0.1), s * 0.42, Color("#B45309"))
			canvas.draw_circle(p, s * 0.46, Color("#D97706"))
			canvas.draw_circle(p + Vector2(s * 0.1, -s * 0.48), s * 0.36, Color("#78350F"))
		"galaxy_paper_boat":
			var hull := PackedVector2Array([
				p + Vector2(-s * 0.85, 0), p + Vector2(s * 0.85, 0),
				p + Vector2(s * 0.5, s * 0.42), p + Vector2(-s * 0.5, s * 0.42)
			])
			canvas.draw_colored_polygon(hull, Color("#E0F2FE"))
			var sail := PackedVector2Array([p + Vector2(-s * 0.4, 0), p + Vector2(0, -s * 0.8), p + Vector2(s * 0.4, 0)])
			canvas.draw_colored_polygon(sail, Color("#C084FC"))
		"starlight_owl":
			canvas.draw_circle(p, s * 0.55, Color("#CBD5E1"))
			canvas.draw_circle(p + Vector2(-s * 0.2, -s * 0.1), s * 0.18, Color("#FEF08A"))
			canvas.draw_circle(p + Vector2(s * 0.2, -s * 0.1), s * 0.18, Color("#FEF08A"))
			canvas.draw_circle(p + Vector2(0, -s * 0.55), s * 0.22, Color("#D4AF37"))
		"clockwork_ladybug":
			canvas.draw_circle(p, s * 0.48, Color("#DC2626"))
			canvas.draw_circle(p + Vector2(s * 0.35, 0), s * 0.22, Color("#1E293B"))
			canvas.draw_circle(p + Vector2(-s * 0.15, -s * 0.15), s * 0.11, Color("#FDE68A"))
			canvas.draw_circle(p + Vector2(-s * 0.15, s * 0.15), s * 0.11, Color("#FDE68A"))
		"moss_frog":
			canvas.draw_circle(p + Vector2(0, s * 0.1), s * 0.50, Color("#22C55E"))
			canvas.draw_circle(p + Vector2(-s * 0.24, -s * 0.32), s * 0.18, Color("#FFFBEB"))
			canvas.draw_circle(p + Vector2(s * 0.24, -s * 0.32), s * 0.18, Color("#FFFBEB"))
		"spore_wisp":
			canvas.draw_circle(p, s * 0.65, Color("#FDA4AF", 0.35))
			canvas.draw_circle(p, s * 0.36, Color("#FFF1F2"))
			canvas.draw_circle(p + Vector2(0, -s * 0.4), s * 0.24, Color("#FB7185"))
		"moon_moth":
			var lw := PackedVector2Array([p, p + Vector2(-s * 0.9, -s * 0.5), p + Vector2(-s * 0.7, s * 0.4)])
			var rw := PackedVector2Array([p, p + Vector2(s * 0.9, -s * 0.5), p + Vector2(s * 0.7, s * 0.4)])
			canvas.draw_colored_polygon(lw, Color("#E9D5FF"))
			canvas.draw_colored_polygon(rw, Color("#E9D5FF"))
			canvas.draw_circle(p, s * 0.22, Color("#FDE68A"))
		"crystal_fox":
			canvas.draw_circle(p + Vector2(-s * 0.55, s * 0.1), s * 0.38, Color("#5EEAD4"))
			canvas.draw_circle(p, s * 0.46, Color("#99F6E4"))
			var ear1 := PackedVector2Array([p + Vector2(-s * 0.25, -s * 0.2), p + Vector2(-s * 0.35, -s * 0.8), p + Vector2(0, -s * 0.35)])
			var ear2 := PackedVector2Array([p + Vector2(s * 0.25, -s * 0.2), p + Vector2(s * 0.35, -s * 0.8), p + Vector2(0, -s * 0.35)])
			canvas.draw_colored_polygon(ear1, Color("#F0ABFC"))
			canvas.draw_colored_polygon(ear2, Color("#F0ABFC"))
		"forest_deer":
			canvas.draw_circle(p, s * 0.46, Color("#A7F3D0"))
			canvas.draw_line(p + Vector2(-s * 0.15, -s * 0.3), p + Vector2(-s * 0.45, -s * 0.85), Color("#78350F"), 2.2)
			canvas.draw_line(p + Vector2(s * 0.15, -s * 0.3), p + Vector2(s * 0.45, -s * 0.85), Color("#78350F"), 2.2)
			canvas.draw_circle(p + Vector2(-s * 0.45, -s * 0.85), s * 0.14, Color("#FDE047"))
			canvas.draw_circle(p + Vector2(s * 0.45, -s * 0.85), s * 0.14, Color("#FDE047"))
		"chronicle_sparrow":
			canvas.draw_circle(p, s * 0.48, Color("#FDE68A"))
			canvas.draw_circle(p + Vector2(-s * 0.25, -s * 0.1), s * 0.22, Color("#60A5FA"))
			var beak := PackedVector2Array([p + Vector2(s * 0.42, -s * 0.1), p + Vector2(s * 0.78, 0), p + Vector2(s * 0.42, s * 0.12)])
			canvas.draw_colored_polygon(beak, Color("#F59E0B"))
		_:
			canvas.draw_circle(p, s * 0.45, Color("#FEF08A"))
