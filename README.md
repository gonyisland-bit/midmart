# Midnight Mart: Beep!

비 오는 밤 편의점 야간 알바 아케이드 (Godot 4.7, 세로 모바일).

**폰에서 바로 하기:** https://midmart.vercel.app

## 하는 법: 한 줄 삑!
- 손님이 장바구니를 계산대에 와르르 쏟아요. 화면을 누른 채 **손을 떼지 말고** 바코드를 쭉 이어 긁으면 삑삑삑!
- 한 번에 길게 이을수록 팁이 커져요(이은 개수 × 개수 × $3). 전부 한 번에 이으면 **한 줄 삑!** 보너스, 연속으로 하면 점점 커져요.
- 같은 물건을 한 줄에서 두 번 지나가거나, 손님 휴대폰·고양이 앞발을 건드리면 줄이 끊기고 손님이 짜증을 내요.
- 별 1개 팁을 못 채우거나 손님 3명이 화나서 가면 그 밤은 다시. 하나씩 톡톡 찍어서는 팁이 모자라요.
- 밤마다 새로운 것 하나: 휴대폰 → 1+1 → 굴러다니는 물건 → 정전 → 고양이 앞발 → 4시 44분 손님.
- **오늘의 영수증**(3밤 뒤): 날짜마다 모두에게 똑같은 손님 10명. **끝없는 밤**(7밤 뒤): 화난 손님 3명까지.
- 가게 상점은 레이저 색과 삑 소리만 팔아요. 돈으로 쉬워지지 않아요.

## 구조
| 파일 | 하는 일 |
|---|---|
| `scenes/shift.gd` | 규칙: 밤 진행, 손님, 한 줄 판정, 팁, 저장 |
| `scenes/shift_data.gd` | 상품·밤 7개·단골·상점 데이터(난이도는 여기서) |
| `scenes/game/stage.gd` | 보이는 것: 가게, 손님, 계산대, 말풍선, 위쪽 정보, 정전 |
| `scenes/game/spill.gd` | 쏟아진 물건 배치·움직임·고양이 앞발·레이저가 지나간 물건 찾기 |
| `scenes/game/product.gd`, `barcode.gd` | 물건 하나, 바코드 |
| `scenes/game/laser.gd` | 손가락 입력, 레이저, 아래쪽 스캐너 |
| `scenes/game/guide.gd` | 첫 손님 때 나오는 따라 긋기 안내선 |
| `scenes/game/fx.gd` | 떠오르는 글자, 불꽃, 화면 흔들림, 멈칫 |
| `scenes/game/bot.gd` | 테스트 봇(쓰는 법은 파일 맨 위) |
| `scenes/card.gd` | 밤 소개 카드, 일시정지, 종이 영수증 |
| `scenes/frontend.gd` | 타이틀, 오프닝, 근무 일지, 상점, 설정 |
| `scenes/shift_audio.gd` | 배경음악·빗소리·볼륨 |
| `scenes/pixel.gd` | 모든 스프라이트가 함께 쓰는 픽셀아트 재질 |
| `autoload/sound_manager.gd` | 효과음 합성·재생(파일 없이 코드로 생성) |
| `web/shell.html` | 웹 로딩 화면(바코드 진행 막대, 네온 로고) |
| `tools/build_web.py` | 웹 빌드 한 번에: 폰트 줄이기 → 내보내기 → 압축 → vercel.json |
| `tools/subset_font.py` | 게임에 쓰는 글자만 남긴 폰트 만들기 |
| `tools/make_oneline_art.py` | 스캐너·휴대폰·고양이 앞발 자르기, 밤 계산대 그리기 |
| `tools/make_app_art.py` | 앱 아이콘·부팅 화면·로딩 배경 만들기 |

## 빌드

### 웹 (Vercel)
```
python3 -m pip install fonttools brotli pillow
python3 tools/build_web.py
git add -A && git commit -m "웹 빌드" && git push
```
- 배포: `tools/build_web.py`가 빌드 결과(index.html, index.wasm, index.pck 등과 vercel.json)를 저장소 루트에 복사해요. main에 푸시하면 GitHub와 연결된 Vercel이 바로 다시 배포해요(Vercel CLI 필요 없음).
- 처음 받는 용량 약 9MB(엔진 6.9MB + 게임 데이터 1.7MB). 두 번째부터는 서비스 워커 캐시로 바로 시작.
- `index.wasm`·`index.pck`는 미리 brotli로 압축하고 `vercel.json`에서 `Content-Encoding: br`로 보냅니다.
  그래서 `build/web`을 단순 정적 서버(python http.server 등)로 열면 실행되지 않아요. Vercel에서 확인하세요.
- 게임에 한글 문구를 새로 넣었다면 `tools/build_web.py`가 폰트를 다시 만들어 줍니다(fonttools 필요).

### 데스크톱
```
godot --headless --path . --export-release "Windows Desktop" build/MidnightMartBeep.exe
```
