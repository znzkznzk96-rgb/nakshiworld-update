import json,sys
sys.path.insert(0,'/tmp/pads');from tab12 import load
for t in sys.argv[1:]:
    R=load(t)
    for i in sorted(R):
        L=R[i];o=[]
        for a,b in (('0','3'),('3','4'),('4','5'),('5','6')):
            v=[d['r']['ri'][b][0]-(d['r']['ri'][a][0] if a in d['r']['ri'] else 0) for d in L if b in d['r']['ri']];w=[d['r']['ri'][b][1] for d in L if b in d['r']['ri']]
            o.append('%s번 %.1f일 (%.1f시간 걸림, %d/%d)'%(b,sum(w)/len(w),sum(v)/len(v),len(v),len(L)) if v else b+'번 -')
        e=[d['r']['표지']['할 게 없음'][0] for d in L if '할 게 없음' in d['r']['표지']]
        print('%-6s'%t,'%-18s'%L[0]['n'][:12],' | '.join(o),'| 끝 %.1f일 %d/%d'%(sum(e)/len(e),len(e),len(L)) if e else '')
