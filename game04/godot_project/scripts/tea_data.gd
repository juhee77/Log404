class_name TeaData
extends RefCounted

const BASES: Array[Dictionary] = [
	{"id": "black", "name": "아삼 홍차", "tag": "따뜻함 · 용기", "color": Color("#8B3A2B"), "desc": "깊고 진한 호박색 찻잎. 식은 마음을 데우고 용기를 돋웁니다. 98°C에서도 떫지 않습니다."},
	{"id": "green", "name": "새벽이슬 녹차", "tag": "청량함 · 집중", "color": Color("#6B8E23"), "desc": "맑은 초록빛 찻잎. 흐트러진 집중을 깨웁니다. (주의: 98°C 펄펄 끓는 물엔 떫어짐!)"},
	{"id": "rooibos", "name": "모닥불 루이보스", "tag": "포근함 · 위로", "color": Color("#C2410C"), "desc": "카페인 없는 붉은 찻잎. 불면의 밤을 다독입니다."},
	{"id": "white", "name": "안개꽃 백차", "tag": "고요함 · 기억", "color": Color("#E2D6B5"), "desc": "달빛처럼 투명한 백차. 잠든 기억을 불러냅니다. (주의: 98°C 펄펄 끓는 물엔 떫어짐!)"}
]

const HERBS: Array[Dictionary] = [
	{"id": "chamomile", "name": "은빛 카모마일", "tag": "평온 · 숙면", "color": Color("#FDE68A"), "desc": "사과처럼 달콤한 꽃향기. 불면과 긴장을 녹입니다."},
	{"id": "lavender", "name": "밤별 라벤더", "tag": "휴식 · 안개", "color": Color("#A78BFA"), "desc": "보랏빛 고요를 담아 불안을 가라앉힙니다."},
	{"id": "cinnamon", "name": "붉은 시나몬", "tag": "온기 · 박동", "color": Color("#B45309"), "desc": "심장을 덥히며 용기와 열정을 일깨웁니다."},
	{"id": "mint", "name": "서리 민트", "tag": "각성 · 냉철", "color": Color("#38BDF8"), "desc": "얼어붙은 진실을 직시하게 만드는 청량한 허브."},
	{"id": "yuzu", "name": "황금 유자껍질", "tag": "미소 · 햇살", "color": Color("#FACC15"), "desc": "눈물 뒤에 찾아오는 따뜻한 아침 햇살의 향기."},
	{"id": "moss", "name": "수정 이끼잎", "tag": "신비 · 재생", "color": Color("#34D399"), "desc": "오래된 숲의 기억이 응축된 영롱한 풀잎."},
	{"id": "jasmine", "name": "재스민 봉오리", "tag": "섬세 · 용서", "color": Color("#FFFBEB"), "desc": "미처 전하지 못한 진심을 부드럽게 풀어줍니다."},
	{"id": "rosemary", "name": "태엽 로즈마리", "tag": "기억 · 선명", "color": Color("#10B981"), "desc": "시간과 기억의 톱니바퀴를 선명하게 돌려줍니다."}
]

const TOPPINGS: Array[Dictionary] = [
	{"id": "honey", "name": "꿀방울", "tag": "달콤한 위로", "color": Color("#F59E0B")},
	{"id": "starsugar", "name": "각설탕별", "tag": "기억 각성", "color": Color("#BAE6FD")},
	{"id": "saltsnow", "name": "소금눈", "tag": "현실 자각", "color": Color("#F8FAFC")}
]

const TEMPS: Array[Dictionary] = [
	{"id": "low", "name": "70°C 미지근", "desc": "여리고 섬세한 찻잎(백차·녹차)에 알맞은 온도"},
	{"id": "mid", "name": "85°C 따뜻함", "desc": "대부분의 허브와 균형 잡힌 조화를 이루는 온도"},
	{"id": "high", "name": "98°C 펄펄", "desc": "홍차와 향신료를 강하게 우려내지만 섬세한 찻잎은 떫게 만듦"}
]

