import json,base64,urllib.request,sys,pathlib
sys.path.insert(0,'/home/claude/mon3');from chdata56 import D,STYLE
hdr={'Authorization':'Bearer '+open('/tmp/.plk').read().strip(),'Content-Type':'application/json'}
ch=int(sys.argv[1]);names=sys.argv[2].split(',');out=pathlib.Path(f'/home/claude/mon3/base{ch}')
def call(url,data=None):
    r=urllib.request.Request('https://api.pixellab.ai/v2'+url,data=json.dumps(data).encode() if data is not None else None,headers=hdr)
    return json.loads(urllib.request.urlopen(r,timeout=180).read())
def bal():return call('/balance')['subscription']['generations']
S="pixel art enemy monster sprite for a side-view 2D RPG battle, single creature, full body centered, facing left, thick dark outline, flat cel shading, "+STYLE[ch]+", no text, no gradients, no anti-aliasing, "
for name in names:
    if (out/f'{name}.png').exists():continue
    b0=bal();size=128 if name.startswith('b') else 64
    resp=call('/create-image-pixen',{"description":S+D[ch][name],"image_size":{"width":size,"height":size},"outline":"single color black outline","detail":"medium detail","view":"side","direction":"west","no_background":True})
    (out/f'{name}.png').write_bytes(base64.b64decode(resp['image']['base64']))
    import time;time.sleep(3);b1=bal();rec={'ch':ch,'name':name,'before':b0,'after':b1,'cost':b0-b1}
    open(out/'log.jsonl','a').write(json.dumps(rec)+'\n');print(rec,flush=True)
    if b0-b1!=1:print('COST MISMATCH');break
