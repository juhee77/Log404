class_name Ch4Puzzles
extends RefCounted

const MAIL_ITEMS: Array[String] = [
	"편지 선택",
	"🕰️ 멈춘 회중시계 편지",
	"🕯️ 생일 촛불 편지",
	"🎨 별빛 물감 편지",
	"🎼 부서진 오르골 편지"
]


# ==============================================================================
# 미니게임 1: 우편 분류 선반 — 4개 객차 분실 편지 논리 분류 퍼즐
# ==============================================================================
class MailSortPuzzle extends VBoxContainer:
	var on_done: Callable
	var picks: Array[int] = [0, 0, 0, 0]
	var btns: Array[Button] = []

	func _ready() -> void:
		add_theme_constant_override("separation", 12)

		var desc := Label.new()
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.add_theme_font_size_override("font_size", 19)
		desc.text = "지금까지 지나온 객차들의 기억을 떠올려, 4개의 우편함에 알맞은 유실물 편지를 분류하세요!"
		add_child(desc)

		var grid := GridContainer.new()
		grid.columns = 2
		grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		grid.add_theme_constant_override("h_separation", 16)
		grid.add_theme_constant_override("v_separation", 12)
		add_child(grid)

		var boxes: Array[String] = ["5호차 (잠든 침대칸)", "4호차 (티타임 식당칸)", "3호차 (온실·화실칸)", "1호차 (별빛 기관실)"]
		for i in range(4):
			var col := VBoxContainer.new()
			col.add_theme_constant_override("separation", 6)
			grid.add_child(col)

			var lbl := Label.new()
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lbl.add_theme_color_override("font_color", Color("#FDE68A"))
			lbl.text = boxes[i]
			col.add_child(lbl)

			var btn := Button.new()
			btn.custom_minimum_size = Vector2(235, 48)
			btn.add_theme_font_size_override("font_size", 19)
			btn.text = Ch4Puzzles.MAIL_ITEMS[0]
			btn.pressed.connect(_cycle.bind(i))
			col.add_child(btn)
			btns.append(btn)

		var submit := Button.new()
		submit.text = "우편물 분류 완료"
		submit.custom_minimum_size = Vector2(235, 48)
		submit.add_theme_font_size_override("font_size", 20)
		submit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		submit.pressed.connect(_check)
		add_child(submit)

	func _cycle(idx: int) -> void:
		SoundManager.play_click()
		var nxt: Array[int] = picks.duplicate()
		nxt[idx] = (nxt[idx] + 1) % Ch4Puzzles.MAIL_ITEMS.size()
		picks = nxt
		btns[idx].text = Ch4Puzzles.MAIL_ITEMS[picks[idx]]

	func _check() -> void:
		if picks == [1, 2, 3, 4]:
			_complete()
		else:
			GameState.say("티크", "어딘가 객차랑 맞지 않는 편지가 있어! 5호차는 시계, 4호차는 생일 촛불, 3호차는 물감이었잖아?")

	func _complete() -> void:
		GameState.set_flag("ch4_mail_sorted", true)
		GameState.add_item("morse_chart")
		GameState.say("티크", "찰칵! 선반 아래 서랍이 열리면서 [모스 암호 해독표]가 나왔어! 가운데 전신기에 써보자!")
		if on_done.is_valid():
			on_done.call()

	func debug_solve() -> void:
		GameState.say("DEBUG (정답)", "우편 분류 정답: 5호차=회중시계, 4호차=생일촛불, 3호차=별빛물감, 1호차=부서진오르골 → 즉시 클리어!")
		_complete()