const NIGHTS: Array[Dictionary] = [
	{
		"night": 1,
		"title": "1일차 — 비 오는 새벽의 첫 편지",
		"guest_id": "domino",
		"guest_name": "도미노 (여우 우체부)",
		"clues": [
			"잠들지 못하는 불면의 밤 → 카페인 없는 [포근함] 베이스",
			"미처 부치지 못한 편지 속 [용서]의 꽃봉오리 & [숙면] 꽃",
			"85°C 따뜻한 물과 달콤한 위로(꿀)를 원함"
		],
		"dialogue": [
			"\"딸랑— 어서 오세요, 404호 찻집입니다. 여우 우체부 손님이시네요.\"",
			"\"후우... 비에 젖어 며칠째 잠을 못 잤더니 몸이 천근만근이오. 카페인 없는 모닥불 같은 붉은 차가 좋겠군.\"",
			"\"가방에 오래전 부치지 못한 편지 한 통이 남아 있어서 말이오... 사과 향이 나는 잠의 꽃과 용서의 꽃봉오리를 섞어, 너무 뜨겁지 않게 달콤한 꿀을 타주시겠소?\""
		],
		"hint": "모닥불 루이보스 + 은빛 카모마일 + 재스민 봉오리 + 꿀방울 + 85°C",
		"perfect_base": "rooibos",
		"perfect_herbs": ["chamomile", "jasmine"],
		"perfect_topping": "honey",
		"perfect_temp": "mid",
		"drink_name": "부치지 못한 안식의 밤차",
		"reaction_perfect": "\"...세상에. 목을 넘기자마자 어깨의 돌이 녹아내리는 것 같군. 내일은 그 편지를 용기 내어 전해보겠소.\"",
		"reaction_partial": "\"따뜻하긴 하오만, 마음이 아직 완전히 가볍진 않군. 그래도 비 피하며 쉬기엔 충분했소.\"",
		"reaction_weird": "\"콜록...! 이게 차 맞소? 혀가 얼얼하고 잠이 확 달아났는데 묘하게 정신은 맑아지는군!\""
	},
	{
		"night": 2,
		"title": "2일차 — 시들어버린 온실의 화원",
		"guest_id": "eve",
		"guest_name": "이브 (별빛 식물학자)",
		"clues": [
			"지친 집중을 깨우는 [청량함] 맑은 초록빛 찻잎 (98°C 금지!)",
			"숲의 생명력 [신비/재생] 이끼잎 + [햇살] 황금 유자",
			"현실을 직시할 수 있는 [소금눈] 토핑 & 섬세한 70°C"
		],
		"dialogue": [
			"\"안녕하신가요... 손끝에 흙을 묻힌 식물학자 이브입니다.\"",
			"\"사라진 달빛 꽃을 복원하느라 사흘 밤낮을 연구했더니 머리가 멍해졌어요. 맑고 푸른 이슬 같은 차로 기운을 되찾고 싶네요.\"",
			"\"짙은 숲이끼와 상큼한 햇살 같은 과일 껍질이 어울릴까요? 끓는 물이면 찻잎이 떫으니 70°C로 은은하게, 끝맛은 소금눈으로 담백하게요.\""
		],
		"hint": "새벽이슬 녹차 + 수정 이끼잎 + 황금 유자껍질 + 소금눈 + 70°C",
		"perfect_base": "green",
		"perfect_herbs": ["moss", "yuzu"],
		"perfect_topping": "saltsnow",
		"perfect_temp": "low",
		"drink_name": "이슬 맺힌 초록 온실차",
		"reaction_perfect": "\"아... 첫 모금에 닫혀 있던 눈이 번쩍 뜨이네요! 연구에 집착하느라 정작 내 안의 꽃을 돌보지 못했었나 봐요.\"",
		"reaction_partial": "\"향이 살짝 아쉽긴 해도, 찻집의 빗소리 덕분에 한숨 돌렸어요.\"",
		"reaction_weird": "\"으악, 너무 쓰거나 엉뚱한 맛이에요! 하지만 웃음이 나와서 긴장이 좀 풀렸네요.\""
	},
	{
		"night": 3,
		"title": "3일차 — 멈춰버린 황동 회중시계",
		"guest_id": "gear",
		"guest_name": "기어 선생님 (태엽 시계공)",
		"clues": [
			"고장 난 기억을 돌리는 [고요함 · 기억]의 투명한 백차",
			"시간의 톱니바퀴 [기억/선명] 허브 + 심장을 덥히는 [온기] 향신료",
			"잠든 기억을 깨우는 [각설탕별] + 85°C"
		],
		"dialogue": [
			"\"틱, 톡... 어째서 이 회중시계의 04:04 톱니가 맞물리지 않는 걸까.\"",
			"\"아, 미안하네 점술가 양반. 손자에게 줄 생일 시계를 고치다 그만... 머릿속 기억마저 흐려져서 안개꽃 같은 고요한 차가 필요하네.\"",
			"\"기억을 선명히 돌리는 허브와 식은 심장을 데울 붉은 향신료를 넣고, 별빛 각설탕을 하나 띄워주게나. 팔팔 끓이면 백차가 상하니 85°C가 좋겠지?\""
		],
		"hint": "안개꽃 백차 + 태엽 로즈마리 + 붉은 시나몬 + 각설탕별 + 85°C",
		"perfect_base": "white",
		"perfect_herbs": ["rosemary", "cinnamon"],
		"perfect_topping": "starsugar",
		"perfect_temp": "mid",
		"drink_name": "태엽을 감는 기억의 호박차",
		"reaction_perfect": "\"...아! 떠올랐네! 손자가 태엽 사이엔 작은 약속 쪽지를 넣어달라고 했었지! 고맙네, 점술가!\"",
		"reaction_partial": "\"음, 시간의 톱니가 절반쯤 맞물린 기분이야. 조금 더 선명했으면 좋았으련만.\"",
		"reaction_weird": "\"이런 괴짜 같은 찻잔은 내 평생 처음 보네! 헛웃음이 날 정도야!\""
	},
	{
		"night": 4,
		"title": "4일차 — 밤무대 뒤편의 떨리는 손",
		"guest_id": "bella",
		"guest_name": "벨라 (밤의 바이올리니스트)",
		"clues": [
			"무대 앞 두려움을 이기는 강렬한 [따뜻함 · 용기] 홍차",
			"불안을 재우는 [라벤더] + 냉철한 [서리 민트]의 뜻밖의 조화",
			"98°C 펄펄 끓인 물 + 달콤한 [꿀방울]"
		],
		"dialogue": [
			"\"죄송해요, 자꾸 손끝이 떨려서 찻잔을 잡기도 민망하네요...\"",
			"\"한 시간 뒤 마지막 연주회인데 도망치고만 싶어요. 두려움을 밀어내는 진하고 묵직한 호박색 홍차를 가장 뜨겁게(98°C) 끓여 주세요.\"",
			"\"불안을 눌러줄 보랏빛 꽃과 정신을 맑게 세워줄 차가운 서리 잎을 같이 넣고, 목이 텁텁하지 않게 꿀을 한 방울 부탁드려요.\""
		],
		"hint": "아삼 홍차 + 밤별 라벤더 + 서리 민트 + 꿀방울 + 98°C",
		"perfect_base": "black",
		"perfect_herbs": ["lavender", "mint"],
		"perfect_topping": "honey",
		"perfect_temp": "high",
		"drink_name": "용기의 밤무대 얼그레이",
		"reaction_perfect": "\"신기해요... 뜨거운 홍차가 손을 녹이자 떨림이 멈췄어요! 이제 내 연주를 들려줄 수 있어요.\"",
		"reaction_partial": "\"덕분에 한숨 돌렸지만 아직 무대 앞에 서긴 조심스럽네요.\"",
		"reaction_weird": "\"어머, 향이 너무 튀어서 깜짝 놀랐어요! 덕분에 긴장은 싹 달아났지만요!\""
	},
	{
		"night": 5,
		"title": "5일차 [특별 손님] — 별빛 열차에서 내린 소년",
		"guest_id": "noah",
		"guest_name": "노아 & 태엽 참새 '티크'",
		"clues": [
			"04:05의 아침에서 찾아온 소년이 찾는 [유자 햇살] + [카모마일]",
			"부드럽고 따뜻한 [모닥불 루이보스] 또는 [아삼 홍차] — 티크는 [각설탕별]을 좋아함",
			"85°C 따뜻한 온도 (소중한 이를 기억하는 한 잔)"
		],
		"dialogue": [
			"\"짹! 노아, 여기 04:04 찻집 냄새가 너무 포근해! 별빛 열차 밖에도 이런 곳이 있었네!\"",
			"\"안녕하세요, 점술가님. 저는 '녹턴 호'에서 깨어나 이제 막 아침을 살아가는 노아예요. 이 녀석은 작은 오르골 속 황동 새 티크고요.\"",
			"\"아침 햇살 같은 황금 유자와 사과향 카모마일이 담긴 따뜻한 모닥불 루이보스를 마시고 싶어요. 별처럼 반짝이는 각설탕도 하나 넣어주실래요?\""
		],
		"hint": "모닥불 루이보스 + 황금 유자껍질 + 은빛 카모마일 + 각설탕별 + 85°C",
		"perfect_base": "rooibos",
		"perfect_herbs": ["yuzu", "chamomile"],
		"perfect_topping": "starsugar",
		"perfect_temp": "mid",
		"drink_name": "04:05 별빛 여명의 유자차",
		"reaction_perfect": "\"와... 이 맛! 에리와 12살 겨울 생일에 마셨던 그 차와 똑같아요! 점술가님, 꼭 잃어버린 당신의 이름도 찾으시길 응원할게요!\"",
		"reaction_partial": "\"고마워요, 아주머니— 아니 누나? 04:04 찻집도 멋진 꿈을 꾸는 곳이네요.\"",
		"reaction_weird": "\"짹!! 이게 무슨 맛이야, 깃털이 쭈뼛 섰어! 티크는 기절할 뻔했대요!\""
	},
	{
		"night": 6,
		"title": "6일차 — 돌아온 여우 우체부의 마지막 편지",
		"guest_id": "domino",
		"guest_name": "도미노 (마지막 배달)",
		"clues": [
			"세라에게 온 발신인 불명의 오래된 편지 한 통...",
			"모든 것을 용서하고 진심을 전하는 [재스민] + [로즈마리]",
			"고요한 [안개꽃 백차] + [소금눈] + 70°C (기억의 봉인 해제)"
		],
		"dialogue": [
			"\"점술가 아가씨, 첫날 밤 덕에 편지를 전하고 나니 가방 맨 바닥에서 당신 앞으로 온 편지가 하나 더 나왔소!\"",
			"\"뭐라고...? '안개 낀 404 찻집의 어린 점술가 세라에게 — 비가 그칠 때쯤 잊은 기억의 차를 내려다오'라고 적혀 있어.\"",
			"\"가장 투명한 백차에 용서의 재스민과 기억의 로즈마리를 넣고, 미지근한 70°C 물에 현실을 깨우는 소금눈 한 알을 띄워 함께 마셔봅시다!\""
		],
		"hint": "안개꽃 백차 + 재스민 봉오리 + 태엽 로즈마리 + 소금눈 + 70°C",
		"perfect_base": "white",
		"perfect_herbs": ["jasmine", "rosemary"],
		"perfect_topping": "saltsnow",
		"perfect_temp": "low",
		"drink_name": "기억의 봉인을 여는 백차",
		"reaction_perfect": "\"...아! 세라의 눈동자에 황금빛 기억이 번진다! 내일 밤, 드디어 찻집 문을 열고 나갈 마지막 손님이 찾아올 것이오!\"",
		"reaction_partial": "\"희미한 기억이 스쳐 지나가는군... 내일 밤 마지막 잔을 제대로 준비해야겠소.\"",
		"reaction_weird": "\"쿨럭! 진지한 순간에 너무 기상천외한 차를 내왔군 그래!\""
	},
	{
		"night": 7,
		"title": "7일차 [최종밤] — 거울 너머 나 자신과의 차 한 잔",
		"guest_id": "sera",
		"guest_name": "거울 속의 세라 (내면의 목소리)",
		"clues": [
			"아침을 맞이하러 나가기 위한 [새벽 여명]의 레시피",
			"용기의 [아삼 홍차] + 햇살 [황금 유자] + 신비의 [수정 이끼잎]",
			"별빛 기억 [각설탕별] + 85°C (당신의 04:05를 여는 마지막 한 잔)"
		],
		"dialogue": [
			"\"새벽 04:04... 오늘 밤은 손님이 오지 않는다. 대신 커다란 찻집 거울 속에서 내 자신의 목소리가 들린다.\"",
			"\"'세라, 열차를 탄 노아도, 우체부 도미노도, 벨라도 모두 아침으로 떠났어. 이제 너 자신에게 내릴 마지막 한 잔을 선택할 시간이야.'\"",
			"\"용기 있는 호박색 홍차에 햇살 유자와 숲의 수정 이끼를 넣고, 별빛 각설탕을 85°C로 녹인다면... 404 찻집의 문도 04:05를 향해 열릴지도 몰라!\""
		],
		"hint": "아삼 홍차 + 황금 유자껍질 + 수정 이끼잎 + 각설탕별 + 85°C",
		"perfect_base": "black",
		"perfect_herbs": ["yuzu", "moss"],
		"perfect_topping": "starsugar",
		"perfect_temp": "mid",
		"drink_name": "04:05 별빛 여명의 홍차",
		"reaction_perfect": "\"따뜻한 차 한 모금과 함께 찻집 창문 너머 황금빛 아침 해가 떠오른다...\"",
		"reaction_partial": "\"차분한 차 한 잔이 밤공기를 달랜다. 아직 안개는 걷히지 않았지만 마음만은 평온하다.\"",
		"reaction_weird": "\"하하, 마지막 밤까지 정말 엉뚱하고 유쾌한 블렌드야! 내 찻집은 늘 놀라움이 가득해!\""
	}
]


