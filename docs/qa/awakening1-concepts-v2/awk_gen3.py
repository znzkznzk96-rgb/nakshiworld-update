import json,base64,urllib.request,sys,pathlib,time
hdr={'Authorization':'Bearer '+open('/tmp/.plk').read().strip(),'Content-Type':'application/json'}
def call(url,data=None):
    r=urllib.request.Request('https://api.pixellab.ai/v2'+url,data=json.dumps(data).encode() if data is not None else None,headers=hdr)
    return json.loads(urllib.request.urlopen(r,timeout=180).read())
bal=lambda:call('/balance')['subscription']['generations']
CH="stocky heroic proportions, serious fierce expression, realistic fish head with detailed scales, NOT cute, NOT round big eyes, no crown, "
SP="a small clearly visible glowing spirit companion floating beside it: "
P={
"carp":CH+"muscular fish-headed warrior with a brown carp head and a tall orange flame-colored mane crest like a mohawk, heavy bronze plate armor with golden trim, holding a huge war hammer with a glowing flame rune head, "+SP+"a yellow lightning spark and a white light orb",
"rogue":CH+"sleek slim dark navy blue fish-humanoid assassin with a purple fin crest, glowing eyes, black and purple tight armor with golden trim, holding TWO glowing teal daggers one in each hand, crouching ready stance, thin dark mist, "+SP+"a green poison drop and a dark wisp",
"crescent":CH+"purple spotted fish-headed warrior with a clear fish snout and large round fish eye, ornate purple and silver armor with golden crescent moon emblems and a short cape, holding a huge glowing white crescent moon blade, "+SP+"a white light orb and a dark purple wisp",
"puffer":CH+"muscular green spiky pufferfish bruiser with a green spiked body and armored plates, angry yellow eyes, thick dark green armor with golden trim, holding a big oval glowing emerald green gem shield, "+SP+"a green poison bubble",
"flounder":CH+"flat tan flounder-fish soldier with both eyes on one side of its flat head, thick bronze armor with golden trim, holding a very tall ornate door-shaped shield with a blue crystal in the middle, "+SP+"a dark wisp and a water drop"}
S="pixel art character sprite for a side-view 2D RPG, fish soldier, a powerful awakened evolved form, full body centered, facing right, thick dark outline, rich cel shading, highly detailed, no text, no background, "
out=pathlib.Path('/home/claude/mon3/awk1')
only=sys.argv[2:] ;tag=sys.argv[1]
for k in (only or P):
    b0=bal()
    r=call('/create-image-pixen',{"description":S+P[k],"image_size":{"width":128,"height":128},"outline":"single color black outline","detail":"highly detailed","view":"side","direction":"east","no_background":True})
    (out/f'{k}_{tag}.png').write_bytes(base64.b64decode(r['image']['base64']))
    time.sleep(4);b1=bal()
    open(out/'log.jsonl','a').write(json.dumps({'k':k,'try':tag,'before':b0,'after':b1})+'\n');print(k,tag,b0,b1,flush=True)
