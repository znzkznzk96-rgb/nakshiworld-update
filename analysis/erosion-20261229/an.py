import sys,json;sys.path.insert(0,'/tmp/pads')
import dead_an as D
def load(p):
    R={}
    for l in open(p):
        d=json.loads(l);R.setdefault(d['i'],{})[d['s']]=d
    return R
med=D.med
a=load('/tmp/pads/dead.jsonl');Q=sys.argv[1:]
for t in Q:
    b=load('/tmp/ez/%s.jsonl'%t);print('=====',t)
    tot=[[],[],[],[],[]]
    for i in sorted(b):
        o=[]
        for R in (a,b):
            L3=[];LA=[];h3=[];r4=[];r6=[];cat=[]
            for s in b[i]:
                d=R[i][s];ri=d['r']['ri'];end=d['r']['표지'].get('할 게 없음',[999])[0]
                L=[x for x in D.runs(d) if x[1]<end];L3.append(max([x[0] for x in L if x[3]==3] or [0]));m=max(L) if L else (0,0,0,0);LA.append((m[0],m[3]))
                if '3' in ri and '4' in ri:h3.append(ri['4'][0]-ri['3'][0]);r4.append(ri['4'][1]);cat.append(ri['4'][9]-ri['3'][9])
                r6.append(ri['6'][1] if '6' in ri else 999)
            o.append((med(L3),med(h3),med(r4),med(r6),LA,med(cat)))
        A,B=o;print('%2d %-14s'%(i,a[i][1]['n'][:12]),'3번 메마른 날 %g→%g | 3번 놀이 %.1f→%.1f시간 | 4번 온 날 %g→%g | 6번 %g→%g | 낚은 수 %g→%g'%(A[0],B[0],A[1],B[1],A[2],B[2],A[3],B[3],A[5],B[5]),'| 이제 가장 긴 곳',B[4])
        if i>6:tot[0].append(1-B[0]/A[0]);tot[1].append(B[1]/A[1]-1)
    if tot[0]:print('사람 같은 여섯 평균: 메마른 날 %.0f%% 줄음, 놀이 시간 %+.0f%%'%(100*sum(tot[0])/len(tot[0]),100*sum(tot[1])/len(tot[1])))
    for i in sorted(b):
        r=[d['r'] for d in b[i].values()];n=len(r)
        z=lambda f:sum(f(x) for x in r)/n
        print('  ',i,'구역 열린 날',[x['zday'].get('2',['-'])[0] for x in r],[x['zday'].get('3',['-'])[0] for x in r],'낚은 수 %.0f/%.0f/%.0f'%tuple(z(lambda x:x['zcat'][k]) for k in range(3)),'시간당 벌이 '+'/'.join('%.2f만'%(sum(x['zgold'][k] for x in r)/max(1,sum(x['ztime'][k] for x in r))*3600/1e4) for k in range(3)),'침식 도감 %.0f종'%z(lambda x:x['ZD']),'문지기 %.1f번'%z(lambda x:x['ztry']))
