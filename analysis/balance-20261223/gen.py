import json,re
R='/home/claude/nakshiworld-update/game/addons/expedition/'
c=json.load(open(R+'catalog.json'));src=open(R+'model.gd').read()
def arr(n):return json.loads(re.search(r'const '+n+r' = (\[.*?\])[^\n\]]*\n',src).group(1))
A,B,H=[arr(n) for n in ['ENEMY_ATTACK_SCALE','ENEMY_ATTACK_BOOST','ENEMY_HP_BOOST']];CH=arr('CHAPTER_ENEMY_SCALE')
en={str(e['id']):e for e in c['enemies']}
o='static const double SA[60]={%s},BA[60]={%s},BH[60]={%s},CS[6]={%s};\n'%tuple(','.join(map(repr,map(float,x))) for x in (A,B,H,CH))
o+='static const int ST[15][3][3]={%s};\n'%','.join('{'+','.join('{%d,%d,%d}'%(s['stars'][str(k)]['hp'],s['stars'][str(k)]['atk'],s['stars'][str(k)]['def']) for k in (1,2,3))+'}' for s in c['soldiers'])
rl={'attack':0,'defense':1,'support':2}
o+='static const int ROLE[15]={%s};\n'%','.join(str(rl[s['role']]) for s in c['soldiers'])
o+='static const int EN[60][3][3]={%s};\n'%','.join('{'+','.join('{%d,%d,%d}'%(en[str(k)]['hp'],en[str(k)]['atk'],en[str(k)]['defense']) for k in r)+'}' for r in c['rounds'])
open('data.h','w').write(o)
