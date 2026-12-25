#!/bin/bash
# 낚시터 여섯 곳의 배경(새벽·낮·저녁·밤)과 고래·괴물, 비·무지개·불꽃 같은 연출 그림을 모두 다시 만든다(약 3분). 결과는 game/art/bg/spots 에 들어간다.
# 필요한 것: pip install numpy opencv-python-headless numba scipy pillow
# 도트 굵기는 DOT(플립6 화면 픽셀 수, 기본 3). 낚시터 고르기 카드는 cards.gd로 화면을 뜬 뒤 cards.py로 자른다.
cd "$(dirname "$0")" && OUT=../../game/art/bg/spots && python3 common.py $OUT 0:reservoir 1:valley 2:tile_sea 3:rift 4:office 5:space && python3 creatures.py $OUT && python3 moments.py $OUT && rm -rf __pycache__
