import json,base64,urllib.request,pathlib
hdr={'Authorization':'Bearer '+open('/tmp/.plk').read().strip(),'Content-Type':'application/json'}
out=pathlib.Path('/home/claude/rooms34')
def call(url,data=None):
    r=urllib.request.Request('https://api.pixellab.ai/v2'+url,data=json.dumps(data).encode() if data is not None else None,headers=hdr)
    return json.loads(urllib.request.urlopen(r,timeout=180).read())
def bal():return call('/balance')['subscription']['generations']
BASE="pixel art side view interior room background, wide panorama, the LEFT half and the RIGHT half show two clearly DIFFERENT subjects, no object appears twice, empty floor along the bottom, no characters, no text, no gradients, rich detailed pixel art with thin dark outlines, "
R={(4,7):"furnace chamber. LEFT: one huge furnace with a wide open mouth full of roaring fire. RIGHT: a tall pile of coal with a shovel and an iron wheelbarrow. scorched bricks, bright orange and red glow",
(4,9):"cooled boiler interior. LEFT: one enormous rusty boiler tank with a large round hatch. RIGHT: a tangle of cold thin pipes and a metal ladder going up into darkness. dim red and charcoal tones",
(4,10):"boss boiler heart room. LEFT: thick pipes converging into one glowing red heart-shaped furnace core. RIGHT: a dark control panel with levers, red lamps and hanging chains. deep crimson and black tones",
(5,5):"school bell tower. LEFT: a wide wooden staircase going up with a railing. RIGHT: one giant brass bell hanging in a wooden frame. dim green and brass tones",
(5,6):"empty broadcasting room. LEFT: foam panels and one old mixing console with a red lamp. RIGHT: a tall rack of old tape machines beside a glass window to a dark studio. dim green and red tones",
(5,9):"stopped clock hallway. LEFT: one huge wall clock frozen at an odd time on a cracked wall. RIGHT: an open classroom door with scattered paper and broken ceiling tiles. pale green and grey tones",
(5,10):"endless principal office. LEFT: a wall of framed graduation photos and a tall bookshelf. RIGHT: one large dark wooden desk with a leather chair and heavy green curtains. ominous deep green and black tones",
(6,1):"rooftop access. LEFT: one rusty steel door with a small awning in a concrete shed wall. RIGHT: a heap of broken old chairs and one ventilation pipe under a red dusk sky. deep red and orange tones",
(6,4):"rooftop water tank area. LEFT: one gigantic round rusty water tank on thick legs with a metal ladder. RIGHT: stacked pipes, a brick chimney vent and a low wall under a dark red and violet sky",
(6,6):"unfinished rooftop construction. LEFT: a ruined concrete building frame with bent rebar. RIGHT: one tall steel skeleton tower with a lightning bolt behind it, dark red sky, dark violet tones",
(6,8):"broken emergency stairs. LEFT: one fire-escape staircase hanging off the wall with a snapped section. RIGHT: a broken wall with a big hole showing a distant burning city, rust, purple and orange tones"}
for (c,i),desc in R.items():
    b0=bal()
    resp=call('/create-image-pixen',{"description":BASE+desc,"image_size":{"width":768,"height":192},"outline":"selective outline","detail":"highly detailed","view":"side","no_background":False})
    (out/f'c{c}_room{i:02d}_v3.png').write_bytes(base64.b64decode(resp['image']['base64']))
    b1=bal();rec={'ch':c,'room':i,'regen':'v3','before':b0,'after':b1,'cost':b0-b1}
    open(out/'log.jsonl','a').write(json.dumps(rec)+'\n');print(rec,flush=True)
    if b0-b1!=1:print('COST MISMATCH');break
