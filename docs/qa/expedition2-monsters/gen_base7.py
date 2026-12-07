import json,base64,urllib.request,sys,pathlib,time
H=open('/tmp/plk_path2').read().strip()
hdr={'Authorization':H,'Content-Type':'application/json'}
out=pathlib.Path('/home/claude/mon2/base7')
def call(url,data=None):
    r=urllib.request.Request('https://api.pixellab.ai/v2'+url,data=json.dumps(data).encode() if data is not None else None,headers=hdr)
    return json.loads(urllib.request.urlopen(r,timeout=180).read())
def bal():return call('/balance')['subscription']['generations']
S="cute simple pixel art enemy like a classic RPG monster, compact clean silhouette, flat colors, very tiny dot eyes, tiny mouth, thick dark outline, low detail, no eye highlights, no text, no gradients, no anti-aliasing, facing left, side view, "
N=[
("n04","a round beach ball with yellow, red and blue panels, two short stubby legs with small feet, tiny dot eyes and tiny mouth on the front"),
("n09","a simple round white ghost blob with smooth wavy bottom edge, no legs, no tail, a pink swim cap on top of its head, tiny dot eyes, tiny mouth"),
("n10","a simple round white ghost blob with smooth wavy bottom edge, no legs, no tail, a pink swim cap and a small teal snorkel, tiny angry dot eyes, tiny mouth"),
("n11","a simple small dark blue round shadow blob with two stubby feet, small orange swim goggles pushed up on its forehead, tiny dot eyes, tiny mouth"),
("n12","a simple small dark blue round shadow blob with two stubby feet, small orange swim goggles on its forehead, a small spiky fin on its head, tiny angry dot eyes, tiny mouth"),
("n14","a large purple glove-like hand with five fingers with small claws coming out of a round gray drain cover, hand only, tiny angry dot eyes on the palm, teal drips"),
("n17","an upright dirty gray string mop with a yellow wooden handle, tiny dot eyes and tiny mouth on the mop head, two small feet, small teal puddle, no animal ears"),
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