# ==============================================================================
# 미니게임 2: 황동 전신기 — 모스 부호 해독 퍼즐 (정답: N O A H)
# ==============================================================================
class MorseDecodePuzzle extends VBoxContainer:
	var on_done: Callable
	const LETTERS: Array[String] = ["A", "E", "H", "L", "N", "O", "R", "S"]
	var indices: Array[int] = [0, 0, 0, 0]
	var letter_btns: Array[Button] = []
	var is_playing_morse: bool = false
	var sig_lbl: Label

	func _ready() -> void:
		add_theme_constant_override("separation", 12)

		var signal_box := PanelContainer.new()
		var sstyle := StyleBoxFlat.new()
		sstyle.bg_color = Color("#121826")
		sstyle.border_color = Color("#D4AF37")
		sstyle.set_border_width_all(2)
		sstyle.set_corner_radius_all(8)
		sstyle.set_content_margin_all(12)
		signal_box.add_theme_stylebox_override("panel", sstyle)
		add_child(signal_box)

		sig_lbl = Label.new()
		sig_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sig_lbl.add_theme_font_size_override("font_size", 22)
		sig_lbl.add_theme_color_override("font_color", Color("#FEF08A"))
		sig_lbl.text = "전신 신호:   — ·   /   — — —   /   · —   /   · · · ·"
		signal_box.add_child(sig_lbl)

		var chart := Label.new()
		chart.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		chart.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		chart.add_theme_font_size_override("font_size", 19)
		chart.add_theme_color_override("font_color", Color("#CBD5E1"))
		chart.text = "[해독표]  A: ·—   |   E: ·   |   H: ····   |   L: ·—··   |   N: —·   |   O: ———   |   R: ·—·   |   S: ···"
		add_child(chart)

		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 16)
		add_child(row)

		for i in range(4):
			var btn := Button.new()
			btn.custom_minimum_size = Vector2(82, 72)
			btn.add_theme_font_size_override("font_size", 26)
			btn.text = LETTERS[0]
			btn.pressed.connect(_cycle.bind(i))
			row.add_child(btn)
			letter_btns.append(btn)

		var act_row := HBoxContainer.new()
		act_row.alignment = BoxContainer.ALIGNMENT_CENTER
		act_row.add_theme_constant_override("separation", 16)
		add_child(act_row)

		var listen_btn := Button.new()
		listen_btn.text = "🔊 모스 신호 듣기"
		listen_btn.custom_minimum_size = Vector2(210, 46)
		listen_btn.pressed.connect(_play_morse_audio)
		act_row.add_child(listen_btn)

		var submit := Button.new()
		submit.text = "해독한 이름 전송"
		submit.custom_minimum_size = Vector2(220, 46)
		submit.pressed.connect(_check)
		act_row.add_child(submit)

	func _cycle(idx: int) -> void:
		SoundManager.play_click()
		var nxt: Array[int] = indices.duplicate()
		nxt[idx] = (nxt[idx] + 1) % LETTERS.size()
		indices = nxt
		letter_btns[idx].text = LETTERS[indices[idx]]

	func _play_morse_audio() -> void:
		if is_playing_morse:
			return
		is_playing_morse = true
		sig_lbl.add_theme_color_override("font_color", Color("#4ADE80"))
		# N(-.) O(---) A(.-) H(....)
		var tokens: Array[String] = ["-", ".", "/", "-", "-", "-", "/", ".", "-", "/", ".", ".", ".", "."]
		for tok in tokens:
			if not is_inside_tree():
				return
			if tok == "/":
				await get_tree().create_timer(0.28).timeout
				continue
			var dur := 0.24 if tok == "-" else 0.09
			SoundManager.play_note(740.0, dur)
			await get_tree().create_timer(dur + 0.11).timeout
		if not is_inside_tree():
			return
		sig_lbl.add_theme_color_override("font_color", Color("#FEF08A"))
		is_playing_morse = false

	func _check() -> void:
		var word := ""
		for idx in indices:
			word += LETTERS[idx]
		if word == "NOAH":
			_complete()
		else:
			GameState.say("티크", "신호랑 글자가 조금 달라! 위의 해독표에서 점(·)과 선(—)을 하나씩 대조해 보자!")

	func _complete() -> void:
		GameState.remove_item("morse_chart")
		GameState.set_flag("ch4_morse_solved", true)
		GameState.add_item("noah_seal")
		GameState.say("나레이션", "\"...노아(NOAH).\" 전신기 종소리와 함께 잊고 있던 내 진짜 이름이 머릿속에 선명하게 울렸다! [노아의 황동 인장]을 얻었다.")
		if on_done.is_valid():
			on_done.call()

	func debug_solve() -> void:
		GameState.say("DEBUG (정답)", "모스 부호 정답: —·(N) / ———(O) / ·—(A) / ····(H) = [ NOAH ] → 즉시 클리어!")
		_complete()


