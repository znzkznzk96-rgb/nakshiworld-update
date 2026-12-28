cd /tmp/pads; export SIM=/tmp/pads/pace_dead.gd PROJ=/home/claude/p247 W=2
python3 run12b.py dead 7,8,9,10,11,12 1,2,3,4,5,6 120 '{}' > dead.out 2>&1
python3 run12b.py dead 1,2,3,4,5,6 1,2,3 120 '{}' >> dead.out 2>&1
python3 run12b.py deadh 8,9,10,11,12 1,2,3,4,5,6 120 '{"hold":true}' > deadh.out 2>&1
echo 끝 > dead.done
