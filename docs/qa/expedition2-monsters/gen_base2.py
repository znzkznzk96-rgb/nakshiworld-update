import json,base64,urllib.request,sys,pathlib,time
H=open('/tmp/plk_path2').read().strip()
hdr={'Authorization':H,'Content-Type':'application/json'}
out=pathlib.Path('/home/claude/mon2/base2')
def call(url,data=None):
    r=urllib.request.Request('https://api.pixellab.ai/v2'+url,data=json.dumps(data).encode() if data is not None else None,headers=hdr)
    return json.loads(urllib.request.urlopen(r,timeout=180).read())
def bal():return call('/balance')['subscription']['generations']
S="pixel art enemy sprite for a side-view 2D RPG battle, a single object-shaped creature, not humanoid, not a goblin, full body centered, facing left, thick dark outline, flat cel shading, small simple face, no text, no gradients, no anti-aliasing, "
N=[
("n01","a red and white striped inflatable donut swim ring creature with two glowing mint eyes and a toothy mouth on the front of the ring, no arms, no legs"),
("n02","an armored inflatable swim ring creature covered in sharp orange metal spikes, teal ring, two angry mint eyes, no arms, no legs"),
("n03","a floating ice cube creature, clear pale blue and lavender ice cube, two mint eyes, white highlights, small ice crystals around it, no arms, no legs"),
("n04","a flying beach ball creature with yellow, red, blue and white panels, two eyes and a small angry mouth, tiny bat wings on its sides, no legs"),
("n05","a puffed up round spiky balloon creature with sharp orange spikes, teal body, two angry mint eyes, no arms, no legs"),
("n06","a crab with a shell made of white and aqua pool tiles, coral red claws raised, six small legs"),
("n07","a large crab with huge scissor-like claws, spiky orange shell, coral red claws, dark teal body"),
("n08","a small stocky golem made entirely of stacked white square pool tiles with yellow lane-line stripes, blocky body with two thick arms, glowing mint eyes"),
("n09","a ghost wearing a pink swim cap, floating sheet-like ghost body with a wavy tail, no legs, translucent pale blue, pink cap, mint eyes"),
("n10","a larger ghost wearing a pink swim cap and orange swim goggles, floating with a wavy tattered tail, no legs, translucent pale blue and lavender"),
("n11","a round one-eyed dark shadow blob with a single huge orange swim goggle lens as its eye, tiny stubby feet, dark navy teal"),
("n12","a larger round one-eyed dark shadow with a cracked orange goggle lens eye and tattered dark water tendrils, dark navy teal"),
("n13","only a single large shadow hand and forearm reaching up out of a round floor drain, clawed fingers, no body, no head, purple dark hand with water drips, round metal drain grate"),
("n14","only two big shadow hands and forearms reaching up out of a floor drain, no body, no head, purple claws, rusty drain cover"),
("n15","a chrome swimming pool ladder creature standing on its two rails like legs, rungs as ribs, two glowing mint eyes, silver steel with orange rust spots"),
("n16","a larger rusty pool ladder creature with extra metal arms and many joints, silver steel with orange rust, glowing mint eyes"),
("n17","a dirty mop creature: stringy murky green mop head as the body with two angry eyes, yellow mop handle as a tail, no arms"),
("n18","a floating jellyfish with a translucent dome head glowing pink and purple, long hanging tentacles, mint eyes"),
]
B=[
("b3R","a giant water droplet creature made of four large smooth glossy blue bubbles merged together, one big friendly-fierce face, simple clean shapes, white highlights, one pink accent bubble, no small bubbles"),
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
