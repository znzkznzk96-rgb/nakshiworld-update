import json,base64,io,os,sys,time,urllib.request
from PIL import Image
H=open('/tmp/plk_path2').read().strip()
hdr={'Authorization':H,'Content-Type':'application/json'}
def call(url,data=None):
    r=urllib.request.Request('https://api.pixellab.ai/v2'+url,data=data,headers=hdr)
    return json.loads(urllib.request.urlopen(r,timeout=180).read())
M={
"n02":"the armored duck winds up then headbutts forward with its spiked helmet, body slams forward fast and snaps back",
"n03":"the ice cube tilts back, then rolls and slams forward into a body tackle, sparkles shake, returns to place",
"n04":"the beach ball squashes down, jumps high, then slams down hard onto the ground with a squash, bounces back",
"n05":"the spiky balloon swells up big, then shoots its spikes outward in all directions and shrinks back",
"n06":"the crab raises both claws high then snaps them down hard in front, shell wobbles, returns",
"n07":"the crab raises both scissor claws wide then snips them together quickly twice, body lunges forward and back",
"n08":"the golem raises both fists high then smashes them down hard, body shakes with the impact, returns",
"n09":"the ghost pulls back then dashes forward fast through the air in a bump attack, wavy tail streams behind, floats back",
"n10":"the ghost leans back then spits a fast jet of water forward from the snorkel, body recoils, floats back",
"n11":"the shadow blob squashes down then lunges forward and hurls a dark blob forward, body recoils, returns",
"n12":"the spiky shadow blob puffs up and flings its spikes forward in a burst, body recoils, returns",
"n13":"the hand rises high out of the drain then grabs forward fast with fingers closing, pulls back into the drain",
"n14":"the big hand rises high out of the drain then slaps forward hard in a wide sweep, claws spread, pulls back",
"n15":"the ladder creature leans back then lunges forward and bites down with its ladder-rung teeth, body shakes, returns",
"n16":"the heavy ladder creature rears back then slams forward and chomps with its wide jaw, shakes, returns",
"n17":"the lifeguard soldier winds up then hurls the life ring forward fast, body twists with the throw, returns",
"n18":"the jellyfish pulls its tentacles back then lashes them forward like whips, dome pulses, returns",
}
import sys as _s
def run(k):
  global out
  out=f'anim/{k}'
  im=Image.open(f'final/{k}.png').convert('RGBA'); im=im.resize((128,128),Image.NEAREST); b=io.BytesIO(); im.save(b,'PNG')
  req={"first_frame":{"type":"base64","base64":base64.b64encode(b.getvalue()).decode(),"format":"png"},"description":M[k],"frame_count":8,"seed":20261205,"no_background":True,"direction":"west","view":"side"}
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
  if os.path.exists(f'anim/{k}.rec.json'): print('skip',k);continue
  run(k)
