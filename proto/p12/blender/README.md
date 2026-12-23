# 시안 원본 (Blender 5.3)
결과물은 이미 `../art`, `../mesh`에 있어서 게임만 고칠 때는 Blender가 필요 없다. 결과는 `out/`에 나온다.

- `store.py`: 마트. `blender -b -P store.py -- look`은 미리보기, `-- bake`는 빛 굽기(약 90초).
- `chars.py`: 사람을 만드는 도구와 도둑. 색과 부드러운 그늘을 꼭짓점 색에 굽는다. `people.py`: 손님 7명(`-- sheet`는 단체 그림).
- `props.py`: 물건, 스캐너, 손, 봉투. `extra.py`: 배송 트럭과 상자, 유령, 카세트, 미러볼, 캡슐 기계.
- `songs.py`: 댄스타임 여섯 곡을 소리 계산으로 만든다(결과는 `../snd/d_*.ogg`).
- 모델이 바뀌면 `out/*.glb`를 `../art`로 옮기고, `godot --path .. --script figs.gd`로 도감 그림(`art/figs.webp`)을 다시 뽑는다.
- 구운 뒤: `lm_*.npy`를 `sqrt(빛/4)` 값의 PNG로 바꿔 `../art`에 넣고, `godot --headless --path .. --script prep.gd -- <out 폴더>`로 메시를 다시 만든다.
