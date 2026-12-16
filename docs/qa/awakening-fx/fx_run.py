import json,base64,io,time,urllib.request,pathlib,sys
from PIL import Image
hdr={'Authorization':'Bearer '+open('/tmp/.plk').read().strip(),'Content-Type':'application/json'}
def call(url,data=None):
    r=urllib.request.Request('https://api.pixellab.ai/v2'+url,data=json.dumps(data).encode() if data is not None else None,headers=hdr)
    return json.loads(urllib.request.urlopen(r,timeout=180).read())
bal=lambda:call('/balance')['subscription']['generations']
def run(name,seed,desc,sd):
    out=pathlib.Path('/home/claude/mon3/fx')
    if (out/f'{name}.rec.json').exists():return
    im=Image.open(seed).convert('RGBA');b=io.BytesIO();im.save(b,'PNG')
    req={"first_frame":{"type":"base64","base64":base64.b64encode(b.getvalue()).decode(),"format":"png"},"description":desc,"frame_count":8,"seed":sd,"no_background":True,"direction":"east","view":"side"}
    b0=bal();r=call('/animate-pixminimax',req);jid=r.get('background_job_id')
    for _ in range(90):
        time.sleep(10);s=call(f'/background-jobs/{jid}')
        if s.get('status') in('completed','failed'):break
    if s.get('status')!='completed':print('FAIL',name,str(s)[:200],flush=True);raise SystemExit
    fr=[]
    for i,x in enumerate(s['last_response']['images']):
        d=x['base64'] if isinstance(x,dict) else x
        f=Image.open(io.BytesIO(base64.b64decode(d))).convert('RGBA');fr.append(f);f.save(out/f'{name}_{i:02d}.png')
    time.sleep(4);b1=bal();rec={'k':name,'before':b0,'after':b1,'cost':b0-b1,'frames':len(fr)}
    json.dump(rec,open(out/f'{name}.rec.json','w'));print(rec,flush=True)
    if b0-b1!=1:print('COST MISMATCH');raise SystemExit
if __name__=='__main__':
    run('fx_pharmacist','/home/claude/mon3/fx/pharmacist_seed.png',"the glass potion flask shatters and explodes into a big green toxic splash and cloud that expands outward and then fades away completely",20261230)
    run('carp1_redo','/home/claude/mon3/mot1/carp_in.png',"the stocky fish hammer soldier lifts his big war hammer up and smashes it down forward, the hammer always stays in his hands and never leaves them, body stays stocky and the same size, then returns to ready stance, keep the same design and colors",20261231)
