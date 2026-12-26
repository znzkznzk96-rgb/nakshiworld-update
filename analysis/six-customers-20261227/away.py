# away.py <저장 폴더> <시간> : 저장 속 시각을 모두 그만큼 앞으로 당겨, 그 시간 동안 앱을 꺼 둔 것처럼 만든다
import json,sys,time
p=sys.argv[1]+'/godot/app_userdata/낚시월드/save.json';d=json.load(open(p));now=time.time();h=float(sys.argv[2])*3600;hit=[]
def walk(x,k=''):
    if isinstance(x,dict):
        for a in x:
            v=x[a]
            if isinstance(v,(int,float)) and not isinstance(v,bool) and now-86400*3<v<now+86400*3:x[a]=v-h;hit.append(k+'/'+a)
            else:walk(v,k+'/'+a)
    elif isinstance(x,list):
        for i,v in enumerate(x):walk(v,k+'/%d'%i)
walk(d);json.dump(d,open(p,'w'),ensure_ascii=False)
import os
if os.path.exists(p+'.bak'):os.remove(p+'.bak')
print('당긴 시각',hit)
