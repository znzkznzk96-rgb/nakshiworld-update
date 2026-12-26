# new.sh <손님 폴더> <바탕 저장> : 바탕 저장을 베껴 새 손님 폴더를 만든다
rm -rf /tmp/c6/sv/$1; cp -r /tmp/c6/sv/$2 /tmp/c6/sv/$1; rm -f /tmp/c6/sv/$1/godot/app_userdata/낚시월드/upd/*; rm -f /tmp/c6/s/$1_*