static func get_base(id: String) -> Dictionary:
	for b in BASES:
		if str(b["id"]) == id:
			return b
	return BASES[0]


static func get_herb(id: String) -> Dictionary:
	for h in HERBS:
		if str(h["id"]) == id:
			return h
	return {}


static func get_night(night_num: int) -> Dictionary:
	var idx := clampi(night_num - 1, 0, NIGHTS.size() - 1)
	return NIGHTS[idx]


static func blend_tea_color(base_id: String, herbs: Array[String]) -> Color:
	var base := get_base(base_id)
	var col: Color = base.get("color", Color("#8B3A2B"))
	for hid in herbs:
		var h := get_herb(hid)
		if not h.is_empty():
			var hc: Color = h["color"]
			col = col.lerp(hc, 0.28)
	return col


static func evaluate_brew(night_num: int, base_id: String, herbs: Array[String], topping_id: String, temp_id: String) -> Dictionary:
	var n := get_night(night_num)
	var req_base: String = str(n["perfect_base"])
	var req_herbs: Array = n["perfect_herbs"]
	var req_top: String = str(n["perfect_topping"])
	var req_temp: String = str(n["perfect_temp"])

	# 함정 체크: 녹차/백차는 98도에서 무조건 떫어짐!
	var scalded: bool = (temp_id == "high" and (base_id == "green" or base_id == "white"))

	var score := 0
	if base_id == req_base:
		score += 2
	for h in herbs:
		if req_herbs.has(h):
			score += 2
	if topping_id == req_top:
		score += 1
	if temp_id == req_temp:
		score += 1

	if scalded:
		return {
			"grade": "unexpected",
			"score": 0,
			"drink_name": "떫고 쓴 과열 괴짜 차",
			"reaction": str(n["reaction_weird"]) + "\n(메모: 녹차와 백차는 98°C 펄펄 끓는 물에 우리면 떫어집니다!)"
		}

	if score >= 8:
		return {
			"grade": "perfect",
			"score": score,
			"drink_name": str(n["drink_name"]),
			"reaction": str(n["reaction_perfect"])
		}

	if score >= 4:
		return {
			"grade": "partial",
			"score": score,
			"drink_name": "소박한 404 심야 블렌드",
			"reaction": str(n["reaction_partial"])
		}

	return {
		"grade": "unexpected",
		"score": score,
		"drink_name": "엉뚱한 심야 연금술 티 (%s)" % base_id,
		"reaction": str(n["reaction_weird"])
	}
