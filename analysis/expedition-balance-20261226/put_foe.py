import re,sys
L=open(sys.argv[1]).read().split("\n");hp=L[0].split(",")[1:];at=L[1].split(",")[1:];assert len(hp)==len(at)==60
p='/tmp/wt237/game/addons/expedition/model.gd';s=open(p).read()
s=re.sub(r'const FOE_HP = \[.*?\]','const FOE_HP = [%s]'%','.join(hp),s,count=1);s=re.sub(r'const FOE_ATK = \[.*?\]','const FOE_ATK = [%s]'%','.join(at),s,count=1);open(p,'w').write(s);print('ok')
