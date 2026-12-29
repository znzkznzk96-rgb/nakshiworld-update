import json,subprocess,sys,os,time
from concurrent.futures import ThreadPoolExecutor
sys.path.insert(0,'/tmp/pads');from folk12 import person
tag,ids,seeds,days,ex=sys.argv[1],[int(x) for x in sys.argv[2].split(',')],[int(x) for x in sys.argv[3].split(',')],int(sys.argv[4]),json.loads(sys.argv[5]);W=int(os.environ.get('W','2'))
def one(j):
    i,s=j;t0=time.time();p=person(i-1,days,s);p.update(ex)
    d=subprocess.check_output(['mktemp','-d','-p','/tmp/pads'],text=True).strip();f=d+'/p.json';json.dump(p,open(f,'w'),ensure_ascii=False)
    o=subprocess.run(['timeout','-k','2','3000','/home/claude/tools/godot/Godot_v4.4.1-stable_linux.x86_64','--headless','--path',os.environ.get('PROJ','/home/claude/p247'),'--script',os.environ.get('SIM','/tmp/pads/pace_long.gd'),'--',f],capture_output=True,text=True,env=dict(os.environ,XDG_DATA_HOME=d))
    subprocess.run(['rm','-rf',d]);out=o.stdout+o.stderr;q=[l[3:] for l in out.splitlines() if l.startswith('손님 {')]
    if q:open('/tmp/pads/%s.jsonl'%tag,'a').write(json.dumps({'i':i,'s':s,'n':p['name'],'d':days,'days_on':sorted({x[0] for x in p['sess']}),'r':json.loads(q[0])},ensure_ascii=False)+'\n')
    r=json.loads(q[0]) if q else {};print(tag,i,p['name'],s,{k:(v[1],v[0]) for k,v in r.get('ri',{}).items()},'탐험 %s/%s'%(r.get('paid'),r.get('탐험횟수')),'낭비',int(r.get('wasted',0)),'%.0f초'%(time.time()-t0),[l[:200] for l in out.splitlines() if 'SCRIPT ERROR' in l or l.startswith('값') or 'Parse Error' in l][:2],flush=True)
with ThreadPoolExecutor(W) as x:list(x.map(one,[(i,s) for s in seeds for i in ids]))
