class_name CasebookView
extends VBoxContainer

var active_tab: int = 0
var tab_btns: Array[Button] = []
var body_box: VBoxContainer

const ENDING_META: Array[Dictionary] = [
	{"code": "A", "title": "🌙 Ending A — 영원한 04:04", "cond": "기본 엔딩 (시계를 멈추고 별빛 열차에 남기)"},
	{"code": "B", "title": "🌅 Ending B — 새벽 04:05", "cond": "기본 엔딩 (태엽을 감아 아침으로 깨어나기)"},
	{"code": "C", "title": "🕯️ Ending C — 망각의 종착역", "cond": "조건: '망각' 선택 2회 이상 누적 후 기관실 결정"},
	{"code": "D", "title": "✨ True Ending D — 너와 나눈 별빛", "cond": "조건: 비밀 기억 조각 5개 수집 + 최종 진실 추리 완료"},
	{"code": "E", "title": "🚂 Secret Ending E — 404호의 새로운 차장", "cond": "조건: 비밀 기억 5개 + 최종 진실 + '공감' 3회 이상"}
]


func _ready() -> void:
	add_theme_constant_override("separation", 10)

	var tab_row := HBoxContainer.new()
	tab_row.alignment = BoxContainer.ALIGNMENT_CENTER
	tab_row.add_theme_constant_override("separation", 10)
	add_child(tab_row)

	var titles := [
		"단서 수첩 (%d)" % GameState.clues_found.size(),
		"비밀 기억 (%d/5)" % GameState.secret_relics.size(),
		"마음 & 엔딩 (%d/5)" % GameState.endings_unlocked.size()
	]
	for i in range(3):
		var btn := Button.new()
		btn.text = titles[i]
		btn.custom_minimum_size = Vector2(185, 42)
		btn.add_theme_font_size_override("font_size", 19)
		btn.pressed.connect(_select_tab.bind(i))
		tab_row.add_child(btn)
		tab_btns.append(btn)

	body_box = VBoxContainer.new()
	body_box.add_theme_constant_override("separation", 10)
	add_child(body_box)

	_select_tab(0)


func _select_tab(idx: int) -> void:
	SoundManager.play_click()
	active_tab = idx
	for i in range(tab_btns.size()):
		tab_btns[i].modulate = Color("#FEF08A") if i == idx else Color.WHITE
	for child in body_box.get_children():
		child.queue_free()

	if idx == 0:
		_build_clues_tab()
	elif idx == 1:
		_build_relics_tab()
	else:
		_build_endings_tab()


func _make_card(bg: Color = Color("#FDF6E3")) -> PanelContainer:
	var card := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = Color("#D4AF37")
	s.set_border_width_all(2)
	s.set_corner_radius_all(8)
	s.set_content_margin_all(12)
	card.add_theme_stylebox_override("panel", s)
	return card


func _build_clues_tab() -> void:
	var hint_card := _make_card(Color("#1A1426"))
	var h_lbl := Label.new()
	h_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	h_lbl.add_theme_font_size_override("font_size", 19)
	h_lbl.add_theme_color_override("font_color", Color("#FDE68A"))
	var hint := GameState.get_tick_hint()
	h_lbl.text = "현재 목표 (%d호차): %s" % [6 - GameState.current_chapter, hint if hint != "" else "주변 반짝이는 물건과 장치를 천천히 조사해 보자."]
	hint_card.add_child(h_lbl)
	body_box.add_child(hint_card)

	var list_card := _make_card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	list_card.add_child(col)

	if GameState.clues_found.is_empty():
		var empty := Label.new()
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.add_theme_font_size_override("font_size", 19)
		empty.add_theme_color_override("font_color", Color("#57534E"))
		empty.text = "아직 기록된 단서가 없습니다. 각 객차의 장치와 숨겨진 퍼즐을 풀면 단서가 자동으로 적힙니다."
		col.add_child(empty)
	else:
		for idx in range(GameState.clues_found.size()):
			var lbl := Label.new()
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lbl.add_theme_font_size_override("font_size", 18)
			lbl.add_theme_color_override("font_color", Color("#291811"))
			lbl.text = "%d. %s" % [idx + 1, GameState.clues_found[idx]]
			col.add_child(lbl)
	body_box.add_child(list_card)


func _build_relics_tab() -> void:
	var intro := Label.new()
	intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro.add_theme_font_size_override("font_size", 19)
	intro.add_theme_color_override("font_color", Color("#FDE68A"))
	intro.text = "각 객차마다 숨겨진 [비밀 기억 조각] 5개를 모두 모으면 진짜 진실에 닿을 수 있습니다."
	body_box.add_child(intro)

	for i in range(1, 6):
		var rid := "relic_%d" % i
		var info: Dictionary = GameState.SECRET_RELIC_CATALOG.get(rid, {})
		var unlocked := GameState.secret_relics.has(rid)
		var card := _make_card(Color("#FDF6E3") if unlocked else Color("#191523"))
		var lbl := Label.new()
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 18)
		if unlocked:
			lbl.add_theme_color_override("font_color", Color("#291811"))
			lbl.text = "✦ [%s] %s\n%s" % [str(info["car"]), str(info["name"]), str(info["lore"])]
		else:
			lbl.add_theme_color_override("font_color", Color("#94A3B8"))
			lbl.text = "🔒 [%s] ??? — 아직 찾지 못한 비밀 기억 조각" % str(info.get("car", ""))
		card.add_child(lbl)
		body_box.add_child(card)


func _build_endings_tab() -> void:
	var bal_card := _make_card(Color("#1A1426"))
	var b_lbl := Label.new()
	b_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b_lbl.add_theme_font_size_override("font_size", 20)
	b_lbl.add_theme_color_override("font_color", Color("#FDE68A"))
	b_lbl.text = "이번 여정의 마음  ·  공감 %d   |   망각 %d   |   비밀 조각 %d / 5" % [GameState.empathy_score, GameState.oblivion_score, GameState.secret_relics.size()]
	bal_card.add_child(b_lbl)
	body_box.add_child(bal_card)

	for e in ENDING_META:
		var code := str(e["code"])
		var has_e := GameState.endings_unlocked.has(code)
		var card := _make_card(Color("#FDF6E3") if has_e else Color("#191523"))
		var lbl := Label.new()
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 18)
		if has_e:
			lbl.add_theme_color_override("font_color", Color("#166534"))
			lbl.text = "✓ %s — 해금 완료!" % str(e["title"])
		else:
			lbl.add_theme_color_override("font_color", Color("#CBD5E1"))
			lbl.text = "🔒 %s\n   %s" % [str(e["title"]), str(e["cond"])]
		card.add_child(lbl)
		body_box.add_child(card)
