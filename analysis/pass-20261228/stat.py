import json,statistics as S,glob,sys
M={1:20,2:40,4:180,5:120,8:120};R={}
for f in glob.glob('/tmp/pads/*.jsonl'):
    t=f.split('/')[-1][:-6]
    for l in open(f):
        d=json.loads(l);r=d['r']
        for k,v in r['ri'].items():R.setdefault((d['i'],int(k)),{}).setdefault(t,{})[d['s']]=v[0]*60/M[d['i']]
        R.setdefault((d['i'],'진주'),{}).setdefault(t,{})[d['s']]=sum(r['진주벌이'].values())
for k in sorted(R,key=str):
    print(M[k[0]],'분 손님',k[1],{t:(round(S.mean(v.values()),1),len(v)) for t,v in R[k].items()})
