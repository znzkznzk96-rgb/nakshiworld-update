import json,base64,io,time,urllib.request,pathlib
from PIL import Image
hdr={'Authorization':'Bearer '+open('/tmp/.plk').read().strip(),'Content-Type':'application/json'}
def call(url,data=None):
    r=urllib.request.Request('https://api.pixellab.ai/v2'+url,data=json.dumps(data).encode() if data is not None else None,headers=hdr)
    return json.loads(urllib.request.urlopen(r,timeout=180).read())
bal=lambda:call('/balance')['subscription']['generations']
KEEP=", keep the same design and colors"
M={
"eel":"the fish crossbow soldier raises his crossbow, shoots a big bright bolt far forward with a strong recoil step back, then returns to ready stance",
"crucian":"the stocky fish shield soldier takes a big step forward and pushes his round shield forward, the shield stays round and the same size, then returns to ready stance",
"angler":"the hooded fish mage lifts his lantern forward, then thrusts his other hand forward casting a spell, the lantern stays the same, then returns to ready stance",
"carp":"the stocky fish hammer soldier swings his big war hammer forward in a horizontal sweep with a big step forward, body stays stocky and the same size, then returns to ready stance",
"catfish":"the stocky fish shield soldier takes a big step forward and pushes his round shield forward, the shield stays round and the same size, then returns to ready stance"}
out=pathlib.Path('/home/claude/mon3/mot1b');src=pathlib.Path('/home/claude/mon3/mot1')
for k,motion in M.items():
    if (out/f'{k}.rec.json').exists():continue
    im=Image.open(src/f'{k}_in.png').convert('RGBA');b=io.BytesIO();im.save(b,'PNG')
    req={"first_frame":{"type":"base64","base64":base64.b64encode(b.getvalue()).decode(),"format":"png"},"description":motion+KEEP,"frame_count":8,"seed":20261219,"no_background":True,"direction":"east","view":"side"}
    b0=bal();r=call('/animate-pixminimax',req);jid=r.get('background_job_id')
    for _ in range(90):
        time.sleep(10);s=call(f'/background-jobs/{jid}')
        if s.get('status') in('completed','failed'):break
    if s.get('status')!='completed':print('FAIL',k,str(s)[:200],flush=True);break
    fr=[]
    for i,x in enumerate(s['last_response']['images']):
        d=x['base64'] if isinstance(x,dict) else x
        f=Image.open(io.BytesIO(base64.b64decode(d))).convert('RGBA');fr.append(f);f.save(out/f'{k}_{i:02d}.png')
    time.sleep(4);b1=bal()
    rec={'k':k,'before':b0,'after':b1,'cost':b0-b1,'frames':len(fr)}
    json.dump(rec,open(out/f'{k}.rec.json','w'));print(rec,flush=True)
    if b0-b1!=1:print('COST MISMATCH',flush=True);break
print('DONE',flush=True)
