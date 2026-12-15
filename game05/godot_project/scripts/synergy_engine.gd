class_name SynergyEngine
extends RefCounted

# ==============================================================================
# 순수 함수형 육각 인접 시너지 · 연쇄 진화 · 정령 판정 엔진
# - 입력 보드 Dictionary를 절대 직접 변경하지 않음 (불변성 준수)
# ==============================================================================
const HEX_DIRS: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(1, -1),
	Vector2i(0, -1),
	Vector2i(-1, 0),
	Vector2i(-1, 1),
	Vector2i(0, 1)
]

const MAX_CASCADE_STEPS: int = 6


static func cell_key(cell: Vector2i) -> String:
	return "%d,%d" % [cell.x, cell.y]


static func parse_cell_key(key: String) -> Vector2i:
	var parts := key.split(",")
	if parts.size() != 2:
		return Vector2i.ZERO
	return Vector2i(int(parts[0]), int(parts[1]))


static func build_valid_cells_set(raw_cells: Array) -> Dictionary:
	var out: Dictionary = {}
	for entry in raw_cells:
		if typeof(entry) == TYPE_ARRAY and entry.size() >= 2:
			var c := Vector2i(int(entry[0]), int(entry[1]))
			out[cell_key(c)] = true
	return out


static func build_initial_board(fixed_tiles: Dictionary) -> Dictionary:
	var board: Dictionary = {}
	for k in fixed_tiles.keys():
		board[str(k)] = str(fixed_tiles[k])
	return board


static func can_place(board: Dictionary, valid_cells: Dictionary, cell: Vector2i) -> bool:
	var k := cell_key(cell)
	if not valid_cells.has(k):
		return false
	return not board.has(k)


static func is_fixed_tile(tile_id: String, tiles_db: Dictionary) -> bool:
	var info: Dictionary = tiles_db.get(tile_id, {})
	return bool(info.get("fixed", false))


static func _tile_matches_ingredient(tile_id: String, ingredient: String, tiles_db: Dictionary) -> bool:
	if tile_id == ingredient:
		return true
	var info: Dictionary = tiles_db.get(tile_id, {})
	if bool(info.get("fixed", false)):
		var tags: Array = info.get("catalyst_tags", [])
		return tags.has(ingredient)
	return false


static func _sorted_neighbor_cells(cell: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for d in HEX_DIRS:
		out.append(cell + d)
	out.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		if a.y == b.y:
			return a.x < b.x
		return a.y < b.y
	)
	return out


static func _find_recipe_match(
	board: Dictionary,
	focal: Vector2i,
	required_cell: Vector2i,
	recipe: Dictionary,
	tiles_db: Dictionary
) -> Dictionary:
	var focal_key := cell_key(focal)
	if not board.has(focal_key):
		return {}
	var focal_tile := str(board[focal_key])
	if is_fixed_tile(focal_tile, tiles_db):
		return {}

	var ingredients: Array = recipe.get("ingredients", [])
	if ingredients.is_empty():
		return {}

	var candidates: Array[Vector2i] = [focal]
	for n in _sorted_neighbor_cells(focal):
		var nk := cell_key(n)
		if board.has(nk):
			candidates.append(n)

	if not candidates.has(required_cell):
		return {}

	# 백트래킹으로 각 레시피 재료에 서로 다른 셀을 매핑 (필수 셀 포함 우선)
	var ing_list: Array[String] = []
	for item in ingredients:
		ing_list.append(str(item))

	var used_indices: Dictionary = {}
	var chosen_cells: Array[Vector2i] = []
	if not _assign_ingredients(board, candidates, ing_list, 0, used_indices, chosen_cells, required_cell, focal, tiles_db):
		return {}

	var consumed: Array[Vector2i] = []
	for c in chosen_cells:
		if c == focal:
			continue
		var t_id := str(board[cell_key(c)])
		if not is_fixed_tile(t_id, tiles_db):
			consumed.append(c)

	var partners: Array[Vector2i] = []
	for c in chosen_cells:
		if c != focal:
			partners.append(c)

	return {
		"focal": focal,
		"consumed": consumed,
		"partners": partners,
		"recipe": recipe
	}


static func _assign_ingredients(
	board: Dictionary,
	candidates: Array[Vector2i],
	ing_list: Array[String],
	idx: int,
	used_indices: Dictionary,
	chosen_cells: Array[Vector2i],
	required_cell: Vector2i,
	focal: Vector2i,
	tiles_db: Dictionary
) -> bool:
	if idx >= ing_list.size():
		return chosen_cells.has(required_cell) and chosen_cells.has(focal)

	var needed := ing_list[idx]
	# focal과 required_cell을 먼저 고려하면 결정론적이고 안정적인 매칭 보장
	var ordered_indices: Array[int] = []
	for i in range(candidates.size()):
		if used_indices.has(i):
			continue
		if candidates[i] == focal or candidates[i] == required_cell:
			ordered_indices.append(i)
	for i in range(candidates.size()):
		if used_indices.has(i):
			continue
		if candidates[i] != focal and candidates[i] != required_cell:
			ordered_indices.append(i)

	for i in ordered_indices:
		var c := candidates[i]
		var t_id := str(board[cell_key(c)])
		if not _tile_matches_ingredient(t_id, needed, tiles_db):
			continue
		used_indices[i] = true
		chosen_cells.append(c)
		if _assign_ingredients(board, candidates, ing_list, idx + 1, used_indices, chosen_cells, required_cell, focal, tiles_db):
			return true
		chosen_cells.pop_back()
		used_indices.erase(i)

	return false


