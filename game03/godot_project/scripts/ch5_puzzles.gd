class_name Ch5Puzzles
extends RefCounted


# ==============================================================================
# 최종 퍼즐 1: 기억의 제단 — 4개 객차 기억 연대기 정렬
# ==============================================================================
class MemoryChroniclePuzzle extends VBoxContainer:
	var on_done: Callable
	const OPTIONS: Array[String] = [
		"기억 유물 선택",
		"🕰️ 멈춘 회중시계 (5호차)",
		"🕯️ 생일 케이크 촛불 (4호차)",
		"🖼️ 웃는 얼굴 초상화 (3호차)",
		"✉️ 부치지 못한 편지 (2호차)"
	]
	var picks: Array[int] = [0, 0, 0, 0]
	var btns: Array[Button] = []

	func _ready() -> void:
		add_theme_constant_override("separation", 12)

		var desc := Label.new()
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.add_theme_font_size_override("font_size", 19)
		desc.text = "5호차 침대칸에서 깨어난 순간부터 2호차 보관칸까지, 되찾은 기억 유물 4개를 여정 순서대로 배치하세요!"
		add_child(desc)

		var grid := GridContainer.new()
		grid.columns = 2
		grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		grid.add_theme_constant_override("h_separation", 16)
		grid.add_theme_constant_override("v_separation", 12)
		add_child(grid)

		var labels: Array[String] = ["첫 번째 기억 (Ch.1)", "두 번째 기억 (Ch.2)", "세 번째 기억 (Ch.3)", "네 번째 기억 (Ch.4)"]
		for i in range(4):
			var col := VBoxContainer.new()
			col.add_theme_constant_override("separation", 6)
			grid.add_child(col)

			var l := Label.new()
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.add_theme_color_override("font_color", Color("#FDE68A"))
			l.text = labels[i]
			col.add_child(l)

			var b := Button.new()
			b.custom_minimum_size = Vector2(220, 44)
			b.text = OPTIONS[0]
			b.pressed.connect(_cycle.bind(i))
			col.add_child(b)
			btns.append(b)

		var submit := Button.new()
		submit.text = "네 개의 기억 결합하기"
		submit.custom_minimum_size = Vector2(230, 46)
		submit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		submit.pressed.connect(_check)
		add_child(submit)

	func _cycle(idx: int) -> void:
		var nxt: Array[int] = picks.duplicate()
		nxt[idx] = (nxt[idx] + 1) % OPTIONS.size()
		picks = nxt
		btns[idx].text = OPTIONS[picks[idx]]

	func _check() -> void:
		if picks == [1, 2, 3, 4]:
			_complete()
		else:
			GameState.say("티크", "순서가 조금 엉켰어! 5호차(시계) → 4호차(촛불) → 3호차(초상화) → 2호차(편지) 순서야!")

	func _complete() -> void:
		GameState.set_flag("ch5_relics_aligned", true)
		GameState.add_item("musicbox_winding_key")
		GameState.say("티크", "네 개의 기억 수정이 눈부시게 빛나며 [황금 오르골 태엽 키]가 탄생했어! 이제 가운데 오르골 제어판에 꽂아보자!")
		if on_done.is_valid():
			on_done.call()

	func debug_solve() -> void:
		GameState.say("DEBUG (정답)", "기억 연대기 정답: 1)회중시계 → 2)생일촛불 → 3)초상화 → 4)편지 → 즉시 클리어!")
		_complete()


