import json,subprocess,sys,os
P=[
 dict(name="13 교대근무(6일 30분, 쉬는 날 4시간)",lag=.31,miss=.05,cards=True,minutes=30,plan=[30,30,30,30,30,30,240,240],slow=4,exped=True),
 dict(name="14 초등학생 조카",lag=.42,miss=.22,cards=False,minutes=30,slow=2,patience=3),
 dict(name="15 집안일 사이 한 손",lag=.45,miss=.12,cards=True,minutes=25,slow=10),
 dict(name="16 방어 셋 고집파",lag=.30,miss=.05,cards=True,minutes=120,slow=4,exped=True,share=.5,targets=[11,3,8],only=["defense"]),
 dict(name="17 방어 없는 공격파",lag=.30,miss=.05,cards=True,minutes=120,slow=4,exped=True,share=.5,targets=[0,5,1],only=["attack"]),
 dict(name="18 회복 둘 안전파",lag=.30,miss=.05,cards=True,minutes=120,slow=4,exped=True,share=.5,targets=[11,7,6],only=["defense","support"]),
 dict(name="19 하루 5분 접속",lag=.36,miss=.08,cards=True,minutes=5,slow=3),
 dict(name="20 첫날만 6시간, 그 뒤 15분",lag=.30,miss=.05,cards=True,minutes=15,plan=[360]+[15]*13,slow=4,exped=True),
 dict(name="21 하루 5시간 폐인",lag=.28,miss=.05,cards=True,minutes=300,slow=4,exped=True),
 dict(name="22 느긋한 도감파",lag=.38,miss=.08,cards=True,minutes=60,slow=7,collector=True),
 dict(name="23 5번 낚시터 유저",lag=.32,miss=.05,cards=True,minutes=90,slow=4,start=4,gold=2e7,exped=True),
 dict(name="24 6번 낚시터 고인물",lag=.26,miss=.03,cards=True,minutes=120,slow=3,start=5,gold=3e8,exped=True),
]
ex=json.loads(sys.argv[4]) if len(sys.argv)>4 else {}
days=int(sys.argv[1]);pick=[int(x)-13 for x in sys.argv[2].split(',')]
for i in pick:
    p=dict(P[i],**ex,days=days,seed=int(sys.argv[3]) if len(sys.argv)>3 else 7)
    e=dict(os.environ,XDG_DATA_HOME=subprocess.check_output(['mktemp','-d'],text=True).strip())
    o=subprocess.run(['timeout','-k','2','3000','/home/claude/tools/godot/Godot_v4.4.1-stable_linux.x86_64','--headless','--path',os.environ.get('PROJ','/home/claude/psim'),'--script','tests/zz_ps.gd','--',json.dumps(p,ensure_ascii=False)],capture_output=True,text=True,env=e)
    for l in (o.stdout+o.stderr).splitlines():
        if l.startswith('손님') or 'SCRIPT' in l or 'res://tests' in l or 'Parse' in l:print(l,flush=True)
