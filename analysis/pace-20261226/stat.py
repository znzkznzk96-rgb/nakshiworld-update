import json,sys,re,statistics as S
def L(t):
    D={}
    for l in open('/tmp/pace/%s.jsonl'%t):
        d=json.loads(l);D.setdefault(d['id'],{})[d['seed']]=d
    return D
def hh(d):
    r={1:0.0}
    for k,v in d['region_t'].items():r[int(k)]=float(re.search(r'([\d.]+)시간',v).group(1))
    return r
def dd(d):return {int(k):int(re.search(r'(\d+)일차',v).group(1)) for k,v in d['region_t'].items()}
if __name__=='__main__':
    ts=sys.argv[1:];ids=sorted({i for t in ts for i in L(t)});base={}
    for i in ids:
        print('손님',i)
        for t in ts:
            D=L(t).get(i)
            if not D:continue
            H=[hh(x) for x in D.values()];Y=[dd(x) for x in D.values()];o=[]
            for k in range(2,7):
                v=[h[k] for h in H if k in h];y=[x[k] for x in Y if k in x]
                if len(v)<len(H):o.append('%d번 [%d/%d 도착]'%(k,len(v),len(H)) if v else '%d번 -'%k);continue
                m=S.mean(v);base.setdefault((i,k),m);o.append('%d번 %.1f±%.1f (%+.1f) %.1f일'%(k,m,S.stdev(v)/len(v)**.5 if len(v)>1 else 0,m-base[(i,k)],S.mean(y)))
            print('   %-9s n=%d'%(t,len(H)),' | '.join(o),'| 뽑기 %.0f'%S.mean([x['pulls'] for x in D.values()]))
