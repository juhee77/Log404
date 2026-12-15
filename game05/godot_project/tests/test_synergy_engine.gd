extends SceneTree

# ==============================================================================
# 단위 테스트: SynergyEngine · JSON 데이터 무결성 · 15종 유리병 해법 · 저장/불러오기
# 실행: godot --path game05/godot_project --headless -s res://tests/test_synergy_engine.gd
# ==============================================================================
const GameDataScript = preload("res://scripts/game_data.gd")
const SynergyScript = preload("res://scripts/synergy_engine.gd")
const GameStateScript = preload("res://scripts/game_state.gd")


var has_failed: bool = false


func _init() -> void:
	var db: Dictionary = GameDataScript.load_database()
	var tiles_db: Dictionary = db["tiles_by_id"]
	var evolutions: Array = db["evolutions"]
	var spirits: Array = db["spirits"]
	var bottles: Array = db["bottles"]

	_test_schema_counts(db)
	_test_immutability(tiles_db, evolutions, spirits)
	_test_all_12_evolutions(tiles_db, evolutions, spirits)
	_test_multi_step_cascade(tiles_db, evolutions, spirits)
	_test_relic_catalyst_non_consumed(tiles_db, evolutions, spirits)
	_test_all_12_spirits(tiles_db, spirits)
	_test_all_15_bottles_solutions(tiles_db, evolutions, spirits, bottles)
	_test_save_load_roundtrip()

	if has_failed:
		print("UNIT_TESTS_FAILED")
		quit(1)
	else:
		print("UNIT_TESTS_PASSED")
		quit(0)


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		has_failed = true
		push_error("TEST FAILED: " + msg)


func _test_schema_counts(db: Dictionary) -> void:
	_assert_true(db["base_tile_ids"].size() == 6, "Expected 6 base tiles")
	_assert_true(db["evolved_tile_ids"].size() == 12, "Expected 12 evolved tiles")
	_assert_true(db["relic_tile_ids"].size() == 3, "Expected 3 relic tiles")
	_assert_true(db["evolutions"].size() == 12, "Expected 12 evolution recipes")
	_assert_true(db["spirits"].size() == 12, "Expected 12 spirits")
	_assert_true(db["bottles"].size() == 15, "Expected 15 bottles")


func _test_immutability(tiles_db: Dictionary, evolutions: Array, spirits: Array) -> void:
	var valid := SynergyScript.build_valid_cells_set([[0, 0], [1, 0], [0, 1]])
	var board: Dictionary = {"1,0": "water", "0,1": "water"}
	var snap := board.duplicate()
	var res := SynergyScript.simulate_placement(
		board, valid, Vector2i(0, 0), "moss", tiles_db, evolutions, spirits
	)
	_assert_true(bool(res["ok"]), "Placement must succeed")
	_assert_true(board == snap, "Input board dictionary must never be mutated")
	_assert_true(str(res["next_board"].get("0,0", "")) == "dew_pond", "Should evolve into dew_pond")


func _test_all_12_evolutions(tiles_db: Dictionary, evolutions: Array, spirits: Array) -> void:
	var valid := SynergyScript.build_valid_cells_set([[0, 0], [1, 0], [0, 1], [-1, 0]])
	for raw_e in evolutions:
		var ev: Dictionary = raw_e
		var ing: Array = ev["ingredients"]
		var board: Dictionary = {}
		if ing.size() == 2:
			board["1,0"] = str(ing[1])
		elif ing.size() == 3:
			board["1,0"] = str(ing[1])
			board["0,1"] = str(ing[2])
		var res := SynergyScript.simulate_placement(
			board, valid, Vector2i(0, 0), str(ing[0]), tiles_db, evolutions, spirits
		)
		_assert_true(bool(res["ok"]), "Evolution test failed to place for " + str(ev["id"]))
		var new_evos: Array = res["new_evolutions"]
		_assert_true(new_evos.has(str(ev["id"])), "Recipe did not trigger: " + str(ev["id"]))


