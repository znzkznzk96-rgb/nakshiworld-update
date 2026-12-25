#!/bin/bash
# 첫 실행 컷신 미리보기. P=게임 전체 사본(저장소 밖), GODOT=고도 4.4.1 실행 파일
#   preview.sh put                                 고친 그림·소리를 게임과 사본에 넣고 읽어 들이기
#   preview.sh shot <컷 1~5> <시각,시각…> <폴더>      정지 화면(360×720, 한 도트가 1픽셀)
#   preview.sh movie <첫 컷 0~4> <끝 컷> <나올.avi> [1080x2400]   소리까지 녹화
# 폰과 같은 그리기 방식으로 보려면 R=mobile (apt install mesa-vulkan-drivers)
set -e; V=$(cd "$(dirname "$0")/.." && pwd); P=${P:-/home/claude/proj5}; GODOT=${GODOT:-/home/claude/tools/godot/Godot_v4.4.1-stable_linux.x86_64}
export XDG_DATA_HOME=$(mktemp -d); G() { xvfb-run -a -s "-screen 0 1200x2700x24" "$GODOT" --rendering-method ${R:-gl_compatibility} --fixed-fps 30 --path "$P" "$@"; }
case $1 in
put) python3 "$V/install_into_game.py"; rm -rf "$P/art/intro2"; cp -r "$V/../../../game/art/intro2" "$P/art/"; cp "$V/../../../game/addons/reservoir/intro_cutscene.gd" "$P/addons/reservoir/"; cp "$V"/preview/zz_*.gd "$P/tests/"; "$GODOT" --headless --path "$P" --import >/dev/null 2>&1 ;;
shot) G --audio-driver Dummy --script tests/zz_shot.gd -- $(($2-1)) "$4" "$3" 2>&1 | grep "^끝\|SCRIPT ERROR\|Parse Error" ;;
movie) G --resolution ${5:-720x1600} --write-movie "$4" --script tests/zz_movie.gd -- $2 $3 2>&1 | grep "^컷\|^끝\|SCRIPT ERROR\|Parse Error" ;;
esac
