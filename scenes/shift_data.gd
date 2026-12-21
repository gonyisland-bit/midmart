extends RefCounted
## Static content: products, nights, regulars and their story lines, upgrades.

## Products the customers throw over. motion tweaks how they turn in the air.
const ITEMS := [
	{"id": "milk", "name": "바나나우유", "price": 1.80, "tex": "res://assets/item_milk.png", "flips": 0, "spin": 0.0},
	{"id": "onigiri", "name": "삼각김밥", "price": 1.50, "tex": "res://assets/item_onigiri.png", "flips": 1, "spin": 0.0},
	{"id": "chips", "name": "감자칩", "price": 2.20, "tex": "res://assets/item_chips.png", "flips": 0, "spin": 0.6},
	{"id": "ramen", "name": "컵라면", "price": 1.70, "tex": "res://assets/item_ramen.png", "flips": 0, "spin": 0.0},
	{"id": "coffee_can", "name": "캔커피", "price": 1.40, "tex": "res://assets/gen/goods_coffee_can.png", "flips": 1, "spin": 0.0},
	{"id": "sandwich", "name": "샌드위치", "price": 3.20, "tex": "res://assets/gen/goods_sandwich.png", "flips": 0, "spin": 0.3},
	{"id": "bento", "name": "도시락", "price": 4.90, "tex": "res://assets/gen/goods_bento.png", "flips": -1, "spin": 0.0},
	{"id": "choco", "name": "초코바", "price": 1.20, "tex": "res://assets/gen/goods_choco.png", "flips": 1, "spin": 0.8},
	{"id": "water", "name": "생수", "price": 0.90, "tex": "res://assets/gen/goods_water.png", "flips": -1, "spin": 0.0},
	{"id": "hot_coffee", "name": "핫커피", "price": 2.50, "tex": "res://assets/gen/goods_hot_coffee.png", "flips": 0, "spin": 0.0},
]

## Chapter 1. Each night adds one new way of throwing.
## items (min,max) per customer / air = flight time range (s) / flips = half-turns in the air /
## spin = chance of a tumbling throw / double = chance the next item comes while one is in the air /
## patience multiplier.
const NIGHTS := [
	{"title": "첫 출근", "customers": 6, "items": Vector2i(1, 2), "air": Vector2(2.3, 2.6), "flips": Vector2i(1, 2), "spin": 0.0, "double": 0.0, "patience": 1.25,
		"tag": "천천히 익혀 봐요",
		"note": "손님이 물건을 툭 던져 줄 거야. 스캐너를 겨누고 있다가 바코드가 보일 때 손을 떼면 삑!",
		"after": "첫 출근 수고했어! 팁: PERFECT를 5번 연속하면 FEVER, 팁이 두 배야. 내일은 단골들이 와."},
	{"title": "단골의 밤", "customers": 7, "items": Vector2i(1, 3), "air": Vector2(2.1, 2.5), "flips": Vector2i(1, 3), "spin": 0.0, "double": 0.0, "patience": 1.15,
		"tag": "단골 손님들",
		"note": "김 대리는 급하게 던지고, 박 할아버지는 살살 던져 주셔. 손님마다 박자를 맞춰 봐.",
		"after": "단골들이 새 알바 칭찬하더라. 팁 모이면 가게 상점에서 장비 좀 바꿔 봐."},
	{"title": "비 오는 밤", "customers": 8, "items": Vector2i(2, 3), "air": Vector2(2.0, 2.3), "flips": Vector2i(2, 3), "spin": 0.45, "double": 0.0, "patience": 1.18,
		"tag": "NEW! 빙글빙글 도는 물건",
		"note": "비에 손이 젖어서 다들 물건이 빙글빙글 돌면서 날아와. 바코드가 돌아올 때를 노려.",
		"after": "비 오는 밤인데 잘 버텼네. 그런데 박 할아버지가 이상한 얘기를 하시더라."},
	{"title": "야근족 러시", "customers": 9, "items": Vector2i(2, 4), "air": Vector2(1.9, 2.2), "flips": Vector2i(2, 3), "spin": 0.35, "double": 0.25, "patience": 1.15,
		"tag": "NEW! 두 개씩 던져요",
		"note": "목요일 밤엔 야근족이 몰려와. 급한 사람들은 두 개를 연달아 던져. 정신 바짝!",
		"after": "러시를 버티다니! 새벽 4시 44분쯤 가게 불이 깜빡였다던데... 기분 탓이겠지?"},
	{"title": "깜빡이는 불빛", "customers": 10, "items": Vector2i(2, 4), "air": Vector2(1.8, 2.1), "flips": Vector2i(2, 4), "spin": 0.4, "double": 0.3, "patience": 1.08,
		"tag": "4시 44분을 조심해요",
		"note": "요즘 4시 44분만 되면 형광등이 깜빡여. 수리 기사는 멀쩡하대.",
		"after": "CCTV에 4시 44분마다 문 앞에 누가 서 있어. 들어오진 않고..."},
	{"title": "고양이의 밤", "customers": 11, "items": Vector2i(3, 4), "air": Vector2(1.7, 2.0), "flips": Vector2i(2, 4), "spin": 0.5, "double": 0.4, "patience": 1.02,
		"tag": "손이 바빠요",
		"note": "고양이가 오늘따라 문 쪽만 보고 있어. 뭔가 알고 있나 봐.",
		"after": "무사히 넘겼네. 내일은... 그 손님이 들어오는 날이야."},
	{"title": "새벽 4시 44분", "customers": 12, "items": Vector2i(3, 4), "air": Vector2(1.7, 2.0), "flips": Vector2i(2, 4), "spin": 0.5, "double": 0.45, "patience": 1.0,
		"tag": "마지막 밤",
		"note": "4시 44분 손님이 오면 놀라지 말고, 평소처럼 계산해 줘. 그게 다야.",
		"after": "1주일 동안 고생 많았어. 그 손님, 이제 편히 갔을 거야. 넌 진짜 우리 가게 식구야."},
]
## Endless mode, unlocked after night 7: gets faster with every customer.
const ENDLESS := {"title": "끝없는 밤", "customers": 9999, "items": Vector2i(2, 4), "air": Vector2(2.0, 2.3), "flips": Vector2i(2, 3), "spin": 0.4, "double": 0.3, "patience": 1.0,
	"tag": "화난 손님 3명까지 버티기", "note": "오늘은 문 닫을 때까지 계속이야. 몇 명이나 받을 수 있을까?", "after": ""}

