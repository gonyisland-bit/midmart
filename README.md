# Midnight Mart: Beep!

비 오는 밤 편의점 야간 알바 아케이드 (Godot 4.7, 세로 모바일).

**폰에서 바로 하기:** https://gonyisland-bit.github.io/midmart/

## 하는 법
- 손님이 물건을 툭 던져 줘요. 날아오는 동안 물건이 뒤집히며 돌아요.
- 화면 아래를 누른 채 움직이면 핸드 스캐너의 빨간 줄이 엄지 위를 따라와요.
- 줄이 바코드 위에서 주황색이 될 때 손을 떼면 **삑!**
  - 정면 + 가운데 = PERFECT
- 못 찍고 떨어진 물건은 손님이 다시 던져요(손님 짜증 +). 화난 손님 3명이면 그날 근무 실패.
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

## 빌드
```
godot --headless --path . --export-release "Web" build/web/index.html
godot --headless --path . --export-release "Windows Desktop" build/MidnightMartBeep.exe
```
웹 빌드는 `gh-pages` 브랜치로 올려요.
