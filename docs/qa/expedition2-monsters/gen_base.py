import json,base64,urllib.request,sys,pathlib,time
H=open('/tmp/plk_path2').read().strip()
hdr={'Authorization':H,'Content-Type':'application/json'}
out=pathlib.Path('/home/claude/mon2/base')
def call(url,data=None):
    r=urllib.request.Request('https://api.pixellab.ai/v2'+url,data=json.dumps(data).encode() if data is not None else None,headers=hdr)
    return json.loads(urllib.request.urlopen(r,timeout=180).read())
def bal():return call('/balance')['subscription']['generations']
S="pixel art enemy monster sprite for a side-view 2D RPG battle, single creature, full body centered, facing left, thick dark outline, flat cel shading, dark teal and cyan colors, glowing mint green eyes, no text, no gradients, no anti-aliasing, "
N=[
("n01","living donut swim-ring tube monster with a grumpy face and tiny sharp teeth, cyan ring with white stripes"),
("n02","armored swim-ring monster with metal spikes around the ring and a scowling face, dark teal ring, rusty orange spikes"),
("n03","floating ice cube spirit, cube-shaped ice body with a cold angry face, pale cyan ice, white highlights"),
("n04","flying beach ball balloon monster with small bat-like wings and a cheeky face, teal and white panels, orange stripe"),
("n05","spiky puffed balloon monster with sharp thorns all around and fangs, dark teal body, orange spikes"),
("n06","pool crab monster with a tiled shell, two claws raised, low crawling stance, teal shell, orange claws"),
("n07","large armored crab with huge scissor claws and a spiky shell, dark teal, rust orange claw edges"),
("n08","small stocky golem made of stacked white and aqua pool tiles"),
("n09","ghost wearing a swim cap, translucent teal sheet-like ghost body, white cap"),
("n10","stronger larger ghost wearing a swim cap and goggles, tattered tail, teal and white"),
("n11","round one-eyed shadow blob wearing swim goggles with one big mint eye lens, dark teal, tiny legs"),
("n12","larger one-eyed shadow with cracked goggles and a long tattered cape of dark water, dark teal"),
("n13","shadow hand reaching up out of a drain, clawed fingers, dark teal with water drips, broken metal grate pieces"),
("n14","bigger drain hand with two arms and sharp claws, rusty drain cover on its wrist, dark teal"),
("n15","ladder mimic monster: a chrome pool ladder bent into a creature with legs, metal joints, gray steel and teal"),
("n16","stronger ladder mimic with many metal joints and extra arms, rusty chrome, orange rust spots"),
("n17","polluted dirty mop monster with a murky green stringy mop-head body and angry eyes, mop handle as spine, murky green and dark teal"),
("n18","floating jellyfish with a dome head and long hanging tentacles, translucent dark teal, pale cyan tentacle tips"),
]
B=[
("b3R","giant bubble cluster creature made of many merged round water bubbles with one big face, translucent cyan bubbles, white highlights"),
("b5R","old deep-sea diving knight with a rusty brass diving helmet holding a huge anchor, teal armor, orange rust"),
("b7R","flooded tile colossus, giant humanoid made of pool tiles and stone pillars, grid tile pattern, mossy, white and dark teal"),
("b10R","drowned king, tall slender hunched humanoid with a broken crown and many long tentacles hanging, dark teal robes, orange crown"),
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
