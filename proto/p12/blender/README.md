# 시안 원본 (Blender 5.3)
결과물은 이미 `../art`, `../mesh`에 있어서 게임만 고칠 때는 Blender가 필요 없다. 결과는 `out/`에 나온다.

- `store.py`: 마트. `blender -b -P store.py -- look`은 미리보기, `-- bake`는 빛 굽기(약 90초).
- `extra.py`: 박 할아버지, 꼬마 도윤, 장바구니, 배송 트럭과 상자(`chars.py`, `props.py`의 도구를 빌려 씀).
- `chars.py`: 손님과 도둑(`-- fast`는 미리보기 그림 생략). `props.py`: 물건, 스캐너, 손.
- 구운 뒤: `lm_*.npy`를 `sqrt(빛/4)` 값의 PNG로 바꿔 `../art`에 넣고, `godot --headless --path .. --script prep.gd -- <out 폴더>`로 메시를 다시 만든다.
