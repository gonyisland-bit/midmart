# AI 생성 원본 (ElevenLabs, gpt-image-2.5-sunburst, 투명 배경)

Flow: "Midnight Mart sprites" (U1ATziFdz0D73sItj5E0)

| 원본 | generation_id | 게임 파일 (2배 해상도, 게임에선 scale 0.5) |
|---|---|---|
| sheet_items_cat.png | 7JozXpMVsMNET6i5tgv9 | assets/item_milk, item_onigiri, item_chips, item_ramen, cat_full, cat_paw |
| sheet_power.png | KiTNUVGFuv5HsciQSgGz | assets/gen/power_wide, power_slow, power_auto, power_churu |
| scanner_hand.png | o6wfINdJY1mwY5WWdC0B | assets/scanner_hand_long (레이저 끝 = 스프라이트 중심 기준 (-75,-108)) |

cut_*.png = 시트에서 잘라낸 조각. 주의: tools/make_sprites.py를 다시 돌리면 assets/gen/power_*.png가 코드 그림으로 덮어써짐.

## 손님 (2026-12-21)
| 원본 | 만든 곳 | 게임 파일 |
|---|---|---|
| cast_neutral.png | ElevenLabs gpt-image-2.5-sunburst, generation hw4glI8II7pEkacJ10xH | assets/gen/customer_N_normal |
| gem_happy.png / gem_angry.png | Gemini gemini-3-pro-image (cast_neutral 참조 편집, 마젠타 배경) | customer_N_happy / customer_N_angry |
| gem_walk2.png | Gemini gemini-3-pro-image (cast_neutral 참조) | walker_N_0 / walker_N_1 |

자르기: `python -I tools/cut_people.py`. 주의: tools/make_sprites.py를 다시 돌리면 손님·워커 그림도 코드 그림으로 덮어써짐.
앞으로 새 그림은 Gemini API로 만들기.

## 배경 (2026-12-21)
| 원본 | 만든 곳 | 게임 파일 |
|---|---|---|
| gem_bg.png (1536x2752) | Gemini gemini-3-pro-image, bg_mart_old.png(예전 배경)를 참조해 같은 구도로 다시 그림 | assets/bg_mart.png, bg_mart_tall.png(2배), belt_front.png(2배) |

다시 만들기: `python -I tools/make_bg.py`. 벨트 레일 위치는 예전 배경과 0~1px 이내로 일치(게임 좌표 그대로 사용).

## Close-up counter layout (Gemini, gemini-3-pro-image)
- gem_counter.png -> assets/counter_front.png (tools/make_closeup.py): straight-on belt + counter front
- gem_store_back.png -> assets/bg_store_back.png (tools/make_closeup.py): store seen from behind the counter
- gem_arm.png -> assets/gen/arm_sleeve.png, arm_hand_open.png, arm_hand_grab.png (tools/make_arm.py): grey layers tinted in game
- gem_hand_down.png -> assets/gen/cust_hand_open.png, cust_hand_grab.png (tools/make_hand.py): customer hand only (wrist down, fades at wrist), grey, tinted by skin. Replaces the arm (gem_arm.png no longer used).
- gem_thief.png -> assets/gen/thief_0..3.png (tools/make_thief.py): shoplifter event
- gem_pos_bag.png -> assets/gen/pos_terminal.png, bag_empty.png, bag_full.png (tools/make_pos_bag.py)
- gem_counter_top.png -> assets/counter_top.png; gem_items2.png -> assets/gen/goods_*.png (tools/make_counter_items.py): P0 counter prototype
- gem_title.png -> assets/title_art.png; gem_opening.png (panels 2,3) + gem_opening1.png (panel 1, plain moon sign) -> assets/opening_1..3.png (tools/make_front_art.py)
- gem_props.png -> assets/gen/microwave.png, microwave_on.png, tip_jar.png (tools/make_props.py): P2 heat request + tip jar
- gem_scanner_gun.png -> assets/gen/scanner_gun.png (tools/make_gun.py): hand-scanner aim prototype

## 병맛 3D 버전 (2026-12-22, Gemini gemini-3-pro-image)
손님·물건·가게는 이제 코드로 만든 3D 모델이라 위의 픽셀 그림들은 게임에서 쓰지 않아요(원본만 보관, 자르는 도구는 삭제: git 기록 eddf341에 있음).
- toy_logo.png: 예전 로고, 원본만 보관

## 각진 로우폴리 (2026-12-22, Gemini gemini-3-pro-image, 게임 속 모델 사진을 참조)
- poly_icons.png + poly_icons2.png -> assets/ui/*.png (흰 스티커 테두리는 도구가 넣음)
- poly_opening1..3.webp -> assets/opening_1..3.png, poly_icon.webp -> icon.png
- 다시 만들기: `python tools/make_art.py`
- 손님 표정: `python tools/make_faces.py` -> assets/faces.png
- 도감 얼굴 사진: `godot --path . -s tools/shoot_people.gd` -> assets/ui/face_0..8.png (게임 모델을 찍은 것)
- logo_ko.png / logo_en.png -> assets/ui/logo_*.png, web/logo_*.webp, 영어판은 assets/boot_splash.png에도
- poly_icons3.png -> 오늘의 행사 카드 그림(hourglass, magnet, gold, rocket, coins, heart, giant, boxes, calendar, glove)
- assets/ui/cat_*.png: 가게 고양이 모델을 찍은 것 (`tools/shoot_people.gd`)
