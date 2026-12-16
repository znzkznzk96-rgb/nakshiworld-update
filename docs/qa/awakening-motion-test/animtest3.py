import json,base64,io,time,urllib.request
from PIL import Image
hdr={'Authorization':'Bearer '+open('/tmp/.plk').read().strip(),'Content-Type':'application/json'}
def call(url,data=None):
    r=urllib.request.Request('https://api.pixellab.ai/v2'+url,data=json.dumps(data).encode() if data is not None else None,headers=hdr)
    return json.loads(urllib.request.urlopen(r,timeout=180).read())
bal=lambda:call('/balance')['subscription']['generations']
im=Image.open('/home/claude/mon3/animtest/perch_nospirit.png').convert('RGBA')
c=Image.new('RGBA',(256,256),(0,0,0,0));c.alpha_composite(im,(20,64));im=c
b=io.BytesIO();im.save(b,'PNG')
req={"first_frame":{"type":"base64","base64":base64.b64encode(b.getvalue()).decode(),"format":"png"},"description":"the fish soldier steps forward and leans his whole body into a powerful long spear thrust with both arms fully extended, then pulls back to ready stance, big clear body movement, keep the same design and colors, NO slash effect, NO energy trail, NO particles","frame_count":8,"seed":20261218,"no_background":True,"direction":"east","view":"side"}
b0=bal();print('before',b0,flush=True);r=call('/animate-pixminimax',req);jid=r.get('background_job_id')
for _ in range(90):
    time.sleep(10);s=call(f'/background-jobs/{jid}')
    if s.get('status') in('completed','failed'):break
if s.get('status')!='completed':print('FAIL',str(s)[:300]);raise SystemExit
fr=[]
for i,x in enumerate(s['last_response']['images']):
    d=x['base64'] if isinstance(x,dict) else x
    f=Image.open(io.BytesIO(base64.b64decode(d))).convert('RGBA');fr.append(f);f.save(f'/home/claude/mon3/animtest/perch3_{i:02d}.png')
time.sleep(4);b1=bal();print(b0,b1,len(fr),fr[0].size)
sh=Image.new('RGBA',(256*4,256*2),(30,40,56,255))
for i,f in enumerate(fr):sh.alpha_composite(f.resize((256,256),Image.NEAREST),((i%4)*256,(i//4)*256))
sh.save('/home/claude/mon3/animtest/perch3_sheet.png')
fr2=[Image.alpha_composite(Image.new('RGBA',f.size,(30,40,56,255)),f).resize((256,256),Image.NEAREST).convert('P') for f in fr]
fr2[0].save('/home/claude/mon3/animtest/perch3.gif',save_all=True,append_images=fr2[1:],duration=110,loop=0)
