import json,base64,urllib.request,pathlib,time,sys
hdr={'Authorization':'Bearer '+open('/tmp/.plk').read().strip(),'Content-Type':'application/json'}
def call(url,data=None):
    r=urllib.request.Request('https://api.pixellab.ai/v2'+url,data=json.dumps(data).encode() if data is not None else None,headers=hdr)
    return json.loads(urllib.request.urlopen(r,timeout=180).read())
bal=lambda:call('/balance')['subscription']['generations']
CH="ascended elemental spirit being, half human half fish, fish head with a human-like slender upper body, the whole body is a semi-translucent glowing elemental material with fine scale pattern, no separate armor, golden markings and scale ornaments engraved on the body, no legs, the lower body flows into a long fin-like tail that makes it hover slightly above the ground, calm divine expression, same size as a normal soldier, one solid compact silhouette, NO smoke, NO particles, NO aura, NO separate spirit, NO floating objects, NO ground shadow, only ONE held item, "
P={
"perch":CH+"water spirit, translucent blue body with a spiky blue dorsal fin crest, holding a golden trident",
"eel":CH+"lightning spirit, translucent golden brown body with a long slender tail fin, holding a golden crossbow",
"puffer":CH+"poison spirit, translucent green body with soft rounded spiky fins like a pufferfish, holding a big round green shield",
"crucian":CH+"light spirit, translucent orange and white body with a red plume like fin crest, holding a big round golden shield",
"angler":CH+"shadow spirit, translucent purple body with a small lantern lure on its forehead, holding a tall lantern staff",
"flying":CH+"wind and water spirit, translucent cyan body with wing-like fins on the arms, holding a long slim katana",
"loach":CH+"poison healing spirit, translucent brown and green body with long whiskers and a red cross mark on the chest, holding a medical staff",
"healer":CH+"light spirit, translucent blue and white body with a flowing betta fan fin crest, holding a staff with a golden crescent moon top",
"flounder":CH+"shadow water spirit, flat translucent tan and bronze body with both eyes on one side of the head, holding a tall rectangular tower shield",
"pharmacist":CH+"poison lightning spirit, translucent green and yellow body with whiskers, holding one glowing potion flask",
"carp":CH+"fire spirit, translucent orange-brown body with a flame-like orange fin mane, holding a golden war hammer",
"catfish":CH+"dark lightning spirit, translucent dark navy body with whiskers, holding a big round shield with a purple gem",
"herbalist":CH+"nature spirit, translucent green body with a leaf crest, holding a tall staff with a flower on top",
"rogue":CH+"poison shadow spirit, slim translucent dark navy body with a purple fin crest, holding two short teal daggers",
"crescent":CH+"moon spirit, translucent purple and silver body with spots and a large round eye, holding a glowing crescent moon shaped shield"}
S="pixel art character sprite for a side-view 2D RPG, ascended final form, full body centered, facing right, thick dark outline, cel shading, no text, no background, "
out=pathlib.Path('/home/claude/mon3/awk3')
for k in (sys.argv[1:] or P):
    if (out/f'{k}.png').exists():continue
    b0=bal()
    r=call('/create-image-pixen',{"description":S+P[k],"image_size":{"width":128,"height":128},"outline":"single color black outline","detail":"medium detail","view":"side","direction":"east","no_background":True})
    (out/f'{k}.png').write_bytes(base64.b64decode(r['image']['base64']))
    time.sleep(4);b1=bal()
    open(out/'log.jsonl','a').write(json.dumps({'k':k,'before':b0,'after':b1})+'\n');print(k,b0,b1,flush=True)
