class_name ExpansionPuzzles
extends RefCounted


# ==============================================================================
# 4호차 추가 퍼즐: 은기 수납장 — 5개 은찻잔 양팔 저울 추리 & 비밀 기억 조각 #2
# ==============================================================================
class SilverwareScalePuzzle extends VBoxContainer:
	var on_done: Callable
	# 0: 테이블, 1: 왼쪽 접시, 2: 오른쪽 접시  (정답: 4번 잔 index=3 이 가벼운 가짜 바닥!)
	var cup_pos: Array[int] = [0, 0, 0, 0, 0]
	var weigh_left: int = 2
	var cup_btns: Array[Button] = []
	var result_lbl: Label
	var weigh_btn: Button

	func _ready() -> void:
		add_theme_constant_override("separation", 10)

		var desc := Label.new()
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.add_theme_font_size_override("font_size", 18)
		desc.text = "5개의 은찻잔 중 딱 1개만 비밀 공간 때문에 더 가볍습니다! 저울을 최대 2번만 사용해 진짜 가벼운 잔을 찾아내세요."
		add_child(desc)

		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 10)
		add_child(row)

		for i in range(5):
			var btn := Button.new()
			btn.custom_minimum_size = Vector2(108, 66)
			btn.add_theme_font_size_override("font_size", 18)
			btn.pressed.connect(_cycle_cup.bind(i))
			row.add_child(btn)
			cup_btns.append(btn)

		var act_row := HBoxContainer.new()
		act_row.alignment = BoxContainer.ALIGNMENT_CENTER
		act_row.add_theme_constant_override("separation", 12)
		add_child(act_row)

		weigh_btn = Button.new()
		weigh_btn.custom_minimum_size = Vector2(240, 42)
		weigh_btn.pressed.connect(_weigh_now)
		act_row.add_child(weigh_btn)

		var rst_btn := Button.new()
		rst_btn.text = "저울 초기화"
		rst_btn.custom_minimum_size = Vector2(140, 42)
		rst_btn.pressed.connect(func():
			SoundManager.play_click()
			cup_pos = [0, 0, 0, 0, 0]
			weigh_left = 2
			result_lbl.text = "각 찻잔을 눌러 [왼쪽/오른쪽 접시]에 올려 무게를 재보세요."
			_refresh()
		)
		act_row.add_child(rst_btn)

		result_lbl = Label.new()
		result_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		result_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		result_lbl.add_theme_font_size_override("font_size", 19)
		result_lbl.add_theme_color_override("font_color", Color("#FDE68A"))
		result_lbl.text = "각 찻잔을 눌러 [왼쪽/오른쪽 접시]에 올려 무게를 재보세요."
		add_child(result_lbl)

		var pick_lbl := Label.new()
		pick_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pick_lbl.add_theme_font_size_override("font_size", 18)
		pick_lbl.add_theme_color_override("font_color", Color("#CBD5E1"))
		pick_lbl.text = "▼ 가장 가벼운 비밀 찻잔 지목하기 ▼"
		add_child(pick_lbl)

		var pick_row := HBoxContainer.new()
		pick_row.alignment = BoxContainer.ALIGNMENT_CENTER
		pick_row.add_theme_constant_override("separation", 10)
		add_child(pick_row)

		for i in range(5):
			var pbtn := Button.new()
			pbtn.text = "#%d 지목" % (i + 1)
			pbtn.custom_minimum_size = Vector2(104, 42)
			pbtn.pressed.connect(_guess_cup.bind(i))
			pick_row.add_child(pbtn)

		_refresh()

	func _cycle_cup(idx: int) -> void:
		SoundManager.play_click()
		var nxt: Array[int] = cup_pos.duplicate()
		nxt[idx] = (nxt[idx] + 1) % 3
		cup_pos = nxt
		_refresh()

	func _weigh_now() -> void:
		if weigh_left <= 0:
			SoundManager.play_locked()
			result_lbl.text = "저울 측정 횟수(2회)를 모두 썼습니다! 초기화하거나 범인을 지목하세요."
			return
		var lw := 0
		var rw := 0
		var lnames: Array[String] = []
		var rnames: Array[String] = []
		for i in range(5):
			var w := 7 if i == 3 else 10
			if cup_pos[i] == 1:
				lw += w
				lnames.append("#%d" % (i + 1))
			elif cup_pos[i] == 2:
				rw += w
				rnames.append("#%d" % (i + 1))
		if lnames.is_empty() and rnames.is_empty():
			SoundManager.play_locked()
			result_lbl.text = "저울 접시에 찻잔을 하나 이상 올려주세요!"
			return
		SoundManager.play_click()
		weigh_left -= 1
		var verdict := "⚖ 양쪽 무게가 같습니다!"
		if lw < rw:
			verdict = "⬆ 왼쪽[%s]이 올라감! (왼쪽에 가벼운 잔 있음)" % ",".join(lnames)
		elif rw < lw:
			verdict = "⬆ 오른쪽[%s]이 올라감! (오른쪽에 가벼운 잔 있음)" % ",".join(rnames)
		else:
			verdict = "⚖ [%s] = [%s] 평형! (가벼운 잔은 올려놓지 않은 쪽에!)" % [",".join(lnames), ",".join(rnames)]
		result_lbl.text = verdict
		_refresh()

	func _guess_cup(idx: int) -> void:
		if idx == 3:
			_complete()
		else:
			SoundManager.play_locked()
			GameState.say("티크", "#%d번 은찻잔은 묵직하고 평범해! 2:2씩 비교해서 어느 쪽이 위로 떠오르는지 보자!" % (idx + 1))

	func _complete() -> void:
		GameState.set_flag("ch2_scale_solved", true)
		GameState.add_secret_relic("relic_2")
		GameState.add_clue("4호차 은기 수납장: 4번 은찻잔 아래에서 [금이 간 생일 초대장] 발견")
		GameState.say("티크", "맞았어! 4번 은찻잔 밑창을 열자 비밀 기억 조각 [금이 간 생일 초대장]이 나왔어!")
		if on_done.is_valid():
			on_done.call()

	func debug_solve() -> void:
		GameState.say("DEBUG (정답)", "양팔 저울 정답: #1,#2 vs #4,#5 측정 후 #4가 가벼운 가짜 바닥! → 비밀 조각 #2 획득!")
		_complete()

	func _refresh() -> void:
		var tags := ["대기 중", "◀ 왼쪽 접시", "▶ 오른쪽 접시"]
		for i in range(5):
			cup_btns[i].text = "☕ 잔 #%d\n%s" % [i + 1, tags[cup_pos[i]]]
			cup_btns[i].modulate = Color("#FDE68A") if cup_pos[i] == 1 else (Color("#93C5FD") if cup_pos[i] == 2 else Color.WHITE)
		weigh_btn.text = "⚖ 무게 측정 (남은 횟수: %d)" % weigh_left


