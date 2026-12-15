import json,base64,urllib.request,sys,pathlib
hdr={'Authorization':'Bearer '+open('/tmp/.plk').read().strip(),'Content-Type':'application/json'}
out=pathlib.Path('/home/claude/rooms34')
def call(url,data=None):
    r=urllib.request.Request('https://api.pixellab.ai/v2'+url,data=json.dumps(data).encode() if data is not None else None,headers=hdr)
    return json.loads(urllib.request.urlopen(r,timeout=180).read())
def bal():return call('/balance')['subscription']['generations']
BASE="pixel art side view interior room background, wide panorama, empty floor along the bottom, no characters, no text, no gradients, rich detailed pixel art with thin dark outlines, "
R={3:[
"underground parking garage entrance: concrete ramp on the left, yellow and black striped barrier gate, flickering fluorescent tube lights, grey concrete walls, oil stains on the floor, dim grey and yellow light",
"abandoned parking fee booth: glass ticket booth with a cracked window, ticket machine, cones, grey concrete pillars with yellow stripes, dim yellow light",
"broken barrier gate lane: snapped red and white barrier arm on the floor, warning signs, flickering lights, dark concrete walls, grey and yellow tones",
"dark pillar forest: rows of thick concrete pillars with painted numbers, a few dead fluorescent lights, long shadows, deep grey and blue tones with yellow glints",
"rusty shopping cart storage: rows of rusty shopping carts stacked along the wall, hanging chains, dim fluorescent light, grey and orange rust tones",
"basement level B2 with honking alarms: abandoned cars with cracked headlights, painted B2 sign on the wall, puddles, cold grey light with yellow headlight glow",
"wet concrete ramp: sloped ramp with dripping water, pipes along the ceiling, puddles reflecting yellow lights, dark grey tones",
"stopped elevator hall: closed steel elevator doors with a dead number display, bench, rusty fire extinguisher, cracked tiles, dim yellow emergency light",
"returning B1 corridor: long concrete corridor with parked dusty cars, painted arrows on the floor, flickering lights, grey and yellow tones",
"basement level B3 exit: huge steel shutter gate with a glowing yellow EXIT-like lamp, thick pillars, dark ominous grey and deep blue tones with yellow light"],
4:[
"boiler room entrance: heavy iron door, warm orange glow from inside, steam leaking from pipes, brick and metal walls, dark red and orange tones",
"locked valve room: wall of big red valve wheels and pressure gauges, tangled pipes, a locked grate door, dim orange light, rust and brown tones",
"steamy corridor: narrow pipe-lined corridor filled with white steam clouds, wet metal floor, glowing orange lamps, dark red and grey tones",
"boiling pipe tunnel: curved tunnel of thick glowing orange pipes, bubbling steam vents, dripping hot water, deep red and black tones",
"pressure gauge room: huge round pressure gauges on the wall with red needles, control panel with switches, warning lamps, orange and dark brown tones",
"red warning light passage: metal catwalk with flashing red alarm lights, caution stripes, hissing steam, dark crimson and black tones",
"never-dying flame chamber: furnace doors with roaring fire, embers floating, scorched bricks, bright orange and red glow, black soot",
"steam engine hall: giant gears and pistons, large flywheel, steam pipes, brass and copper tones, orange light",
"cooled boiler interior: cold dark boiler tank inside with rusty rivets, faint embers, cracked metal, dim red and charcoal tones",
"boss boiler heart room: giant glowing red furnace core in the center wall like a heart, thick pipes converging, red steam, deep crimson and black tones"]}
ch=int(sys.argv[1]);log=[]
for i,desc in enumerate(R[ch],1):
    f=out/f'c{ch}_room{i:02d}.png'
    if f.exists():continue
    b0=bal()
    resp=call('/create-image-pixen',{"description":BASE+desc,"image_size":{"width":768,"height":192},"outline":"selective outline","detail":"highly detailed","view":"side","no_background":False})
    f.write_bytes(base64.b64decode(resp['image']['base64']))
    b1=bal();rec={'ch':ch,'room':i,'before':b0,'after':b1,'cost':b0-b1,'usage':resp.get('usage')}
    with open(out/'log.jsonl','a') as L:L.write(json.dumps(rec)+'\n')
    print(rec,flush=True)
    if b0-b1!=1:print('COST MISMATCH, stop');break
