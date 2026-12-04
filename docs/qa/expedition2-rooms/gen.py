import json,time,base64,urllib.request,sys,pathlib
H='Bearer '+__import__('os').environ['PIXELLAB_KEY']
hdr={'Authorization':H,'Content-Type':'application/json'}
out=pathlib.Path('/home/claude/rooms2')
def call(url,data=None):
    r=urllib.request.Request('https://api.pixellab.ai/v2'+url,data=json.dumps(data).encode() if data is not None else None,headers=hdr)
    return json.loads(urllib.request.urlopen(r,timeout=120).read())
def bal():return call('/balance')['subscription']['generations']
BASE="pixel art side view interior room background, wide panorama, empty stone-tile floor along the bottom, no characters, no text, no gradients, rich detailed pixel art with thin dark outlines, "
ROOMS=[
"swimming pool locker room: left arched doorway, white and aqua wall tiles, rows of blue metal lockers, a barred window showing a pool outside, puddles on the floor, bright cool light",
"pool shower room: aqua tiled walls, row of chrome shower heads dripping water, a green hanging towel rail, drain grates, a doorway on the right, bright aqua light",
"pool entrance hall: tiled walls with a faded tropical mural, a vending machine, a lifeguard notice board, turnstile gate on the left, aqua and cream colors, soft light",
"shallow pool deck: blue pool water along the back wall, white lane rope floats, a pool ladder, striped lounge chairs, glass roof panels above, sunny turquoise light",
"indoor lap pool hall: long blue pool with lane ropes, tall windows, red and white buoys on the wall, lifeguard chair on the right, turquoise reflections on the tiles",
"water slide room: huge curved yellow and blue water slide tubes crossing the wall, a splash pool at the base, hanging flags, wet tiles, bright saturated light",
"diving pool hall: tall diving boards on the right, deep dark blue water, high concrete walls with depth markings, hanging lamps, cool blue shadows",
"flooded pool basement: dim stone pillars standing in shallow water, pipes along the wall, floating inflatable rings, mossy tiles, teal and dark blue light",
"abandoned deep pool: cracked tiles, drained pool with a rusty ladder, hanging chains, glowing teal water remains, dark purple and blue tones, eerie light",
"boss pool gate: huge ornate double doors with a carved wave pattern glowing cyan on the right, stone columns with seaweed, hanging lanterns, deep indigo and violet tones",
]
log=[]
for i,desc in enumerate(ROOMS,1):
    if i<2:continue
    b0=bal()
    req={"description":BASE+desc,"image_size":{"width":768,"height":192},"outline":"selective outline","detail":"highly detailed","view":"side","no_background":False}
    try:
        resp=call('/create-image-pixen',req)
        data=resp['image']['base64']
        (out/f'room{i:02d}_resp_usage.json').write_text(json.dumps(resp.get('usage')))
        (out/f'room{i:02d}.png').write_bytes(base64.b64decode(data));jid='sync'
        b1=bal();log.append((i,jid,b0,b1));print('ROOM',i,jid,'before',b0,'after',b1,'cost',b0-b1,flush=True)
    except Exception as e:
        print('STOP at room',i,repr(e)[:500],flush=True);break
(out/'log.json').write_text(json.dumps(log))