# ==============================================================================
# 최종 퍼즐 2: 거대한 별빛 오르골 제어판 — 4연동 황동 톱니바퀴 동기화
# ==============================================================================
class MusicBoxGearPuzzle extends VBoxContainer:
	var on_done: Callable
	# 초기 상태 [3, 2, 1, 2] -> 4수 해법(1번 -> 2번 -> 3번 -> 3번)으로 [0, 0, 0, 0] 완성!
	var states: Array[int] = [3, 2, 1, 2]
	var btns: Array[Button] = []

	const ARROWS: Array[String] = ["★ 정렬!", "▶ 3시", "▼ 6시", "◀ 9시"]
	const NAMES: Array[String] = ["시간 기어", "기억 기어", "마음 기어", "약속 기어"]

	func _ready() -> void:
		add_theme_constant_override("separation", 14)

		var desc := Label.new()
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.add_theme_font_size_override("font_size", 19)
		desc.text = "톱니바퀴를 누르면 해당 기어와 바로 오른쪽 기어가 함께 90° 회전합니다.\n4개의 황동 톱니바퀴를 모두 [ ★ 정렬! ] 상태로 맞추세요!"
		add_child(desc)

		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 14)
		add_child(row)

		for i in range(4):
			var btn := Button.new()
			btn.custom_minimum_size = Vector2(124, 118)
			btn.add_theme_font_size_override("font_size", 19)
			btn.pressed.connect(_turn_gear.bind(i))
			row.add_child(btn)
			btns.append(btn)

		var reset_btn := Button.new()
		reset_btn.text = "기어 초기화"
		reset_btn.custom_minimum_size = Vector2(200, 44)
		reset_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		reset_btn.pressed.connect(func():
			SoundManager.play_click()
			states = [3, 2, 1, 2]
			_refresh()
		)
		add_child(reset_btn)

		_refresh()

	func _turn_gear(idx: int) -> void:
		SoundManager.play_click()
		var nxt: Array[int] = states.duplicate()
		nxt[idx] = (nxt[idx] + 1) % 4
		nxt[(idx + 1) % 4] = (nxt[(idx + 1) % 4] + 1) % 4
		states = nxt
		_refresh()

		if states == [0, 0, 0, 0]:
			_complete()

	func _complete() -> void:
		GameState.remove_item("musicbox_winding_key")
		GameState.set_flag("ch5_gears_synced", true)
		GameState.say("나레이션", "웅— 띠리링♪ 거대한 별빛 오르골이 맑은 선율을 울리며 회전하기 시작했다! 오른쪽 [황금 브레이크 레버]의 잠금이 해제되었다.")
		if on_done.is_valid():
			on_done.call()

	func debug_solve() -> void:
		states = [0, 0, 0, 0]
		_refresh()
		GameState.say("DEBUG (정답)", "4연동 기어 최단 해법: [시간 기어] → [기억 기어] → [마음 기어] × 2 클릭! 즉시 클리어!")
		_complete()

	func _refresh() -> void:
		for i in range(4):
			var s := states[i]
			btns[i].text = "⚙️ %s\n\n%s" % [NAMES[i], ARROWS[s]]
			btns[i].modulate = Color("#BBF7D0") if s == 0 else Color("#FEF08A")


