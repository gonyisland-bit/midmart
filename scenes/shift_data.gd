extends RefCounted
## Static content: products, nights, regulars and their story lines, upgrades.

const ITEMS := [
	{"id": "milk", "name": "바나나우유", "price": 1.80},
	{"id": "onigiri", "name": "삼각김밥", "price": 1.50},
	{"id": "chips", "name": "감자칩", "price": 2.20},
	{"id": "ramen", "name": "컵라면", "price": 1.70},
	{"id": "coffee_can", "name": "캔커피", "price": 1.40},
	{"id": "sandwich", "name": "샌드위치", "price": 3.20},
	{"id": "bento", "name": "도시락", "price": 4.90},
	{"id": "choco", "name": "초코바", "price": 1.20},
	{"id": "water", "name": "생수", "price": 0.90},
	{"id": "hot_coffee", "name": "핫커피", "price": 2.50},
]

## Now and then one of these is among the things. gold = share of the fever gauge it fills,
## shy = hops away the first time you touch it.
const GOLD := {"id": "gold", "name": "황금 삼각김밥", "price": 9.90, "gold": 0.25}
const COLA := {"id": "cola", "name": "흔들린 콜라", "price": 1.60, "shy": true}

## Chapter 1. Each night adds one new thing ("new": it always shows up with the third customer).
## items = (min, max) products per customer; phone / pair / roll / dark / gold / sale / cola = chance per customer; fish = fish the cat needs for a punch; without it the cat stays home;
## patience = multiplier; goals = tips for one, two and three stars (one star passes the night);
## mix = ways a stranger may empty the basket (see STYLES); fever = size of the party gauge (see NEED in shift.gd);
## debut = a way of putting things down that surely comes tonight;
## tune = semitones above C5 the beeps of one stroke climb through.
const NIGHTS := [
	{"title": "첫 출근", "fever": 34, "icon": "milk", "mix": ["drip", "flood"], "debut": "drip", "customers": 8, "items": Vector2i(3, 4), "phone": 0.0, "pair": 0.0, "roll": 0.0, "dark": 0.0, "gold": 0.00, "sale": 0.00, "cola": 0.00, "patience": 1.15, "goals": [325, 700, 1200],
		"new": "", "tag": "한 번에 쭉 이어 긁기", "tune": [7, 9, 12, 14, 16, 19, 21, 24],
		"note": "손님이 물건을 와르르 쏟을 거야. 손가락을 떼지 말고 바코드를 쭉 이어 긁어 봐. 삑삑삑!",
		"after": "단골 부탁은 팁 $35! 같은 손님 도장 3개면 지갑에 $200 더 줄게."},
	{"title": "단골의 밤", "fever": 40, "icon": "phone", "mix": ["flood", "drip", "toss"], "debut": "toss", "customers": 9, "items": Vector2i(3, 5), "phone": 0.45, "pair": 0.0, "roll": 0.0, "dark": 0.0, "gold": 0.15, "sale": 0.00, "cola": 0.00, "patience": 1.0, "goals": [625, 1050, 1700],
		"new": "phone", "tag": "NEW! 손님 휴대폰", "tune": [4, 7, 9, 12, 16, 14, 19, 24],
		"note": "가끔 휴대폰까지 같이 쏟는 손님이 있어. 그건 찍으면 안 돼. 살짝 돌아가.",
		"after": "단골들이 새 알바 칭찬하더라. 팁 모이면 가게 상점에서 스캐너도 바꿔 봐."},
	{"title": "비 오는 밤", "fever": 46, "icon": "pair", "mix": ["flood", "shape", "toss", "tease"], "debut": "tease", "debut_at": 3, "customers": 10, "items": Vector2i(4, 5), "phone": 0.25, "pair": 0.65, "roll": 0.0, "dark": 0.0, "gold": 0.15, "sale": 0.25, "cola": 0.00, "patience": 0.88, "goals": [750, 1350, 2050],
		"new": "pair", "tag": "NEW! 1+1 상품", "tune": [9, 12, 16, 14, 19, 16, 21, 24],
		"note": "비 오는 날은 1+1 행사야. 노란 딱지는 두 개가 한 몸이니까 두 번 찍어. 한 줄로 삑삑 하면 팁을 더 줘.",
		"after": "비 오는 밤인데 잘 버텼네. 그런데 박 할아버지가 이상한 얘기를 하시더라."},
	{"title": "야근족 러시", "fever": 52, "icon": "roll", "mix": ["flood", "drip", "toss", "tease", "whim"], "debut": "whim", "customers": 12, "items": Vector2i(4, 6), "phone": 0.25, "pair": 0.2, "roll": 0.7, "dark": 0.0, "gold": 0.15, "sale": 0.20, "cola": 0.20, "patience": 0.76, "goals": [975, 1600, 2450],
		"new": "roll", "tag": "NEW! 굴러다니는 물건", "tune": [0, 7, 12, 7, 16, 12, 19, 24],
		"note": "목요일 밤엔 야근족이 몰려와. 급하게 쏟아서 물건이 막 굴러다녀. 어디로 갈지 보고 이어.",
		"after": "러시를 버티다니! 새벽 4시 44분쯤 가게 불이 깜빡였다던데... 기분 탓이겠지?"},
	{"title": "깜빡이는 불빛", "fever": 56, "icon": "bulb", "mix": ["flood", "drip", "toss", "tease", "shape"], "customers": 12, "items": Vector2i(4, 6), "phone": 0.25, "pair": 0.2, "roll": 0.2, "dark": 0.45, "gold": 0.15, "sale": 0.20, "cola": 0.25, "patience": 0.68, "goals": [1100, 1750, 2600],
		"new": "dark", "tag": "NEW! 정전", "tune": [0, 4, 7, 11, 12, 16, 19, 23],
		"note": "요즘 형광등이 자꾸 나가. 불이 꺼지면 레이저로 비춰서 찾아. 4시 44분을 조심하고.",
		"after": "CCTV에 4시 44분마다 문 앞에 누가 서 있어. 들어오진 않고..."},
	{"title": "고양이의 밤", "fever": 60, "icon": "paw", "fish": 2, "mix": ["flood", "toss", "tease", "whim", "grid"], "customers": 13, "items": Vector2i(4, 6), "phone": 0.2, "pair": 0.25, "roll": 0.2, "dark": 0.15, "gold": 0.15, "sale": 0.20, "cola": 0.25, "patience": 0.62, "goals": [1225, 1950, 2850],
		"new": "", "tag": "NEW! 고양이도 출근", "tune": [12, 7, 9, 14, 12, 16, 19, 24],
		"note": "오늘은 고양이도 출근했어. 손님들이 주는 생선을 두 마리 먹으면 냥펀치로 물건을 한꺼번에 찍어 줘. 바쁠 때 톡 눌러!",
		"after": "무사히 넘겼네. 내일은... 그 손님이 들어오는 날이야."},
	{"title": "새벽 4시 44분", "fever": 64, "icon": "ghost", "mix": ["flood", "drip", "toss", "tease", "whim"], "customers": 14, "items": Vector2i(5, 7), "phone": 0.25, "pair": 0.3, "roll": 0.3, "dark": 0.25, "gold": 0.15, "sale": 0.20, "cola": 0.25, "patience": 0.61, "goals": [1400, 2250, 3200],
		"new": "", "tag": "첫 주의 마지막 밤", "tune": [9, 12, 11, 16, 14, 17, 21, 24],
		"note": "4시 44분 손님이 오면 놀라지 말고, 평소처럼 계산해 줘. 그게 다야.",
		"after": "1주일 동안 고생 많았어. 그 손님, 이제 편히 갔을 거야. 넌 진짜 우리 가게 식구야. 다음 주도 부탁해!"},
]
## Endless mode, unlocked after night 7: less patience and more things with every customer.
const ENDLESS := {"title": "끝없는 밤", "endless": true, "fever": 56, "icon": "moon", "mix": ["flood", "drip", "toss", "tease", "whim", "shape"], "customers": 9999, "items": Vector2i(4, 6), "phone": 0.25, "pair": 0.25, "roll": 0.25, "dark": 0.2, "gold": 0.15, "sale": 0.20, "cola": 0.25, "patience": 0.68, "goals": [],
	"new": "", "tag": "화난 손님 3명까지 버티기", "tune": [7, 9, 12, 14, 16, 19, 21, 24],
	"note": "오늘은 문 닫을 때까지 계속이야. 몇 명이나 받을 수 있을까?", "after": ""}
