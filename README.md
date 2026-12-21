# Midnight Mart: Beep!

비 오는 밤 편의점 야간 알바 아케이드 (Godot 4.7, 세로 모바일).

**폰에서 바로 하기:** https://gonyisland-bit.github.io/midmart/

## 하는 법
- 손님이 물건을 계산대 위로 슥 밀어 줘요. 물건은 계산대의 스캐너 창(빨간 줄) 위를 지나가요.
- 바코드가 빨간 줄 위에 올 때 화면 아무 데나 탭하면 **삑!** 줄 한가운데면 PERFECT.
- 줄을 지나쳐 멈춘 물건은 직접 탭해서 찍어요(손님 짜증 +, PERFECT 없음). 화난 손님 3명이면 그날 근무 실패.
- 설정 > 조작에서 예전 "던지기"(누른 채 조준하고 떼기)로 바꿔 비교할 수 있어요.
- PERFECT 5번 연속이면 **FEVER**: 화면 테두리가 네온으로 빛나고 연속 팁이 두 배.
- 탭을 벗어나거나 앱을 내리면 자동으로 일시정지.
- 7밤 이야기(단골 6명, 4시 44분 손님) → 끝없는 밤. 팁으로 가게 상점 업그레이드.

## 구조
| 파일 | 하는 일 |
|---|---|
| `scenes/shift.gd` | 밤 진행, 손님, 판정, HUD, 저장 |
| `scenes/game/slid_item.gd` | 계산대 위로 밀려오는 상품(시제품 B, 기본 조작) |
| `scenes/game/thrown_item.gd` | 던져진 상품(포물선 비행, 뒤집기, 회전). 설정 > 조작에서 선택 |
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
