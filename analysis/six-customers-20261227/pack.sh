#!/bin/bash
# pack.sh <이름> : 지금 소스의 스크립트만 CI 후보에 끼워 시험용 업데이트를 만든다(진짜 후보는 CI가 만든다)
bash /tmp/syn10.sh; rm -f /home/claude/p238/tests/zz_*
XDG_DATA_HOME=$(mktemp -d) timeout 600 /home/claude/tools/godot/Godot_v4.4.1-stable_linux.x86_64 --headless --path /home/claude/p238 --export-pack Android /tmp/c6/full_$1.pck > /tmp/c6/export.log 2>&1; echo "내보내기 $?, 오류 $(grep -c 'SCRIPT ERROR\|Parse Error' /tmp/c6/export.log)"
cd /tmp/wt240/automation && python3 -c "
import json,sys;sys.dont_write_bytecode=True;import delta_pack as d
new=d.read_pck(open('/tmp/c6/full_$1.pck','rb').read());old=d.read_pck(open('/tmp/c6/v240.pck','rb').read())
ch=[n for n in new if n.endswith(('.gdc','.json')) and '/tests/' not in n and n in old and old[n]!=new[n]]
for n in ch:old[n]=new[n]
open('/tmp/c6/v240$1.pck','wb').write(d.write_pck(old));print('바꿔 끼운 파일',ch)"
rm -f /tmp/c6/full_$1.pck