## Daily receipt: the same ten customers for everybody on one date.
const DAILY := {"title": "오늘의 영수증", "fever": 56, "icon": "receipt", "mix": ["flood", "drip", "toss", "tease", "whim", "shape"], "customers": 10, "items": Vector2i(4, 6), "phone": 0.3, "pair": 0.3, "roll": 0.25, "dark": 0.2, "gold": 0.20, "sale": 0.25, "cola": 0.25, "patience": 0.68, "goals": [],
	"new": "", "tag": "오늘은 모두에게 같은 손님이 와요", "tune": [4, 7, 9, 12, 14, 16, 19, 24],
	"note": "매일 다른 손님 열 명이야. 몇 번이든 다시 해도 되고, 제일 높은 점수만 남겨 줄게.", "after": "내일은 또 다른 손님들이 와. 출근 도장 잊지 말고!"}
## After the first week the nights go on for good: every week has its own look and seven nights, six with
## a special rule and one with the king of customers. set = what the rule changes.
const WEEKS := ["보랏빛 밤", "비 오는 밤거리", "벚꽃 야시장", "바닷가 편의점", "첫눈 내린 밤", "낙엽의 밤"]
const TWISTS := [
	{"title": "고양이 대소동", "icon": "cat", "tag": "생선 한 마리면 바로 냥펀치!", "set": {"fish": 1, "items": Vector2i(6, 8)}},
	{"title": "1+1 데이", "icon": "pair", "tag": "손님마다 1+1!", "set": {"pair": 1.0}},
	{"title": "톡 쏘는 밤", "icon": "bag", "tag": "콜라가 전부 흔들렸어요", "set": {"cola": 1.0}},
	{"title": "데굴데굴", "icon": "roll", "tag": "다들 막 굴려요", "set": {"roll": 0.9}},
	{"title": "정전의 밤", "icon": "bulb", "tag": "두꺼비집이 또 말썽", "set": {"dark": 0.8}},
	{"title": "셀카 데이", "icon": "phone", "tag": "찰칵 찰칵, 자리가 바뀌어요", "set": {"mix": ["selfie"], "mix_at": 0.8}},
	{"title": "우르르 대방출", "icon": "boxes", "tag": "연타, 또 연타!", "set": {"mix": ["flood", "crowd"], "mix_at": 0.8}},
	{"title": "황금의 밤", "icon": "gold", "tag": "황금 삼각김밥이 쏟아져요", "set": {"gold": 0.8}},
	{"title": "꼬마들의 밤", "icon": "giant", "tag": "하나만 더요! 또 하나만 더요!", "set": {"mix": ["sneak"], "mix_at": 0.8}},
	{"title": "던지기 대회", "icon": "boxes", "tag": "휙휙! 떨어지기 전에 공중에서 삑", "set": {"mix": ["toss"], "mix_at": 0.85}},
	{"title": "변덕의 밤", "icon": "phone", "tag": "줄까 말까, 오늘은 다들 변덕쟁이", "set": {"mix": ["tease", "whim"], "mix_at": 0.85}},
]
const KING := {"title": "왕손님 오는 날", "icon": "trophy", "tag": "마지막 손님은 왕손님! 전부 쓸어 담아요", "set": {"king": true}}
const NOTES := ["이제 나보다 잘하는 것 같은데? 오늘도 부탁해.", "소문 듣고 손님이 더 온대. 삑 소리 크게 부탁해!", "고양이 밥은 내가 줬어. 아마도.", "오늘은 뭔가 좋은 일이 생길 것 같아. 팁이라든가.", "냉장고 소리가 이상하면 톡톡 쳐 줘."]
const AFTERS := ["좋았어! 내일도 부탁해.", "단골이 또 늘었어. 다 네 덕이야.", "고양이도 만족한 얼굴이야.", "이 정도면 전국 1등 야간 알바지."]


