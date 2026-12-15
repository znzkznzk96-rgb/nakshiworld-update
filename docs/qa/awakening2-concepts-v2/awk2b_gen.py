import json,base64,urllib.request,pathlib,time
hdr={'Authorization':'Bearer '+open('/tmp/.plk').read().strip(),'Content-Type':'application/json'}
def call(url,data=None):
    r=urllib.request.Request('https://api.pixellab.ai/v2'+url,data=json.dumps(data).encode() if data is not None else None,headers=hdr)
    return json.loads(urllib.request.urlopen(r,timeout=180).read())
bal=lambda:call('/balance')['subscription']['generations']
CH="simple clean design, humanoid fish soldier with a realistic fish head and a human-like body standing upright, stocky heroic proportions, serious expression, sturdy ornate armor with gold trim, larger and tougher than a basic soldier, only ONE held item, NO smoke, NO particles, NO aura, NO spirit, NO glow effects, NO floating objects, NO ground shadow, "
P={
"perch":CH+"blue perch fish head with a spiky blue fin crest, dark silver and blue armor with spiked shoulders and a short cape, holding a golden trident spear",
"eel":CH+"golden brown eel fish head with a long tail, dark steel and gold armor, holding a large crossbow",
"puffer":CH+"green spiky pufferfish head, heavy dark green armor with spikes, holding a big round green shield",
"crucian":CH+"orange crucian carp fish head with a red plume, white and gold heavy plate armor with a cape, holding a big round golden shield",
"angler":CH+"purple anglerfish head with a lantern lure on its forehead, hooded dark purple armored robe with gold trim, holding a lantern staff",
"flying":CH+"cyan flying fish head with wing-like fins on the arms, deep blue and silver armor, holding a long straight sword",
"loach":CH+"brown whiskered loach fish head, dark green armor with a medical cross emblem and a small backpack, holding a medical staff",
"healer":CH+"blue betta fish head with a flowing fan fin, purple and white robe armor with gold trim, holding a staff with a crescent moon top, only one character",
"flounder":CH+"flat tan flounder fish head with both eyes on one side, dark bronze heavy armor, holding a large tall rectangular tower shield",
"pharmacist":CH+"green and yellow catfish head with whiskers, dark green coat armor with gold trim, a belt of small potion bottles, holding one potion flask",
"carp":CH+"brown carp fish head with an orange fin mane, heavy dark bronze plate armor, holding a large war hammer",
"catfish":CH+"dark navy catfish head with whiskers, massive black armor with silver trim, holding a big round shield with a purple gem",
"herbalist":CH+"green frog-like fish head with a leaf crest, living wood and leaf armor with gold trim, holding a tall staff with a flower on top",
"rogue":CH+"slim dark navy fish head with a purple fin crest, black light armor with purple trim, holding two short teal daggers, crouching ready stance",
"crescent":CH+"purple spotted fish head with a large round eye, dark purple and silver armor with gold crescent moon emblems and a cape, holding a large crescent moon shaped shield"}
S="pixel art character sprite for a side-view 2D RPG, fish soldier, awakened form, full body centered, facing right, thick dark outline, cel shading, no text, no background, "
out=pathlib.Path('/home/claude/mon3/awk2b')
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
