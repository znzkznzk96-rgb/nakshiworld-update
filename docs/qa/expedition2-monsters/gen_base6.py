import json,base64,urllib.request,sys,pathlib,time
H=open('/tmp/plk_path2').read().strip()
hdr={'Authorization':H,'Content-Type':'application/json'}
out=pathlib.Path('/home/claude/mon2/base6')
def call(url,data=None):
    r=urllib.request.Request('https://api.pixellab.ai/v2'+url,data=json.dumps(data).encode() if data is not None else None,headers=hdr)
    return json.loads(urllib.request.urlopen(r,timeout=180).read())
def bal():return call('/balance')['subscription']['generations']
S="cute simple pixel art enemy like a classic RPG monster, compact clean silhouette, flat colors, very tiny dot eyes, tiny mouth, thick dark outline, low detail, no eye highlights, no text, no gradients, no anti-aliasing, facing left, side view, "
N=[
("n01","a yellow rubber duck swim toy, orange beak, tiny dot eyes, small teal swim ring around its belly, simple round body"),
("n02","a yellow rubber duck swim toy wearing a small gray spiked helmet, orange beak, tiny angry dot eyes, small teal swim ring around its belly"),
("n03","a lavender ice cube with rounded corners, tiny dot eyes and tiny mouth on the front, small white frost sparkles, light blue shade"),
("n04","a round beach ball balloon with yellow, red and blue panels, tiny dot eyes and tiny mouth, small knot at the bottom"),
("n05","a round orange balloon with small sharp spikes all around, tiny angry dot eyes, tiny mouth, coral red knot"),
("n07","a crab seen from the side, orange coral shell, two big scissor-like claws raised, two tiny dot eyes on short stalks, small teal legs, no human-like face"),
("n08","a small golem made of white bathroom tiles with yellow stripes, stubby arms and legs, tiny dot eyes, blocky body"),
("n09","a small round white ghost wearing a pink swim cap, tiny dot eyes, tiny mouth, wavy tail"),
("n10","a small round white ghost wearing a pink swim cap and a tiny snorkel, tiny angry dot eyes, tiny mouth, wavy tail, teal accents"),
("n11","a small dark blue shadow blob with a pair of orange swim goggles, tiny dot eyes behind the goggle lenses, round body"),
("n12","a small dark blue shadow blob with big orange swim goggles and a small spiky fin on its head, tiny angry dot eyes behind the lenses"),
("n13","a purple glove-like hand creature coming out of a round gray drain cover, five short fingers, tiny dot eyes on the back of the hand, tiny mouth"),
("n14","a bigger purple hand creature coming out of a round gray drain cover, five fingers with small claws, tiny angry dot eyes on the back of the hand, teal drips"),
("n15","a small silver pool ladder creature with two rails and rungs, tiny dot eyes on the top bar, tiny mouth, orange rust spots, short legs"),
("n16","a silver pool ladder creature with open treasure-chest-like jaw between the rungs, tiny angry dot eyes, small teeth, orange rust spots, short legs"),
("n17","a dirty gray mop with a yellow handle, tiny dot eyes and tiny mouth on the mop head, teal water puddle drips, small body"),
]
B=[
("b3R","a cute round cluster of pastel soap bubbles, white pink and light blue bubbles stacked into a fluffy mound, tiny dot eyes and tiny mouth on the biggest bubble, clean and cute, not slimy, not gross, small sparkles"),
]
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
