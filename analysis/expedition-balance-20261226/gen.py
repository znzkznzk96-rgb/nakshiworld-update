# model.gd·catalog.json에서 숫자를 뽑아 C 머리글로
import re,json,sys
D=sys.argv[1] if len(sys.argv)>1 else '/tmp/wt237/game/addons/expedition/'
s=open(D+'model.gd').read();c=json.load(open(D+'catalog.json'));t=open(D+'tier_skills.gd').read()
def arr(n,src=s):return eval(re.search(r'const %s\s*:?=\s*(\[.*?\])\s*(?:#.*)?\n'%n,src,re.S).group(1))
o=open('/tmp/es/data.h','w');S=c['soldiers'];E=c['enemies'];ix={str(e['id']):i for i,e in enumerate(E)}
o.write('static const int SOL[15][3][3]={%s};\n'%','.join('{'+','.join('{%d,%d,%d}'%(u['stars'][k]['hp'],u['stars'][k]['atk'],u['stars'][k]['def']) for k in '123')+'}' for u in S))
o.write('static const int ROLE[15]={%s};\n'%','.join(str({'defense':0,'attack':1,'support':2}[u['role']]) for u in S))
o.write('static const double EN[%d][3]={%s};\n'%(len(E),','.join('{%s,%s,%s}'%(e['hp'],e['atk'],e['defense']) for e in E)))
o.write('static const int BOSS[%d]={%s};\n'%(len(E),','.join(str(int(str(e['id']).endswith('R'))) for e in E)))
o.write('static const int RND[60][3]={%s};\n'%','.join('{%s}'%','.join(str(ix[str(k)]) for k in r) for r in c['rounds']))
for n in ('ENEMY_ATTACK_SCALE','ENEMY_ATTACK_BOOST','ENEMY_HP_BOOST'):o.write('static double %s[60]={%s};\n'%(n,','.join(map(str,arr(n)))))
o.write('static double CHSC[6]={%s};\n'%','.join(map(str,arr('CHAPTER_ENEMY_SCALE'))))
o.write('static const double CDS[3][15]={%s};\n'%','.join('{%s}'%','.join(map(str,r)) for r in eval(re.search(r'const CDS = (\[\[.*?\]\])',t).group(1))))
o.write('static const double TRAIN[4]={%s},AWK[4]={%s};\n'%(','.join(map(str,arr('TRAINING'))),','.join(map(str,arr('AWAKEN_MULT')))))
g=lambda n,src:float(re.search(r'const %s = ([\d.]+)'%n,src).group(1))
o.write('static double SM_WAIT=%s,SM_FRONT=%s,SM_REST=%s;\n'%(g('SMASH_WAIT',t),g('SMASH_FRONT',t),g('SMASH_REST',t)))
o.close();print('ok',len(E))
