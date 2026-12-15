extends Node

signal inventory_changed(items: Array[String])
signal selection_changed(selected_id: String)
signal flag_changed(flag_name: String, value: bool)
signal dialogue_requested(speaker: String, text: String)
signal chapter_changed(chapter_num: int)
signal casebook_changed

const SAVE_PATH: String = "user://save_game03.json"

const SECRET_RELIC_CATALOG: Dictionary = {
	"relic_1": {
		"name": "부러진 별빛 만년필",
		"car": "5호차",
		"lore": "창문 별자리 '4' 아래 창틀 틈에서 발견. 펜촉에 'To N.' 각인이 희미하게 남아 있다."
	},
	"relic_2": {
		"name": "금이 간 생일 초대장",
		"car": "4호차",
		"lore": "가벼운 4번 은찻잔 아래 숨겨진 초대장. '노아와 에리의 12번째 생일 파티'라 적혀 있다."
	},
	"relic_3": {
		"name": "마른 은방울꽃 책갈피",
		"car": "3호차",
		"lore": "온실 화단에서 피어난 꽃갈피. 뒷면에 '비가 그치면 다시 함께 그리자'라는 글씨가 보인다."
	},
	"relic_4": {
		"name": "에리의 마지막 엽서",
		"car": "2호차",
		"lore": "보관 금고 [1204] 안에서 찾은 엽서. '오르골이 멈춰도 새벽 04:05의 아침은 온단다.'"
	},
	"relic_5": {
		"name": "티크의 깨진 황금 깃털",
		"car": "1호차",
		"lore": "증기 압력 밸브 틈에 끼어 있던 황동 참새의 첫 깃털. 두 아이의 약속을 지켜낸 증표."
	}
}

const ITEM_CATALOG: Dictionary = {
	# Chapter 1 (5호차)
	"ticket_left": {
		"name": "찢어진 승차권 (좌)",
		"symbol": "🎫L",
		"desc": "승차권의 왼쪽 조각. 좌석 번호 '404'라고 적혀 있다."
	},
	"ticket_right": {
		"name": "찢어진 승차권 (우)",
		"symbol": "🎫R",
		"desc": "승차권의 오른쪽 조각. 목적지 칸은 별빛 잉크로 지워져 있다."
	},
	"ticket_full": {
		"name": "복원된 승차권",
		"symbol": "✨🎫",
		"desc": "두 조각을 맞춘 승차권. [좌석 404 / 목적지: ???]"
	},
	"brass_key": {
		"name": "황동 태엽 열쇠",
		"symbol": "🔑",
		"desc": "작은 부엉이 문양이 새겨진 정교한 태엽 감기용 열쇠."
	},
	# Chapter 2 (4호차)
	"golden_tea_pot": {
		"name": "황금 홍차 포트",
		"symbol": "🫖✨",
		"desc": "정확히 4oz 비율로 완벽하게 우려낸 향긋한 홍차 주전자."
	},
	"dumbwaiter_handle": {
		"name": "덤웨이터 핸들",
		"symbol": "⚙️",
		"desc": "주방 음식 승강기를 돌리는 데 쓰는 묵직한 황동 손잡이."
	},
	"birthday_cake": {
		"name": "생일 케이크",
		"symbol": "🎂",
		"desc": "딸기와 크림이 얹힌 하얀 생일 케이크. 아직 초에 불이 붙지 않았다."
	},
	"star_match": {
		"name": "별빛 성냥",
		"symbol": "🔥",
		"desc": "그으면 황금빛 불꽃이 피어오르는 동화 속 성냥."
	},
	"lit_cake": {
		"name": "촛불 켜진 케이크",
		"symbol": "🕯️🎂",
		"desc": "따뜻한 별빛 촛불이 흔들리는 완성된 생일 케이크."
	},
	# Chapter 3 (3호차)
	"star_paint": {
		"name": "별빛 물감 세트",
		"symbol": "🎨",
		"desc": "노을빛·밤하늘 보라·별꽃 청록이 담긴 영롱한 동화 물감."
	},
	"prism_lens": {
		"name": "별자리 프리즘 렌즈",
		"symbol": "🔮",
		"desc": "거울 속 숨겨진 진실을 비춰주는 투명한 수정 렌즈."
	},
	"memory_brush": {
		"name": "기억의 붓",
		"symbol": "🖌️",
		"desc": "거울 뒤 밀실에서 찾은 부드러운 별빛 털 붓."
	},
	"star_art_kit": {
		"name": "별빛이 깃든 화구",
		"symbol": "✨🖌️",
		"desc": "물감과 기억의 붓이 하나가 되어 얼굴을 그릴 준비가 되었다."
	},
	# Chapter 4 (2호차)
	"morse_chart": {
		"name": "모스 암호 해독표",
		"symbol": "📜",
		"desc": "점(·)과 선(—)으로 이루어진 전신기 알파벳 해독표."
	},
	"noah_seal": {
		"name": "노아의 황동 인장",
		"symbol": "🔖",
		"desc": "'NOAH'라고 새겨진 나의 황동 인장. 유리병 진열장을 열 수 있다."
	},
	"unsent_letter": {
		"name": "부치지 못한 편지",
		"symbol": "✉️",
		"desc": "오래전 소중한 사람에게 쓰고 끝내 보내지 못했던 마지막 편지."
	},
	"musicbox_blueprint": {
		"name": "부서진 오르골 설계도",
		"symbol": "🎼",
		"desc": "황동 태엽 새가 들어있던 작은 오르골의 낡은 설계도."
	},
	"true_ticket": {
		"name": "진짜 승차권 (노아)",
		"symbol": "🌟🎫",
		"desc": "[승객: NOAH / 목적지: 새벽 04:05] 진실이 새겨진 완전한 승차권."
	},
	# Chapter 5 (1호차 — 최종장)
	"musicbox_winding_key": {
		"name": "황금 오르골 태엽 키",
		"symbol": "🗝️✨",
		"desc": "네 개의 기억이 하나로 모여 탄생한 기관실 오르골용 황금 태엽 열쇠."
	}
}

