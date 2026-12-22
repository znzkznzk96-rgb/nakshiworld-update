from an import *
W,T=load(4);B=best(W)
pts=[('1-7',0,6),('1-10',1,9),('2-7',2,16),('2-10',3,19),('3-10',5,29),('4-10',5,39),('4-10',6,39),('5-10',7,49),('6-3',8,52),('6-10',8,59)]
pat=lambda s:''.join(sorted((ro[i] for i in s),key='방공지'.index))
allp=collections.Counter(pat(s) for s in sets)
for nm,s,r in pts:
    b=B[s,r];win=[sets[k] for k in np.where(b)[0]];n=len(win)
    print(f'\n[{nm} {SN[s]}] {n}/455',end=' ')
    pc=collections.Counter(pat(x) for x in win);print('역할:',{p:f'{pc[p]}/{allp[p]}' for p in allp})
    inc=sorted(((sum(i in x for x in win)/91*100,N[i],ro[i]) for i in range(15)),reverse=True)
    print('  포함 시 승률:',' '.join(f'{a}({q}){v:.0f}' for v,a,q in inc))
    # duplicates
    d=W[s,r];dup=0;dn=0
    for a in range(15):
        for e in range(15):
            ps=set(itertools.permutations((a,a,e)));
            if a==e:continue
            dn+=1;dup+=any(d[p] for p in ps)
    print('  같은 병사 2명 조합:',f'{dup}/{dn}','같은 병사 3명:',[N[a] for a in range(15) if d[a,a,a]])
    m=[sum(W[s,r][p] for p in itertools.permutations(x)) for x in win];print('  배치 영향: 이기는 조합의 6배치 중 평균',round(np.mean(m),1),'배치 성공')
# 앞열이 누구냐
for nm,s,r in pts[4:]:
    print(nm,SN[s],'앞열별 승률',' '.join(f'{N[i]}{100*W[s,r,i][~np.eye(15,dtype=bool)].mean():.0f}' for i in np.argsort(-W[s,r].mean(axis=(1,2)))[:8]))
# 병사별 종합(벽 구간: 포함율 평균)
tot=np.zeros(15);cnt=0
for nm,s,r in pts:
    b=B[s,r]
    if 3<b.sum()<452:
        tot+=np.array([np.mean([b[k] for k,x in enumerate(sets) if i in x])/b.mean() for i in range(15)]);cnt+=1
print('\n벽 구간 상대 효용(1=평균):',sorted([(round(t/cnt,2),N[i],ro[i]) for i,t in enumerate(tot)],reverse=True))
# 최상 조합: 최소 성장으로 6-10
for r in (29,39,49,59):
    for s in range(9):
        if B[s,r].any():
            w=[ [N[i] for i in sets[k]] for k in np.where(B[s,r])[0]];print(f'{r//10+1}-10 최소 {SN[s]} {len(w)}개',w[:6]);break
w=W
for r in (9,19,29,39,49,59):
    print(r+1,[ (SN[s],round(float(T[s,r][W[s,r]].mean()),0)) for s in range(9) if W[s,r].any()])
