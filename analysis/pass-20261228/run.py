import json,subprocess,sys,os,time
from concurrent.futures import ThreadPoolExecutor
g={};exec(open('/tmp/ps/people.py').read().split('ex=json')[0],g);A=g['P'][:]
exec(open('/tmp/ps/people2.py').read().split('ex=json')[0],g);A+=g['P']
tag,ids,seeds,days,ex=sys.argv[1],[int(x) for x in sys.argv[2].split(',')],[int(x) for x in sys.argv[3].split(',')],int(sys.argv[4]),json.loads(sys.argv[5]);W=int(os.environ.get('W','2'))
def one(j):
    i,s=j;t0=time.time();p=dict(A[i-1]);p.update(days=days,seed=s,rest=300);p.update(ex);p['fast']='/tmp/pace/lib_now_%d.json'%i
    d=subprocess.check_output(['mktemp','-d','-p','/tmp/pads'],text=True).strip()
    o=subprocess.run(['timeout','-k','2','900','/home/claude/tools/godot/Godot_v4.4.1-stable_linux.x86_64','--headless','--path','/home/claude/p238','--script','/tmp/pads/pace_ads.gd','--',json.dumps(p,ensure_ascii=False)],capture_output=True,text=True,env=dict(os.environ,XDG_DATA_HOME=d))
    subprocess.run(['rm','-rf',d]);out=o.stdout+o.stderr;q=[l[3:] for l in out.splitlines() if l.startswith('손님 {')]
    if q:open('/tmp/pads/%s.jsonl'%tag,'a').write(json.dumps({'i':i,'s':s,'r':json.loads(q[0])},ensure_ascii=False)+'\n')
    r=json.loads(q[0]) if q else {};print(tag,i,s,{k:(v[1],v[0]) for k,v in r.get('ri',{}).items()},r.get('광고'),r.get('패스'),'%.0f초'%(time.time()-t0),[l[:200] for l in out.splitlines() if 'SCRIPT ERROR' in l or 'Parse Error' in l][:2],flush=True)
with ThreadPoolExecutor(W) as x:list(x.map(one,[(i,s) for s in seeds for i in ids]))
