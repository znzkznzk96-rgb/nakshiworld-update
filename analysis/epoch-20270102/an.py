import json,sys
sys.path.insert(0,'/tmp/pads');import dead_an as D
def load(p):
    R={}
    for l in open('/tmp/ab/%s.jsonl'%p):d=json.loads(l);R.setdefault(d['i'],{})[d['s']]=d
    return R
med=D.med;a=load('ep0')
for t in sys.argv[1:]:
    b=load(t);print('=====',t);tot=[[],[],[]]
    for i in sorted(b):
        o=[]
        for R in(a,b):
            L5=[];LA=[];h=[];r6=[];cat=[]
            for s in b[i]:
                d=R[i][s];ri=d['r']['ri'];end=d['r']['표지'].get('할 게 없음',[999])[0];L=[x for x in D.runs(d) if x[1]<end]
                if '4' in ri:L5.append(max([x[0] for x in L if x[3]==4] or [0]))
                m=max(L) if L else (0,0,0,0);LA.append((m[0],m[3]))
                if '4' in ri and '5' in ri:h.append(ri['5'][0]-ri['4'][0]);r6.append(ri['5'][1]);cat.append(ri['5'][9]-ri['4'][9])
            o.append((med(L5),med(h),med(r6),med(cat),LA))
        A,B=o;f=lambda v:'-' if v is None else '%g'%round(v,1)
        print('%2d %-12s'%(i,a[i][1]['n'][:11]),'4번 메마른 날 %s→%s | 놀이 %s→%s시간 | 5번 온 날 %s→%s | 4번에서 낚은 수 %s→%s | 이제 긴 곳'%tuple(f(q) for q in(A[0],B[0],A[1],B[1],A[2],B[2],A[3],B[3])),B[4])
        if i>6 and A[0]:tot[0].append(1-B[0]/A[0])
        if A[1] and B[1]:tot[1].append(B[1]/A[1]-1);tot[2].append(B[2]/A[2]-1)
    print('메마른 날 평균 %.0f%% 줄음(사람 같은) | 놀이 시간 %+.0f%% | 5번 온 날 %+.0f%%'%(100*sum(tot[0])/len(tot[0]),100*sum(tot[1])/len(tot[1]),100*sum(tot[2])/len(tot[2])))
    for i in sorted(b):
        r=[d['r'] for d in b[i].values()];n=len(r);hr=lambda k:sum(x['zgold'][k] for x in r)/max(1,sum(x['ztime'][k] for x in r))*3600/1e4
        g=[(x['ri']['6'][2]['fish'],x['ri']['6'][0],x) for x in r if '6' in x['ri']]
        print('  ',i,'구역 열린 날',[x['zday'].get('2',['-'])[0] for x in r],[x['zday'].get('3',['-'])[0] for x in r],'낚은 수 %.0f/%.0f/%.0f'%tuple(sum(x['zcat'][k] for x in r)/n for k in range(3)),'시간당 벌이 %.0f/%.0f/%.0f · 사무실 %.0f만'%tuple(hr(k) for k in (0,1,2,4)),'도감',[x['ZD'] for x in r])
    # 6번 시간당 벌이
    g=t6=0
    for R in(a,b):
        for i in R:
            for d in R[i].values():
                ln=d['r'].get('lines',[])
    print()