var current_chapter: int = 1
var inventory: Array[String] = []
var selected_item_id: String = ""
var flags: Dictionary = {}
var endings_unlocked: Array[String] = []
var secret_relics: Array[String] = []
var clues_found: Array[String] = []
var empathy_score: int = 0
var oblivion_score: int = 0


func _ready() -> void:
	_init_flags()
	_load_unlocked_endings()


func _load_unlocked_endings() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var saved_endings: Array = parsed.get("endings_unlocked", [])
	endings_unlocked = []
	for e in saved_endings:
		var code := str(e)
		if not endings_unlocked.has(code):
			endings_unlocked.append(code)


func unlock_ending(code: String) -> void:
	if not endings_unlocked.has(code):
		var next_endings: Array[String] = endings_unlocked.duplicate()
		next_endings.append(code)
		endings_unlocked = next_endings
	save_progress()


func _init_flags() -> void:
	flags = {
		# Chapter 1
		"ch1_prologue_seen": false,
		"ch1_constellation_done": false,
		"ch1_watch_aligned": false,
		"coat_searched": false,
		"tick_joined": false,
		"mirror_wiped": false,
		"suitcase_opened": false,
		"validator_wound": false,
		"ch1_deduction_done": false,
		"door_unlocked": false,
		"chapter_cleared": false,
		# Chapter 2
		"ch2_scale_solved": false,
		"ch2_tea_brewed": false,
		"ch2_tea_solved": false,
		"ch2_dumbwaiter_used": false,
		"ch2_cake_served": false,
		"ch2_deduction_done": false,
		"ch2_door_unlocked": false,
		"ch2_cleared": false,
		# Chapter 3
		"ch3_paint_mixed": false,
		"ch3_flowers_solved": false,
		"ch3_melody_solved": false,
		"ch3_mirror_solved": false,
		"ch3_portrait_done": false,
		"ch3_deduction_done": false,
		"ch3_door_unlocked": false,
		"ch3_cleared": false,
		# Chapter 4
		"ch4_mail_sorted": false,
		"ch4_safe_solved": false,
		"ch4_morse_solved": false,
		"ch4_jars_matched": false,
		"ch4_truth_seen": false,
		"ch4_interrogation_done": false,
		"ch4_door_unlocked": false,
		"ch4_cleared": false,
		# Chapter 5 (최종장)
		"ch5_relics_aligned": false,
		"ch5_valves_solved": false,
		"ch5_gears_synced": false,
		"ch5_truth_deduced": false,
		"ch5_time_advanced": false,
		"ch5_ending_reached": false
	}


func start_chapter(chapter_num: int) -> void:
	current_chapter = chapter_num
	inventory = []
	selected_item_id = ""
	_init_flags()
	if chapter_num == 1:
		secret_relics = []
		clues_found = []
		empathy_score = 0
		oblivion_score = 0
	if chapter_num >= 2:
		flags["tick_joined"] = true
	inventory_changed.emit(inventory.duplicate())
	selection_changed.emit(selected_item_id)
	casebook_changed.emit()
	chapter_changed.emit(current_chapter)
	save_progress()


