import json,base64,io,time,urllib.request,pathlib
from PIL import Image
hdr={'Authorization':'Bearer '+open('/tmp/.plk').read().strip(),'Content-Type':'application/json'}
def call(url,data=None):
    r=urllib.request.Request('https://api.pixellab.ai/v2'+url,data=json.dumps(data).encode() if data is not None else None,headers=hdr)
    return json.loads(urllib.request.urlopen(r,timeout=180).read())
bal=lambda:call('/balance')['subscription']['generations']
KEEP=", keep the same design and colors"
M={
"perch":"the fish spirit steps forward gliding and thrusts his golden trident in a long powerful thrust, then returns to ready floating pose",
"eel":"the fish archer spirit fully draws his bow and shoots a big bright glowing arrow far forward with recoil, then returns to ready pose",
"puffer":"the fish spirit glides forward and bashes his big round shield forward, the shield stays the same size, then returns to ready floating pose",
"crucian":"the fish spirit glides forward and bashes his golden round shield forward, the shield stays the same size, then returns to ready floating pose",
"angler":"the fish spirit glides forward and thrusts his tall staff forward casting a spell, the staff stays in hand, then returns to ready floating pose",
"flying":"the fish spirit glides forward and swings his long slim katana in a big slash, then returns to ready floating pose",
"loach":"the fish spirit glides forward and swings his long staff forward in a strong attack, the staff stays in hand, then returns to ready floating pose",
"healer":"the fish spirit glides forward and thrusts his crescent moon staff forward casting a spell, the staff stays in hand, then returns to ready floating pose",
"flounder":"the fish spirit glides forward and slams his shield forward, the shield stays the same size, then returns to ready floating pose",
"pharmacist":"the fish spirit swings his arm and throws a small potion flask forward, the flask stays small about the size of his hand, then returns to ready floating pose",
"carp":"the fish spirit glides forward and swings his golden war hammer forward in a wide horizontal sweep, the hammer never leaves his hands, then returns to ready floating pose",
"catfish":"the fish spirit glides forward and bashes his round shield forward, the shield stays the same size, then returns to ready floating pose",
"herbalist":"the fish spirit glides forward and thrusts his green staff forward casting a spell, the staff stays in hand, then returns to ready floating pose",
"rogue":"the fish spirit glides forward and slashes with his dagger in a quick double slash, then returns to ready floating pose",
"crescent":"the fish spirit glides forward and bashes his crescent moon shield forward, the shield stays the same size, then returns to ready floating pose"}
out=pathlib.Path('/home/claude/mon3/mot3')
for k,motion in M.items():
    if (out/f'{k}.rec.json').exists():continue
    im=Image.open(out/f'{k}_in.png').convert('RGBA');b=io.BytesIO();im.save(b,'PNG')
    req={"first_frame":{"type":"base64","base64":base64.b64encode(b.getvalue()).decode(),"format":"png"},"description":motion+KEEP,"frame_count":8,"seed":20261223,"no_background":True,"direction":"east","view":"side"}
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
