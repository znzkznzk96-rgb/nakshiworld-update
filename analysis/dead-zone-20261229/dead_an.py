import json,sys
from collections import defaultdict
def load(t):
    R={}
    for l in open('/tmp/pads/%s.jsonl'%t):
        d=json.loads(l)
        if 'BK' in d['r']:R.setdefault(d['i'],[]).append(d)
    return R
Z=3
def A(b):return b[Z+3]+b[Z+6]+b[Z+9]+b[Z+11]+b[Z+12]+b[Z+18]+b[Z+20]
def B(b):return b[Z+5]+b[Z+21]+b[Z+10]+b[Z+19]
def C(b):return b[Z+13]+b[Z+14]+b[Z+15]+b[Z+17]
def days_on(d):return sorted({b[1] for b in d['r']['BK']})
def byday(d):
    o=defaultdict(lambda:[0,0,0,0,0,0]);
    for b in d['r']['BK']:
        x=o[b[1]];x[0]+=A(b);x[1]+=B(b);x[2]+=C(b);x[3]=b[0];x[4]+=b[Z+1];x[5]+=1
    return o
def runs(d):
    """새로 보는 것이 없던 켠 날이 잇따른 때들: (길이, 첫날, 끝날, 낚시터, 그동안 산 것, 낚은 수)"""
    o=byday(d);L=[];c=[]
    for x in sorted(o):
        if o[x][0]==0:c.append(x)
        else:
            if c:L.append(c)
            c=[]
    if c:L.append(c)
    return [(len(c),c[0],c[-1],o[c[0]][3],sum(o[x][1] for x in c),sum(o[x][4] for x in c)) for c in L]
def med(v):v=sorted(v);n=len(v);return (v[n//2]+v[(n-1)//2])/2 if n else None
if __name__=='__main__':
    for t in sys.argv[1:]:
        R=load(t);print('=====',t)
        for name,ids in (('실제 사람 같은 여섯',range(7,13)),('AI 여섯',range(1,7))):
            ids=[i for i in ids if i in R]
            if not ids:continue
            print('--',name,'| 낚시터·쿼터: 놀이 분, 켠 날, 새것/시간, 산것/시간, 짜릿/시간, 밍밍한 칸%, 같은 물고기 몇 번째, 놓침%, 탐험 짐, 빈 어장 분')
            for sp in range(1,7):
                for q in range(4):
                    M=defaultdict(list)
                    for i in ids:
                        for d in R[i]:
                            r=[b for b in d['r']['BK'] if b[0]==sp]
                            if len(r)<4 or sp<6 and str(sp+1) not in d['r']['ri']:continue
                            s=r[len(r)*q//4:len(r)*(q+1)//4];h=len(s)/12
                            M['min'].append(len(s)*5);M['days'].append(len({b[1] for b in s}));M['A'].append(sum(map(A,s))/h);M['B'].append(sum(map(B,s))/h);M['C'].append(sum(map(C,s))/h)
                            M['flat'].append(100*sum(1 for b in s if A(b)==0 and B(b)==0)/len(s));ca=sum(b[Z+1] for b in s);M['nth'].append(sum(b[-2] for b in s)/max(1,ca));M['lost'].append(100*sum(b[Z+2] for b in s)/max(1,sum(b[Z] for b in s)));M['xl'].append(sum(b[Z+8] for b in s));M['e'].append(sum(b[-3] for b in s)/60)
                    if M['min']:
                        a=lambda k:sum(M[k])/len(M[k]);print('  %d번 %d/4 (%2d)'%(sp,q+1,len(M['min'])),'%5.0f분 %5.1f일 | 새것 %5.1f 산것 %5.1f 짜릿 %5.1f | 밍밍 %3.0f%% | %4.0f번째 | 놓침 %2.0f%% 탐험짐 %4.1f 빈어장 %3.0f분'%tuple(a(k) for k in ('min','days','A','B','C','flat','nth','lost','xl','e')))
        print('-- 손님마다: 가장 긴 마름(켠 날 수, 언제, 어디), 첫 벽(사흘)')
        for i in sorted(R):
            W=[];F=[]
            for d in R[i]:
                L=runs(d);end=d['r']['표지'].get('할 게 없음',[999])[0];L=[x for x in L if x[1]<end]
                if L:W.append(max(L))
                f=[x for x in L if x[0]>=3]
                F.append(f[0] if f else None)
            f=[x for x in F if x]
            print('  %-16s'%R[i][0]['n'][:14],'긴 마름',[(w[0],'%d~%d일'%(w[1],w[2]),'%d번'%w[3],'산 것 %d'%w[4],'%d마리'%w[5]) for w in W[:4]],'| 첫 벽',[('%d일'%x[1],'%d번'%x[3],x[0]) if x else '-' for x in F])