# ==============================================================================
# 미니게임 3: 기억의 유리병 진열장 — 8개 유리병 짝 맞추기 (Memory Match)
# ==============================================================================
class MemoryJarMatchPuzzle extends VBoxContainer:
	var on_done: Callable
	const SYMBOLS: Array[String] = ["🕯️\n촛불", "🖼️\n초상화", "🎼\n오르골", "🎫\n승차권", "🖼️\n초상화", "🎫\n승차권", "🕯️\n촛불", "🎼\n오르골"]
	var matched: Array[bool] = [false, false, false, false, false, false, false, false]
	var opened: Array[int] = []
	var locked: bool = false
	var btns: Array[Button] = []

	func _ready() -> void:
		add_theme_constant_override("separation", 12)

		var desc := Label.new()
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc.add_theme_font_size_override("font_size", 19)
		desc.text = "빛나는 기억의 유리병 2개씩을 열어 같은 기억의 조각 4쌍을 모두 맞추세요!"
		add_child(desc)

		var grid := GridContainer.new()
		grid.columns = 4
		grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 12)
		add_child(grid)

		for i in range(8):
			var btn := Button.new()
			btn.custom_minimum_size = Vector2(116, 88)
			btn.add_theme_font_size_override("font_size", 19)
			btn.pressed.connect(_on_jar_clicked.bind(i))
			grid.add_child(btn)
			btns.append(btn)

		_refresh()

	func _on_jar_clicked(idx: int) -> void:
		if locked or matched[idx] or opened.has(idx):
			return
		SoundManager.play_click()
		var next_open: Array[int] = opened.duplicate()
		next_open.append(idx)
		opened = next_open
		_refresh()

		if opened.size() == 2:
			var a := opened[0]
			var b := opened[1]
			if SYMBOLS[a] == SYMBOLS[b]:
				SoundManager.play_item()
				var next_m: Array[bool] = matched.duplicate()
				next_m[a] = true
				next_m[b] = true
				matched = next_m
				opened = []
				_refresh()
				if not matched.has(false):
					_complete()
			else:
				SoundManager.play_locked()
				locked = true
				await get_tree().create_timer(0.65).timeout
				if not is_inside_tree():
					return
				opened = []
				locked = false
				_refresh()

	func _complete() -> void:
		GameState.remove_item("noah_seal")
		GameState.set_flag("ch4_jars_matched", true)
		GameState.add_item("unsent_letter")
		GameState.add_item("musicbox_blueprint")
		GameState.say("티크", "유리병들의 봉인이 풀리면서 바닥에서 [부치지 못한 편지]랑 [부서진 오르골 설계도]가 나타났어! 소지품에서 둘을 합쳐보자!")
		if on_done.is_valid():
			on_done.call()

	func debug_solve() -> void:
		matched = [true, true, true, true, true, true, true, true]
		_refresh()
		GameState.say("DEBUG (정답)", "유리병 짝: (1-7 촛불), (2-5 초상화), (3-8 오르골), (4-6 승차권) → 즉시 클리어!")
		_complete()

	func _refresh() -> void:
		for i in range(8):
			if matched[i] or opened.has(i):
				btns[i].text = SYMBOLS[i]
				btns[i].modulate = Color("#BBF7D0") if matched[i] else Color("#FEF08A")
			else:
				btns[i].text = "✨🫙✨\n병 #%d" % (i + 1)
				btns[i].modulate = Color.WHITE


