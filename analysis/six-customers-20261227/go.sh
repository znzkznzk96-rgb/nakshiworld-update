#!/bin/bash
# go.sh <저장 폴더> <설치된 업데이트 pck> <코드> <이름> <창> '<인자>' [--intro --tour] : 2.35 앱에 업데이트를 얹어 켜고 손님을 놀린다
SAVE=$1;PCK=$2;C=$3;N=$4;R=$5;ARG=$6;shift 6
BASE=${BASE:-$(ls /home/claude/cand/235/release-candidate-*/full.pck)}
U="$SAVE/godot/app_userdata/낚시월드/upd";mkdir -p "$U"
[ "$PCK" != "-" ] && { ln -f "$PCK" "$U/current.pck" 2>/dev/null || cp "$PCK" "$U/current.pck";printf '%s|%s' $C $N > "$U/current.ver"; }
cd /tmp/c6;XDG_DATA_HOME=$SAVE timeout ${TO:-1500} xvfb-run -a -s "-screen 0 1200x2700x24" /home/claude/tools/godot/Godot_v4.4.1-stable_linux.x86_64 --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 30 --resolution $R --main-pack "$BASE" --script /tmp/c6/hand.gd -- "$ARG" "$@" > ${LOG:-/tmp/c6/last.log} 2>&1
echo "끝 코드 $?"; grep -v "^$" ${LOG:-/tmp/c6/last.log} | grep "켜짐\|손님\|값\|중단\|SCRIPT ERROR\|Parse Error\|Invalid\|res://\|hand.gd" | head -${LN:-80} | cut -c1-260