# ==============================================================================
# 4호차 추리 검증: 촛불 점등 후 식당칸 추리 & 두 번째 마음의 선택
# ==============================================================================
class Ch2DeductionView extends VBoxContainer:
	var on_done: Callable
	var step: int = 0
	var q_lbl: Label
	var opt_box: VBoxContainer

	func _ready() -> void:
		add_theme_constant_override("separation", 12)
		var card := PanelContainer.new()
		var cs := StyleBoxFlat.new()
		cs.bg_color = Color("#FDF6E3")
		cs.border_color = Color("#D4AF37")
		cs.set_border_width_all(3)
		cs.set_corner_radius_all(10)
		cs.set_content_margin_all(18)
		card.add_theme_stylebox_override("panel", cs)
		add_child(card)

		q_lbl = Label.new()
		q_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		q_lbl.add_theme_font_size_override("font_size", 20)
		q_lbl.add_theme_color_override("font_color", Color("#291811"))
		card.add_child(q_lbl)

		opt_box = VBoxContainer.new()
		opt_box.add_theme_constant_override("separation", 10)
		add_child(opt_box)
		_show_step()

	func _show_step() -> void:
		for c in opt_box.get_children():
			c.queue_free()
		if step == 0:
			q_lbl.text = "[ 4호차 진실 확인 1 / 2 ]\n주문서 추리에 따르면 시계 옆(테이블 C) 자리에 짝지어진 차와 디저트는 무엇이었나요?"
			_add_opt("카모마일 + 타르트", true)
			_add_opt("얼그레이 + 스콘", false)
			_add_opt("로즈 티 + 마카롱", false)
		else:
			q_lbl.text = "[ 4호차 마지막 질문 — 마음의 선택 ]\n다섯 개의 생일 촛불 너머로 떠오른 따뜻한 기억을 보며, 마들렌 앞에서 노아는 어떻게 답할까요?"
			_add_choice_btn("💛 그리운 생일 노래와 웃음소리를 마음에 새기자 (공감 +1)", "empathy")
			_add_choice_btn("🫧 지난날에 매이지 않도록 촛불 기억은 이 칸에 남겨두자 (망각 +1)", "oblivion")

	func _add_opt(txt: String, ok: bool) -> void:
		var btn := Button.new()
		btn.text = txt
		btn.custom_minimum_size = Vector2(440, 46)
		btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		btn.pressed.connect(func():
			if ok:
				SoundManager.play_item()
				step += 1
				_show_step()
			else:
				SoundManager.play_locked()
				GameState.say("티크", "어라? 주문서에서 시계 옆(C) 자리엔 로즈도, 얼그레이도, 창가용 마카롱도 아니었잖아!")
		)
		opt_box.add_child(btn)

	func _add_choice_btn(txt: String, kind: String) -> void:
		var btn := Button.new()
		btn.text = txt
		btn.custom_minimum_size = Vector2(510, 48)
		btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		btn.pressed.connect(func():
			GameState.record_choice(kind)
			_finish()
		)
		opt_box.add_child(btn)

	func _finish() -> void:
		GameState.add_clue("4호차 마들렌의 기억: 소중한 사람과 함께했던 12번째 생일 촛불")
		GameState.set_flag("ch2_deduction_done", true)
		GameState.set_flag("ch2_door_unlocked", true)
		GameState.say("마들렌", "\"잊었던 생일 노래가 다시 들리는 것 같아요. 자, 4호차 문이 열렸으니 온실·화실칸으로 가보세요!\"")
		if on_done.is_valid():
			on_done.call()

	func debug_solve() -> void:
		GameState.record_choice("empathy")
		_finish()