func _test_multi_step_cascade(tiles_db: Dictionary, evolutions: Array, spirits: Array) -> void:
	# moss + moss + moss -> wildflower_meadow (step 1), adjacent wood + moss -> fairy_cottage (step 2)
	var valid := SynergyScript.build_valid_cells_set([[0, 0], [1, 0], [0, 1], [-1, 0], [0, -1]])
	var board := {"1,0": "moss", "0,1": "moss", "-1,0": "wood", "0,-1": "moss"}
	var res := SynergyScript.simulate_placement(
		board, valid, Vector2i(0, 0), "moss", tiles_db, evolutions, spirits
	)
	_assert_true(int(res["max_combo"]) == 2, "Expected 2-step wildflower -> fairy_cottage cascade")
	_assert_true(str(res["next_board"].get("0,0", "")) == "fairy_cottage", "Expected fairy_cottage")

	# hollow_oak + glow_lantern_mushroom + (moss + water + water -> dew_pond) -> heart_tree!
	var valid3 := SynergyScript.build_valid_cells_set([[0, 0], [1, 0], [0, 1], [-1, 0], [0, -1]])
	var board3 := {
		"1,0": "water",
		"0,1": "water",
		"-1,0": "hollow_oak",
		"0,-1": "glow_lantern_mushroom"
	}
	var res3 := SynergyScript.simulate_placement(
		board3, valid3, Vector2i(0, 0), "moss", tiles_db, evolutions, spirits
	)
	_assert_true(int(res3["max_combo"]) == 2, "Expected 2-step dew_pond -> heart_tree cascade")
	_assert_true(str(res3["next_board"].get("0,0", "")) == "heart_tree", "Expected heart_tree")


func _test_relic_catalyst_non_consumed(tiles_db: Dictionary, evolutions: Array, spirits: Array) -> void:
	var valid := SynergyScript.build_valid_cells_set([[0, 0], [1, 0], [0, 1]])
	var board := {"0,0": "relic_clock", "1,0": "pebble"}
	# relic_clock acts as pebble; placing crystal at (0,1) should form starlight_cave at (0,1) while keeping relic_clock!
	var res := SynergyScript.simulate_placement(
		board, valid, Vector2i(0, 1), "crystal", tiles_db, evolutions, spirits
	)
	_assert_true(bool(res["ok"]), "Placement next to relic must succeed")
	var nb: Dictionary = res["next_board"]
	_assert_true(str(nb.get("0,0", "")) == "relic_clock", "Fixed relic must NEVER be consumed")
	_assert_true(str(nb.get("0,1", "")) == "starlight_cave", "Crystal should evolve into starlight_cave using relic catalyst")
	_assert_true(not nb.has("1,0"), "Non-fixed pebble should be consumed")
	_assert_true(not SynergyScript.can_place(nb, valid, Vector2i(0, 0)), "Cannot overwrite fixed relic cell")


func _test_all_12_spirits(tiles_db: Dictionary, spirits: Array) -> void:
	var checks := [
		["dew_snail", {"0,0": "dew_pond", "1,0": "moss"}],
		["firefly_trio", {"0,0": "glow_lantern_mushroom", "1,0": "wildflower_meadow"}],
		["acorn_squirrel", {"0,0": "fairy_cottage"}],
		["galaxy_paper_boat", {"0,0": "galaxy_mirror_lake"}],
		["starlight_owl", {"0,0": "starlight_cave", "1,0": "wood"}],
		["clockwork_ladybug", {"0,0": "fairy_cottage", "1,0": "relic_clock"}],
		["moss_frog", {"0,0": "dew_pond", "1,0": "mossy_arch"}],
		["spore_wisp", {"0,0": "mushroom_grove", "1,0": "glow_lantern_mushroom"}],
		["moon_moth", {"0,0": "moon_blossom", "1,0": "starlight_cave"}],
		["crystal_fox", {"0,0": "aurora_sanctuary"}],
		["forest_deer", {"0,0": "hollow_oak", "1,0": "wildflower_meadow"}],
		["chronicle_sparrow", {"0,0": "heart_tree"}]
	]
	for pair in checks:
		var sp_id: String = pair[0]
		var board: Dictionary = pair[1]
		var active := SynergyScript.evaluate_spirits(board, spirits, tiles_db)
		_assert_true(active.has(sp_id), "Spirit failed to spawn: " + sp_id)


