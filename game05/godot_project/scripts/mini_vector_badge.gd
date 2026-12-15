class_name MiniVectorBadge
extends Control

# ==============================================================================
# UI 카드/도감/진열장용 소형 2.5D 벡터 프리뷰 컨트롤
# ==============================================================================
enum Kind { TILE, SPIRIT, BOTTLE }

var kind: int = Kind.TILE
var item_id: String = ""
var tiles_db: Dictionary = {}
var bottle_snapshot: Dictionary = {}
var anim_time: float = 0.0
var animate: bool = false


func configure_tile(tile_id: String, p_tiles_db: Dictionary, min_sz: Vector2 = Vector2(44, 44)) -> void:
	kind = Kind.TILE
	item_id = tile_id
	tiles_db = p_tiles_db
	custom_minimum_size = min_sz
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func configure_spirit(spirit_id: String, min_sz: Vector2 = Vector2(44, 44), p_animate: bool = true) -> void:
	kind = Kind.SPIRIT
	item_id = spirit_id
	animate = p_animate
	custom_minimum_size = min_sz
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func configure_bottle(snapshot: Dictionary, p_tiles_db: Dictionary, min_sz: Vector2 = Vector2(160, 140)) -> void:
	kind = Kind.BOTTLE
	bottle_snapshot = snapshot
	tiles_db = p_tiles_db
	animate = true
	custom_minimum_size = min_sz
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _process(delta: float) -> void:
	if not visible or not animate:
		return
	anim_time += delta
	queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var m := minf(size.x, size.y)
	if kind == Kind.TILE:
		if item_id != "":
			TileArtwork.draw_hex_tile(self, c, m * 0.44, item_id, tiles_db, anim_time, 1.0, 1.0)
	elif kind == Kind.SPIRIT:
		if item_id != "":
			TileArtwork.draw_spirit(self, c, item_id, anim_time, clampf(m / 36.0, 0.9, 2.2))
	elif kind == Kind.BOTTLE:
		_draw_mini_bottle(c, size)


func _draw_mini_bottle(c: Vector2, sz: Vector2) -> void:
	var b_size := Vector2(sz.x * 0.86, sz.y * 0.88)
	var b_shape := str(bottle_snapshot.get("shape", "potion"))
	var b_mood := str(bottle_snapshot.get("mood", "dawn_moon"))
	BottleRenderer.draw_bottle_silhouette(self, c, b_size, b_shape, b_mood, 1.0, anim_time)

	var board: Dictionary = bottle_snapshot.get("board", {})
	var raw_cells: Array = bottle_snapshot.get("cells", [])
	if raw_cells.is_empty():
		return

	var min_p := Vector2(1e9, 1e9)
	var max_p := Vector2(-1e9, -1e9)
	var unit_pos: Dictionary = {}
	for entry in raw_cells:
		if typeof(entry) != TYPE_ARRAY or entry.size() < 2:
			continue
		var cell := Vector2i(int(entry[0]), int(entry[1]))
		var k := SynergyEngine.cell_key(cell)
		var u := Vector2(sqrt(3.0) * (float(cell.x) + float(cell.y) * 0.5), 1.5 * float(cell.y))
		unit_pos[k] = u
		min_p.x = minf(min_p.x, u.x)
		min_p.y = minf(min_p.y, u.y)
		max_p.x = maxf(max_p.x, u.x)
		max_p.y = maxf(max_p.y, u.y)

	var span := max_p - min_p
	var r := minf((b_size.x * 0.62) / maxf(2.0, span.x + 2.0), (b_size.y * 0.55) / maxf(2.0, span.y + 2.0))
	r = clampf(r, 7.0, 22.0)
	var mid := (min_p + max_p) * 0.5

	for k in board.keys():
		if not unit_pos.has(k):
			continue
		var pos: Vector2 = c + (unit_pos[k] - mid) * r
		TileArtwork.draw_hex_tile(self, pos, r, str(board[k]), tiles_db, anim_time, 1.0, 1.0)

	var spirits: Array = bottle_snapshot.get("spirits", [])
	for i in range(spirits.size()):
		var ang := anim_time * 1.4 + float(i) * 2.0
		var sp_pos := c + Vector2(cos(ang) * b_size.x * 0.18, sin(ang) * b_size.y * 0.14)
		TileArtwork.draw_spirit(self, sp_pos, str(spirits[i]), anim_time, clampf(r / 20.0, 0.55, 1.1))
