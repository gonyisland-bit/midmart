extends RefCounted
## Static content for the night-shift game: nights, regulars and their story lines, upgrades.

## Chapter 1. customers / items (min,max) / hidden barcode chance / heat request chance /
## patience = base + per_item * items (+ HEAT_PATIENCE per heat request).
const NIGHTS := [
	{"title": "첫 출근", "customers": 7, "items": Vector2i(1, 3), "hidden": 0.25, "heat": 0.0, "patience": 8.0, "per_item": 2.6,
		"tag": "천천히 익혀 봐요",
		"note": "카운터 위 물건은 스캐너 위로 슥 긁으면 돼. 바코드 끝이 살짝 보이는 쪽을 탭하면 그쪽으로 돌아가!",
		"after": "첫 출근 수고했어! 내일부턴 '데워 주세요' 손님도 와. 전자레인지 잘 부탁해."},
	{"title": "단골의 밤", "customers": 8, "items": Vector2i(1, 3), "hidden": 0.35, "heat": 0.4, "patience": 8.0, "per_item": 2.6,
		"tag": "NEW! 데워 주세요 요청",
		"note": "도시락이랑 샌드위치는 데워 달라는 손님이 많아. 띵! 하면 바로 꺼내 줘. 오래 두면 타.",
		"after": "단골들이 새 알바 칭찬하더라. 팁 모이면 가게 상점에서 장비 좀 바꿔 봐."},
	{"title": "비 오는 밤", "customers": 9, "items": Vector2i(2, 4), "hidden": 0.42, "heat": 0.5, "patience": 7.8, "per_item": 2.5,
		"tag": "숨은 바코드가 늘어요",
		"note": "비 오는 날엔 다들 서둘러. 연속으로 빠르게 찍으면 팁이 더 붙어.",
		"after": "비 오는 밤인데 잘 버텼네. 그런데 박 할아버지가 이상한 얘기를 하시더라."},
	{"title": "야근족 러시", "customers": 10, "items": Vector2i(2, 4), "hidden": 0.48, "heat": 0.6, "patience": 7.5, "per_item": 2.4,
		"tag": "손님이 몰려와요",
		"note": "목요일 밤엔 근처 회사 야근족이 한꺼번에 와. 정신 바짝!",
		"after": "러시를 버티다니! 새벽 4시 44분쯤 가게 불이 깜빡였다던데... 기분 탓이겠지?"},
	{"title": "깜빡이는 불빛", "customers": 11, "items": Vector2i(2, 5), "hidden": 0.52, "heat": 0.6, "patience": 7.2, "per_item": 2.3,
		"tag": "4시 44분을 조심해요",
		"note": "요즘 4시 44분만 되면 형광등이 깜빡여. 수리 기사는 멀쩡하대.",
		"after": "CCTV에 4시 44분마다 문 앞에 누가 서 있어. 들어오진 않고..."},
	{"title": "고양이의 밤", "customers": 12, "items": Vector2i(3, 5), "hidden": 0.56, "heat": 0.7, "patience": 7.0, "per_item": 2.2,
		"tag": "물건이 많아요",
		"note": "고양이가 오늘따라 계산대에서 안 내려와. 뭔가 알고 있나 봐.",
		"after": "고양이 덕분에 무사했네. 내일은... 그 손님이 들어오는 날이야."},
	{"title": "새벽 4시 44분", "customers": 13, "items": Vector2i(3, 5), "hidden": 0.6, "heat": 0.7, "patience": 6.8, "per_item": 2.1,
		"tag": "마지막 밤",
		"note": "4시 44분 손님이 오면 놀라지 말고, 평소처럼 계산해 줘. 그게 다야.",
		"after": "1주일 동안 고생 많았어. 그 손님, 이제 편히 갔을 거야. 넌 진짜 우리 가게 식구야."},
]
## Endless mode, unlocked after night 7.
const ENDLESS := {"title": "끝없는 밤", "customers": 9999, "items": Vector2i(2, 5), "hidden": 0.55, "heat": 0.6, "patience": 7.0, "per_item": 1.9,
	"tag": "화난 손님 3명까지 버티기", "note": "오늘은 문 닫을 때까지 계속이야. 몇 명이나 받을 수 있을까?", "after": ""}
const HEAT_PATIENCE := 2.5
const HEATABLE := ["bento", "sandwich"]

## Regulars: look = customer art index. likes = product ids they usually buy.
## story[night] = [arrive line, leave line]; lines = generic visits.
const REGULARS := [
	{"name": "김 대리", "look": 0, "likes": ["coffee_can", "bento", "hot_coffee"],
		"lines": ["오늘도 야근이에요...", "캔커피 없으면 못 버텨요", "부장님 몰래 나왔어요"],
		"story": {1: ["오늘도 야근이에요... 계산 부탁해요", "내일은 꼭 칼퇴할 거예요"],
			3: ["부장님이 또 보고서를 엎었어요. 도시락 데워 주세요", "알바님 덕분에 버텨요"],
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
		"story": {3: ["병원 야간 근무 끝났어요. 도시락 데워 주세요", "알바님도 밤샘이죠? 우리 동지네요"],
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
	{"id": "scanner", "name": "고급 스캐너", "desc": "PERFECT 속도 범위가 넓어져요", "cost": [600, 1200, 2000]},
	{"id": "chair", "name": "푹신한 의자", "desc": "손님 인내심 +8%", "cost": [500, 1000, 1800]},
	{"id": "jar", "name": "큰 팁 통", "desc": "받는 팁 +10%", "cost": [700, 1400, 2400]},
	{"id": "treat", "name": "고양이 간식", "desc": "밤마다 한 번, 화나기 직전 손님을 고양이가 달래요", "cost": [1500]},
]
