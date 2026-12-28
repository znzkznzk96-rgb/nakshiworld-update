import json,sys
def load(t):
    R={}
    for l in open('/tmp/pads/%s.jsonl'%t):
        d=json.loads(l)
        if 'n' in d:R.setdefault(d['i'],[]).append(d)
    return R
def dry(d):
    nov=d['r']['nov'];b=c=0;at=0;end=d['r']['day']
    for x in d['days_on']:
        if x>end:break
        if nov.get(str(x),0)==0:
            c+=1
            if c>b:b=c;at=x
        else:c=0
    return b,at
def med(v):v=sorted(v);n=len(v);return (v[n//2]+v[(n-1)//2])/2
INF=999
def cell(L,f):
    v=[f(d) for d in L];v=[INF if x is None else x for x in v];m=med(v);return '  - ' if m>=INF/2 else '%4.0f'%m
def row(L):
    ri=lambda s:(lambda d:d['r']['ri'][s][1] if s in d['r']['ri'] else None);mk=lambda k:(lambda d:d['r']['표지'][k][0] if k in d['r']['표지'] else None)
    c=[cell(L,ri(s)) for s in '23456']+[cell(L,mk(k)) for k in ['3성+3 세 명','초월 세 명','탐험 4-10','탐험 5-10','탐험 6-10','주인6','시설·장비 전부 최대','할 게 없음']]
    return c+['%3.0f'%med([dry(d)[0] for d in L]),'%4.0f'%med([dry(d)[1] for d in L])]
if __name__=='__main__':
    T=[load(t) for t in sys.argv[1:]]
    print('%-22s'%'손님','  2번  3번  4번  5번  6번 3성+3 초월  4장  5장  6장 주인6 시설 끝  | 가장 긴 마름(켠 날), 그 끝')
    for i in sorted({i for R in T for i in R}):
        for t,R in zip(sys.argv[1:],T):
            if i in R:print('%-6s %2d %-20s'%(t,i,R[i][0]['n'][:12]),' '.join(row(R[i])),'(운 %d)'%len(R[i]))
