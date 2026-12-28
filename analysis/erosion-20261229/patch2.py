import json
T=json.load(open('price.json'));B=[500,700,900,1000,600,600,1000,1100,2000,2400,2800,3600,2400,3200,5500,6500,7500,12000,15000,500000]
s=open('/tmp/pads/pace_dead.gd').read()
def rep(a,b):
    global s
    assert s.count(a)>=1,a
    s=s.replace(a,b,1)
M='[[],%s,%s]'%tuple(json.dumps([round(T[z][i]/B[i],4) for i in range(20)]) for z in('1','2'))
rep('	func fish_price(sp:int,st:int,grade:int,lf:float)->int:return int(round(super(sp,st,grade,lf)*','	var zn:=0;var steps:=[];var zstep:=0;const BYS=[[0,1,2,3,4,5,6,7],[8,9,10,11,12,13],[14,15,16],[17,18],[19]];const STEP=[0,1,2,8,14,3,4,9,10,15,5,6,11,12,16,7,13,17,18];var ZD:={};var zcells:=0;const ZM=%s\n	func start_wait()->void:\n		super()\n		if zn>0 and int(S.sp)/20==2:\n			if not steps.is_empty():\n				var o:=[]\n				while o.is_empty():\n					for q in BYS[int(S.star)]:\n						if STEP.find(q)>=0 and STEP.find(q)<5*(zstep+1)-int(zstep==3):o.append(q)\n					if o.is_empty():S.star=int(S.star)-1\n				S.sp=40+int(o.pick_random())\n			S.star0=S.star;S.star=maxi(int(S.star),zn)\n	func fish_price(sp:int,st:int,grade:int,lf:float)->int:return int(round(super(sp,st,grade,lf)*(ZM[zn][sp%%20] if zn>0 and sp/20==2 else 1.0)*'%M)
rep('		DEX[name]=seen\n		S.weight=W_BASE[S.star]*','''		if zn>0 and int(S.sp)/20==2:
			var zk:="z%d:%d"%[zn,int(S.sp)%20];var za:Array=ZD.get(zk,[])
			if not S.grade in za:za.append(S.grade);zcells+=1
			ZD[zk]=za
		else:DEX[name]=seen
		S.weight=W_BASE[int(S.get("star0",S.star))]*''')
rep('func fkey()->String:return "%d|%d|%d|%d"%[region,','func fkey()->String:return "%s|%d|%d|%d"%[["","z1","z2"][m.zn] if m.zn>0 and int(m.S.sp)/20==2 else str(region),')
rep('		m.capture_robot.update(m,dt)','		if m.zn<2:m.capture_robot.update(m,dt)')
rep('	return [attempts,caught,fails,m.DEX.size(),g,','	return [attempts,caught,fails,m.DEX.size()+m.ZD.size(),g+m.zcells,')
rep('func snap()->Array:return [m.DEX.size(),','func snap()->Array:return [m.DEX.size()+m.ZD.size(),')
rep('func has(k:String)->bool:return k in P.get("dia",[])','''func has(k:String)->bool:return k in P.get("dia",[])
var zopen:=0;var zmax:=[0,0,0];var zg:=0.0;var ztime:=[0.0,0.0,0.0];var zcat:=[0,0,0];var zgold:=[0.0,0.0,0.0];var zday:={};var ztry:=0
func zone()->void:
	m.zn=0
	if not P.has("zg") or region!=2:return
	var low:=0
	for q in range(40,57):low+=int(m.DEX.has(m.fish_key(q)))
	m.zn=zopen if low>=15 or not P.get("collector",false) else 0
	if P.has("st") and m.zn>0:m.steps=P.st;m.zstep=0 if m.zn>zopen else clampi(maxi(int(zg/float(P.st[m.zn-1])),zmax[m.zn]),0,3);zmax[m.zn]=m.zstep
func gate_try()->void:
	if not P.has("zg") or region!=2 or zopen>=2 or m.zn!=zopen or m.S.get("owner",false):return
	if zg>=float(P.zg[zopen]):ztry+=1;m.S.gate=true;m.S.sp=57+zopen;m.S.star=3;m.S.star0=3''')
rep('var start=m.clock;m.start_cast();','zone();var e00:float=elapsed;var c00:int=caught;var w00:float=worth;var gt:=false;var ow0:=false;var start=m.clock;m.start_cast();')
rep('m.hook_tap();m.start_fight();','m.hook_tap();gate_try();gt=m.S.get("gate",false);ow0=m.S.get("owner",false);m.start_fight();')
rep('			attempts+=1\n','''			if gt:
				if caught>c00:zopen+=1;zg=0.0;zday[str(zopen+1)]=[day,snappedf(elapsed/3600,.2),caught];note("새 구역")
				else:zg*=.9
			elif caught>c00 and region==2:zg+=1.0
			if region==2 and caught>c00:
				zcat[m.zn]+=1
				if not ow0:zgold[m.zn]+=worth-w00
			attempts+=1
''')
rep('advance(spent+lag);lag=0.0;','advance(spent+lag);lag=0.0;ztime[m.zn]+=(elapsed-e00) if region==2 else 0.0;')
rep('	for e in ev:kinds' if '	for e in ev:kinds' in s else 'print("손님 ",JSON.stringify({',('	for e in ev:kinds' if '	for e in ev:kinds' in s else 'print("손님 ",JSON.stringify({"zday":zday,"zcat":zcat,"zgold":zgold,"ztime":ztime,"ZD":m.ZD.size(),"ztry":ztry,'))
rep('		var raw:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(P.fast))\n','		var raw:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(P.fast));var rz:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(str(P.fast).replace("/tmp/pads/hand_","/tmp/ez/z_")))\n		for k in rz:\n			for u in ["z1_1.18","z2_0.95"]:\n				if k.begins_with(u+"|"):raw[k.replace(u,u.left(2))]=rz[k]\n')
open('pace_step.gd','w').write(s)
