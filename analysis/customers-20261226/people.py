import json,subprocess,sys,os
P=[
 dict(name="1 게임이 낯선 50대",lag=.62,miss=.18,cards=True,minutes=20,slow=9,patience=4),
 dict(name="2 손이 느린 분",lag=.52,miss=.12,cards=True,minutes=40,slow=6,patience=6),
 dict(name="3 출퇴근 10분씩",lag=.32,miss=.07,cards=True,minutes=20,slow=3),
 dict(name="4 하루 3시간 열심파",lag=.30,miss=.05,cards=True,minutes=180,slow=4,exped=True),
 dict(name="5 손 빠른 고수",lag=.18,miss=.01,cards=True,minutes=120,slow=3,exped=True),
 dict(name="6 도감 수집가",lag=.33,miss=.06,cards=True,minutes=90,slow=6,collector=True),
 dict(name="7 방치형(하루 10분)",lag=.38,miss=.08,cards=True,minutes=10,slow=3),
 dict(name="8 돈벌이 효율파",lag=.28,miss=.04,cards=True,minutes=120,slow=2,share=0.0),
 dict(name="9 병사·탐험파",lag=.34,miss=.07,cards=True,minutes=90,slow=5,exped=True,share=.6),
 dict(name="10 성격 급한 분(설명 안 읽음)",lag=.27,miss=.12,cards=False,minutes=40,slow=1,patience=3),
 dict(name="11 주말에만 4시간",lag=.33,miss=.06,cards=True,minutes=240,slow=5,weekend=True,exped=True),
 dict(name="12 돌아온 유저(4번 낚시터)",lag=.32,miss=.05,cards=True,minutes=60,slow=4,start=3),
]
ex=json.loads(sys.argv[4]) if len(sys.argv)>4 else {}
days=int(sys.argv[1]);pick=[int(x)-1 for x in sys.argv[2].split(',')]
for i in pick:
    p=dict(P[i],**ex,days=days,seed=int(sys.argv[3]) if len(sys.argv)>3 else 7)
    e=dict(os.environ,XDG_DATA_HOME=subprocess.check_output(['mktemp','-d'],text=True).strip())
    o=subprocess.run(['timeout','-k','2','3000','/home/claude/tools/godot/Godot_v4.4.1-stable_linux.x86_64','--headless','--path',os.environ.get('PROJ','/home/claude/psim'),'--script','tests/zz_ps.gd','--',json.dumps(p,ensure_ascii=False)],capture_output=True,text=True,env=e)
    for l in (o.stdout+o.stderr).splitlines():
        if l.startswith('손님') or 'SCRIPT' in l or 'res://tests' in l or 'Parse' in l:print(l,flush=True)
