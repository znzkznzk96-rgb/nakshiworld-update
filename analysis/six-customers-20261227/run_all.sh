cd /tmp/c6
P=/tmp/c6/v240${1:-b}.pck
bash new.sh c2 rich; LOG=/tmp/c6/c2.log bash go.sh /tmp/c6/sv/c2 $P 240 2.40 540x1320 '{"who":2,"ver":"2.40","seed":5,"shots":"/tmp/c6/s/c2"}'
# 뽑는 도중에 앱이 죽었다가 다시 켠다
for at in 1 20 60; do
bash new.sh c2k rich; LOG=/tmp/c6/c2k.log bash go.sh /tmp/c6/sv/c2k $P 240 2.40 540x1320 "{\"who\":2,\"kill\":true,\"kill_at\":$at,\"ver\":\"2.40\",\"seed\":$at,\"shots\":\"/tmp/c6/s/c2k\"}" | grep "값"
python3 -c "
import json;d=json.load(open('/tmp/c6/sv/c2k/godot/app_userdata/낚시월드/save.json'));print('   $at 장면째 죽은 뒤 저장: 진주',int(d['pearl']),'펫',int(sum(d['pet_hut']['c'].values())),'횟수',int(d['pet_hut']['p']))"
done

# 돌아온 손님
cd /tmp/c6
P=/tmp/c6/v240${1:-b}.pck
rm -rf /tmp/c6/sv/back; mkdir -p /tmp/c6/sv/back
LOG=/tmp/c6/mkb.log bash go.sh /tmp/c6/sv/back /tmp/c6/live238.pck 238 2.38 540x1320 '{"who":0,"kind":"back","run":true,"ver":"2.38","pearl":137,"seed":4,"pets":{"c":{"d_chick":3,"b_hamster":2,"a_owl":1,"s_wisp":2,"ss_golem":1,"c_slime":4},"e":["ss_golem","s_wisp","a_owl"],"l":"s_wisp","f":212,"bg":1,"ao":false,"s":5.6,"p":214,"pt":38},"shots":"/tmp/c6/s/mk_back"}'
cd /tmp/c6
P=/tmp/c6/v240${1:-b}.pck
rm -rf sv/c4; cp -r sv/back sv/c4; rm -f s/c4_*; U=sv/c4/godot/app_userdata/낚시월드
cp $U/save.json /tmp/c6/before.json; python3 away.py sv/c4 9; cp $U/save.json /tmp/c6/before9.json
cp $P $U/upd/next.pck; printf '240|2.40' > $U/upd/next.ver; ls $U/upd
LOG=/tmp/c6/c4.log bash go.sh /tmp/c6/sv/c4 - 0 0 540x1320 '{"who":4,"debug":true,"ver":"2.40","seed":6,"shots":"/tmp/c6/s/c4"}'; ls $U/upd; cat $U/upd/current.ver; echo

# 태블릿, 빗누르는 손님, 처음 온 손님
cd /tmp/c6
P=/tmp/c6/v240${1:-b}.pck
bash new.sh c5 rich; LOG=/tmp/c6/c5.log bash go.sh /tmp/c6/sv/c5 $P 240 2.40 800x1280 '{"who":5,"ver":"2.40","seed":8,"shots":"/tmp/c6/s/c5"}'
cd /tmp/c6
P=/tmp/c6/v240${1:-b}.pck
bash new.sh c6 rich; LOG=/tmp/c6/c6.log bash go.sh /tmp/c6/sv/c6 $P 240 2.40 720x1280 '{"who":6,"ver":"2.40","seed":12,"n":60,"shots":"/tmp/c6/s/c6"}'
cd /tmp/c6
P=/tmp/c6/v240${1:-c}.pck
rm -rf sv/c1; mkdir -p sv/c1; rm -f s/c1_*; LOG=/tmp/c6/c1.log TO=2400 bash go.sh /tmp/c6/sv/c1 $P 240 2.40 540x1320 "{\"who\":1,\"ver\":\"2.40\",\"seed\":${2:-21},\"lag\":0.45,\"miss\":0.12,\"debug\":true,\"limit\":${3:-60},\"shots\":\"/tmp/c6/s/c1\"}" --intro --tour
