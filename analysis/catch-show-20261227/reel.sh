#!/bin/bash
# reel.sh <이름> "<장면들>" : 소리까지 담은 모음 영상
cd /home/claude/p238; cp /tmp/zzkeep/zz_reel.gd tests/; N=$1; rm -f /tmp/film/$N.avi
XDG_DATA_HOME=$(mktemp -d) timeout ${TO:-590} xvfb-run -a -s "-screen 0 ${RES:-540x1320}x24" /home/claude/tools/godot/Godot_v4.4.1-stable_linux.x86_64 --path . --rendering-method gl_compatibility --resolution ${RES:-540x1320} --write-movie /tmp/film/$N.avi --fixed-fps 30 --script tests/zz_reel.gd -- "$2" > /tmp/film/$N.log 2>&1
grep -E "SCRIPT ERROR|ERROR:" /tmp/film/$N.log | sort | uniq -c | head -5; s=$(grep -o "필름 시작 [0-9]*" /tmp/film/$N.log | grep -o "[0-9]*$"); at=$(python3 -c "print($s/30)")
ffmpeg -y -loglevel error -ss $at -i /tmp/film/$N.avi -vf "scale=${W:-540}:-2:flags=lanczos" -r 30 -c:v libx264 -crf ${CRF:-19} -preset fast -pix_fmt yuv420p -c:a aac -b:a 128k -movflags +faststart /tmp/film/$N.mp4; rm -f /tmp/film/$N.avi; ffprobe -v error -show_entries stream=codec_type,duration -of csv=p=0 /tmp/film/$N.mp4; ls -la /tmp/film/$N.mp4 | awk '{print $5}'
