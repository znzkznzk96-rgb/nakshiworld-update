import json,base64,urllib.request,pathlib,time
hdr={'Authorization':'Bearer '+open('/tmp/.plk').read().strip(),'Content-Type':'application/json'}
def call(url,data=None):
    r=urllib.request.Request('https://api.pixellab.ai/v2'+url,data=json.dumps(data).encode() if data is not None else None,headers=hdr)
    return json.loads(urllib.request.urlopen(r,timeout=180).read())
bal=lambda:call('/balance')['subscription']['generations']
CH="cool stylish humanoid warrior knight with a fish head only, otherwise a fully human body, tall slim athletic proportions, fully covered by sleek ornate dark armor with gold trim, flowing cape, confident stoic expression, elegant and badass, no visible fins or scales on the body, no tail, NO smoke, NO particles, NO aura, NO spirit, NO glow effects, NO floating objects, NO ground shadow, only ONE held item, "
P={
"perch":CH+"blue perch fish head with a spiky blue fin crest, black and silver armor with a tall helmet-like crest, long blue cape, holding a long golden trident",
"eel":CH+"golden brown eel fish head, black and gold hooded armor with a long scarf, holding a sleek ornate crossbow",
"puffer":CH+"green pufferfish head, heavy black and green spiked armor, broad shoulders, holding a large dark green tower shield with gold edge",
"crucian":CH+"orange crucian fish head with a red plume helmet, white and gold paladin plate armor with a long red cape, holding a large golden kite shield",
"angler":CH+"purple anglerfish head with a small lantern lure, black and purple hooded long coat armor with gold trim, holding a tall lantern staff",
"flying":CH+"cyan flying fish head with fin-shaped ear wings, navy and silver light armor with a long scarf, holding a long slim katana",
"loach":CH+"brown whiskered loach fish head, dark green medic armor with a red cross emblem on the chest and a long coat, holding a long medical staff",
"healer":CH+"blue betta fish head with a flowing fin crest, white and purple robe armor with gold trim and a long cape, holding a staff with a golden crescent moon top, only one character",
"flounder":CH+"flat tan flounder fish head, dark bronze heavy plate armor with a tall collar and cape, holding a large tall rectangular tower shield",
"pharmacist":CH+"green catfish head with whiskers, dark green long coat armor with gold trim and a belt of potion vials, holding one potion flask",
"carp":CH+"brown carp fish head with an orange fin crest like a mohawk, dark bronze heavy plate armor with a short cape, holding a huge war hammer",
"catfish":CH+"dark navy catfish head with whiskers, massive black plate armor with silver trim and a cape, holding a big round shield with a purple gem",
"herbalist":CH+"green frog-like fish head with a leaf crest, forest green and gold leaf-pattern armor with a hooded cape, holding a tall staff with a flower on top",
"rogue":CH+"dark navy fish head with a purple fin crest, black assassin armor with a long scarf and hood, holding two short teal daggers, crouching ready stance",
"crescent":CH+"purple spotted fish head, dark purple and silver armor with gold crescent moon emblems and a long cape, holding a large crescent moon shaped shield"}
S="pixel art character sprite for a side-view 2D RPG, awakened final form, full body centered, facing right, thick dark outline, cel shading, no text, no background, "
out=pathlib.Path('/home/claude/mon3/awk2d')
for k in P:
    if (out/f'{k}.png').exists():continue
    b0=bal()
    for att in range(2):
        try:
            r=call('/create-image-pixen',{"description":S+P[k],"image_size":{"width":128,"height":128},"outline":"single color black outline","detail":"medium detail","view":"side","direction":"east","no_background":True});break
        except Exception as e:
            time.sleep(25);b=bal()
            if b<b0: r=None;print('charged but failed',k,flush=True);break
            if att==1: raise
    if r is None: break
    (out/f'{k}.png').write_bytes(base64.b64decode(r['image']['base64']))
    time.sleep(4);b1=bal()
    open(out/'log.jsonl','a').write(json.dumps({'k':k,'before':b0,'after':b1})+'\n');print(k,b0,b1,flush=True)
