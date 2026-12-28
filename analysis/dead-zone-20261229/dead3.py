import json,sys
sys.path.insert(0,'/tmp/pads');from dead_an import *
"""낚시터마다: 들어간 날, 마지막으로 장비·시설을 산 날(그 낚시터 값 모으기만 남은 때), 다음 낚시터 날, 그 사이 켠 날·놀이 시간·낚은 수·새것"""
for t in sys.argv[1:]:
    R=load(t);print('==',t)
    for i in sorted(R):
        o=[]
        for sp in (2,3,4,5):
            V=[]
            for d in R[i]:
                r=[b for b in d['r']['BK'] if b[0]==sp]
                if not r or str(sp+1) not in d['r']['ri']:continue
                # 그 낚시터에서 새로 나오거나 살 것의 90%가 끝난 자리
                T=sum(A(b)+B(b) for b in r[:-1]);k=0;c=0
                for k,b in enumerate(r):
                    c+=A(b)+B(b)
                    if c>=.9*T:break
                k+=1
                s=r[k:]
                if not s:continue
                V.append((r[0][1],s[0][1],r[-1][1],len({b[1] for b in s}),len(s)/12,len(r)/12,sum(b[Z+1] for b in s),sum(A(b) for b in s),sum(B(b) for b in s),sum(b[Z+4] for b in s),sum(C(b) for b in s)))
            if V:m=lambda j:sum(v[j] for v in V)/len(V);o.append('%d번 %.0f일에 와서 %.0f일부터 %.0f일까지 메마름(켠 날 %.0f, %.1f/%.1f시간, %.0f마리, 새것 %.0f 산것 %.0f 새 등급칸 %.0f 짜릿 %.0f)'%((sp,)+tuple(m(j) for j in range(11))))
        print(' ',R[i][0]['n'][:14]);[print('     ',x) for x in o]
