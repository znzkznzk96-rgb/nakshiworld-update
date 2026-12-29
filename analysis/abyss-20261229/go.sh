cd /tmp/ab; export SIM=/tmp/ab/pace.gd PROJ=/home/claude/p248 W=2; rm -f $1.jsonl
python3 run.py $1 7,8,9,10,11,12 1,2,3 120 "$2" > $1.out 2>&1
python3 run.py $1 1,2,3,4,5,6 1,2 120 "$2" >> $1.out 2>&1
