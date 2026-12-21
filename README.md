# Midnight Mart: Beep!

비 오는 밤 편의점 야간 알바 아케이드 (Godot 4.7, 세로 모바일).

**폰에서 바로 하기:** https://gonyisland-bit.github.io/midmart/

## 하는 법
- 손님이 물건을 툭 던져 줘요. 날아오는 동안 물건이 뒤집히며 돌아요.
- 화면 아래를 누른 채 움직이면 핸드 스캐너의 빨간 줄이 엄지 위를 따라와요.
- 줄이 바코드 위에서 주황색이 될 때 손을 떼면 **삑!**
  - 정면 + 가운데 = PERFECT
- 못 찍고 떨어진 물건은 손님이 다시 던져요(손님 짜증 +). 화난 손님 3명이면 그날 근무 실패.
- PERFECT 5번 연속이면 **FEVER**: 화면 테두리가 네온으로 빛나고 연속 팁이 두 배.
- 탭을 벗어나거나 앱을 내리면 자동으로 일시정지.
- 7밤 이야기(단골 6명, 4시 44분 손님) → 끝없는 밤. 팁으로 가게 상점 업그레이드.

## 구조
| 파일 | 하는 일 |
|---|---|
| `scenes/shift.gd` | 밤 진행, 손님, 판정, HUD, 저장 |
| `scenes/game/thrown_item.gd` | 던져진 상품(포물선 비행, 뒤집기, 회전) |
| `scenes/game/scanner.gd` | 핸드 스캐너 조준·발사 |
| `scenes/game/fx.gd` | 떠오르는 글자, 불꽃, 화면 흔들림, 멈칫 |
| `scenes/game/bot.gd` | 테스트 봇(`-- --bot --nights=N --slow=K --shots=DIR`) |
| `scenes/shift_data.gd` | 상품·밤·단골·업그레이드 데이터 |
| `scenes/frontend.gd` | 타이틀, 오프닝, 근무 일지, 상점, 설정 |
| `scenes/shift_audio.gd` | 배경음악·빗소리·볼륨 |
| `scenes/pixel.gd` | 모든 스프라이트가 함께 쓰는 픽셀아트 재질 |
| `autoload/sound_manager.gd` | 효과음 합성·재생(파일 없이 코드로 생성) |
| `web/shell.html` | 웹 로딩 화면(바코드 진행 막대, 네온 로고) |
| `tools/build_web.py` | 웹 빌드 한 번에: 폰트 줄이기 → 내보내기 → 압축 → vercel.json |
| `tools/subset_font.py` | 게임에 쓰는 글자만 남긴 폰트 만들기 |
| `tools/make_app_art.py` | 앱 아이콘·부팅 화면·로딩 배경 만들기 |

## 빌드

### 웹 (Vercel)
```
python3 -m pip install fonttools brotli pillow
python3 tools/build_web.py
cd build/web && npx vercel --prod
```
- 처음 받는 용량 약 9MB(엔진 6.9MB + 게임 데이터 1.7MB). 두 번째부터는 서비스 워커 캐시로 바로 시작.
- `index.wasm`·`index.pck`는 미리 brotli로 압축하고 `vercel.json`에서 `Content-Encoding: br`로 보냅니다.
  그래서 `build/web`을 단순 정적 서버(python http.server 등)로 열면 실행되지 않아요. Vercel에서 확인하세요.
- 게임에 한글 문구를 새로 넣었다면 `tools/build_web.py`가 폰트를 다시 만들어 줍니다(fonttools 필요).

### 데스크톱
```
godot --headless --path . --export-release "Windows Desktop" build/MidnightMartBeep.exe
```
