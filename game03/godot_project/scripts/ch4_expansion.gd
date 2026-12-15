class_name Ch4Expansion
extends RefCounted


# ==============================================================================
# 2호차 추가 퍼즐: 황동 소인 금고 — 4자리 연대기 암호 [1-2-0-4] & 비밀 조각 #4
# ==============================================================================
class ArchiveSafePuzzle extends VBoxContainer:
	var on_done: Callable
	var dials: Array[int] = [0, 0, 0, 0]
	var dial_lbls: Array[Label] = []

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
		n_lbl.text = "[ 소인 보관함 암호 메모 ]\n• 1~2번째 자리: 노아와 에리가 함께 맞이한 12번째 생일의 겨울 달 (한 해의 마지막 달)\n• 3~4번째 자리: 5호차 거울 속 보름달 '0'과, 시계가 멈춰 있던 분침의 수 '4'"
		note.add_child(n_lbl)

		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 16)
		add_child(row)

		for idx in range(4):
			var col := VBoxContainer.new()
			col.alignment = BoxContainer.ALIGNMENT_CENTER
			col.add_theme_constant_override("separation", 6)
			row.add_child(col)

			var up := Button.new()
			up.text = "▲"
			up.custom_minimum_size = Vector2(72, 38)
			up.pressed.connect(_step_dial.bind(idx, 1))
			col.add_child(up)

			var frame := PanelContainer.new()
			var fs := StyleBoxFlat.new()
			fs.bg_color = Color("#18120E")
			fs.border_color = Color("#D4AF37")
			fs.set_border_width_all(2)
			fs.set_corner_radius_all(6)
			fs.set_content_margin_all(4)
			frame.add_theme_stylebox_override("panel", fs)
			col.add_child(frame)

			var lbl := Label.new()
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lbl.custom_minimum_size = Vector2(54, 44)
			lbl.add_theme_font_size_override("font_size", 32)
			lbl.add_theme_color_override("font_color", Color("#FDE68A"))
			lbl.text = "0"
			frame.add_child(lbl)
			dial_lbls.append(lbl)

			var dn := Button.new()
			dn.text = "▼"
			dn.custom_minimum_size = Vector2(72, 38)
			dn.pressed.connect(_step_dial.bind(idx, -1))
			col.add_child(dn)

		var unlock_btn := Button.new()
		unlock_btn.text = "황동 금고 열어보기"
		unlock_btn.custom_minimum_size = Vector2(240, 44)
		unlock_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		unlock_btn.pressed.connect(_try_unlock)
		add_child(unlock_btn)

	func _step_dial(idx: int, delta: int) -> void:
		SoundManager.play_click()
		var nxt: Array[int] = dials.duplicate()
		nxt[idx] = (nxt[idx] + delta + 10) % 10
		dials = nxt
		dial_lbls[idx].text = str(dials[idx])

	func _try_unlock() -> void:
		if dials == [1, 2, 0, 4]:
			_complete()
		else:
			SoundManager.play_locked()
			GameState.say("티크", "금고가 열리지 않아! 메모의 '마지막 겨울달(12월)'과 '04'를 순서대로 맞춰보자!")

	func _complete() -> void:
		GameState.set_flag("ch4_safe_solved", true)
		GameState.add_secret_relic("relic_4")
		GameState.add_clue("2호차 황동 금고 [1204]: [에리의 마지막 엽서] 발견")
		GameState.say("티크", "철컥! 소인 금고 [1204]가 열리면서 비밀 기억 조각 [에리의 마지막 엽서]가 나왔어!")
		if on_done.is_valid():
			on_done.call()

	func debug_solve() -> void:
		dials = [1, 2, 0, 4]
		for i in range(4):
			dial_lbls[i].text = str(dials[i])
		GameState.say("DEBUG (정답)", "소인 금고 암호: [ 1 - 2 - 0 - 4 ] 해제 → 비밀 조각 #4 획득!")
		_complete()


# ==============================================================================
# 2호차 진실 대질 심문: 부엉이 차장 3문 3답 추리 & 네 번째 마음의 선택
# ==============================================================================
class ConductorInterrogationView extends VBoxContainer:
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
			q_lbl.text = "[ 부엉이 차장의 최종 심문 1 / 4 ]\n이 '별빛 야간열차 녹턴 호'가 망각의 역을 향해 실어 나르고 있는 것은 무엇인가요?"
			_add_opt("사람들이 잊고 싶어 버린 기억들", true)
			_add_opt("고장 난 벽시계와 우편물", false)
			_add_opt("새벽의 별빛과 구름", false)
		elif step == 1:
			q_lbl.text = "[ 부엉이 차장의 최종 심문 2 / 4 ]\n당신의 곁을 지켜준 황동 태엽 참새 '티크'의 진짜 정체는 무엇이었나요?"
			_add_opt("2호차 전신기 속 부품", false)
			_add_opt("어릴 적 선물 받은 오르골 속 황동 새", true)
			_add_opt("4호차 주방의 시계추", false)
		elif step == 2:
			q_lbl.text = "[ 부엉이 차장의 최종 심문 3 / 4 ]\n어째서 이 열차와 회중시계의 시간은 모두 [ 04:04 ]에서 멈춰버린 것일까요?"
			_add_opt("열차의 석탄이 다 떨어졌기 때문에", false)
			_add_opt("루나가 그림을 다 그리지 못해서", false)
			_add_opt("소중한 이가 떠난 이별의 순간을 받아들이지 못해서", true)
		else:
			q_lbl.text = "[ 부엉이 차장의 마지막 질문 — 마음의 선택 ]\n모든 진실을 알게 된 지금, 1호차 기관실로 들어가며 노아는 어떤 결심을 하나요?"
			_add_choice_btn("💛 아픈 이별의 기억까지 전부 내 삶으로 끌어안겠다 (공감 +1)", "empathy")
			_add_choice_btn("🫧 너무 괴로운 기억만큼은 이 2호차 보관함에 두고 가겠다 (망각 +1)", "oblivion")

	func _add_opt(txt: String, ok: bool) -> void:
		var btn := Button.new()
		btn.text = txt
		btn.custom_minimum_size = Vector2(490, 46)
		btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		btn.pressed.connect(func():
			if ok:
				SoundManager.play_item()
				step += 1
				_show_step()
			else:
				SoundManager.play_locked()
				GameState.say("부엉이 차장", "\"아직 기억이 흐릿하신 듯합니다, 노아 님. 방금 읽으신 편지와 수첩의 단서를 떠올려 보십시오.\"")
		)
		opt_box.add_child(btn)

	func _add_choice_btn(txt: String, kind: String) -> void:
		var btn := Button.new()
		btn.text = txt
		btn.custom_minimum_size = Vector2(530, 48)
		btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		btn.pressed.connect(func():
			GameState.record_choice(kind)
			_finish()
		)
		opt_box.add_child(btn)

	func _finish() -> void:
		GameState.set_flag("ch4_interrogation_done", true)
		GameState.set_flag("ch4_door_unlocked", true)
		GameState.add_clue("2호차 진실 대면: 티크는 어린 시절 오르골 속 황동 새")
		GameState.say("부엉이 차장", "\"모든 시험을 통과하셨습니다, 노아 님. 이제 마지막 1호차 [별빛 오르골 기관실]의 문을 열겠습니다.\"")
		if on_done.is_valid():
			on_done.call()

	func debug_solve() -> void:
		GameState.record_choice("empathy")
		_finish()
