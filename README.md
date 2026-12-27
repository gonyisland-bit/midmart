# Midnight Mart: Beep!

눈 달린 물건의 바코드를 한 줄로 긁는 병맛 3D 편의점 아케이드 (Godot 4.7, 세로 모바일).

**폰에서 바로 하기:** https://midmart.vercel.app

## 하는 법: 한 줄 삑!
- 첫 손님은 나란히 놓인 상품 세 개로 시작해요. 노란 원을 따라 왼쪽이나 오른쪽에서 출발해 보세요. 손가락을 뗐다면 남은 상품만 이어도 돼요.
- 한 줄로 끝내면 선이 금색으로 빛나고 이번 손님에게 받은 팁이 표시됩니다.
- 화면을 누른 채 **손을 떼지 말고** 바코드를 쭉 이어 긁으면 삑삑삑! 길게 이을수록 팁이 커져요(이은 개수 × 개수 × $3). 전부 한 번에 이으면 **한 줄 삑!** 보너스.
- 손님마다 달라요: 하은은 물건을 우르르 쏟고(톡톡 **연타**), 박 할아버지는 아주 천천히 꺼내니 **바구니를 톡톡** 쳐서 털고(꺼내느라 계산대가 빈 동안은 인내심이 안 닳고, 톡톡 치면 기분이 풀려요), 소라는 하트·별 모양으로, 미나는 줄 맞춰 놓아요. 유나는 **셀카** 찍느라 물건 자리를 바꾸고, 꼬마 도윤은 과자를 **몰래 더 올리고**, 축구 삼총사는 셋이서 한꺼번에 쏟아요(큰 연타).
- 가끔 섞여 오는 물건: **황금 삼각김밥**(파티 게이지가 확 참), **흔들린 콜라**(건드리면 한 번 도망), **반값 딱지**(먼저 찍으면 첫 줄 팁 2배).
- 손님마다 물건 놓는 법이 달라요: 우르르 쏟기, 줄 맞추기, 굴리기에 더해 **하나씩**(박자 맞춰), **놓는 척**(내밀었다 빼고, 놓은 것도 도로 가져감), **던지기**(떨어지기 전에 공중에서 찍으면 팁 +$12), **변덕**(셋을 섞음).
- 안 틀리고 이어 갈수록 음악에 드럼과 멜로디가 붙고 왼쪽 파티 게이지가 차요. 가득 차면 **마지막 손님 뒤에 마감 파티**가 하룻밤에 딱 한 번 열려요(13초, 춤 하나를 다 같이).
- 한 판은 셔터가 올라가며 시작하고("영업 시작! 손님 9명 · 팁 $650이면 통과") 셔터가 내려오며 끝나요. 위쪽 점은 손님 한 명씩, 노란 점이 지금 손님이에요.
- 손님 얼굴에 레이저를 쏘면 눈을 가리고 싫어해요. 휴대폰은 찍지 말고 돌아가요. 한 손님에게 3번 실수하면 **쾅!** 하고 물건이 튀어요.
- **1+1**은 두 번 찍어요. 찍은 물건은 계산대 옆 종이봉투에 쏙 담기고, 계산이 끝나면 손님이 들고 가요.
- **고양이**는 평소엔 없고 **고양이의 밤**(6일째), 고양이 대소동, 행사 "고양이 직원"을 고른 밤에만 출근해요. 손님이 준 생선을 1~2마리 먹으면 앞발을 들고, 톡 누르면 **냥펀치**로 물건을 최대 7개까지 대신 찍어 줘요.
- 하트 3개가 다 떨어지면 끝. 한 줄 삑 4번 연속이면 하트 하나 회복, 하룻밤에 한 번 이어하기(하루 첫 번째 공짜). 기다려야 하는 에너지는 없어요.
- 밤마다 새로운 것 하나: 휴대폰 → 1+1 → 굴러다니는 물건 → 정전 → 고양이의 밤 → 4시 44분 손님. 둘째 주부터는 **끝없이** 이어져요: 주마다 새 배경, 날마다 특별 규칙, 7일째는 왕손님과 월급날.
- 출근 전에 **오늘의 행사** 카드 셋 중 하나를 골라요(그날 밤만).
- **오늘의 영수증**(3밤 뒤): 날짜마다 모두에게 똑같은 손님 10명. **끝없는 밤**(7밤 뒤): 화난 손님 3명까지.
- 상점은 스캐너 모양(바나나, 생선, 물총), 레이저 색, 삑 소리, 고양이 털옷만 팔아요. 돈으로 쉬워지지 않아요.
- **손님 도감**: 만난 손님 12명의 사진, 한 줄 삑 횟수, 들은 이야기. 한 손님에게 한 줄 삑을 5번 하면 숨은 이야기가 열려요.

