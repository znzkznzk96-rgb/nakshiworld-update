import json,base64,urllib.request,sys,pathlib,time
hdr={'Authorization':'Bearer '+open('/tmp/.plk').read().strip(),'Content-Type':'application/json'}
def call(url,data=None):
    r=urllib.request.Request('https://api.pixellab.ai/v2'+url,data=json.dumps(data).encode() if data is not None else None,headers=hdr)
    return json.loads(urllib.request.urlopen(r,timeout=180).read())
bal=lambda:call('/balance')['subscription']['generations']
P={
"perch":"blue perch fish warrior with a blue fin crest in ornate silver armor trimmed with gold, thick golden shoulder plates, holding a large golden trident spear, faint blue water aura",
"eel":"golden-orange electric catfish archer in light armor, holding a larger glowing crossbow with lightning crackling, golden plated shoulder, electric blue sparks around body",
"puffer":"green spiky pufferfish shield warrior with larger sharper spikes and heavy dark green armor with gold trim, holding a big glowing green emerald shield",
"crucian":"orange crucian carp shield soldier in white armor with gold ornaments and a big golden sun-emblem round shield, red crest, noble knight look",
"angler":"purple anglerfish mage with a huge brightly glowing golden lantern, ornate dark purple armored robe covered in gold trim and gems, many floating glowing golden runes and magic circle around, glowing aura",
"flying":"cyan flying fish swordsman with large wing-like fins spread, ornate blue and silver armor with gold trim, long elegant sword with glowing edge",
"loach":"brown loach medic with a large green-cross backpack and bigger medical kit, green military armor with gold trim, glowing healing green light",
"healer":"ONE single light-blue fan-tailed fish healer character, purple and white priestess robe with gold ornaments, holding a tall crystal moon staff glowing, floating light orbs, only one character",
"flounder":"tan flounder shield soldier in heavy bronze armor with gold ornaments and a large tall ornate door-like shield with glowing blue crystal",
"pharmacist":"green and yellow catfish apothecary with a large backpack of glowing potion bottles, ornate green robe with gold trim, bubbling glowing potions around",
"carp":"orange-brown carp warrior in heavy bronze plate armor with golden ornaments, holding a huge war hammer with glowing orange rune head, fiery crest",
"catfish":"dark navy catfish shield soldier in thick dark armor with silver trim, holding a big round shield with a bright glowing purple star gem, purple aura",
"herbalist":"green and yellow frog-like fish herbalist druid with flower crown, leaf armor with gold trim, holding a taller staff with a big glowing flower, floating petals",
"rogue":"dark blue shark-like fish rogue with purple fin crest, sleek black armor with purple trim, two longer glowing teal daggers, dark misty aura",
"crescent":"purple spotted fish warrior in ornate purple and silver armor with gold moon emblems, holding a huge glowing crescent moon blade, soft moonlight aura"}
S="pixel art character sprite for a side-view 2D RPG, anglerfish-style fish soldier, a powerful awakened evolved form, full body centered, facing right, thick dark outline, rich cel shading, highly detailed, no text, no background, "
out=pathlib.Path('/home/claude/mon3/awk1')
only=sys.argv[2:] ;tag=sys.argv[1]
for k in (only or P):
    b0=bal()
    r=call('/create-image-pixen',{"description":S+P[k],"image_size":{"width":128,"height":128},"outline":"single color black outline","detail":"highly detailed","view":"side","direction":"east","no_background":True})
    (out/f'{k}_{tag}.png').write_bytes(base64.b64decode(r['image']['base64']))
    time.sleep(4);b1=bal()
    open(out/'log.jsonl','a').write(json.dumps({'k':k,'try':tag,'before':b0,'after':b1})+'\n');print(k,tag,b0,b1,flush=True)
