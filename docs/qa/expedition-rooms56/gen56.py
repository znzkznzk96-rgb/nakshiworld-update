import json,base64,urllib.request,sys,pathlib
hdr={'Authorization':'Bearer '+open('/tmp/.plk').read().strip(),'Content-Type':'application/json'}
out=pathlib.Path('/home/claude/rooms34')
def call(url,data=None):
    r=urllib.request.Request('https://api.pixellab.ai/v2'+url,data=json.dumps(data).encode() if data is not None else None,headers=hdr)
    return json.loads(urllib.request.urlopen(r,timeout=180).read())
def bal():return call('/balance')['subscription']['generations']
BASE="pixel art side view interior room background, wide panorama, ONE single large focal subject only, asymmetric composition, no repeated or mirrored elements, no twin copies, empty floor along the bottom, no characters, no text, no gradients, rich detailed pixel art with thin dark outlines, "
R={5:[
"abandoned school entrance hall: one large wooden shoe locker wall on the left, a dusty trophy case on the right, green linoleum floor, a cracked wall clock, dim green and cream light",
"closed locker corridor: one long wall of dented green metal lockers with one locker door hanging open, a dropped notebook on the floor, flickering ceiling light, green and grey tones",
"dark empty classroom: wooden desks in a few uneven rows, one big chalkboard on the back wall with faded chalk drawings, tall windows with dark night outside, green and navy tones",
"endless school hallway: one very long hallway with classroom doors of different sizes receding into the distance, green floor, a single flickering lamp, deep green and black tones",
"bell tower stairwell: one wide concrete staircase turning upward with a brass bell hanging above on the right, railings, faded school notices, green and brass tones",
"empty broadcasting room: one big old mixing console with a hanging microphone and speaker on the wall, soundproof foam panels, a red ON AIR-like lamp, dim green and red tones",
"science lab with specimens: one large skeleton specimen standing beside shelves of jars on the right, tilted microscope tables on the left, pale green glow, dark tones",
"night duty room: one old teacher desk with a green shaded lamp and a thermos, a worn sofa on the left, chalk dust, dim yellow green light",
"stopped clock hallway: one huge wall clock frozen at an odd time above a corridor, scattered paper on the floor, broken ceiling tiles, pale green and grey tones",
"endless principal office: one huge dark wooden desk and a tall leather chair in the center, a wall of framed graduation photos on the left, heavy green curtains, ominous deep green and black tones"],
6:[
"rusty rooftop door: one rusted steel stair-access door with a small concrete shed on the left, cracked concrete roof floor, a red dusk sky behind, deep red and orange tones",
"empty clothesline roof: one long clothesline with a few faded sheets blowing between two poles, puddles on concrete, a red sky, orange and dark purple tones",
"antenna forest: one tall steel antenna tower with guy wires and a few thinner masts of different heights, blinking small red lights, crimson sky, dark silhouettes",
"water tank shadow: one huge round rooftop water tank on legs with a rusty ladder, long shadow on the floor, pipes, dark red and violet sky",
"red sky railing edge: a long rooftop railing along the edge in the foreground, a far city skyline of broken buildings under a blood red sky, a few birds",
"lightning steel frame: one unfinished steel skeleton structure of a building top with rebar, lightning cracking across a dark red sky, dark violet and orange tones",
"old helipad: one large faded circular helipad marking on the roof with a rusted windsock on a pole at the right, crimson sky, orange and black tones",
"broken emergency stairs: one zigzag fire-escape staircase hanging off the wall with a snapped section, rust, dark red sky behind, purple and orange tones",
"low sky edge: the roof edge with an enormous low red sun and heavy dark clouds pressing down, a lone chimney on the left, deep crimson and violet tones",
"boss roof end: a huge glowing crimson rift in the sky above a cracked roof, a single giant antenna spire piercing it, floating debris, deep crimson black and violet tones"]}
ch=int(sys.argv[1])
for i,desc in enumerate(R[ch],1):
    f=out/f'c{ch}_room{i:02d}.png'
    if f.exists():continue
    b0=bal()
    resp=call('/create-image-pixen',{"description":BASE+desc,"image_size":{"width":768,"height":192},"outline":"selective outline","detail":"highly detailed","view":"side","no_background":False})
    f.write_bytes(base64.b64decode(resp['image']['base64']))
    b1=bal();rec={'ch':ch,'room':i,'before':b0,'after':b1,'cost':b0-b1}
    open(out/'log.jsonl','a').write(json.dumps(rec)+'\n');print(rec,flush=True)
    if b0-b1!=1:print('COST MISMATCH');break
