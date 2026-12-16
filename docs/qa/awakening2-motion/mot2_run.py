import json,base64,io,time,urllib.request,pathlib
from PIL import Image
hdr={'Authorization':'Bearer '+open('/tmp/.plk').read().strip(),'Content-Type':'application/json'}
def call(url,data=None):
    r=urllib.request.Request('https://api.pixellab.ai/v2'+url,data=json.dumps(data).encode() if data is not None else None,headers=hdr)
    return json.loads(urllib.request.urlopen(r,timeout=180).read())
bal=lambda:call('/balance')['subscription']['generations']
KEEP=", keep the same design and colors"
M={
"perch":"the fish knight steps forward and thrusts his golden trident in a long powerful thrust, then returns to ready stance",
"eel":"the fish archer draws his bow and shoots an arrow far forward with a strong recoil, then returns to ready stance",
"puffer":"the fish shield knight takes a big step forward and bashes his big shield forward, the shield stays the same size, then returns to ready stance",
"crucian":"the fish paladin takes a big step forward and bashes his golden shield forward, the shield stays the same size, then returns to ready stance",
"angler":"the hooded fish mage steps forward and swings his lantern staff forward casting a spell, the staff stays in hand, then returns to ready stance",
"flying":"the fish swordsman steps forward and swings his long sword in a big slash, then returns to ready stance",
"loach":"the fish medic steps forward and swings his medical staff forward in a strong attack, the staff stays in hand, then returns to ready stance",
"healer":"the fish priest steps forward and thrusts his crescent staff forward casting a spell, the staff stays in hand, then returns to ready stance",
"flounder":"the fish knight takes a big step forward and slams his tall tower shield forward, the shield stays the same size, then returns to ready stance",
"pharmacist":"the fish alchemist swings his arm and throws a potion flask forward, then returns to ready stance",
"carp":"the stocky fish hammer knight lifts his big war hammer up and smashes it down forward, the hammer always stays in his hands, then returns to ready stance",
"catfish":"the fish knight takes a big step forward and bashes his round shield forward, the shield stays the same size, then returns to ready stance",
"herbalist":"the fish druid steps forward and thrusts his flower staff forward casting a spell, the staff stays in hand, then returns to ready stance",
"rogue":"the fish assassin lunges forward and slashes with his dagger in a quick double slash, then returns to ready stance",
"crescent":"the fish knight takes a big step forward and bashes his crescent shield forward, the shield stays the same size, then returns to ready stance"}
out=pathlib.Path('/home/claude/mon3/mot2')
for k,motion in M.items():
    if (out/f'{k}.rec.json').exists():continue
    im=Image.open(out/f'{k}_in.png').convert('RGBA');b=io.BytesIO();im.save(b,'PNG')
    req={"first_frame":{"type":"base64","base64":base64.b64encode(b.getvalue()).decode(),"format":"png"},"description":motion+KEEP,"frame_count":8,"seed":20261220,"no_background":True,"direction":"east","view":"side"}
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
