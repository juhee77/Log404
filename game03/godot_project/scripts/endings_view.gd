class_name EndingsView
extends RefCounted


# ==============================================================================
# 1호차 추가 퍼즐: 황동 증기 압력 밸브 조율 -> 비밀 기억 조각 #5
# ==============================================================================
class ConstellationValvePuzzle extends VBoxContainer:
	var on_done: Callable
	var vals: Array[int] = [1, 2, 3, 2]
	var btns: Array[Button] = []

	func _ready() -> void:
		add_theme_constant_override("separation", 10)

		var note := PanelContainer.new()
		var ns := StyleBoxFlat.new()
		ns.bg_color = Color("#FDF6E3")
		ns.border_color = Color("#C2B59B")
		ns.set_border_width_all(2)
		ns.set_corner_radius_all(8)
		ns.set_content_margin_all(12)
		note.add_theme_stylebox_override("panel", ns)
		add_child(note)

		var n_lbl := Label.new()
		n_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		n_lbl.add_theme_font_size_override("font_size", 18)
		n_lbl.add_theme_color_override("font_color", Color("#3B2322"))
		n_lbl.text = "[ 기관실 증기 압력 조율 조건 (1~5 수치) ]\n• ①번 + ②번 = 7     • ②번 = ③번 + 1\n• ④번 = ①번 × 2     • 네 밸브의 총합 = 15"
		note.add_child(n_lbl)

		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 14)
		add_child(row)

		if GameState.has_flag("ch5_valves_solved"):
			vals = [2, 5, 4, 4]

		for i in range(4):
			var btn := Button.new()
			btn.custom_minimum_size = Vector2(118, 86)
			btn.add_theme_font_size_override("font_size", 20)
			btn.pressed.connect(_step_valve.bind(i))
			row.add_child(btn)
			btns.append(btn)

		var check_btn := Button.new()
		check_btn.text = "증기 압력 시험하기"
		check_btn.custom_minimum_size = Vector2(240, 44)
		check_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		check_btn.pressed.connect(_check_answer)
		add_child(check_btn)

		_refresh()

	func _step_valve(idx: int) -> void:
		if GameState.has_flag("ch5_valves_solved"):
			return
		SoundManager.play_click()
		var nxt: Array[int] = vals.duplicate()
		nxt[idx] = (nxt[idx] % 5) + 1
		vals = nxt
		_refresh()

	func _check_answer() -> void:
		if vals == [2, 5, 4, 4]:
			_complete()
		else:
			SoundManager.play_locked()
			var total := vals[0] + vals[1] + vals[2] + vals[3]
			GameState.say("티크", "현재 합계는 %d이야! ④번이 ①번의 두 배고 ①+②=7이 되려면 ①번은 몇일까?" % total)

	func _complete() -> void:
		GameState.set_flag("ch5_valves_solved", true)
		GameState.add_secret_relic("relic_5")
		GameState.add_clue("1호차 증기 밸브 [2-5-4-4]: [티크의 깨진 황금 깃털] 발견")
		_refresh()
		GameState.say("티크", "피유우—! 증기가 빠져나가면서 밸브 틈에 끼어 있던 내 옛 깃털, 비밀 조각 [티크의 깨진 황금 깃털]을 찾았어!")
		if on_done.is_valid():
			on_done.call()

	func debug_solve() -> void:
		vals = [2, 5, 4, 4]
		GameState.say("DEBUG (정답)", "증기 밸브 [2-5-4-4] 조율 완료 → 비밀 기억 조각 #5 획득!")
		_complete()

	func _refresh() -> void:
		var names := ["밸브 ①", "밸브 ②", "밸브 ③", "밸브 ④"]
		for i in range(4):
			btns[i].text = "☸ %s\n\n압력: %d" % [names[i], vals[i]]
			btns[i].modulate = Color("#BBF7D0") if GameState.has_flag("ch5_valves_solved") else Color("#FEF08A")