# ==============================================================================
# 최종 클라이맥스: 티크의 마지막 고백 & 멀티 엔딩 2종 (04:04 vs 04:05 트루 엔딩)
# ==============================================================================
class FinalChoiceEndingView extends VBoxContainer:
	var on_done: Callable
	var title_lbl: Label
	var body_lbl: Label
	var action_box: VBoxContainer

	func _ready() -> void:
		add_theme_constant_override("separation", 8)

		var card := PanelContainer.new()
		var cstyle := StyleBoxFlat.new()
		cstyle.bg_color = Color("#FDF6E3")
		cstyle.border_color = Color("#D4AF37")
		cstyle.set_border_width_all(3)
		cstyle.set_corner_radius_all(10)
		cstyle.set_content_margin_all(14)
		card.add_theme_stylebox_override("panel", cstyle)
		add_child(card)

		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 10)
		card.add_child(col)

		title_lbl = Label.new()
		title_lbl.add_theme_font_size_override("font_size", 24)
		title_lbl.add_theme_color_override("font_color", Color("#92400E"))
		col.add_child(title_lbl)

		body_lbl = Label.new()
		body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body_lbl.add_theme_font_size_override("font_size", 19)
		body_lbl.add_theme_color_override("font_color", Color("#291811"))
		col.add_child(body_lbl)

		action_box = VBoxContainer.new()
		action_box.add_theme_constant_override("separation", 10)
		add_child(action_box)

		_show_choice()

	func _clear_actions() -> void:
		for c in action_box.get_children():
			c.queue_free()

	func _show_choice() -> void:
		_clear_actions()
		title_lbl.text = "🐦 황동 태엽 참새 '티크'의 마지막 물음"
		body_lbl.text = "\"노아, 드디어 멈춰 있던 오르골이 다시 노래하기 시작했어. 이제 네가 선택할 차례야.\n이대로 시계를 새벽 4시 04분에 멈춰두고 슬픔 없는 별빛 열차에 영원히 남을지...\n아니면 브레이크를 당겨 소중한 기억을 품은 채 새벽 4시 05분의 아침으로 깨어날지.\""

		var btn_a := Button.new()
		btn_a.text = "🌙 [엔딩 A] 시계를 04:04에 멈추고 별빛 열차의 여행자로 남기"
		btn_a.custom_minimum_size = Vector2(460, 44)
		btn_a.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		btn_a.pressed.connect(_show_ending_a)
		action_box.add_child(btn_a)

		var btn_b := Button.new()
		btn_b.text = "🌅 [트루 엔딩 B] 태엽을 끝까지 감아 새벽 04:05의 아침으로 깨어나기"
		btn_b.custom_minimum_size = Vector2(460, 46)
		btn_b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		btn_b.pressed.connect(_show_ending_b)
		action_box.add_child(btn_b)

	func _show_ending_a() -> void:
		GameState.set_flag("ch5_time_advanced", false)
		GameState.set_flag("ch5_ending_reached", true)
		GameState.unlock_ending("A")
		SoundManager.play_click()
		_clear_actions()
		title_lbl.text = "🌙 ENDING A — 영원한 04:04 (별빛 속의 안식)"
		body_lbl.text = "노아는 조용히 레버에서 손을 떼고, 멈춰 선 시계를 바라보았다.\n\n창밖에는 끝없는 별바다가 흐르고, 식당칸의 따뜻한 홍차 향기와\n온실의 별꽃, 그리고 곁에서 지저귀는 티크가 언제까지고 함께한다.\n\n슬픔도 이별도 없는 밤하늘 속에서, 404번 객차의 여행은 영원히 계속된다.\n\n— 《별빛 야간열차 404호》 Ending A (1/2) —"
		_add_replay_buttons()

	func _show_ending_b() -> void:
		GameState.set_flag("ch5_time_advanced", true)
		GameState.set_flag("ch5_ending_reached", true)
		GameState.unlock_ending("B")
		SoundManager.play_success()
		_clear_actions()
		title_lbl.text = "🌅 TRUE ENDING B — 새벽 04:05 (아침을 향해)"
		body_lbl.text = "뿌우우—! 힘차게 기적이 울리며 대형 시계의 분침이 마침내 [ 04:05 ]로 넘어갔다.\n\n마들렌, 루나, 부엉이 차장, 그리고 티크가 찬란한 아침 햇살 속으로 미소 지으며 인사한다.\n\"기억해 줘서 고마워, 노아. 이제 현실에서도 우린 늘 네 마음속에 있을게!\"\n\n눈을 뜬 노아의 책상 위, 멈춰 있던 작은 황동 새 오르골이 맑은 소리를 내며 다시 돌기 시작했다.\n\n— 《별빛 야간열차 404호》 True Ending (2/2) · THANK YOU FOR PLAYING! —"
		_add_replay_buttons()

	func _add_replay_buttons() -> void:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 12)
		action_box.add_child(row)

		var other_btn := Button.new()
		other_btn.text = "다른 엔딩 보기"
		other_btn.custom_minimum_size = Vector2(150, 42)
		other_btn.pressed.connect(_show_choice)
		row.add_child(other_btn)

		var restart_btn := Button.new()
		restart_btn.text = "Ch.1부터 처음부터 다시"
		restart_btn.custom_minimum_size = Vector2(190, 42)
		restart_btn.pressed.connect(func():
			if on_done.is_valid():
				on_done.call()
			GameState.start_chapter(1)
		)
		row.add_child(restart_btn)

	func debug_solve() -> void:
		_show_ending_b()

