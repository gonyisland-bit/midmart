# Midnight Mart: Beep!

눈 달린 물건의 바코드를 한 줄로 긁는 병맛 3D 편의점 아케이드 (Godot 4.7, 세로 모바일).

**폰에서 바로 하기:** https://midmart.vercel.app

## 하는 법: 한 줄 삑!
- 화면을 누른 채 **손을 떼지 말고** 바코드를 쭉 이어 긁으면 삑삑삑! 길게 이을수록 팁이 커져요(이은 개수 × 개수 × $3). 전부 한 번에 이으면 **한 줄 삑!** 보너스.
- 손님마다 달라요: 하은은 물건을 우르르 쏟고(톡톡 **연타**), 박 할아버지는 아주 천천히 꺼내니 **바구니를 톡톡** 쳐서 털고(꺼내느라 계산대가 빈 동안은 인내심이 안 닳고, 톡톡 치면 기분이 풀려요), 소라는 하트·별 모양으로, 미나는 줄 맞춰 놓아요. 유나는 **셀카** 찍느라 물건 자리를 바꾸고, 꼬마 도윤은 과자를 **몰래 더 올리고**, 축구 삼총사는 셋이서 한꺼번에 쏟아요(큰 연타).
- 가끔 섞여 오는 물건: **황금 삼각김밥**(피버 게이지가 확 참), **흔들린 콜라**(건드리면 한 번 도망), **반값 딱지**(먼저 찍으면 첫 줄 팁 2배).
- 안 틀리고 이어 갈수록 음악에 드럼과 멜로디가 붙고 손님이 들썩여요. 왼쪽 게이지가 차면 **삑 피버** 9초: 조명, 백댄서, 마구 두드리기.
- 손님 얼굴에 레이저를 쏘면 눈을 가리고 싫어해요. 휴대폰·고양이 앞발도 조심. 한 손님에게 3번 실수하면 **쾅!** 하고 물건이 튀어요.
- 별 1개 팁을 못 채우거나 손님 3명이 화나서 가면 그 밤은 다시.
- 밤마다 새로운 것 하나: 휴대폰 → 1+1 → 굴러다니는 물건 → 정전 → 고양이 앞발 → 4시 44분 손님.
- **오늘의 영수증**(3밤 뒤): 날짜마다 모두에게 똑같은 손님 10명. **끝없는 밤**(7밤 뒤): 화난 손님 3명까지.
- 상점은 스캐너 모양(바나나, 생선, 물총), 레이저 색, 삑 소리만 팔아요. 돈으로 쉬워지지 않아요.
- **손님 도감**: 만난 손님 12명의 사진, 한 줄 삑 횟수, 들은 이야기. 한 손님에게 한 줄 삑을 5번 하면 숨은 이야기가 열려요.

## 구조
규칙은 2D 좌표(360×640)로 계산하고, 그림은 뒤에 있는 3D 가게가 그 좌표를 따라가요. 3D 모델은 파일 없이 코드로 만들어요.

| 파일 | 하는 일 |
|---|---|
| `scenes/shift.gd` | 규칙: 밤 진행, 손님, 판정, 팁, 콤보·피버 게이지 |
| `scenes/shift_data.gd` | 상품·밤 7개·단골·도감·상점 데이터(난이도는 여기서) |
| `scenes/orders.gd`, `save_file.gd` | 오늘 올 손님과 물건 정하기, 저장 파일 |
| `scenes/world/world.gd` | 3D 가게: 카메라, 계산대, 백댄서, 조명, 봉투, 바구니 |
| `scenes/world/person.gd` | 손님: 각진 로우폴리 모델 11명+4시 44분 손님+알바생, 표정, 포즈, 춤 |
| `scenes/world/goods.gd`, `kit.gd` | 물건과 스캐너 모델, 모델을 만드는 도구 |
| `scenes/game/stage.gd` | 위쪽 정보, 말풍선, 게이지, 정전, 손님 등장 |
| `scenes/game/spill.gd`, `product.gd` | 쏟아진 물건 배치·움직임·고양이 앞발, 물건 하나 |
| `scenes/game/fever.gd` | 삑 피버 |
| `scenes/game/laser.gd` | 손가락 입력, 레이저, 아래쪽 스캐너 |
| `scenes/game/guide.gd`, `fx.gd` | 첫 손님 안내선 / 글자·불꽃·색종이·흔들림 |
| `scenes/game/bot.gd` | 테스트 봇(쓰는 법은 파일 맨 위) |
| `scenes/card.gd`, `frontend.gd`, `style.gd` | 카드·영수증 / 타이틀·메뉴·상점·도감·설정 / 공통 색과 버튼 |
| `scenes/shift_audio.gd`, `autoload/sound_manager.gd` | 겹쳐지는 배경음악 4겹 / 효과음(코드로 합성) |
| `assets/shaders/` | 면마다 한 색 칠하기, 휘는 팔다리, 표정, 조명 |
| `web/shell.html` | 웹 로딩 화면, 아이폰 소리 켜기 |
| `tools/build_web.py` | 웹 빌드 한 번에: 폰트 줄이기 → 내보내기 → 엔진 소리 버그 수리 → 압축 |
| `tools/make_music.py`, `make_art.py`, `subset_font.py` | 배경음악, 메뉴 그림, 폰트 만들기 |
| `tools/make_faces.py`, `shoot_people.gd` | 손님 표정 그림, 도감 사진(손님 모델을 바꾸면 다시 찍기) |

## 빌드

### 웹 (Vercel)
```
python3 -m pip install fonttools brotli pillow
python3 tools/build_web.py
git add -A && git commit -m "웹 빌드" && git push
```
- 배포: `tools/build_web.py`가 빌드 결과(index.html, index.wasm, index.pck 등과 vercel.json)를 저장소 루트에 복사해요. main에 푸시하면 GitHub와 연결된 Vercel이 바로 다시 배포해요(Vercel CLI 필요 없음).
- 처음 받는 용량 약 10.5MB(엔진 6.9MB + 게임 데이터 3.1MB). 두 번째부터는 서비스 워커 캐시로 바로 시작.
- `index.wasm`·`index.pck`는 미리 brotli로 압축하고 `vercel.json`에서 `Content-Encoding: br`로 보냅니다.
  그래서 `build/web`을 단순 정적 서버(python http.server 등)로 열면 실행되지 않아요. Vercel에서 확인하세요.
- Godot 4.7.2 웹 엔진은 마스터 말고 다른 소리 통로가 있으면 완전히 무음이 돼요. `build_web.py`가 내보낸 `index.js`를 고쳐요(엔진 버전을 바꾸면 여기서 멈추니 다시 확인).
- 폰은 저장해 둔 게임을 먼저 여는데, `web/shell.html`이 시작 전에 새 버전을 확인해서 있으면 바로 바꿔요(인터넷이 없으면 3초 뒤 저장본으로 시작).
- 게임에 한글 문구를 새로 넣었다면 `tools/build_web.py`가 폰트를 다시 만들어 줍니다(fonttools 필요).

### 데스크톱
```
godot --headless --path . --export-release "Windows Desktop" build/MidnightMartBeep.exe
```
