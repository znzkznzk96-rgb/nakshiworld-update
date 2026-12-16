import json,base64,urllib.request,sys,pathlib,time
hdr={'Authorization':'Bearer '+open('/tmp/.plk').read().strip(),'Content-Type':'application/json'}
def call(url,data=None):
    r=urllib.request.Request('https://api.pixellab.ai/v2'+url,data=json.dumps(data).encode() if data is not None else None,headers=hdr)
    return json.loads(urllib.request.urlopen(r,timeout=180).read())
bal=lambda:call('/balance')['subscription']['generations']
CH="stocky heroic proportions, serious fierce expression, realistic fish head with detailed scales, NOT cute, NOT round big eyes, no crown, "
SP="a small clearly visible glowing spirit companion floating beside it: "
P={
"perch":CH+"blue perch fish-headed spear soldier with a tall spiky blue fin crest and a blue tail fin, silver plate armor with teal and golden trim, golden ornate shoulder guards, holding a long golden-ornamented spear with a bigger glowing blue spearhead, "+SP+"a blue water droplet spirit",
"eel":CH+"slim orange-gold fish-headed crossbow archer with a curled orange tail, light silver armor with golden trim, holding a large ornate golden crossbow crackling with lightning, "+SP+"a yellow lightning spark spirit",
"angler":CH+"purple anglerfish mage with a lantern lure on its head and a dark hood, dark armored purple robe with golden trim and gems, holding a glowing golden lantern, floating golden runes, "+SP+"a dark purple wisp spirit",
"flying":CH+"cyan flying fish swordsman with large translucent wing-like fins and a sleek head, silver-blue plate armor with golden trim, holding a long thin glowing sword, "+SP+"a blue water droplet and yellow spark spirit",
"loach":CH+"brown whiskered loach fish-headed medic with a large green medical backpack with a white cross and a medical kit bag, army green armor with golden trim, glowing green healing light, "+SP+"a green poison bubble and water droplet spirit",
"healer":CH+"ONE single blue fan-tailed betta fish healer with a big flowing fan tail, purple and white priestess robe with golden trim, holding a tall staff with a glowing crescent moon crystal, only one character, "+SP+"a white light orb and water droplet spirit"}
S="pixel art character sprite for a side-view 2D RPG, fish soldier, a powerful awakened evolved form, full body centered, facing right, thick dark outline, rich cel shading, highly detailed, no text, no background, "
out=pathlib.Path('/home/claude/mon3/awk1')
only=sys.argv[2:] ;tag=sys.argv[1]
for k in (only or P):
    b0=bal()
    r=call('/create-image-pixen',{"description":S+P[k],"image_size":{"width":128,"height":128},"outline":"single color black outline","detail":"highly detailed","view":"side","direction":"east","no_background":True})
    (out/f'{k}_{tag}.png').write_bytes(base64.b64decode(r['image']['base64']))
    time.sleep(4);b1=bal()
    open(out/'log.jsonl','a').write(json.dumps({'k':k,'try':tag,'before':b0,'after':b1})+'\n');print(k,tag,b0,b1,flush=True)
