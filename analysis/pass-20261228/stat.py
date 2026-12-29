import json,statistics as S,sys
M={2:40,4:180,8:120};K={2:['3'],8:['4','5'],4:['4','5','6']}
for t in sys.argv[1:]:
    R={}
    try:L=open('/tmp/pads/%s.jsonl'%t)
    except Exception:continue
    for l in L:
        d=json.loads(l);r=d['r'];i=d['i']
        for k in K[i]:
            if k in r['ri']:R.setdefault((M[i],k),[]).append(r['ri'][k][0]*60/M[i])
        R.setdefault((M[i],'광고/일'),[]).append(sum(r['광고'].values())/26)
    print(t,'  '.join('%d분 %s번 %.1f(%d)'%(a,k,S.mean(v),len(v)) for (a,k),v in sorted(R.items(),key=str)))