# ==============================================================================
# 스토리 컷신: 부엉이 차장과의 진실 대면 (3페이지 멀티 컷신)
# ==============================================================================
class TruthStoryCutscene extends VBoxContainer:
	var on_done: Callable
	var page: int = 0
	var speaker_lbl: Label
	var body_lbl: Label
	var next_btn: Button

	const PAGES: Array[Dictionary] = [
		{
			"speaker": "✉️ 부치지 못한 마지막 편지",
			"body": "\"사랑하는 너에게.\n네가 떠난 새벽 4시 04분, 내 시간도 거기서 멈춰버렸어.\n너무 아파서 차라리 너와의 모든 기억을 유실물 열차에 태워\n멀리 보내버리려 했는데... 마지막 순간에 손을 놓지 못했어.\""
		},
		{
			"speaker": "🦉 안경 쓴 부엉이 차장",
			"body": "\"기억해 내셨군요, 노아 님.\n이 '녹턴 호'는 사람들이 잊고 싶어 버린 기억을 망각의 역으로 나르는 열차입니다.\n식당칸의 마들렌도, 화실칸의 루나도 모두 당신이 떼어내려 했던 따뜻한 기억의 조각이었지요.\""
		},
		{
			"speaker": "🐦 황동 태엽 참새 '티크'",
			"body": "\"잠깐, 노아! 이 오르골 설계도에 그려진 황동 새... 나랑 똑같이 생겼어!\n나는 네가 어릴 적 선물 받았던 오르골 속 새였던 거야...!\n자, 저 앞 마지막 1호차 [별빛 오르골 기관실]로 가서 멈춘 시간을 다시 움직이자!\""
		}
	]

	func _ready() -> void:
		add_theme_constant_override("separation", 12)

		var card := PanelContainer.new()
		var cstyle := StyleBoxFlat.new()
		cstyle.bg_color = Color("#FDF6E3")
		cstyle.border_color = Color("#D4AF37")
		cstyle.set_border_width_all(3)
		cstyle.set_corner_radius_all(10)
		cstyle.set_content_margin_all(18)
		card.add_theme_stylebox_override("panel", cstyle)
		add_child(card)

		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 10)
		card.add_child(col)

		speaker_lbl = Label.new()
		speaker_lbl.add_theme_font_size_override("font_size", 24)
		speaker_lbl.add_theme_color_override("font_color", Color("#92400E"))
		col.add_child(speaker_lbl)

		body_lbl = Label.new()
		body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body_lbl.add_theme_font_size_override("font_size", 20)
		body_lbl.add_theme_color_override("font_color", Color("#291811"))
		col.add_child(body_lbl)

		next_btn = Button.new()
		next_btn.custom_minimum_size = Vector2(300, 48)
		next_btn.add_theme_font_size_override("font_size", 20)
		next_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		next_btn.pressed.connect(_next_page)
		add_child(next_btn)

		_refresh()

	func _next_page() -> void:
		SoundManager.play_click()
		page += 1
		if page >= PAGES.size():
			_complete()
			return
		_refresh()

	func _complete() -> void:
		GameState.remove_item("true_ticket")
		GameState.set_flag("ch4_truth_seen", true)
		GameState.set_flag("ch4_door_unlocked", true)
		GameState.say("부엉이 차장", "\"승차권 확인을 마쳤습니다, 노아 님. 마지막 1호차 [별빛 오르골 기관실]의 문을 열어두겠습니다.\"")
		if on_done.is_valid():
			on_done.call()

	func debug_solve() -> void:
		_complete()

	func _refresh() -> void:
		speaker_lbl.text = str(PAGES[page]["speaker"])
		body_lbl.text = str(PAGES[page]["body"])
		next_btn.text = ("다음 이야기 (%d / %d) ▶" % [page + 1, PAGES.size()]) if page < PAGES.size() - 1 else "진실을 받아들이고 2호차 문 열기 ✨"

