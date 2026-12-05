import json,base64,urllib.request,sys,pathlib,time
H=open('/tmp/plk_path2').read().strip()
hdr={'Authorization':H,'Content-Type':'application/json'}
out=pathlib.Path('/home/claude/mon2/base9')
def call(url,data=None):
    r=urllib.request.Request('https://api.pixellab.ai/v2'+url,data=json.dumps(data).encode() if data is not None else None,headers=hdr)
    return json.loads(urllib.request.urlopen(r,timeout=180).read())
def bal():return call('/balance')['subscription']['generations']
S="cute simple pixel art enemy like a classic RPG monster, compact clean silhouette, flat colors, very tiny dot eyes, tiny mouth, thick dark outline, low detail, no eye highlights, no text, no gradients, no anti-aliasing, facing left, side view, "
N=[
("n17","a stern serious lifeguard soldier, dark navy shadow body, a whistle in its mouth, narrow sharp white dot eyes, holding a rusty red and white life ring like a round shield, small orange visor cap, two stubby feet, compact silhouette, not a goblin, not an animal"),
]
B=[]
which=sys.argv[1]
items=N if which=='n' else [x for x in B if x[0][1:] in sys.argv[2:]]
size=64 if which=='n' else 128
log=[]
for name,desc in items:
    if (out/f'{name}.png').exists(): print('skip',name);continue
    b0=bal()
    req={"description":S+desc,"image_size":{"width":size,"height":size},"outline":"single color black outline","detail":"low detail","view":"side","direction":"west","no_background":True}
    try:
        resp=call('/create-image-pixen',req)
        (out/f'{name}.png').write_bytes(base64.b64decode(resp['image']['base64']))
        b1=bal();rec={'name':name,'before':b0,'after':b1,'cost':b0-b1,'usage':resp.get('usage')}
        print(json.dumps(rec),flush=True)
        with open(out/'log.jsonl','a') as f:f.write(json.dumps(rec)+'\n')
    except Exception as e:
        body=getattr(e,'read',lambda:b'')()[:300]
        print('STOP',name,repr(e)[:200],body,flush=True);break
