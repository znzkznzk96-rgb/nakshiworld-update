import json,base64,urllib.request,pathlib
hdr={'Authorization':'Bearer '+open('/tmp/.plk').read().strip(),'Content-Type':'application/json'}
out=pathlib.Path('/home/claude/rooms34')
def call(url,data=None):
    r=urllib.request.Request('https://api.pixellab.ai/v2'+url,data=json.dumps(data).encode() if data is not None else None,headers=hdr)
    return json.loads(urllib.request.urlopen(r,timeout=180).read())
def bal():return call('/balance')['subscription']['generations']
BASE="pixel art side view interior room background, wide panorama, close-up composition: exactly ONE giant subject that fills the center of the frame, only one of it exists in the whole image, nothing duplicated, no second copy, empty floor along the bottom, no characters, no text, no gradients, rich detailed pixel art with thin dark outlines, "
R={(5,4):"one single endless school corridor seen from inside with one vanishing point exactly at the center of the image, classroom doors receding along both walls, green floor with reflections, a few ceiling lamps, deep green and black tones",
(5,5):"one single giant brass school bell hanging from a thick wooden frame in the center of the image, big and detailed, a small wooden stair at the far left edge, dim green and brass tones",
(5,6):"one single huge old broadcasting mixing console with many knobs spanning the center, one microphone on a boom arm above it, a red lamp on the console, foam panels behind, dim green and red tones",
(5,9):"one single gigantic wall clock frozen at an odd time filling the center of the wall, torn paper on the floor, cracked plaster wall, pale green and grey tones",
(5,10):"one single huge dark wooden principal desk spanning the center with one tall leather chair behind it and one large window with heavy green curtains behind the chair, ominous deep green and black tones",
(6,1):"one single rusty steel rooftop access door in the center of a concrete wall with a small awning above it, cracked concrete floor, red dusk sky above, deep red and orange tones",
(6,4):"one single gigantic round rusty rooftop water tank on thick legs filling the center of the image with one metal ladder, pipes under it, dark red and violet sky behind",
(6,6):"one single unfinished steel skeleton tower with rebar and cross beams filling the center of the image, one lightning bolt cracking behind it across a dark red sky, dark violet tones",
(6,8):"one single long zigzag fire-escape staircase running diagonally across the whole wall with one snapped section, rust, dark red sky behind, purple and orange tones"}
for (c,i),desc in R.items():
    b0=bal()
    resp=call('/create-image-pixen',{"description":BASE+desc,"image_size":{"width":768,"height":192},"outline":"selective outline","detail":"highly detailed","view":"side","no_background":False})
    (out/f'c{c}_room{i:02d}_v2.png').write_bytes(base64.b64decode(resp['image']['base64']))
    b1=bal();rec={'ch':c,'room':i,'regen':True,'before':b0,'after':b1,'cost':b0-b1}
    open(out/'log.jsonl','a').write(json.dumps(rec)+'\n');print(rec,flush=True)
    if b0-b1!=1:print('COST MISMATCH');break
