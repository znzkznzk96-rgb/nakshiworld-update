#!/bin/bash
# 새로 그린 컷신 미리보기. P=게임 전체 사본(저장소 밖), GODOT=고도 4.4.1 실행 파일
#   preview.sh put                                 새 그림을 사본에 넣고 읽어 들이기
#   preview.sh shot <컷 1~5> <시각,시각…> <폴더>      정지 화면(360×720, 한 도트가 1픽셀)
#   preview.sh movie <첫 컷 0~4> <끝 컷> <나올.avi> [1080x2400]   소리까지 녹화. OLD=1이면 지금 게임에 있는 컷신
set -e; V=$(cd "$(dirname "$0")/.." && pwd); P=${P:-/home/claude/proj5}; GODOT=${GODOT:-/home/claude/tools/godot/Godot_v4.4.1-stable_linux.x86_64}; N=res://art/intro2/player.gd; [ -n "$OLD" ] && N=res://addons/reservoir/intro_cutscene.gd
export XDG_DATA_HOME=$(mktemp -d); G() { xvfb-run -a -s "-screen 0 1200x2700x24" "$GODOT" --rendering-method gl_compatibility --fixed-fps 30 --path "$P" "$@"; }
case $1 in
put) mkdir -p "$P/art/intro2" "$P/tests"; cp "$V/player.gd" "$V/watch.gd" "$P/art/intro2/"; cp -r "$V"/cut? "$P/art/intro2/"; cp "$V"/preview/zz_*.gd "$P/tests/"; "$GODOT" --headless --path "$P" --import >/dev/null 2>&1 ;;
shot) G --audio-driver Dummy --script tests/zz_shot.gd -- $N $(($2-1)) "$4" "$3" 2>&1 | grep "^끝\|SCRIPT ERROR\|Parse Error" ;;
movie) G --resolution ${5:-720x1600} --write-movie "$4" --script tests/zz_movie.gd -- $N $2 $3 2>&1 | grep "^컷\|^끝\|SCRIPT ERROR\|Parse Error" ;;
esac
