import json,base64,urllib.request,pathlib,time,sys
hdr={'Authorization':'Bearer '+open('/tmp/.plk').read().strip(),'Content-Type':'application/json'}
def call(url,data=None):
    r=urllib.request.Request('https://api.pixellab.ai/v2'+url,data=json.dumps(data).encode() if data is not None else None,headers=hdr)
    return json.loads(urllib.request.urlopen(r,timeout=180).read())
bal=lambda:call('/balance')['subscription']['generations']
CH="ascended elemental spirit being, half human half fish, fish head with a human-like slender upper body, the whole body is a semi-translucent glowing elemental material with fine scale pattern, no separate armor, golden markings and scale ornaments engraved on the body, absolutely NO legs and NO feet, from the waist down it is ONE single long fish tail only, the lower body flows into a long fin-like tail that makes it hover slightly above the ground, calm divine expression, same size as a normal soldier, one solid compact silhouette, NO smoke, NO particles, NO aura, NO separate spirit, NO floating objects, NO ground shadow, only ONE held item, "
P={
"eel":CH+"lightning spirit, slender humanoid upper body standing upright (NOT a whole fish body), translucent golden brown skin with a long eel-like tail fin, holding a golden crossbow with both hands",
"crucian":CH+"light spirit, translucent orange and white body with a red plume like fin crest and a flowing orange-white fish tail, holding a big round golden shield",
"angler":CH+"shadow spirit, translucent deep purple body with a small lantern lure on its forehead and a dark purple tail fin, holding a tall lantern staff, no water drops",
"flying":CH+"wind and water spirit, translucent cyan body with large wing-like pectoral fins on the back, golden markings on the skin, long cyan tail fin, holding a long slim katana",
"loach":CH+"poison healing spirit, translucent brown and green body with long whiskers and a red cross mark on the chest, long brown eel-like tail fin, holding a medical staff",
"flounder":CH+"shadow water spirit, translucent tan and bronze body with both eyes on one side of the head and a bronze flat tail fin, golden markings on the skin, holding a tall rectangular tower shield"}
S="pixel art character sprite for a side-view 2D RPG, ascended final form, full body centered, facing right, thick dark outline, cel shading, no text, no background, "
out=pathlib.Path('/home/claude/mon3/awk3')
for k in (sys.argv[1:] or P):
    if (out/f'{k}.png').exists():continue
    b0=bal()
    r=call('/create-image-pixen',{"description":S+P[k],"image_size":{"width":128,"height":128},"outline":"single color black outline","detail":"medium detail","view":"side","direction":"east","no_background":True})
    (out/f'{k}.png').write_bytes(base64.b64decode(r['image']['base64']))
    time.sleep(4);b1=bal()
    open(out/'log.jsonl','a').write(json.dumps({'k':k,'before':b0,'after':b1})+'\n');print(k,b0,b1,flush=True)