## 구조
규칙은 2D 좌표(360×640)로 계산하고, 그림은 뒤에 있는 3D 가게가 그 좌표를 따라가요. 3D 모델은 파일 없이 코드로 만들어요.

| 파일 | 하는 일 |
|---|---|
| `scenes/shift.gd` | 규칙: 밤 진행, 손님, 판정, 팁, 콤보·파티 게이지 |
| `scenes/shift_data.gd` | 상품·밤(8일째부터 자동)·행사·단골·도감·상점 데이터(난이도는 여기서) |
| `scenes/orders.gd`, `save_file.gd` | 오늘 올 손님과 물건 정하기, 저장 파일 |
| `scenes/world/world.gd` | 3D 가게: 카메라, 계산대, 백댄서, 조명, 봉투, 바구니 |
| `scenes/world/person.gd` | 손님: 각진 로우폴리 모델 11명+4시 44분 손님+알바생, 표정, 포즈, 춤 |
| `scenes/world/cat.gd` | 가게 고양이 |
| `scenes/lang.gd` | 영어 글자(한국어가 원본) |
| `scenes/world/goods.gd`, `kit.gd` | 물건과 스캐너 모델, 모델을 만드는 도구 |
| `scenes/game/stage.gd` | 위쪽 정보, 말풍선, 게이지, 정전, 손님 등장 |
| `scenes/game/spill.gd`, `product.gd` | 쏟아진 물건 배치·움직임, 물건 하나 |
| `scenes/game/fever.gd` | 마감 파티(하룻밤 한 번) |
| `scenes/game/shutter.gd` | 셔터: 한 판의 시작과 끝 |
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
- 처음 받는 용량 약 13MB(엔진 6.9MB + 게임 데이터 5.8MB). 두 번째부터는 서비스 워커 캐시로 바로 시작.
- `index.wasm`·`index.pck`는 미리 brotli로 압축하고 `vercel.json`에서 `Content-Encoding: br`로 보냅니다.
  그래서 `build/web`을 단순 정적 서버(python http.server 등)로 열면 실행되지 않아요. Vercel에서 확인하세요.
- Godot 4.7.2 웹 엔진은 마스터 말고 다른 소리 통로가 있으면 완전히 무음이 돼요. `build_web.py`가 내보낸 `index.js`를 고쳐요(엔진 버전을 바꾸면 여기서 멈추니 다시 확인).
- 폰은 저장해 둔 게임을 먼저 여는데, `web/shell.html`이 시작 전에 새 버전을 확인해서 있으면 바로 바꿔요(인터넷이 없으면 3초 뒤 저장본으로 시작).
- 게임에 한글 문구를 새로 넣었다면 `tools/build_web.py`가 폰트를 다시 만들어 줍니다(fonttools 필요).

### 데스크톱
```
godot --headless --path . --export-release "Windows Desktop" build/MidnightMartBeep.exe
```

### iPhone · iPad 공용 앱

P14부터 본 게임은 iOS와 iPadOS 16 이상, 세로 화면을 기준으로 개발합니다. 웹 빌드는 같은 게임의 미리보기와 배포용입니다. iOS 내보내기에는 macOS, Xcode, Godot 4.7.2 iOS 템플릿, Python fonttools가 필요합니다.

```bash
python3 tools/build_ios.py
xcodebuild -project build/ios/MidnightMartBeep.xcodeproj -scheme MidnightMartBeep -configuration Release -destination 'generic/platform=iOS' -derivedDataPath build/ios-derived CODE_SIGNING_ALLOWED=NO build
```

- 생성 경로는 `build/ios/MidnightMartBeep.xcodeproj`입니다. 재생성 시 Xcode에서 수동으로 바꾼 설정은 덮어쓰므로 소스 설정은 `export_presets.cfg`에서 관리합니다.
- 임시 번들 ID는 `com.gonyisland.midnightmartbeep`입니다. 실제 배포 전에 등록된 앱 ID에 맞추고, 환경 변수 `APPLE_TEAM_ID`를 지정하거나 Xcode에서 팀을 선택하세요. 서명과 App Store 업로드는 자동으로 수행하지 않습니다.
- 두 기기에서 시작 문구 여백, 안전 영역, 양방향 첫 줄, 두 번째 손가락 입력, 일시정지와 복귀, 봉투와 마지막 팁, 소리와 진동을 확인합니다. 화면 검토는 기본적으로 헤드리스에서 진행합니다.