# ==============================================================================
# 최종 5개 비밀 조각 종합 추리 (트루 엔딩 D & 시크릿 엔딩 E 해금 조건)
# ==============================================================================
class FinalTruthDeductionView extends VBoxContainer:
	var on_done: Callable
	var picks: Array[int] = [0, 0, 0]
	var btns: Array[Button] = []

	const OPTS: Array[Array] = [
		["부엉이 차장", "어린 시절 단짝 '에리'", "화가 소녀 '루나'"],
		["별빛 만년필", "은찻잔 세트", "작은 황동 새 오르골"],
		["자정 00 : 00", "새벽 04 : 05", "정오 12 : 00"]
	]

	func _ready() -> void:
		add_theme_constant_override("separation", 12)
		var card := PanelContainer.new()
		var cs := StyleBoxFlat.new()
		cs.bg_color = Color("#FDF6E3")
		cs.border_color = Color("#D4AF37")
		cs.set_border_width_all(3)
		cs.set_corner_radius_all(10)
		cs.set_content_margin_all(16)
		card.add_theme_stylebox_override("panel", cs)
		add_child(card)

		var lbl := Label.new()
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 19)
		lbl.add_theme_color_override("font_color", Color("#291811"))
		lbl.text = "수집한 5개의 비밀 기억 조각을 연결해, 노아의 잊혀진 약속 문장을 완성하세요!\n\"12번째 겨울 생일, [ 1 ]가 건네준 [ 2 ]이 멈추더라도 [ 3 ]의 아침에 다시 만나자.\""
		card.add_child(lbl)

		var labels := ["1) 누가 건네주었는가", "2) 무엇을 약속의 증표로 삼았는가", "3) 다시 만나기로 한 아침 시각은"]
		for i in range(3):
			var row := HBoxContainer.new()
			row.alignment = BoxContainer.ALIGNMENT_CENTER
			row.add_theme_constant_override("separation", 12)
			add_child(row)

			var ql := Label.new()
			ql.custom_minimum_size = Vector2(280, 36)
			ql.add_theme_font_size_override("font_size", 18)
			ql.add_theme_color_override("font_color", Color("#FDE68A"))
			ql.text = labels[i]
			row.add_child(ql)

			var btn := Button.new()
			btn.custom_minimum_size = Vector2(260, 44)
			btn.pressed.connect(_cycle.bind(i))
			row.add_child(btn)
			btns.append(btn)

		var submit := Button.new()
		submit.text = "기억의 문장 완성하기 ✨"
		submit.custom_minimum_size = Vector2(260, 46)
		submit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		submit.pressed.connect(_check)
		add_child(submit)
		_refresh()

	func _cycle(idx: int) -> void:
		SoundManager.play_click()
		var nxt: Array[int] = picks.duplicate()
		nxt[idx] = (nxt[idx] + 1) % OPTS[idx].size()
		picks = nxt
		_refresh()

	func _check() -> void:
		if picks == [1, 2, 1]:
			_complete()
		else:
			SoundManager.play_locked()
			GameState.say("티크", "수첩에 있는 5개 비밀 기억 조각('에리의 마지막 엽서', '생일 초대장', '깃털')을 다시 확인해 보자!")

	func _complete() -> void:
		GameState.set_flag("ch5_truth_deduced", true)
		GameState.add_clue("최종 진실 해금: '에리'가 준 '황동 새 오르골', 약속의 '새벽 04:05'")
		GameState.say("티크", "그래, 전부 기억났어! 에리가 12살 생일에 나, 즉 황동 새 오르골을 주며 새벽 04:05에 다시 만나자고 했지!")
		if on_done.is_valid():
			on_done.call()

	func debug_solve() -> void:
		picks = [1, 2, 1]
		_complete()

	func _refresh() -> void:
		for i in range(3):
			btns[i].text = str(OPTS[i][picks[i]])