func add_clue(clue_text: String) -> void:
	if clue_text == "" or clues_found.has(clue_text):
		return
	var next_c: Array[String] = clues_found.duplicate()
	next_c.append(clue_text)
	clues_found = next_c
	casebook_changed.emit()
	save_progress()


func add_secret_relic(relic_id: String) -> void:
	if not SECRET_RELIC_CATALOG.has(relic_id) or secret_relics.has(relic_id):
		return
	var next_r: Array[String] = secret_relics.duplicate()
	next_r.append(relic_id)
	secret_relics = next_r
	var info: Dictionary = SECRET_RELIC_CATALOG[relic_id]
	add_clue("[%s 비밀 조각] %s — %s" % [str(info["car"]), str(info["name"]), str(info["lore"])])
	if has_node("/root/SoundManager"):
		get_node("/root/SoundManager").call("play_item")
	casebook_changed.emit()
	save_progress()


func record_choice(kind: String) -> void:
	if kind == "empathy":
		empathy_score += 1
	elif kind == "oblivion":
		oblivion_score += 1
	casebook_changed.emit()
	save_progress()


func has_save_file() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save_progress() -> void:
	var payload: Dictionary = {
		"version": 2,
		"current_chapter": current_chapter,
		"inventory": inventory,
		"flags": flags,
		"endings_unlocked": endings_unlocked,
		"secret_relics": secret_relics,
		"clues_found": clues_found,
		"empathy_score": empathy_score,
		"oblivion_score": oblivion_score
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(payload))


func load_progress() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return false
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	_init_flags()
	current_chapter = clampi(int(parsed.get("current_chapter", 1)), 1, 5)
	var saved_inv: Array = parsed.get("inventory", [])
	inventory = []
	for item_id in saved_inv:
		inventory.append(str(item_id))
	var saved_flags: Dictionary = parsed.get("flags", {})
	for k in saved_flags.keys():
		flags[str(k)] = bool(saved_flags[k])
	var saved_endings: Array = parsed.get("endings_unlocked", [])
	endings_unlocked = []
	for e in saved_endings:
		var code := str(e)
		if not endings_unlocked.has(code):
			endings_unlocked.append(code)
	var saved_relics: Array = parsed.get("secret_relics", [])
	secret_relics = []
	for r in saved_relics:
		var rid := str(r)
		if not secret_relics.has(rid):
			secret_relics.append(rid)
	var saved_clues: Array = parsed.get("clues_found", [])
	clues_found = []
	for c in saved_clues:
		clues_found.append(str(c))
	empathy_score = int(parsed.get("empathy_score", 0))
	oblivion_score = int(parsed.get("oblivion_score", 0))
	selected_item_id = ""
	inventory_changed.emit(inventory.duplicate())
	selection_changed.emit(selected_item_id)
	casebook_changed.emit()
	chapter_changed.emit(current_chapter)
	return true


func reset_state() -> void:
	start_chapter(current_chapter)


func has_flag(flag_name: String) -> bool:
	return bool(flags.get(flag_name, false))


func set_flag(flag_name: String, value: bool) -> void:
	if flags.get(flag_name) == value:
		return
	var next_flags: Dictionary = flags.duplicate()
	next_flags[flag_name] = value
	flags = next_flags
	flag_changed.emit(flag_name, value)
	if value and has_node("/root/SoundManager"):
		get_node("/root/SoundManager").call("play_success")
	save_progress()


func has_item(item_id: String) -> bool:
	return inventory.has(item_id)


func add_item(item_id: String) -> void:
	if not ITEM_CATALOG.has(item_id) or inventory.has(item_id):
		return
	var next_inv: Array[String] = inventory.duplicate()
	next_inv.append(item_id)
	inventory = next_inv
	inventory_changed.emit(inventory.duplicate())
	if has_node("/root/SoundManager"):
		get_node("/root/SoundManager").call("play_item")
	save_progress()


func remove_item(item_id: String) -> void:
	if not inventory.has(item_id):
		return
	var next_inv: Array[String] = inventory.duplicate()
	next_inv.erase(item_id)
	inventory = next_inv
	if selected_item_id == item_id:
		selected_item_id = ""
		selection_changed.emit(selected_item_id)
	inventory_changed.emit(inventory.duplicate())
	save_progress()


