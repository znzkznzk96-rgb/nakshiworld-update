import json,base64,io,sys,time,urllib.request,pathlib
from PIL import Image
sys.path.insert(0,'/home/claude/mon3');from chdata import D
hdr={'Authorization':'Bearer '+open('/tmp/.plk').read().strip(),'Content-Type':'application/json'}
def call(url,data=None):
    r=urllib.request.Request('https://api.pixellab.ai/v2'+url,data=json.dumps(data).encode() if data is not None else None,headers=hdr)
    return json.loads(urllib.request.urlopen(r,timeout=180).read())
def bal():return call('/balance')['subscription']['generations']
ch=int(sys.argv[1]);out=pathlib.Path(f'/home/claude/mon3/anim{ch}');out.mkdir(exist_ok=True)
for k,(_,motion) in D[ch].items():
    if (out/f'{k}.rec.json').exists():continue
    im=Image.open(f'/home/claude/mon3/base{ch}/{k}.png').convert('RGBA')
    if im.width!=128:im=im.resize((128,128),Image.NEAREST)
    b=io.BytesIO();im.save(b,'PNG')
    req={"first_frame":{"type":"base64","base64":base64.b64encode(b.getvalue()).decode(),"format":"png"},"description":motion,"frame_count":8,"seed":20261215,"no_background":True,"direction":"west","view":"side"}
    b0=bal();r=call('/animate-pixminimax',req);jid=r.get('background_job_id')
    for _ in range(90):
        time.sleep(10);s=call(f'/background-jobs/{jid}')
        if s.get('status') in('completed','failed'):break
    if s.get('status')!='completed':print('FAIL',k,str(s)[:200],flush=True);break
    fr=[]
    for i,x in enumerate(s['last_response']['images']):
        d=x['base64'] if isinstance(x,dict) else x
        f=Image.open(io.BytesIO(base64.b64decode(d))).convert('RGBA');fr.append(f);f.save(out/f'{k}_{i:02d}.png')
    sh=Image.new('RGBA',(128*len(fr),128),(24,30,44,255))
    for i,f in enumerate(fr):sh.alpha_composite(f,(i*128,0))
    sh.save(out/f'{k}_strip.png');b1=bal()
    rec={'k':k,'before':b0,'after':b1,'cost':b0-b1,'frames':len(fr)}
    json.dump(rec,open(out/f'{k}.rec.json','w'));print(rec,flush=True)
    if b1-b0>0 or b0-b1>1:print('COST MISMATCH',flush=True);break
print('DONE',flush=True)
