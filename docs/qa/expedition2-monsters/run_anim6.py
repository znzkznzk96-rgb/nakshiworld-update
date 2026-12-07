import json,base64,io,os,sys,time,urllib.request
from PIL import Image
H=open('/tmp/plk_path2').read().strip()
hdr={'Authorization':H,'Content-Type':'application/json'}
def call(url,data=None):
    r=urllib.request.Request('https://api.pixellab.ai/v2'+url,data=data,headers=hdr)
    return json.loads(urllib.request.urlopen(r,timeout=180).read())
M={
"b3R":"the pump machine raises both pipe arms high, then slams them down hard in front with a heavy forward lunge, steam bursts out from its body, pressure gauge eye flashes, then settles back, very large powerful motion",
"b7R":"the tile colossus raises both giant fists high overhead, then smashes them down hard into the ground, body leans far forward, tile fragments fly, ground shakes, then returns, very large powerful motion",
"b10R":"the drowned king raises one arm and sweeps it forward, long tentacles lash out forward in a wide flowing strike, cloak billows, crown glows, then returns, very large powerful motion",
}
import sys as _s
def run(k):
  global out
  out=f'anim3/{k}'
  im=Image.open(f'final/{k}.png').convert('RGBA'); im=im; b=io.BytesIO(); im.save(b,'PNG')
  req={"first_frame":{"type":"base64","base64":base64.b64encode(b.getvalue()).decode(),"format":"png"},"description":M[k],"frame_count":8,"seed":20261207,"no_background":True,"direction":"west","view":"side"}
  b0=call('/balance')['subscription']['generations']
  r=call('/animate-pixminimax',json.dumps(req).encode()); jid=r.get('background_job_id')
  json.dump({"job":jid,"before":b0},open(out+'.job.json','w')); print(k,'job',jid,flush=True)
  for _ in range(60):
      time.sleep(10); s=call(f'/background-jobs/{jid}')
      if s.get('status') in('completed','failed'): break
  if s.get('status')!='completed': print('FAIL',k,str(s)[:300]); raise SystemExit(1)
  ims=s['last_response']['images']; fr=[]
  for i,x in enumerate(ims):
      d=x['base64'] if isinstance(x,dict) else x; f=Image.open(io.BytesIO(base64.b64decode(d))).convert('RGBA'); fr.append(f); f.save(f'{out}_{i:02d}.png')
  sh=Image.new('RGBA',(fr[0].width*len(fr),fr[0].height),(24,30,44,255))
  for i,f in enumerate(fr): sh.alpha_composite(f,(i*f.width,0))
  sh.save(out+'_strip.png')
  b1=call('/balance')['subscription']['generations']
  json.dump({"job":jid,"before":b0,"after":b1,"desc":M[k],"frames":len(fr),"size":fr[0].size},open(out+'.rec.json','w'),ensure_ascii=False)
  print(k,len(fr),fr[0].size,b0,'->',b1,flush=True)

for k in sys.argv[1:]:
  if os.path.exists(f'anim3/{k}.rec.json'): print('skip',k);continue
  run(k)
