#!/bin/bash
# 낚시터 배경과 이스터에그 도트를 모두 다시 만든다. 결과는 game/art/bg/spots 에 들어간다.
cd "$(dirname "$0")" && OUT=../../game/art/bg/spots && T=$(mktemp -d)
for f in reservoir valley tile_sea rift office space; do python3 $f.py "$T" || exit 1; rm -f "$T"/[0-5].png; done
python3 common.py "$T" && python3 creatures.py "$T" >/dev/null && cp "$T"/*.png $OUT/ && rm -rf "$T" && ls $OUT/*.png | wc -l
