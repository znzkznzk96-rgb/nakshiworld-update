import numpy as np,json,itertools,collections,sys
c=json.load(open('/home/claude/nakshiworld-update/game/addons/expedition/catalog.json'))['soldiers']
N=[s['name'] for s in c];ro=[{'attack':'공','defense':'방','support':'지'}[s['role']] for s in c]
SN=['1성+0','1성+3','2성+0','2성+3','3성+0','3성+3','각1','각2','초월']
def load(iv):
    W=np.zeros((9,60,15,15,15),bool);T=np.zeros((9,60,15,15,15),np.float32)
    for p in (0,1):
        d=np.fromfile(f'p{p}_{iv}.bin',np.uint8).reshape(-1,60,3375*5)
        for i,s in enumerate(range(p,9,2)):
            W[s]=d[i,:,:3375].reshape(60,15,15,15);T[s]=np.frombuffer(d[i,:,3375:].copy().tobytes(),np.float32).reshape(60,15,15,15)
    return W,T
sets=list(itertools.combinations(range(15),3))
def best(W):# sets x: any order
    out=np.zeros(W.shape[:2]+(455,),bool)
    for k,(a,b,d) in enumerate(sets):
        for p in itertools.permutations((a,b,d)):out[:,:,k]|=W[:,:,p[0],p[1],p[2]]
    return out
if __name__=='__main__':
    for iv in (4,8):
        W,T=load(iv);B=best(W);print('=== iv',iv,'455조합 중 깨는 비율(배치 최적)')
        print('방  '+' '.join(f'{x:>6}' for x in SN))
        for r in range(60):print(f'{r//10+1}-{r%10+1:<3}'+' '.join(f'{100*B[s,r].mean():6.0f}' for s in range(9)))
