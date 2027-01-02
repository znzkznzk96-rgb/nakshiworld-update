# go.sh <이름> '<덧붙일 값>'  12명(사람 같은 여섯은 씨앗 셋, AI 여섯은 둘) 120일
cd /tmp/ab; export SIM=/tmp/ab/pace_ep.gd PROJ=/home/claude/p248 W=2; rm -f $1.jsonl
python3 /tmp/ab/run.py $1 7,8,9,10,11,12 1,2,3 120 "$2" > $1.out 2>&1
python3 /tmp/ab/run.py $1 1,2,3,4,5,6 1,2 120 "$2" >> $1.out 2>&1
