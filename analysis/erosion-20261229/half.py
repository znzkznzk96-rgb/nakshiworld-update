# 엄격한 셈: 침식 물고기 새 종을 절반만 새것으로 쳤을 때의 메마른 날, 그리고 3구역과 4번의 시간당 벌이
import json,random,sys
sys.path.insert(0,'/tmp/pads');import dead_an as D
sys.path.insert(0,'/tmp/ez')
def load(p):
    R={}
    for l in open(p):d=json.loads(l);R.setdefault(d['i'],{})[d['s']]=d
    return R
a=load('/tmp/pads/dead.jsonl');b=load('/tmp/ez/zs.jsonl');Z=3
def dry(d,k):
    r=random.Random(1);o={}
    for x in d['r']['BK']:
        if x[0]!=3:continue
        new=D.A(x)
        if k<1:
            n=x[Z+3];new=new-n+sum(r.random()<k for _ in range(n))
        o[x[1]]=o.get(x[1],0)+new
    best=c=0
    for t in sorted(o):
        c=c+1 if o[t]<=0 else 0;best=max(best,c)
    return best
T=[[],[]]
for i in range(7,13):
    m=lambda R,k:D.med([dry(R[i][s],k) for s in b[i]]);x=(m(a,1),m(b,1),m(b,.5));print(a[i][1]['n'][:12],'지금 %g → %g, 절반만 새것으로 치면 %g'%x);T[0].append(1-x[1]/x[0]);T[1].append(1-x[2]/x[0])
print('줄어든 비율 평균 %.0f%%, 절반 셈 %.0f%%'%tuple(100*sum(t)/6 for t in T))
g=[0,0]
for i in b:
    for d in b[i].values():
        ri=d['r']['ri']
        if '4' in ri and '5' in ri:g[0]+=ri['5'][2]['fish']-ri['4'][2]['fish'];g[1]+=ri['5'][0]-ri['4'][0]
print('4번 시간당 물고기 벌이 %.0f만'%(g[0]/g[1]/1e4),'3구역 %.0f만'%(sum(d['r']['zgold'][2] for i in b for d in b[i].values())/max(1,sum(d['r']['ztime'][2] for i in b for d in b[i].values()))*3600/1e4))
for sp in(3,):
    for n,R in(('지금',a),('침식',b)):
        V=[x[-2]/max(1,x[Z+1]) for i in range(7,13) for s in b[i] for x in R[i][s]['r']['BK'] if x[0]==3];print(n,'같은 물고기 평균 %.0f번째'%(sum(V)/len(V)))
