#!/bin/bash
# show.sh <폴더> <종> <별> <등급> <크기배> <기록> 시각들... : 폰(1080x2640) 크기로 찍는다. RES로 바꿀 수 있다
cd /home/claude/p238; cp /tmp/zzkeep/zz_show.gd tests/; rm -rf "$1"; mkdir -p "$1"
XDG_DATA_HOME=$(mktemp -d) timeout ${TO:-280} xvfb-run -a -s "-screen 0 ${RES:-1080x2640}x24" /home/claude/tools/godot/Godot_v4.4.1-stable_linux.x86_64 --path . --audio-driver Dummy --rendering-method gl_compatibility --resolution ${RES:-1080x2640} --script tests/zz_show.gd -- "$@" 2>&1 | grep -E "SCRIPT ERROR|ERROR:|at: |Parse|표시" | grep -v "vsync\|cleanup\|Leak" | sort | uniq -c | head -${LN:-12}
