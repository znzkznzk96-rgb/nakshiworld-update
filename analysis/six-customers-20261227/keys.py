# keys.py <앞 저장> <뒤 저장> : 업데이트 앞뒤 저장을 칸마다 견준다
import json,sys
a,b=[json.load(open(x)) for x in sys.argv[1:3]];out=[]
def walk(x,y,k):
    if isinstance(x,dict) and isinstance(y,dict):
        for q in sorted(set(x)|set(y)):
            if q not in x:out.append((k+'/'+q,'없음',y[q]))
            elif q not in y:out.append((k+'/'+q,x[q],'없음'))
            else:walk(x[q],y[q],k+'/'+q)
    elif isinstance(x,list) and isinstance(y,list) and len(x)==len(y):
        for i,(u,v) in enumerate(zip(x,y)):walk(u,v,k+'/%d'%i)
    elif x!=y:out.append((k,x,y))
walk(a,b,'')
for k,x,y in out:print('  ',k,'|',str(x)[:90],'→',str(y)[:90])
print('달라진 칸',len(out))