func select_item(item_id: String) -> void:
	if selected_item_id != "" and selected_item_id != item_id:
		if try_combine(selected_item_id, item_id):
			return

	if selected_item_id == item_id:
		selected_item_id = ""
	else:
		selected_item_id = item_id
	selection_changed.emit(selected_item_id)


func try_combine(item_a: String, item_b: String) -> bool:
	var pair: Array[String] = [item_a, item_b]
	pair.sort()
	if pair == ["ticket_left", "ticket_right"]:
		remove_item("ticket_left")
		remove_item("ticket_right")
		add_item("ticket_full")
		selected_item_id = "ticket_full"
		selection_changed.emit(selected_item_id)
		say("티크", "딱 맞아떨어졌어! 찢어진 승차권이 하나로 복원됐어. 그런데 목적지 칸이 비어 있네...?")
		return true
	if pair == ["birthday_cake", "star_match"]:
		remove_item("birthday_cake")
		remove_item("star_match")
		add_item("lit_cake")
		selected_item_id = "lit_cake"
		selection_changed.emit(selected_item_id)
		say("티크", "와아—! 케이크 초에 따뜻한 별빛 불꽃이 피어올랐어! 이제 요리사 마들렌에게 전해줄까?")
		return true
	if pair == ["memory_brush", "star_paint"]:
		remove_item("memory_brush")
		remove_item("star_paint")
		add_item("star_art_kit")
		selected_item_id = "star_art_kit"
		selection_changed.emit(selected_item_id)
		say("티크", "붓끝에 영롱한 별빛 물감이 스며들었어! 이제 [별빛이 깃든 화구]를 들고 루나의 이젤로 가보자!")
		return true
	if pair == ["musicbox_blueprint", "unsent_letter"]:
		remove_item("musicbox_blueprint")
		remove_item("unsent_letter")
		add_item("true_ticket")
		selected_item_id = "true_ticket"
		selection_changed.emit(selected_item_id)
		say("티크", "편지와 오르골 설계도가 빛을 내며 하나로 합쳐졌어...! [진짜 승차권 (노아)]가 완성됐어! 부엉이 차장님께 보여드리자!")
		return true
	return false


func get_item_info(item_id: String) -> Dictionary:
	return ITEM_CATALOG.get(item_id, {})


func say(speaker: String, text: String) -> void:
	dialogue_requested.emit(speaker, text)


func get_tick_hint() -> String:
	if current_chapter == 1:
		return _get_ch1_hint()
	if current_chapter == 2:
		return _get_ch2_hint()
	if current_chapter == 3:
		return _get_ch3_hint()
	if current_chapter == 4:
		return _get_ch4_hint()
	return _get_ch5_hint()


func _get_ch1_hint() -> String:
	if not has_flag("tick_joined"):
		return ""
	if not has_flag("suitcase_opened"):
		if not has_flag("ch1_constellation_done"):
			return "창문을 눌러 밤하늘의 5개 별을 순서대로 이어보자! 첫 번째 숫자와 비밀 기억 조각이 숨어 있을지도 몰라!"
		if not has_flag("mirror_wiped"):
			return "침대 밑 가죽 가방에 3자리 자물쇠가 걸려 있어! 테이블 위 회중시계(04:04)를 맞추고, 오른쪽 거울의 김을 닦아보자!"
		return "좋아! 창밖 별자리(첫째), 닦아낸 거울(둘째), 멈춘 회중시계(셋째)의 숫자를 침대 밑 가방 자물쇠에 맞춰보자!"
	if has_item("ticket_left") and has_item("ticket_right"):
		return "승차권 조각이 두 개 다 모였어! 아래 가방(인벤토리)에서 한 조각을 선택한 다음 다른 조각을 눌러 합쳐볼까?"
	if not has_flag("validator_wound"):
		return "오른쪽 문 옆에 부엉이 모양 검표기가 있어! 인벤토리에서 [황동 태엽 열쇠]를 선택해 검표기를 눌러보자!"
	if not has_flag("door_unlocked"):
		return "검표기 태엽이 감겼어! 이제 [복원된 승차권]을 선택해서 검표기에 넣어보자!"
	return "5호차 문이 열렸어! 오른쪽 출구 문을 눌러 4호차로 건너가 보자!"


