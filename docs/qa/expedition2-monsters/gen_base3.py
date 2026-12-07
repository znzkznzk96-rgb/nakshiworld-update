import json,base64,urllib.request,sys,pathlib,time
H=open('/tmp/plk_path2').read().strip()
hdr={'Authorization':H,'Content-Type':'application/json'}
out=pathlib.Path('/home/claude/mon2/base3')
def call(url,data=None):
    r=urllib.request.Request('https://api.pixellab.ai/v2'+url,data=json.dumps(data).encode() if data is not None else None,headers=hdr)
    return json.loads(urllib.request.urlopen(r,timeout=180).read())
def bal():return call('/balance')['subscription']['generations']
S="cute kitschy pixel art mascot enemy for a 2D RPG, chibi cartoon style, big round glossy eyes with white highlights, simple adorable face, bold saturated candy colors, thick black outline, flat cel shading, full body centered, facing left, side view, no text, no gradients, no anti-aliasing, "
N=[
("n01","a cute inflatable red and white striped donut swim ring with a tiny smile, no arms, no legs"),
("n02","a cute inflatable swim ring with yellow and teal stripes and small orange spikes, cheeky grin, no arms, no legs"),
("n03","a cute ice cube with pastel blue and pink ice, rosy cheeks, tiny sparkles, no arms, no legs"),
("n04","a cute flying beach ball with colorful panels and little white wings, no legs"),
("n05","a cute puffed up round blowfish balloon, mint green, small orange spikes, pouty face, no arms, no legs"),
("n06","a cute crab wearing a white and aqua tile shell like a helmet, coral red claws raised"),
("n07","a cute big crab with giant scissor claws and an orange shell"),
("n08","a cute chunky golem made of white and aqua pool tiles with yellow stripes"),
("n09","a cute ghost wearing a pink swim cap, white sheet ghost body with a wavy tail, blushing cheeks, no legs"),
("n10","a cute ghost wearing a pink swim cap and round orange swim goggles, lavender sheet ghost body with a wavy tail, no legs"),
("n11","a cute round one-eyed blob with one huge orange swim goggle lens as its eye, dark teal body, tiny feet"),
("n12","a cute round one-eyed blob with a cracked orange goggle eye and little purple tentacles, dark teal"),
("n13","a cute purple cartoon hand popping out of a round floor drain, only a hand with big round eyes on its palm, no body, round metal drain grate"),
("n14","two cute purple cartoon hands popping out of a floor drain with big round eyes on the palms, rusty drain cover, no body"),
("n15","a cute silver pool ladder standing on its two rails like feet, big round eyes between the rungs, little smile, orange rust spots"),
("n16","a cute rusty pool ladder with small robot arms and joints, silver and orange rust"),
("n17","a cute dirty green mop with a stringy mop head body, eyes peeking through the strings, yellow handle as a tail"),
("n18","a cute floating jellyfish with a pink and purple glowing dome head and short wiggly tentacles"),
]
B=[
("b3R","a cute giant water droplet made of a few large smooth glossy blue bubbles, one pink bubble, white highlights"),
]
which=sys.argv[1]
items=N if which=='n' else [x for x in B if x[0][1:] in sys.argv[2:]]
size=64 if which=='n' else 128
log=[]
for name,desc in items:
    if (out/f'{name}.png').exists(): print('skip',name);continue
    b0=bal()
    req={"description":S+desc,"image_size":{"width":size,"height":size},"outline":"single color black outline","detail":"medium detail","view":"side","direction":"west","no_background":True}
    try:
        resp=call('/create-image-pixen',req)
        (out/f'{name}.png').write_bytes(base64.b64decode(resp['image']['base64']))
        b1=bal();rec={'name':name,'before':b0,'after':b1,'cost':b0-b1,'usage':resp.get('usage')}
        print(json.dumps(rec),flush=True)
        with open(out/'log.jsonl','a') as f:f.write(json.dumps(rec)+'\n')
    except Exception as e:
        body=getattr(e,'read',lambda:b'')()[:300]
        print('STOP',name,repr(e)[:200],body,flush=True);break