static func _find_best_match_for_active(
	board: Dictionary,
	active_cell: Vector2i,
	evolutions: Array,
	tiles_db: Dictionary
) -> Dictionary:
	# Tier 2 -> Tier 1 순서(데이터 순)로 검사.
	# 먼저 active_cell 자신이 중심(focal)인 경우를 확인하고, 없으면 인접 셀을 focal로 확인.
	for raw_recipe in evolutions:
		var recipe: Dictionary = raw_recipe
		var match_self := _find_recipe_match(board, active_cell, active_cell, recipe, tiles_db)
		if not match_self.is_empty():
			return match_self

	for raw_recipe in evolutions:
		var recipe: Dictionary = raw_recipe
		for n in _sorted_neighbor_cells(active_cell):
			var nk := cell_key(n)
			if not board.has(nk):
				continue
			var match_neighbor := _find_recipe_match(board, n, active_cell, recipe, tiles_db)
			if not match_neighbor.is_empty():
				return match_neighbor

	return {}


static func simulate_placement(
	board: Dictionary,
	valid_cells: Dictionary,
	cell: Vector2i,
	tile_id: String,
	tiles_db: Dictionary,
	evolutions: Array,
	spirits_list: Array
) -> Dictionary:
	if not can_place(board, valid_cells, cell):
		return {"ok": false}
	if not tiles_db.has(tile_id):
		return {"ok": false}

	var spirits_before := evaluate_spirits(board, spirits_list, tiles_db)
	var score_before := compute_board_score(board, tiles_db)

	var next_board: Dictionary = board.duplicate()
	next_board[cell_key(cell)] = tile_id

	var events: Array[Dictionary] = []
	var active_cell := cell
	var cascade_step := 0
	var new_evolutions: Array[String] = []
	var bonus_total := 0

	while cascade_step < MAX_CASCADE_STEPS:
		var match_info := _find_best_match_for_active(next_board, active_cell, evolutions, tiles_db)
		if match_info.is_empty():
			break

		cascade_step += 1
		var focal: Vector2i = match_info["focal"]
		var consumed: Array[Vector2i] = match_info["consumed"]
		var partners: Array[Vector2i] = match_info["partners"]
		var recipe: Dictionary = match_info["recipe"]
		var to_tile := str(recipe.get("id", ""))
		var to_name := str(recipe.get("name", to_tile))
		var base_bonus := int(recipe.get("bonus_score", 2))
		var step_bonus := base_bonus + (cascade_step - 1) * 2
		bonus_total += step_bonus

		for c in consumed:
			next_board.erase(cell_key(c))
		next_board[cell_key(focal)] = to_tile
		new_evolutions.append(to_tile)

		events.append({
			"step": cascade_step,
			"focal": focal,
			"to_tile": to_tile,
			"to_name": to_name,
			"consumed": consumed,
			"partners": partners,
			"bonus": step_bonus
		})
		active_cell = focal

	var score_after := compute_board_score(next_board, tiles_db)
	var spirits_after := evaluate_spirits(next_board, spirits_list, tiles_db)
	var spawned_spirits: Array[String] = []
	for sp_id in spirits_after:
		if not spirits_before.has(sp_id):
			spawned_spirits.append(sp_id)

	var score_delta := maxi(1, score_after - score_before + bonus_total)

	return {
		"ok": true,
		"placed_cell": cell,
		"placed_tile": tile_id,
		"next_board": next_board,
		"events": events,
		"bonus_total": bonus_total,
		"score_delta": score_delta,
		"max_combo": cascade_step,
		"new_evolutions": new_evolutions,
		"all_spirits": spirits_after,
		"spawned_spirits": spawned_spirits,
		"board_score": score_after
	}


static func compute_board_score(board: Dictionary, tiles_db: Dictionary) -> int:
	var total := 0
	for k in board.keys():
		var t_id := str(board[k])
		var info: Dictionary = tiles_db.get(t_id, {})
		total += int(info.get("score", 1))
	return total


static func _board_has_tag_or_tile(board: Dictionary, target_id: String, tiles_db: Dictionary) -> bool:
	for k in board.keys():
		var t_id := str(board[k])
		if _tile_matches_ingredient(t_id, target_id, tiles_db):
			return true
	return false


static func evaluate_spirits(board: Dictionary, spirits_list: Array, tiles_db: Dictionary) -> Array[String]:
	var active: Array[String] = []
	for raw_sp in spirits_list:
		var sp: Dictionary = raw_sp
		var req_all: Array = sp.get("required_all", [])
		var all_ok := true
		for req in req_all:
			if not _board_has_tag_or_tile(board, str(req), tiles_db):
				all_ok = false
				break
		if not all_ok:
			continue

		var req_any: Array = sp.get("required_any", [])
		if not req_any.is_empty():
			var any_ok := false
			for req in req_any:
				if _board_has_tag_or_tile(board, str(req), tiles_db):
					any_ok = true
					break
			if not any_ok:
				continue

		active.append(str(sp.get("id", "")))
	return active


static func evaluate_stars(bottle_cfg: Dictionary, score: int, evolutions_count: int, spirits_count: int) -> int:
	var stars_cfg: Dictionary = bottle_cfg.get("stars", {})
	var earned := 0
	for star_idx in [1, 2, 3]:
		var key := "star%d" % star_idx
		var req: Dictionary = stars_cfg.get(key, {})
		if req.is_empty():
			continue
		var ok := (
			score >= int(req.get("min_score", 0))
			and evolutions_count >= int(req.get("min_evolutions", 0))
			and spirits_count >= int(req.get("min_spirits", 0))
		)
		if ok:
			earned = star_idx
		else:
			break
	return earned