func _test_all_15_bottles_solutions(tiles_db: Dictionary, evolutions: Array, spirits: Array, bottles: Array) -> void:
	for raw_b in bottles:
		var b: Dictionary = raw_b
		var b_id := str(b["id"])
		var valid := SynergyScript.build_valid_cells_set(b.get("cells", []))
		var board := SynergyScript.build_initial_board(b.get("fixed_tiles", {}))
		var deck: Array[String] = []
		for d in b.get("deck", []):
			deck.append(str(d))
		var hand: Array[String] = []
		while hand.size() < 3 and not deck.is_empty():
			hand.append(deck.pop_front())

		var total_score := SynergyScript.compute_board_score(board, tiles_db)
		var evo_count := 0
		var moves: Array = b.get("solution_moves", [])

		for m_idx in range(moves.size()):
			var mv: Dictionary = moves[m_idx]
			var tile_id := str(mv["tile"])
			var cell := Vector2i(int(mv["q"]), int(mv["r"]))
			var h_idx := hand.find(tile_id)
			_assert_true(h_idx != -1, "%s move %d tile '%s' not in hand %s" % [b_id, m_idx, tile_id, str(hand)])

			var res := SynergyScript.simulate_placement(board, valid, cell, tile_id, tiles_db, evolutions, spirits)
			_assert_true(bool(res["ok"]), "%s move %d (%s @ %s) invalid" % [b_id, m_idx, tile_id, str(cell)])
			if not bool(res["ok"]):
				break
			board = res["next_board"]
			total_score += int(res["score_delta"])
			evo_count += res["new_evolutions"].size()

			hand.remove_at(h_idx)
			while hand.size() < 3 and not deck.is_empty():
				hand.append(deck.pop_front())

		var sp_after := SynergyScript.evaluate_spirits(board, spirits, tiles_db)
		var stars := SynergyScript.evaluate_stars(b, total_score, evo_count, sp_after.size())
		print("[BOTTLE %s] score=%d evo=%d spirits=%d (%s) stars=%d" % [b_id, total_score, evo_count, sp_after.size(), str(sp_after), stars])
		_assert_true(stars == 3, "%s expected 3 stars, got %d (score=%d, evo=%d, spirits=%d)" % [b_id, stars, total_score, evo_count, sp_after.size()])


func _test_save_load_roundtrip() -> void:
	var gs: Node = GameStateScript.new()
	gs.save_path = "/tmp/test_terrarium404_save.json"
	if FileAccess.file_exists(gs.save_path):
		DirAccess.remove_absolute(gs.save_path)
	var sample_cfg := {"id": "bottle_01", "name": "작은 약병", "shape": "potion", "cells": [[0, 0]]}
	var sp: Array[String] = ["dew_snail"]
	gs.set_mood("sunset")
	gs.discover_evolution("dew_pond")
	gs.record_stage_clear(sample_cfg, 3, 12, {"0,0": "dew_pond"}, sp, "sunset")

	var gs2: Node = GameStateScript.new()
	gs2.save_path = gs.save_path
	_assert_true(gs2.load_progress(), "Save file must load")
	_assert_true(gs2.get_bottle_stars("bottle_01") == 3, "Stars should persist")
	_assert_true(gs2.discovered_spirits.has("dew_snail"), "Spirits should persist")
	_assert_true(gs2.discovered_evolutions.has("dew_pond"), "Evolutions should persist")
	_assert_true(gs2.current_mood == "sunset", "Mood should persist")
	_assert_true(gs2.shelf_terrariums.has("bottle_01"), "Shelf terrarium should persist")
	DirAccess.remove_absolute(gs.save_path)
	gs.free()
	gs2.free()