# ==============================================================================
# 3호차 추가 퍼즐: 온실 화단 — 3×3 별꽃 라틴 방진 (행/열 중복 금지) & 비밀 조각 #3
# ==============================================================================
class StarFlowerLogicPuzzle extends VBoxContainer:
	var on_done: Callable
	const SYMS := ["🌙 달꽃", "☀ 해봉", "💧 이슬"]
	const FIXED: Dictionary = {0: 0, 4: 1, 8: 2}
	# 해법: [0, 2, 1, 2, 1, 0, 1, 0, 2]
	var board: Array[int] = [0, 0, 0, 0, 1, 0, 0, 0, 2]
	var btns: Array[Button] = []
	var status_lbl: Label

	func _ready() -> void:
		add_theme_constant_override("separation", 10)

		var desc := Label.new()
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.add_theme_font_size_override("font_size", 18)
		desc.text = "모든 가로줄과 세로줄에 [🌙 달꽃 · ☀ 해봉 · 💧 이슬]이 1개씩만 놓이도록 빈 화분 6곳을 눌러 심으세요!"
		add_child(desc)

		var grid := GridContainer.new()
		grid.columns = 3
		grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		add_child(grid)

		if GameState.has_flag("ch3_flowers_solved"):
			board = [0, 2, 1, 2, 1, 0, 1, 0, 2]

		for i in range(9):
			var btn := Button.new()
			btn.custom_minimum_size = Vector2(126, 62)
			btn.add_theme_font_size_override("font_size", 19)
			btn.disabled = FIXED.has(i)
			btn.pressed.connect(_cycle_cell.bind(i))
			grid.add_child(btn)
			btns.append(btn)

		status_lbl = Label.new()
		status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		status_lbl.add_theme_font_size_override("font_size", 19)
		status_lbl.add_theme_color_override("font_color", Color("#FDE68A"))
		add_child(status_lbl)

		_refresh()

	func _cycle_cell(idx: int) -> void:
		if FIXED.has(idx) or GameState.has_flag("ch3_flowers_solved"):
			return
		SoundManager.play_click()
		var nxt: Array[int] = board.duplicate()
		nxt[idx] = (nxt[idx] + 1) % 3
		board = nxt
		_refresh()
		if _is_valid_latin():
			_complete()

	func _is_valid_latin() -> bool:
		for r in range(3):
			var seen_r: Dictionary = {}
			var seen_c: Dictionary = {}
			for c in range(3):
				seen_r[board[r * 3 + c]] = true
				seen_c[board[c * 3 + r]] = true
			if seen_r.size() < 3 or seen_c.size() < 3:
				return false
		return true

	func _complete() -> void:
		GameState.set_flag("ch3_flowers_solved", true)
		GameState.add_secret_relic("relic_3")
		GameState.add_clue("3호차 온실 화단: 별꽃 배열 완성 → [마른 은방울꽃 책갈피] 발견")
		_refresh()
		GameState.say("티크", "와! 모든 꽃들이 조화롭게 피어나면서 흙 사이에서 [마른 은방울꽃 책갈피]가 올라왔어!")
		if on_done.is_valid():
			on_done.call()

	func debug_solve() -> void:
		board = [0, 2, 1, 2, 1, 0, 1, 0, 2]
		_complete()

	func _refresh() -> void:
		for i in range(9):
			var tag := " (고정)" if FIXED.has(i) else ""
			btns[i].text = SYMS[board[i]] + tag
			btns[i].modulate = Color("#FDE68A") if FIXED.has(i) else Color.WHITE
		if GameState.has_flag("ch3_flowers_solved"):
			status_lbl.add_theme_color_override("font_color", Color("#4ADE80"))
			status_lbl.text = "✦ 별꽃 배열 완성! 비밀 조각 [마른 은방울꽃 책갈피] 획득!"
		else:
			status_lbl.text = "고정된 3송이를 기준으로 각 줄에 3가지 꽃이 모두 들어가게 맞춰주세요."


