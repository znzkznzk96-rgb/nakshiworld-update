# run3.py <이름> <프로젝트> <일수> <손님,..> <운 시작> <운 수> '<값>' [lib|fast]
import json,subprocess,sys,os
from concurrent.futures import ThreadPoolExecutor
g={};src=open('/tmp/ps/people.py').read().split('ex=json')[0];exec(src,g);A=g['P'][:]
src=open('/tmp/ps/people2.py').read().split('ex=json')[0];exec(src,g);A+=g['P']
tag,proj,days,ids,s0,sn=sys.argv[1],sys.argv[2],int(sys.argv[3]),[int(x) for x in sys.argv[4].split(',')],int(sys.argv[5]),int(sys.argv[6]);ex=json.loads(sys.argv[7]);mode=sys.argv[8]
rule='am' if proj.endswith('AM') else 'now'
def one(j):
    i,seed=j;p=dict(A[i-1]);p.update(ex);p['days']=days;p['seed']=seed
    L='/tmp/pace/lib_%s_%d.json'%(rule,i)
    if mode=='lib':p['lib']=L
    else:p['fast']=L
    e=dict(os.environ,XDG_DATA_HOME=subprocess.check_output(['mktemp','-d','-p','/tmp/pace'],text=True).strip())
    o=subprocess.run(['timeout','-k','2','3000','/home/claude/tools/godot/Godot_v4.4.1-stable_linux.x86_64','--headless','--path',proj,'--script','tests/zz_pf.gd','--',json.dumps(p,ensure_ascii=False)],capture_output=True,text=True,env=e)
    subprocess.run(['rm','-rf',e['XDG_DATA_HOME']])
    r=None
    for l in (o.stdout+o.stderr).splitlines():
        if l.startswith('손님'):r=json.loads(l[l.index('{'):]);r['seed']=seed;r['id']=i
        elif 'SCRIPT' in l or 'res://tests' in l or 'Parse' in l:print(l[:300],flush=True)
    if r is None:print('실패',i,seed,(o.stdout+o.stderr)[-300:],flush=True)
    return r
jobs=[(i,s0+k*10) for k in range(sn) for i in ids]
with ThreadPoolExecutor(2) as x,open('/tmp/pace/%s.jsonl'%tag,'w') as f:
    for r in x.map(one,jobs):
        if r:f.write(json.dumps(r,ensure_ascii=False)+'\n');f.flush()
print('끝',tag,flush=True)
