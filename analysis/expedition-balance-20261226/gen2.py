# 리비전 3 표까지 뽑는 C 머리글
import re,runpy
runpy.run_path('/tmp/es/gen.py')
D='/tmp/wt237/game/addons/expedition/';s=open(D+'model.gd').read();t=open(D+'tier_skills.gd').read()
def arr(n,src=s):return eval(re.search(r'const %s\s*:?=\s*(\[.*?\])\s*(?:#.*)?\n'%n,src,re.S).group(1))
o=open('/tmp/es/data.h','a')
for n in('FOE_HP','FOE_ATK'):o.write('static double %s[60]={%s};\n'%(n,','.join(map(str,arr(n)))))
o.write('static const double FTAKE[4]={%s},FATK[3]={%s};\nstatic const int ADV[60]={%s};\n'%(','.join(map(str,arr('FORM_TAKE'))),','.join(map(str,arr('FORM_ATK'))),','.join(map(str,arr('ADVICE')))))
m=eval(re.search(r'const MIGHT = (\[.*?\]\])',t,re.S).group(1));o.write('static const double MIGHT[3][15]={%s};\n'%','.join('{'+','.join(map(str,r))+'}' for r in m));o.close()