## Regulars: look = customer art index. likes = product ids they usually buy.
## story[night] = [arrive line, leave line]; lines = generic visits.
const REGULARS := [
	{"name": "김 대리", "look": 0, "likes": ["coffee_can", "bento", "hot_coffee"],
		"lines": ["오늘도 야근이에요...", "캔커피 없으면 못 버텨요", "부장님 몰래 나왔어요"],
		"story": {1: ["오늘도 야근이에요... 계산 부탁해요", "내일은 꼭 칼퇴할 거예요"],
			3: ["부장님이 또 보고서를 엎었어요. 도시락이요", "알바님 덕분에 버텨요"],
			5: ["저... 사표 쓸까 봐요", "응원해 줘서 고마워요. 진짜로요"],
			7: ["저 이직했어요! 이제 낮에 다녀요. 마지막 야근 기념!", "가끔 밤에 놀러 올게요"]}},
	{"name": "하은", "look": 1, "likes": ["choco", "ramen", "milk"],
		"lines": ["시험 기간이라 밤새요", "초코바는 제 연료예요", "도서관 문 닫아서 왔어요"],
		"story": {2: ["시험 기간이에요... 오늘 밤새요", "합격하면 한턱낼게요!"],
			4: ["초코바 두 개요. 아니 세 개요", "내일 마지막 시험이에요. 화이팅!"],
			6: ["시험 끝났어요!! 오늘은 그냥 놀러 왔어요", "고양이 사진 찍어도 돼요?"]}},
	{"name": "택배 준호", "look": 2, "likes": ["water", "onigiri", "coffee_can"],
		"lines": ["마지막 코스예요", "오늘 물량 장난 아니에요", "잠깐 쉬어 가요"],
		"story": {1: ["배달 마지막 코스예요. 물 하나요", "운전 조심할게요!"],
			3: ["비 와서 길이 미끄러워요", "알바님도 퇴근길 조심해요"],
			5: ["요즘 4시 44분쯤 가게 앞에 누가 서 있던데... 아는 분이에요?", "기분 탓이겠죠?"]}},
	{"name": "소라", "look": 3, "likes": ["hot_coffee", "sandwich", "milk"],
		"lines": ["마감 전날 밤엔 핫커피죠", "그림 그리다 왔어요", "여기 조명 좋아요"],
		"story": {2: ["마감 전날 밤엔 핫커피죠", "이 가게 분위기, 그려 보고 싶어요"],
			4: ["이 가게 그려도 돼요? 창가 자리가 예뻐서요", "다 그리면 보여 드릴게요"],
			6: ["가게 그림 완성했어요! 그런데 그림 속 문 앞에 누가 서 있더라고요", "제가 그린 기억이 없는데..."]}},
	{"name": "간호사 미나", "look": 4, "likes": ["bento", "water", "sandwich"],
		"lines": ["야간 근무 끝났어요", "병원 앞 편의점은 너무 붐벼서요", "따뜻한 게 먹고 싶어요"],
		"story": {3: ["병원 야간 근무 끝났어요. 따뜻한 커피 있죠?", "알바님도 밤샘이죠? 우리 동지네요"],
			5: ["4시 44분엔 병원도 이상하게 조용해져요", "오늘은 꼭 4시 전에 퇴근하세요"],
			7: ["오늘 그 손님 오죠? 무서워하지 마요. 슬픈 분일 거예요", "잘 배웅해 줘요"]}},
	{"name": "박 할아버지", "look": 5, "likes": ["milk", "onigiri", "choco"],
		"lines": ["잠이 안 와서 나왔지", "고양이는 잘 있나?", "젊은이 수고가 많아"],
		"story": {1: ["잠이 안 와서 나왔지. 고양이는 잘 있나?", "밤에 혼자 고생이 많아"],
			4: ["이 자리가 옛날엔 작은 구멍가게였어", "그때 주인이... 아니다, 다음에 얘기하지"],
			6: ["그 친구는 매일 4시 44분에 가게 문을 열었지. 마지막 날까지", "오늘은 고양이 간식 내가 사 가지"],
			7: ["오늘은 그 친구가 올 거야. 평소처럼 잘 대해 줘", "고맙네, 젊은이"]}},
]
## Story visits: night -> [[regular index, position as fraction of the night], ...]
const STORY := {
	1: [[0, 0.15], [2, 0.45], [5, 0.75]],
	2: [[1, 0.2], [3, 0.6]],
	3: [[2, 0.2], [4, 0.45], [0, 0.75]],
	4: [[5, 0.25], [1, 0.5], [3, 0.8]],
	5: [[2, 0.2], [0, 0.5], [4, 0.85]],
	6: [[1, 0.2], [3, 0.5], [5, 0.75]],
	7: [[0, 0.15], [4, 0.4], [5, 0.6]],
}
const GHOST_NIGHT := 7
const GHOST_AT := 0.79   # 4:44 as a fraction of 00:00-06:00
const GHOST_LINES := ["......계산, 해 주세요.", "고마워요. 이제... 갈 수 있겠네요."]
const RANDOM_LOOKS := [6, 7]
const RANDOM_ARRIVE := ["이거 계산이요~", "봉투에 담아 주세요", "빨리 좀 부탁해요!", "카드 되죠?", "오늘 비 엄청 오네요", "출출해서 왔어요", "영수증은 버려 주세요"]
const LINES_HAPPY := ["감사합니다~", "수고하세요!", "와, 빠르시네!", "또 올게요~", "좋은 밤 되세요"]
const LINES_ANGRY := ["아 너무 느려요!", "됐어요, 그냥 갈게요", "시간 없는데..."]

## Upgrades bought with tips (save["upg"][id] = level).
const UPGRADES := [
	{"id": "scanner", "name": "넓은 스캐너", "desc": "스캔 줄이 넓어져 맞히기 쉬워요", "cost": [500, 1100, 2000]},
	{"id": "chair", "name": "푹신한 의자", "desc": "손님 인내심 +10%", "cost": [500, 1000, 1800]},
	{"id": "jar", "name": "큰 팁 통", "desc": "받는 팁 +10%", "cost": [700, 1400, 2400]},
]