# ==============================================================================
# 3호차 추리 검증: 초상화 완성 후 화실 추리 & 세 번째 마음의 선택
# ==============================================================================
class Ch3DeductionView extends VBoxContainer:
	var on_done: Callable
	var step: int = 0
	var q_lbl: Label
	var opt_box: VBoxContainer

	func _ready() -> void:
		add_theme_constant_override("separation", 12)
		var card := PanelContainer.new()
		var cs := StyleBoxFlat.new()
		cs.bg_color = Color("#FDF6E3")
		cs.border_color = Color("#D4AF37")
		cs.set_border_width_all(3)
		cs.set_corner_radius_all(10)
		cs.set_content_margin_all(18)
		card.add_theme_stylebox_override("panel", cs)
		add_child(card)

		q_lbl = Label.new()
		q_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		q_lbl.add_theme_font_size_override("font_size", 20)
		q_lbl.add_theme_color_override("font_color", Color("#291811"))
		card.add_child(q_lbl)

		opt_box = VBoxContainer.new()
		opt_box.add_theme_constant_override("separation", 10)
		add_child(opt_box)
		_show_step()

	func _show_step() -> void:
		for c in opt_box.get_children():
			c.queue_free()
		if step == 0:
			q_lbl.text = "[ 3호차 진실 확인 1 / 2 ]\n별빛 반사 거울 너머에 숨겨져 있던 '기억의 붓'이 그려낸 아이의 정체는?"
			_add_opt("어린 시절의 나 자신 (노아)", true)
			_add_opt("차장님의 어린 시절", false)
			_add_opt("식당칸의 곰 인형", false)
		else:
			q_lbl.text = "[ 3호차 마지막 질문 — 마음의 선택 ]\n그림 속 웃고 있던 기억의 조각 루나 앞에서, 노아는 어떤 마음을 품나요?"
			_add_choice_btn("💛 비가 그치면 다시 함께 그리자던 약속까지 기억해 내자 (공감 +1)", "empathy")
			_add_choice_btn("🫧 화폭 속 예쁜 추억으로만 남겨두고 잊어버리자 (망각 +1)", "oblivion")

	func _add_opt(txt: String, ok: bool) -> void:
		var btn := Button.new()
		btn.text = txt
		btn.custom_minimum_size = Vector2(440, 46)
		btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		btn.pressed.connect(func():
			if ok:
				SoundManager.play_item()
				step += 1
				_show_step()
			else:
				SoundManager.play_locked()
				GameState.say("티크", "루나가 방금 '그림 속 웃는 아이는 바로 당신'이라고 말했잖아!")
		)
		opt_box.add_child(btn)

	func _add_choice_btn(txt: String, kind: String) -> void:
		var btn := Button.new()
		btn.text = txt
		btn.custom_minimum_size = Vector2(520, 48)
		btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		btn.pressed.connect(func():
			GameState.record_choice(kind)
			_finish()
		)
		opt_box.add_child(btn)

	func _finish() -> void:
		GameState.add_clue("3호차 루나의 기억: 어린 시절 함께 그림을 그리며 웃던 온실")
		GameState.set_flag("ch3_deduction_done", true)
		GameState.set_flag("ch3_door_unlocked", true)
		GameState.say("루나", "\"고마워요, 노아. 3호차 문이 열렸으니 다음은 기억이 보관된 2호차예요.\"")
		if on_done.is_valid():
			on_done.call()

	func debug_solve() -> void:
		GameState.record_choice("empathy")
		_finish()