# ==============================================================================
# 업그레이드된 최종 피날레: 5종 멀티 엔딩 선택 & 에필로그 뷰 (A · B · C · D · E)
# ==============================================================================
class FiveEndingChoiceView extends VBoxContainer:
	var on_done: Callable
	var on_open_casebook: Callable
	var on_open_truth: Callable
	var title_lbl: Label
	var body_lbl: Label
	var status_lbl: Label
	var action_box: VBoxContainer

	func _ready() -> void:
		add_theme_constant_override("separation", 8)

		status_lbl = Label.new()
		status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		status_lbl.add_theme_font_size_override("font_size", 18)
		status_lbl.add_theme_color_override("font_color", Color("#FDE68A"))
		add_child(status_lbl)

		var card := PanelContainer.new()
		var cstyle := StyleBoxFlat.new()
		cstyle.bg_color = Color("#FDF6E3")
		cstyle.border_color = Color("#D4AF37")
		cstyle.set_border_width_all(3)
		cstyle.set_corner_radius_all(10)
		cstyle.set_content_margin_all(10)
		card.add_theme_stylebox_override("panel", cstyle)
		add_child(card)

		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 6)
		card.add_child(col)

		title_lbl = Label.new()
		title_lbl.add_theme_font_size_override("font_size", 21)
		title_lbl.add_theme_color_override("font_color", Color("#92400E"))
		col.add_child(title_lbl)

		body_lbl = Label.new()
		body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body_lbl.add_theme_font_size_override("font_size", 18)
		body_lbl.add_theme_color_override("font_color", Color("#291811"))
		col.add_child(body_lbl)

		action_box = VBoxContainer.new()
		action_box.add_theme_constant_override("separation", 8)
		add_child(action_box)

		_show_choice()

	func _clear_actions() -> void:
		for c in action_box.get_children():
			c.queue_free()

	func _show_choice() -> void:
		_clear_actions()
		var relic_cnt := GameState.secret_relics.size()
		var truth_ok := GameState.has_flag("ch5_truth_deduced")
		var emp := GameState.empathy_score
		var obl := GameState.oblivion_score
		status_lbl.text = "비밀 기억: %d/5  ·  공감: %d  ·  망각: %d  ·  수집 엔딩: %d/5" % [relic_cnt, emp, obl, GameState.endings_unlocked.size()]

		title_lbl.text = "🐦 태엽 참새 '티크'의 마지막 물음"
		body_lbl.text = "\"노아, 오르골이 다시 노래하기 시작했어. 모은 기억과 마음의 무게에 따라 404호의 종착역이 갈라질 거야. 어떤 내일을 선택할래?\""

		if relic_cnt >= 5 and not truth_ok:
			var t_btn := Button.new()
			t_btn.text = "✨ [5개 비밀 조각 완성!] 최종 진실 추리하기 ▶"
			t_btn.custom_minimum_size = Vector2(552, 40)
			t_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			t_btn.modulate = Color("#FEF08A")
			t_btn.pressed.connect(func():
				if on_open_truth.is_valid():
					on_open_truth.call()
			)
			action_box.add_child(t_btn)

		var grid := GridContainer.new()
		grid.columns = 2
		grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 8)
		action_box.add_child(grid)

		_add_grid_btn(grid, "🌙 [A] 영원한 04:04 안식", true, _show_ending_a)
		_add_grid_btn(grid, "🌅 [B] 새벽 04:05 아침으로", true, _show_ending_b)
		_add_grid_btn(
			grid,
			"🕯️ [C] 망각의 종착역" if obl >= 2 else "🔒 [C] 망각 2회 필요 (%d/2)" % obl,
			obl >= 2,
			_show_ending_c
		)
		_add_grid_btn(
			grid,
			"✨ [D] 트루: 너와 나눈 별빛" if truth_ok else "🔒 [D] 비밀 5개+진실 (%d/5)" % relic_cnt,
			truth_ok,
			_show_ending_d
		)

		_add_end_btn(
			"🚂 [시크릿 엔딩 E] 404호의 새로운 별빛 차장" if (truth_ok and emp >= 3) else "🔒 [시크릿 E] 진실 추리 + 공감 3회 필요 (%d/3)" % emp,
			truth_ok and emp >= 3,
			_show_ending_e
		)

	func _add_grid_btn(parent: GridContainer, label_txt: String, unlocked: bool, cb: Callable) -> void:
		var btn := Button.new()
		btn.text = label_txt
		btn.disabled = not unlocked
		btn.custom_minimum_size = Vector2(271, 46)
		btn.add_theme_font_size_override("font_size", 18)
		btn.pressed.connect(cb)
		parent.add_child(btn)

	func _add_end_btn(label_txt: String, unlocked: bool, cb: Callable) -> void:
		var btn := Button.new()
		btn.text = label_txt
		btn.disabled = not unlocked
		btn.custom_minimum_size = Vector2(552, 46)
		btn.add_theme_font_size_override("font_size", 18)
		btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		btn.pressed.connect(cb)
		action_box.add_child(btn)

	func _show_ending_a() -> void:
		GameState.set_flag("ch5_time_advanced", false)
		GameState.set_flag("ch5_ending_reached", true)
		GameState.unlock_ending("A")
		SoundManager.play_click()
		_clear_actions()
		title_lbl.text = "🌙 ENDING A — 영원한 04:04 (별빛 속의 안식)"
		body_lbl.text = "노아는 조용히 레버에서 손을 떼고 멈춰 선 시계를 바라보았다.\n식당칸의 따뜻한 홍차 향기와 온실의 별꽃, 그리고 곁의 티크와 함께 404번 객차의 밤하늘 여행은 영원히 계속된다.\n— Ending A (1/5) —"
		_add_replay_buttons()

	func _show_ending_b() -> void:
		GameState.set_flag("ch5_time_advanced", true)
		GameState.set_flag("ch5_ending_reached", true)
		GameState.unlock_ending("B")
		SoundManager.play_success()
		_clear_actions()
		title_lbl.text = "🌅 ENDING B — 새벽 04:05 (아침을 향해)"
		body_lbl.text = "기적이 울리며 시계 분침이 마침내 [04:05]로 넘어갔다!\n눈을 뜬 노아의 책상 위, 멈춰 있던 작은 황동 새 오르골이 맑은 햇살 아래 다시 천천히 돌기 시작했다.\n— Ending B (2/5) —"
		_add_replay_buttons()

	func _show_ending_c() -> void:
		GameState.set_flag("ch5_time_advanced", false)
		GameState.set_flag("ch5_ending_reached", true)
		GameState.unlock_ending("C")
		SoundManager.play_locked()
		_clear_actions()
		title_lbl.text = "🕯️ ENDING C — 망각의 종착역 (차가운 평온)"
		body_lbl.text = "무거운 기억을 모두 객차에 내려놓은 노아는 깃털처럼 가벼워진 채 종착역 플랫폼에 내렸다.\n비록 이름은 잊었지만, 더 이상 눈물 나지 않는 고요한 안개 속으로 발걸음을 옮겼다.\n— Ending C (3/5) —"
		_add_replay_buttons()

	func _show_ending_d() -> void:
		GameState.set_flag("ch5_time_advanced", true)
		GameState.set_flag("ch5_ending_reached", true)
		GameState.unlock_ending("D")
		SoundManager.play_success()
		_clear_actions()
		title_lbl.text = "✨ TRUE ENDING D — 새벽 04:05, 너와 나눈 별빛"
		body_lbl.text = "\"고마워, 에리. 이제 네가 남긴 아침을 살아갈 수 있을 것 같아.\"\n다섯 개의 비밀 조각이 황금빛 빛줄기가 되어 기관실을 감싸고, 노아는 환한 새벽녘 에리의 웃음소리와 함께 현실의 아침으로 걸어 나갔다!\n— True Ending D (4/5) · COMPLETE TRUTH! —"
		_add_replay_buttons()

	func _show_ending_e() -> void:
		GameState.set_flag("ch5_time_advanced", true)
		GameState.set_flag("ch5_ending_reached", true)
		GameState.unlock_ending("E")
		SoundManager.play_success()
		_clear_actions()
		title_lbl.text = "🚂 SECRET ENDING E — 404호의 새로운 별빛 차장"
		body_lbl.text = "진실과 깊은 공감을 모두 품은 노아는, 04:05의 아침을 여는 대신 열차와 승객들을 지키는 새로운 수호자가 되기로 결심했다.\n금빛 차장 모자를 건네받은 노아의 어깨 위로 티크가 반짝이며 날아앉는다. '다음 길 잃은 여행자를 구하러 가자!'\n— Secret Ending E (5/5) · MASTER DETECTIVE! —"
		_add_replay_buttons()

	func _add_replay_buttons() -> void:
		status_lbl.text = "해금한 엔딩: %d / 5  (%s)" % [GameState.endings_unlocked.size(), ", ".join(GameState.endings_unlocked)]
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 10)
		action_box.add_child(row)

		var other_btn := Button.new()
		other_btn.text = "다른 엔딩 보기"
		other_btn.custom_minimum_size = Vector2(150, 42)
		other_btn.pressed.connect(_show_choice)
		row.add_child(other_btn)

		var book_btn := Button.new()
		book_btn.text = "엔딩 수첩"
		book_btn.custom_minimum_size = Vector2(120, 42)
		book_btn.pressed.connect(func():
			if on_open_casebook.is_valid():
				on_open_casebook.call()
		)
		row.add_child(book_btn)

		var restart_btn := Button.new()
		restart_btn.text = "Ch.1부터 다시"
		restart_btn.custom_minimum_size = Vector2(150, 42)
		restart_btn.pressed.connect(func():
			if on_done.is_valid():
				on_done.call()
			GameState.start_chapter(1)
		)
		row.add_child(restart_btn)

	func debug_solve() -> void:
		for i in range(1, 6):
			GameState.add_secret_relic("relic_%d" % i)
		GameState.set_flag("ch5_truth_deduced", true)
		if GameState.empathy_score < 3:
			GameState.empathy_score = 3
		_show_ending_d()