func _get_ch2_hint() -> String:
	if not has_flag("ch2_tea_brewed"):
		return "먼저 왼쪽 [황동 티 바]에서 8oz·5oz·3oz 주전자로 정확히 4oz 홍차를 계량해 우려내자! (8→5, 5→3, 3→8 순서로 옮겨봐!)"
	if not has_flag("ch2_tea_solved"):
		return "왼쪽 벽 [주문서 게시판]의 5가지 단서를 읽고, 가운데 [티테이블 A·B·C]에 맞는 홍차와 디저트를 세팅해 주자!"
	if not has_flag("ch2_dumbwaiter_used"):
		return "마들렌한테 받은 [덤웨이터 핸들]을 선택해 오른쪽 [주방 덤웨이터]를 열고, 3×3 황동 파이프를 왼쪽 위에서 오른쪽 아래로 연결하자!"
	if has_item("birthday_cake") and has_item("star_match"):
		return "케이크랑 별빛 성냥이 모였어! 아래 소지품에서 두 개를 차례로 눌러 촛불을 준비해 보자!"
	if not has_flag("ch2_cake_served"):
		return "[촛불 켜진 케이크]를 선택해서 가운데 요리사 [마들렌]에게 건네주고, 5개 촛불을 모두 켜주자!"
	return "4호차 문이 열렸어! 오른쪽 출구 문을 눌러 3호차로 향해 보자!"


func _get_ch3_hint() -> String:
	if not has_flag("ch3_paint_mixed"):
		return "먼저 왼쪽 [물감 팔레트 테이블]에서 원색 물감들을 섞어 3가지 별빛 물감을 만들어보자!"
	if not has_flag("ch3_melody_solved"):
		return "가운데 [황동 축음기]가 멈춰 있어! 빛나는 음표 순서를 기억해 멜로디를 연주해 보자!"
	if not has_flag("ch3_mirror_solved"):
		return "축음기에서 얻은 [별자리 프리즘 렌즈]를 선택해 오른쪽 [별빛 반사 거울]에 비춰보고, 다른 그림 3곳을 찾아보자!"
	if has_item("star_paint") and has_item("memory_brush"):
		return "물감이랑 [기억의 붓]이 다 모였어! 아래 소지품에서 두 개를 차례로 눌러 [별빛이 깃든 화구]로 합쳐보자!"
	if not has_flag("ch3_portrait_done"):
		return "[별빛이 깃든 화구]를 선택해서 루나의 [이젤과 초상화]를 눌러 그림을 완성해 주자!"
	return "3호차 문이 열렸어! 오른쪽 출구 문을 눌러 2호차(편지 보관칸)로 향해 보자!"


func _get_ch4_hint() -> String:
	if not has_flag("ch4_mail_sorted"):
		return "먼저 왼쪽 [우편 분류 선반]에서 4통의 분실 편지를 각 객차에 맞게 분류해 보자!"
	if not has_flag("ch4_morse_solved"):
		return "얻은 [모스 암호 해독표]를 선택해 가운데 [황동 전신기]의 점·선 신호를 해독해 보자! 너의 진짜 이름이 숨어 있을지도 몰라."
	if not has_flag("ch4_jars_matched"):
		return "[노아의 황동 인장]을 선택해서 반짝이는 [기억의 유리병 진열장]을 열고 8개 유리병의 짝을 맞춰보자!"
	if has_item("unsent_letter") and has_item("musicbox_blueprint"):
		return "편지랑 오르골 설계도를 찾았어! 아래 소지품에서 두 개를 차례로 눌러 합쳐볼까?"
	if not has_flag("ch4_truth_seen"):
		return "[진짜 승차권 (노아)]를 선택해서 오른쪽 [안경 쓴 부엉이 차장]님께 보여드리자!"
	return "2호차 문이 열렸어! 드디어 마지막 1호차(별빛 오르골 기관실)로 향할 시간이야!"


func _get_ch5_hint() -> String:
	if not has_flag("ch5_relics_aligned"):
		return "먼저 왼쪽 [기억의 제단]에 5호차→4호차→3호차→2호차 순서대로 우리가 되찾은 기억 유물 4개를 정렬해 보자!"
	if not has_flag("ch5_gears_synced"):
		return "[황금 오르골 태엽 키]를 선택해서 가운데 [별빛 오르골 제어판]에 꽂고, 4개의 맞물린 톱니바퀴를 모두 ★ 정위치로 맞춰보자!"
	return "오르골이 돌아가기 시작했어! 이제 오른쪽 [황금 브레이크 레버]를 눌러 우리의 마지막 선택을 내리자, 노아!"
