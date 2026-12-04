import json,collections,sys
d=collections.defaultdict(list)
for f in ('r50.jsonl','r51.jsonl'):
    for l in open(f):
        r=json.loads(l);s=r['scenario'];d[(r['config'],s['area'],s['profile'],s['rod'],s['enh'],s['star'])].append(r)
nm=['대나무','카본','원투','선상','심해','은하']
def cell(v):
    ok=[x for x in v if x['success']];return "%3d%%/%3ds"%(100*len(ok)//len(v),sorted(x['seconds'] for x in ok)[len(ok)//2] if ok else 0)
for c in 'FG':
  for prof in (0,1):
    print('== 설정',c,'초보' if prof==0 else '보통','(5번) ★1 ★3 ★4 ★5')
    for rod in (2,3,4,5):
      for e in (0,5):
        print(nm[rod],'+%d'%e,' '.join(cell(d[(c,4,prof,rod,e,s)]) for s in (0,2,3,4)))
