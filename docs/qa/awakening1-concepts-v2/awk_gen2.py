import json,base64,urllib.request,sys,pathlib,time
hdr={'Authorization':'Bearer '+open('/tmp/.plk').read().strip(),'Content-Type':'application/json'}
def call(url,data=None):
    r=urllib.request.Request('https://api.pixellab.ai/v2'+url,data=json.dumps(data).encode() if data is not None else None,headers=hdr)
    return json.loads(urllib.request.urlopen(r,timeout=180).read())
bal=lambda:call('/balance')['subscription']['generations']
CH="chibi proportions, very big head and short stout small body, cute but heroic, same character as the base form, "
SP="a tiny cute floating spirit companion hovering beside it: "
P={
"perch":CH+"blue perch fish spear soldier with blue fin crest in silver armor now with golden trim, golden crown-like fin crest, long golden trident spear, "+SP+"a tiny water droplet spirit",
"eel":CH+"orange catfish crossbow archer in light armor now with golden trim, golden crown-like whiskers, bigger glowing crossbow, "+SP+"a tiny yellow lightning spark spirit",
"puffer":CH+"green spiky pufferfish shield soldier with big green shield, spiky armor now with golden trim and golden spike crown, "+SP+"a tiny green poison bubble spirit",
"crucian":CH+"orange crucian carp soldier with white armor and round sun shield now with golden trim, golden crown-like red crest, "+SP+"a tiny glowing light orb spirit",
"angler":CH+"purple anglerfish lantern mage in purple robe now with golden trim and golden crown ornament, bigger glowing lantern, "+SP+"a tiny dark shadow wisp spirit",
"flying":CH+"light blue flying fish swordsman with wing-like fins and silver armor now with golden trim, golden crown-like fin crest, glowing sword, "+SP+"a tiny water droplet and spark spirit",
"loach":CH+"brown loach medic with green medical backpack and green cross, army green armor now with golden trim, golden crown whiskers, "+SP+"a tiny green poison bubble and water drop spirit",
"healer":CH+"ONE single light blue fan-tailed fish healer with purple priestess robe, crystal moon staff, now with golden trim and golden crown, only one character, "+SP+"a tiny glowing light orb and water drop spirit",
"flounder":CH+"tan flounder shield soldier in bronze armor with tall door-like shield now with golden trim and golden crown ornament, "+SP+"a tiny dark shadow wisp and water drop spirit",
"pharmacist":CH+"green and yellow catfish apothecary with big backpack of potion bottles, green robe now with golden trim, golden crown whiskers, "+SP+"a tiny yellow spark and poison bubble spirit",
"carp":CH+"orange-maned carp warrior in bronze plate armor with big war hammer now with golden trim, golden flaming crest, "+SP+"a tiny yellow spark and light orb spirit",
"catfish":CH+"dark navy catfish shield soldier with round shield with purple star gem, dark armor now with golden trim, golden crown ornament, "+SP+"a tiny yellow spark and dark wisp spirit",
"herbalist":CH+"green and yellow frog-like fish herbalist with flower crown and flower staff, leaf armor now with golden trim, bigger glowing flower, "+SP+"a tiny green poison bubble and light orb spirit",
"rogue":CH+"dark blue shark-like fish rogue with purple fin crest and two glowing teal daggers, dark armor now with golden trim, golden crown fin crest, "+SP+"a tiny green poison bubble and dark wisp spirit",
"crescent":CH+"purple spotted fish warrior with crescent moon blade in purple armor now with golden trim and golden moon crown, "+SP+"a tiny light orb and dark wisp spirit"}
S="pixel art character sprite for a side-view 2D RPG, cute fish soldier, a powerful awakened evolved form, full body centered, facing right, thick dark outline, rich cel shading, highly detailed, no text, no background, "
out=pathlib.Path('/home/claude/mon3/awk1')
only=sys.argv[2:] ;tag=sys.argv[1]
for k in (only or P):
    b0=bal()
    r=call('/create-image-pixen',{"description":S+P[k],"image_size":{"width":128,"height":128},"outline":"single color black outline","detail":"highly detailed","view":"side","direction":"east","no_background":True})
    (out/f'{k}_{tag}.png').write_bytes(base64.b64decode(r['image']['base64']))
    time.sleep(4);b1=bal()
    open(out/'log.jsonl','a').write(json.dumps({'k':k,'try':tag,'before':b0,'after':b1})+'\n');print(k,tag,b0,b1,flush=True)