## Everything about night n, one after another without end. Harder for five weeks, then it stays there.
static func night(n: int) -> Dictionary:
	if n <= NIGHTS.size():
		return NIGHTS[n - 1]
	var week := (n - 1) / 7
	var day := (n - 1) % 7
	var hard := clampf((week - 1 + day / 7.0) / 5.0, 0.0, 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = week * 977 + 5
	var order := range(TWISTS.size())
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: int = order[i]
		order[i] = order[j]
		order[j] = t
	var twist: Dictionary = KING if day == 6 else TWISTS[order[day]]
	var k := 1.0 + 0.2 * hard
	var c := {"title": twist["title"], "icon": twist["icon"], "tag": twist["tag"], "new": "", "mix": ["flood", "drip", "toss", "tease", "whim", "shape", "selfie", "sneak"], "customers": 12,
		"fever": 56 + int(8 * hard), "items": Vector2i(4, 6) if hard < 0.5 else Vector2i(5, 7), "phone": 0.25, "pair": 0.25, "roll": 0.2, "dark": 0.1, "gold": 0.15, "sale": 0.2, "cola": 0.2,
		"patience": lerpf(0.68, 0.5, hard), "goals": [int(1350 * k / 50.0) * 50, int(2200 * k / 50.0) * 50, int(3200 * k / 50.0) * 50], "tune": NIGHTS[n % 7]["tune"],
		"note": NOTES[n % NOTES.size()], "after": AFTERS[n % AFTERS.size()]}
	c.merge(twist["set"], true)
	return c


## Tonight's special offer: pick one of three before the shift. Only for that night.
const PERKS := [
	{"id": "hourglass", "name": "느긋한 밤", "desc": "손님이 더\n기다려 줘요"},
	{"id": "magnet", "name": "자석 레이저", "desc": "스치기만\n해도 삑"},
	{"id": "gold", "name": "황금 세일", "desc": "황금 김밥이\n자주 와요"},
	{"id": "rocket", "name": "파티 예열", "desc": "파티 게이지\n40% 채우고"},
	{"id": "pair", "name": "1+1 대잔치", "desc": "1+1 많이,\n팁은 두 배"},
	{"id": "coins", "name": "콤보 보너스", "desc": "10콤보마다\n+$40"},
	{"id": "heart", "name": "여분 하트", "desc": "하트 하나\n더 받아요"},
	{"id": "giant", "name": "왕 크니까", "desc": "물건이 커요\n팁 +15%"},
	{"id": "cat", "name": "고양이 직원", "desc": "고양이가 와서\n냥펀치!"},
	{"id": "boxes", "name": "창고 대방출", "desc": "물건 +2개씩\n더 긴 한 줄"},
	{"id": "moon", "name": "달나라 마트", "desc": "둥둥 떠다녀요\n팁 +40%"},
	{"id": "glove", "name": "빠른 손", "desc": "연타 팁이\n두 배"},
]
## First-time line for each thing that can happen on the counter.
const CAPTIONS := {
	"toss": "휙! 떨어지기 전에 공중에서 삑!",
	"tease": "놓는 척! 진짜 놓으면 찍어요",
	"drip": "하나씩 놓아요. 손 떼지 말고 따라가요",
	"whim": "변덕쟁이 손님! 어떻게 줄지 몰라요",
	"flood": "우르르! 톡톡 연타로 찍어요",
	"king": "왕손님이다! 전부 연타로 찍어요",
	"crowd": "셋이서 한꺼번에! 마구 연타해요",
	"selfie": "찰칵! 할 때마다 물건 자리가 바뀌어요",
	"sneak": "꼬마가 더 올려요! 손 떼지 말고 기다려요",
	"basket": "느릿느릿... 바구니를 톡톡 쳐서 털어요",
	"cola": "흔들린 콜라! 한 번 도망가요",
	"sale": "반값 딱지부터 찍으면 첫 줄 팁 2배!",
	"gold": "황금 삼각김밥! 게이지가 확 차요",
	"phone": "휴대폰은 찍지 마세요",
	"pair": "1+1은 두 번 찍어요! 삑, 삑!",
	"roll": "굴러다녀요! 움직임을 보고",
	"dark": "정전! 레이저로 비춰서 찾아요",
}

## How the products get onto the counter: spill (all at once), flood (many small ones, tapping is
## fine), basket (one by one, tap the basket to hurry), shape (laid out as a picture), grid,
## drip (one at a time, on the beat), tease (almost puts it down, takes it back), toss (throws it up:
## scan it before it lands for more), whim (any of those three, thing by thing),
## selfie (keeps moving something for a photo), sneak (adds snacks near the end), crowd (a flood
## that does not stop).
const SNAP := ["찰칵! 이 각도지", "잠깐만요, 한 장 더!", "이거 들고 찰칵!", "필터 뭐 쓰지?"]
const SNEAK := ["이것도요!", "하나만 더요!", "엄마한텐 비밀이에요"]
const TEASE := ["여기요... 는 뻥이고요", "아, 잠깐만요!", "이거 살까 말까...", "줄까 말까?"]
const SNATCH := ["그건 다시 주세요!", "아냐, 자리 바꿀래요", "잠깐, 한 번만 더 보고요"]
const TOSS := ["받아요!", "휙!", "갑니다~!", "자, 하나 둘!"]
const GLARE := ["앗, 눈부셔요!", "제 얼굴엔 바코드 없어요!", "눈! 내 눈!", "저 파는 거 아니에요!"]
const RAGE := ["아 진짜!!", "제대로 좀 찍어요!", "못 참아!!"]

## Regulars: look = customer art index. patience / tip = multipliers, style = how they empty the basket,
## roll = always spills things that roll, habit = shown by their name. likes = product ids they usually buy.
## story[night] = [arrive line, leave line]; lines = generic visits.
const FAVOR_TIP := 35
const STAMP_GOAL := 3
const STAMP_REWARD := 200
const FAVORS := {
	0: ["게이지 절반 전에 한 줄", "오늘은 칼퇴하겠네요!"],
	1: ["절반 전에 우르르 싹쓸이", "이 속도면 시험도 만점!"],
	2: ["공중에서 두 개 찍기", "배송보다 빠르네요!"],
	3: ["모양을 한 줄로 잇기", "예쁜 그림이 됐어요!"],
	4: ["맨 왼쪽부터 한 줄", "순서까지 정확하네요!"],
	5: ["바구니 두 번 도와드리기", "내 손이 다 편하네."],
	10: ["자리 바뀌기 전에 한 줄", "한 컷에 다 담겼어요!"],
	11: ["추가 과자까지 한 줄", "헉, 어떻게 알았어요?"],
	12: ["셋 다 실수 없이 싹쓸이", "해트트릭 성공!"],
}

const REGULARS := [
	{"name": "김 대리", "look": 0, "patience": 0.85, "tip": 1.3, "habit": "급함, 팁 후함", "likes": ["coffee_can", "bento", "hot_coffee"],
		"lines": ["오늘도 야근이에요...", "캔커피 없으면 못 버텨요", "부장님 몰래 나왔어요"],
		"story": {1: ["오늘도 야근이에요... 계산 부탁해요", "내일은 꼭 칼퇴할 거예요"],
			3: ["부장님이 또 보고서를 엎었어요. 도시락이요", "알바님 덕분에 버텨요"],
			5: ["저... 사표 쓸까 봐요", "응원해 줘서 고마워요. 진짜로요"],
			7: ["저 이직했어요! 이제 낮에 다녀요. 마지막 야근 기념!", "가끔 밤에 놀러 올게요"]}},
	{"name": "하은", "look": 1, "patience": 1.0, "tip": 1.0, "style": "flood", "habit": "우르르 쏟음", "likes": ["choco", "ramen", "milk"],
		"lines": ["시험 기간이라 밤새요", "초코바는 제 연료예요", "도서관 문 닫아서 왔어요"],
		"story": {2: ["시험 기간이에요... 오늘 밤새요", "합격하면 한턱낼게요!"],
			4: ["초코바 두 개요. 아니 세 개요", "내일 마지막 시험이에요. 화이팅!"],
			6: ["시험 끝났어요!! 오늘은 그냥 놀러 왔어요", "고양이 사진 찍어도 돼요?"]}},
	{"name": "택배 준호", "look": 2, "patience": 1.0, "tip": 1.1, "roll": true, "toss": true, "habit": "막 던지고 막 굴림", "likes": ["water", "onigiri", "coffee_can"],
		"lines": ["마지막 코스예요", "오늘 물량 장난 아니에요", "잠깐 쉬어 가요"],
		"story": {1: ["배달 마지막 코스예요. 물 하나요", "운전 조심할게요!"],
			3: ["비 와서 길이 미끄러워요", "알바님도 퇴근길 조심해요"],
			5: ["요즘 4시 44분쯤 가게 앞에 누가 서 있던데... 아는 분이에요?", "기분 탓이겠죠?"]}},
	{"name": "소라", "look": 3, "patience": 1.1, "tip": 1.0, "style": "shape", "habit": "예쁘게 늘어놓음", "likes": ["hot_coffee", "sandwich", "milk"],
		"lines": ["마감 전날 밤엔 핫커피죠", "그림 그리다 왔어요", "여기 조명 좋아요"],
		"story": {2: ["마감 전날 밤엔 핫커피죠", "이 가게 분위기, 그려 보고 싶어요"],
			4: ["이 가게 그려도 돼요? 창가 자리가 예뻐서요", "다 그리면 보여 드릴게요"],
			6: ["가게 그림 완성했어요! 그런데 그림 속 문 앞에 누가 서 있더라고요", "제가 그린 기억이 없는데..."]}},
	{"name": "간호사 미나", "look": 4, "patience": 0.95, "tip": 1.2, "style": "grid", "habit": "줄 맞춰 놓음", "likes": ["bento", "water", "sandwich"],
		"lines": ["야간 근무 끝났어요", "병원 앞 편의점은 너무 붐벼서요", "따뜻한 게 먹고 싶어요"],
		"story": {3: ["병원 야간 근무 끝났어요. 따뜻한 커피 있죠?", "알바님도 밤샘이죠? 우리 동지네요"],
			5: ["4시 44분엔 병원도 이상하게 조용해져요", "오늘은 꼭 4시 전에 퇴근하세요"],
			7: ["오늘 그 손님 오죠? 무서워하지 마요. 슬픈 분일 거예요", "잘 배웅해 줘요"]}},
	{"name": "박 할아버지", "look": 5, "patience": 1.35, "tip": 0.9, "style": "basket", "habit": "아주 천천히 꺼냄", "likes": ["milk", "onigiri", "choco"],
		"lines": ["잠이 안 와서 나왔지", "고양이는 잘 있나?", "젊은이 수고가 많아"],
		"story": {1: ["잠이 안 와서 나왔지. 고양이는 잘 있나?", "밤에 혼자 고생이 많아"],
			4: ["이 자리가 옛날엔 작은 구멍가게였어", "그때 주인이... 아니다, 다음에 얘기하지"],
			6: ["그 친구는 매일 4시 44분에 가게 문을 열었지. 마지막 날까지", "오늘은 고양이 간식 내가 사 가지"],
			7: ["오늘은 그 친구가 올 거야. 평소처럼 잘 대해 줘", "고맙네, 젊은이"]}},
	{"name": "셀카 유나", "look": 10, "from": 2, "patience": 1.15, "tip": 1.1, "style": "selfie", "habit": "물건 들고 찰칵", "likes": ["hot_coffee", "milk", "sandwich"],
		"lines": ["여기 조명 맛집이네요", "바코드랑 셀카 찍어도 돼요?", "잠깐, 이거 색감 뭐예요?"],
		"story": {2: ["여기가 요즘 뜨는 편의점이죠? 찰칵!", "올렸어요! 태그 '삑'으로요"],
			5: ["어제 여기서 찍은 셀카요, 뒤에 누가 서 있어요", "저 말고는 아무도 없었는데... 흐릿한 모자 쓴 분이에요"]}},
	{"name": "꼬마 도윤", "look": 11, "from": 3, "patience": 1.1, "tip": 0.9, "style": "sneak", "habit": "몰래 더 올림", "likes": ["choco", "chips", "milk"],
		"lines": ["심부름 왔어요!", "저 혼자 왔어요. 진짜예요", "거스름돈은 제 거예요"],
		"story": {3: ["엄마 심부름이에요. 우유만 사 오래요. 우유만...", "과자는 제가 넣은 거 아니에요!"],
			6: ["모자 쓴 할아버지가 사탕 줬어요. 저기 문 앞에서요", "근데 뒤돌아보니까 없었어요"]}},
	{"name": "축구 삼총사", "look": 12, "from": 4, "patience": 1.0, "tip": 1.0, "style": "crowd", "habit": "셋이서 한꺼번에", "likes": ["water", "ramen", "onigiri"],
		"lines": ["운동 끝! 배고파요!", "다 제가 살게요. 아니, 얘가요", "컵라면 물 어디예요?"],
		"story": {4: ["내일 결승이에요! 오늘은 다 먹어도 된대요", "이기면 트로피 들고 올게요!"],
			7: ["우승했어요!! 근데 트로피가 너무 무거워서 두고 왔어요", "알바님도 우리 팀이에요!"]}},
]
## The customer book: everyone you can meet, in page order. secret opens after "need" one-line beeps.
const SECRET_AT := 5
const BOOK := [
	{"look": 0, "secret": "사무실은 너무 조용해요. 사실 캔커피보다 알바님 '삑' 소리 들으러 와요."},
	{"look": 1, "secret": "쏟는 건 실수가 아니에요. 우르르 소리가 좋아서 일부러 그래요."},
	{"look": 2, "secret": "굴러가는 물건 잡기 시합을 해요. 상대는 바닥인데, 아직 한 번도 못 이겼어요."},
	{"look": 3, "secret": "이 가게를 그린 그림 제목은 '삑'이에요. 상금 타면 반은 바코드 몫이에요."},
	{"look": 4, "secret": "병원 서랍에 여기 영수증을 모아요. 힘든 날 한 장씩 꺼내 봐요."},
	{"look": 5, "secret": "그 친구 가게에서 처음 산 게 우유 한 병이었지. 그래서 지금도 우유를 사."},
	{"look": 10, "secret": "팔로워 중에 제일 열심히 하트를 누르는 분이 사장님이에요. 알바님한텐 비밀이래요."},
	{"look": 11, "secret": "몰래 올린 과자 중 하나는 늘 가게 고양이 이름으로 산 거예요. 먹는 건 저지만요."},
	{"look": 12, "secret": "사실 셋 다 후보 선수예요. 그래도 물건 쏟는 건 우리가 전국 1등이에요."},
	{"look": 6, "name": "비니 손님", "habit": "줄까 말까 변덕쟁이", "secret": "가방 안에 우산이 세 개 있어요. 셋 다 비 오는 날 이 가게에서 샀어요."},
	{"look": 7, "name": "헤드폰 손님", "habit": "박자 맞춰 하나씩", "secret": "이 헤드폰, 음악은 안 나와요. 알바님이 찍는 소리를 듣고 있거든요."},
	{"look": 8, "name": "4시 44분", "habit": "일곱 번째 밤에만", "need": 1, "secret": "가게를 닫던 날 마지막 손님에게 거스름돈을 못 줬대요. 그 손님이 박 할아버지였어요."},
]
## Story visits: night -> [[regular index, position as fraction of the night], ...]
const STORY := {
	1: [[0, 0.15], [2, 0.45], [5, 0.75]],
	2: [[1, 0.2], [3, 0.6], [6, 0.9]],
	3: [[2, 0.2], [4, 0.45], [0, 0.75], [7, 0.9]],
	4: [[5, 0.25], [1, 0.45], [8, 0.65], [3, 0.85]],
	5: [[2, 0.2], [6, 0.35], [0, 0.5], [4, 0.9]],
	6: [[1, 0.2], [7, 0.35], [3, 0.5], [5, 0.75]],
	7: [[0, 0.15], [4, 0.4], [5, 0.6], [8, 0.95]],
}
const GHOST_NIGHT := 7
const GHOST_AT := 0.79   # 4:44 as a fraction of 00:00-06:00
const GHOST_LINES := ["......계산, 해 주세요.", "고마워요. 이제... 갈 수 있겠네요."]
const RANDOM_LOOKS := [6, 7]
const KING_LINES := ["에헴! 여기 있는 거 다 주시오", "훌륭하도다! 거스름돈은 넣어 두시오"]
const RANDOM_ARRIVE := ["이거 계산이요~", "봉투에 담아 주세요", "빨리 좀 부탁해요!", "카드 되죠?", "오늘 비 엄청 오네요", "출출해서 왔어요", "영수증은 버려 주세요"]
const LINES_HAPPY := ["감사합니다~", "수고하세요!", "와, 빠르시네!", "또 올게요~", "좋은 밤 되세요"]
const LINES_ANGRY := ["아 너무 느려요!", "됐어요, 그냥 갈게요", "시간 없는데..."]

## The shop sells looks and sounds, not power: every night stays a fair test.
const SLOTS := [["gun", "스캐너"], ["laser", "레이저 색"], ["voice", "삑 소리"], ["cat", "고양이"]]
const SHOP := [
	{"slot": "laser", "id": "red", "name": "빨강", "desc": "처음 받은 스캐너", "cost": 0},
	{"slot": "laser", "id": "mint", "name": "민트", "desc": "시원한 바다색", "cost": 1200},
	{"slot": "laser", "id": "violet", "name": "보라", "desc": "네온사인 색", "cost": 2500},
	{"slot": "laser", "id": "rainbow", "name": "무지개", "desc": "이을 때마다 색이 바뀜", "cost": 5000},
	{"slot": "gun", "id": "scanner", "icon": "scanner", "name": "기본", "desc": "처음 받은 스캐너", "cost": 0},
	{"slot": "gun", "id": "banana", "icon": "banana", "name": "바나나", "desc": "잘 익었어요", "cost": 1500},
	{"slot": "gun", "id": "fish", "icon": "fish", "name": "생선", "desc": "고양이가 노려요", "cost": 3000},
	{"slot": "gun", "id": "squirt", "icon": "squirt", "name": "물총", "desc": "물은 안 나와요", "cost": 4500},
	{"slot": "voice", "id": "beep", "icon": "milk", "name": "기본 삑", "desc": "편의점 그 소리", "cost": 0},
	{"slot": "voice", "id": "chip", "icon": "console", "name": "오락기", "desc": "동글동글한 전자음", "cost": 800},
	{"slot": "voice", "id": "box", "icon": "musicbox", "name": "오르골", "desc": "맑고 길게 울림", "cost": 1800},
	{"slot": "voice", "id": "meow", "icon": "cat", "name": "야옹", "desc": "고양이가 대신 삑", "cost": 3500},
	{"slot": "cat", "id": "cheese", "icon": "cat_cheese", "name": "치즈", "desc": "처음부터 있던 고양이", "cost": 0},
	{"slot": "cat", "id": "tuxedo", "icon": "cat_tuxedo", "name": "턱시도", "desc": "늘 정장 차림", "cost": 2000},
	{"slot": "cat", "id": "calico", "icon": "cat_calico", "name": "삼색이", "desc": "행운을 부른대요", "cost": 4000},
	{"slot": "cat", "id": "space", "icon": "cat_space", "name": "우주냥", "desc": "어디서 왔을까", "cost": 8000},
]


## The book page of a look.
static func page(look: int) -> Dictionary:
	return BOOK.filter(func(p): return p["look"] == look)[0]


## Name, habit and stories: regulars bring their own, the others have them on their page.
static func person(look: int) -> Dictionary:
	for r in REGULARS:
		if r["look"] == look:
			return r
	return page(look)
