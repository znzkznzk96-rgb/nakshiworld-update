import json,base64,urllib.request,sys,pathlib,time
hdr={'Authorization':'Bearer '+open('/tmp/.plk').read().strip(),'Content-Type':'application/json'}
def call(url,data=None):
    r=urllib.request.Request('https://api.pixellab.ai/v2'+url,data=json.dumps(data).encode() if data is not None else None,headers=hdr)
    return json.loads(urllib.request.urlopen(r,timeout=180).read())
bal=lambda:call('/balance')['subscription']['generations']
CH="cool badass legendary awakened form, fierce intense glaring expression, realistic fish head with detailed scales, NOT cute, no crown, larger imposing silhouette, sharp angular ornate armor with golden and glowing elemental accents, dramatic swirling elemental energy aura, "
SP="a fierce elemental spirit hovering behind it: "
P={
"perch":CH+"blue perch fish-headed spear lord with a tall spiky blue fin crest, dark silver and deep blue armor with gold trim and spiked shoulders, holding a huge golden trident spear wreathed in a water vortex, "+SP+"a roaring water wave serpent",
"eel":CH+"orange-gold fish-headed sniper with a long curled tail, dark steel and gold armor, holding a huge ornate crossbow charged with crackling lightning bolts, "+SP+"a fierce yellow lightning bird",
"puffer":CH+"giant green spiky pufferfish bruiser with huge sharp spikes, heavy black-green spiked armor with gold trim, holding a massive glowing emerald shield, toxic green mist, "+SP+"a fierce toxic green skull specter",
"crucian":CH+"orange crucian carp holy knight with a flaming red plume, polished white and gold heavy plate armor with a cape, holding a huge radiant sun shield glowing with golden light, "+SP+"a fierce shining light phoenix",
"angler":CH+"purple anglerfish dark sorcerer with a hood and glowing lantern lure, black and purple armored robe with gold trim and spikes, huge glowing golden lantern, floating runic circles, "+SP+"a fierce shadow wraith",
"flying":CH+"cyan flying fish blade master with huge translucent wing fins spread wide, deep blue and silver armor with gold trim, holding a long glowing blade crackling with energy, "+SP+"a fierce water and storm spirit",
"loach":CH+"brown whiskered loach battle medic with a big green medical backpack and cross emblem, heavy dark green armor with gold trim, surrounded by glowing green healing aura, "+SP+"a fierce green poison hydra spirit",
"healer":CH+"ONE single blue fan-tailed betta fish high priest with a huge flowing fan tail like wings, purple and white robe with gold and glowing armor pieces, holding a tall staff with a big glowing crescent moon crystal, only one character, "+SP+"a fierce white light angel orb",
"flounder":CH+"flat tan flounder fish juggernaut with both eyes on one side of its head, heavy dark bronze armor with gold trim and spikes, holding a huge tall ornate door-shaped tower shield with a glowing blue crystal, "+SP+"a fierce dark shadow and water spirit",
"pharmacist":CH+"green and yellow catfish alchemist with whiskers and a huge backpack of glowing potion bottles, dark green coat armor with gold trim, bubbling glowing potions and toxic fumes, "+SP+"a fierce yellow lightning and poison spirit",
"carp":CH+"muscular fish-headed warlord with brown carp head and a tall blazing orange flame mane, heavy dark bronze plate armor with glowing flame cracks and gold trim, holding a gigantic war hammer with a burning rune head, "+SP+"a fierce lightning and light spirit",
"catfish":CH+"dark navy catfish juggernaut in massive black armor with silver and purple trim, holding a huge round shield with a glowing purple star gem, purple electric aura, "+SP+"a fierce dark lightning spirit",
"herbalist":CH+"green and yellow frog-like fish druid with a wild flower and leaf crown crest, thorned living-wood armor with gold trim, holding a tall staff with a giant glowing flower, floating petals and spores, "+SP+"a fierce green thorn flower spirit",
"rogue":CH+"slim dark navy blue fish-humanoid assassin with a purple fin crest, glowing eyes, black armor with glowing purple veins and gold trim, holding TWO long glowing teal daggers, crouching ready stance, dark mist, "+SP+"a fierce poison and shadow spirit",
"crescent":CH+"purple spotted fish-headed warrior with a fish snout and a large round fish eye, ornate dark purple and silver armor with gold crescent moon emblems and a flowing cape, holding a gigantic glowing white crescent moon scythe, "+SP+"a fierce light and shadow moon spirit"}
S="pixel art character sprite for a side-view 2D RPG, fish soldier, ultimate awakened form, full body centered, facing right, thick dark outline, rich cel shading, highly detailed, no text, no background, "
out=pathlib.Path('/home/claude/mon3/awk2')
for k in P:
    if (out/f'{k}.png').exists():continue
    b0=bal()
    for att in range(2):
        try:
            r=call('/create-image-pixen',{"description":S+P[k],"image_size":{"width":128,"height":128},"outline":"single color black outline","detail":"highly detailed","view":"side","direction":"east","no_background":True});break
        except Exception as e:
            time.sleep(25);b=bal()
            if b<b0: r=None;print('charged but failed',k,flush=True);break
            if att==1: raise
    if r is None: break
    (out/f'{k}.png').write_bytes(base64.b64decode(r['image']['base64']))
    time.sleep(4);b1=bal()
    open(out/'log.jsonl','a').write(json.dumps({'k':k,'before':b0,'after':b1})+'\n');print(k,b0,b1,flush=True)
