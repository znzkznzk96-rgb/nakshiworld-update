import json,base64,urllib.request,pathlib
hdr={'Authorization':'Bearer '+open('/tmp/.plk').read().strip(),'Content-Type':'application/json'}
out=pathlib.Path('/home/claude/rooms34')
def call(url,data=None):
    r=urllib.request.Request('https://api.pixellab.ai/v2'+url,data=json.dumps(data).encode() if data is not None else None,headers=hdr)
    return json.loads(urllib.request.urlopen(r,timeout=180).read())
def bal():return call('/balance')['subscription']['generations']
BASE="pixel art side view interior room background, wide panorama, ONE single large focal subject only, asymmetric composition, no repeated or mirrored elements, empty floor along the bottom, no characters, no text, no gradients, rich detailed pixel art with thin dark outlines, "
R={3:"steamy corridor: one long flat metal corridor wall with straight horizontal pipes of different thicknesses, one big steam cloud leaking from a broken pipe joint on the right, a few small orange lamps of different sizes, wet metal floor, dark red and grey tones",
4:"boiling pipe wall: one huge bundle of thick glowing orange pipes running diagonally across the whole wall, one bubbling steam vent at the lower left, drips of hot water, deep red and black tones, no tunnel, no arch",
7:"furnace chamber: one single huge furnace with a wide open mouth full of roaring fire in the center right, a pile of coal and a shovel on the left, embers floating, scorched bricks, bright orange and red glow",
9:"cooled boiler interior: one single enormous rusty boiler tank filling the center of the room with a large round hatch, bolted plates, a small pipe on the left and a few faint embers on the floor, dim red and charcoal tones",
10:"boss boiler heart room: one single giant glowing red furnace core in the middle of the back wall shaped like a beating heart with thick pipes converging into it, red steam rising, deep crimson and black tones"}
for i,desc in R.items():
    b0=bal()
    resp=call('/create-image-pixen',{"description":BASE+desc,"image_size":{"width":768,"height":192},"outline":"selective outline","detail":"highly detailed","view":"side","no_background":False})
    (out/f'c4_room{i:02d}_v2.png').write_bytes(base64.b64decode(resp['image']['base64']))
    b1=bal();rec={'ch':4,'room':i,'regen':True,'before':b0,'after':b1,'cost':b0-b1}
    open(out/'log.jsonl','a').write(json.dumps(rec)+'\n');print(rec,flush=True)
    if b0-b1!=1:print('COST MISMATCH');break
