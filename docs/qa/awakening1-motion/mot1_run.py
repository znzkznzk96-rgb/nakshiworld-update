import json,base64,io,time,urllib.request,pathlib
from PIL import Image
hdr={'Authorization':'Bearer '+open('/tmp/.plk').read().strip(),'Content-Type':'application/json'}
def call(url,data=None):
    r=urllib.request.Request('https://api.pixellab.ai/v2'+url,data=json.dumps(data).encode() if data is not None else None,headers=hdr)
    return json.loads(urllib.request.urlopen(r,timeout=180).read())
bal=lambda:call('/balance')['subscription']['generations']
KEEP=", keep the same design and colors"
M={
"eel":"the fish crossbow soldier aims and fires his crossbow forward with recoil, then returns to ready stance",
"puffer":"the fish shield soldier lunges forward and slams his big shield forward in a powerful shield bash, then returns to ready stance",
"crucian":"the fish shield soldier lunges forward and bashes with his round shield, then returns to ready stance",
"angler":"the hooded fish mage swings his lantern staff forward in a casting attack, then returns to ready stance",
"flying":"the fish swordsman steps forward and swings his long sword in a big horizontal slash, then returns to ready stance",
"loach":"the fish medic thrusts his arm forward in a strong punching attack with a big step forward, then returns to ready stance",
"healer":"the fish priest thrusts his staff forward casting a spell, leaning forward, then returns to ready stance",
"flounder":"the fish shield soldier lunges forward and slams his tall tower shield forward, then returns to ready stance",
"pharmacist":"the fish alchemist swings his arm and throws a potion forward, then returns to ready stance",
"carp":"the fish hammer soldier raises his big war hammer overhead and smashes it down forward hard, then returns to ready stance",
"catfish":"the fish shield soldier lunges forward and bashes with his round shield, then returns to ready stance",
"herbalist":"the fish druid thrusts his flower staff forward casting a spell, leaning forward, then returns to ready stance",
"rogue":"the fish rogue lunges forward and slashes with both daggers in a quick double slash, then returns to ready stance",
"crescent":"the fish soldier swings his big curved blade forward in a wide slash with a big step forward, then returns to ready stance"}
out=pathlib.Path('/home/claude/mon3/mot1')
for k,motion in M.items():
    if (out/f'{k}.rec.json').exists():continue
    im=Image.open(out/f'{k}_in.png').convert('RGBA');b=io.BytesIO();im.save(b,'PNG')
    req={"first_frame":{"type":"base64","base64":base64.b64encode(b.getvalue()).decode(),"format":"png"},"description":motion+KEEP,"frame_count":8,"seed":20261218,"no_background":True,"direction":"east","view":"side"}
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
