# 탐험 3~6장 적·라운드 데이터 생성기. 사용: python3 gen_catalog.py <catalog.json> <out.json> [D 조정 JSON]
import json,sys,math
src,dst=sys.argv[1],sys.argv[2]
c=json.load(open(src))
c['enemies']=[e for e in c['enemies'] if not (isinstance(e['id'],int) and e['id']>40) and not str(e['id'])[0] in 'TUVW']
c['rounds']=c['rounds'][:20]
REF_HP,REF_ATK,REF_DEF=360,72,45   # 2장 후반 일반 적 기준
# (hp,atk,def) 가중치 — 일반 6종
NORMAL=[(.5,.5,.5),(.6,.6,.6),(.75,.7,.7),(.9,.9,.8),(1.0,1.0,.9),(1.15,1.1,1.1),(1.5,.8,1.5),(.8,1.5,.6),(1.3,1.2,1.2),(1.6,1.1,1.6),(1.0,1.6,.9)]
BOSS={3:(6,1.3,1.1),5:(7,1.4,1.2),7:(8,1.5,1.3),10:(14,1.7,1.5)}
NAMES={3:(["주차 콘 도깨비","녹슨 카트","형광등 유령","타이어 슬라임","오일 웅덩이 괴물","강화 타이어 슬라임","콘크리트 기둥병","경적 박쥐","녹슨 범퍼 게","타이어 더미 거병","깨진 유리 그림자"],["고장난 차단기","폐차 거인","주차 관리인 그림자","지하 3층의 주인"]),
4:(["증기 꼬마","녹슨 밸브","불꽃 쥐","파이프 뱀","석탄 슬라임","강화 파이프 뱀","보일러 탱크병","불씨 박쥐","용접 도깨비","증기 갑옷병","끓는 그림자"],["압력계 눈알","거대 보일러","증기 기관사","끓는 심장"]),
5:(["분필 요정","사물함 미믹","종소리 유령","교실 그림자","지우개 슬라임","강화 교실 그림자","칠판 거신병","출석부 박쥐","실험실 해골","책상 골렘","방과후 그림자"],["방송실 목소리","해골 표본","야간 당직 교사","끝없는 교장실"]),
6:(["까마귀 떼","안테나 도깨비","빨랫줄 유령","물탱크 슬라임","전선 뱀","강화 물탱크 슬라임","철골 파수병","번개 연","환풍구 괴물","콘크리트 거신","노을 그림자"],["붉은 하늘 눈","낡은 물탱크 왕","안테나 군주","옥상의 끝"])}
LETTER={3:'T',4:'U',5:'V',6:'W'}
DEF_MID={3:1.1,4:1.45,5:1.9,6:2.45}   # 방어력은 장 중간 난이도의 제곱근 배율
# 장별 [1방 k, 9방 k, 10방(보스) k] — k 는 2장 마지막 방(20방)의 체력·공격 총합 대비 배율
D=json.load(open(sys.argv[3])) if len(sys.argv)>3 else {"3":[.85,1.15,1.3],"4":[1.2,1.45,1.6],"5":[1.55,1.85,2.0],"6":[1.9,2.3,2.7]}
import os
CAL=json.load(open(os.environ['CAL'])) if os.environ.get('CAL') else {}   # 시뮬로 구한 라운드별 보정 배율
R20_HP=(360+432+2040)*5.02;R20_ATK=(61+72+136)*1.12
PATTERN=[[1,1,2],[2,3,1],[3,4,'B3'],[4,5,6],[5,7,'B5'],[6,8,5],[7,9,'B7'],[8,10,9],[10,11,9],[9,11,'B10']]
hpb=[];atkb=[]
for ch in (3,4,5,6):
    names,bn=NAMES[ch];dm=math.sqrt(DEF_MID[ch]);base=(ch-1)*20
    for i,(wh,wa,wd) in enumerate(NORMAL):
        c['enemies'].append({"id":base+1+i,"name":names[i],"hp":round(REF_HP*wh),"atk":round(REF_ATK*wa),"defense":round(REF_DEF*wd*dm)})
    for (loc,(wh,wa,wd)),n in zip(BOSS.items(),bn):
        c['enemies'].append({"id":"%s%dR"%(LETTER[ch],loc),"name":n,"hp":round(REF_HP*wh),"atk":round(REF_ATK*wa),"defense":round(REF_DEF*wd*dm)})
    d0,d1,dz=D[str(ch)]
    byid={str(e['id']):e for e in c['enemies']}
    for l in range(1,11):
        row=[]
        for p in PATTERN[l-1]:
            row.append("%s%dR"%(LETTER[ch],int(p[1:])) if isinstance(p,str) else base+p)
        c['rounds'].append(row)
        k=dz if l==10 else d0+(d1-d0)*(l-1)/8 if l<=9 else d1
        hp0=sum(byid[str(x)]['hp'] for x in row);at0=sum(byid[str(x)]['atk'] for x in row)
        cm=CAL.get(str(len(hpb)+21),1.0)
        hpb.append(round(k*R20_HP/hp0*cm,2));atkb.append(round(k*R20_ATK/at0*cm,2))
c['rounds_extra_boost']={"hp":hpb,"atk":atkb}
json.dump(c,open(dst,'w'),ensure_ascii=False,indent=2)
print(len(c['enemies']),len(c['rounds']))
# 모델 상수(공격 배율·체력/공격 보정) 배열을 60방으로 늘린 model.gd 를 만든다. 사용: 4번째 인자로 model.gd 경로, 5번째 인자로 출력 경로
if len(sys.argv)>5:
    import re
    s=open(sys.argv[4]).read()
    def ext(name,extra):
        global s
        m=re.search(r"const %s = \[([^\]]*)\]"%name,s)
        base=[x for x in m.group(1).split(',')][:20]
        s=s.replace(m.group(0),"const %s = [%s]"%(name,",".join(base+[(str(int(x)) if float(x).is_integer() and abs(x)>=10 else repr(x)) for x in extra])))
    ext("ENEMY_ATTACK_SCALE",[1.0]*40);ext("ENEMY_ATTACK_BOOST",atkb);ext("ENEMY_HP_BOOST",hpb)
    SHAPE=[1,1.5,2.5,4,6,9,12.5,17.5,22.5,30];BASE={3:14000,4:56000,5:190000,6:570000}
    FP=[1,1,2,1,3,1,4,1,1,5]
    fg=[];rg=[];fp=[]
    for ch in (3,4,5,6):
        for l in range(10):
            fg.append(round(BASE[ch]*SHAPE[l],-2));rg.append(round(BASE[ch]*SHAPE[l]/35,-1));fp.append(FP[l]+ch-1)
    ext("FIRST_GOLD",fg);ext("REPEAT_GOLD",rg);ext("FIRST_POUCHES",fp)
    m=re.search(r"const BOSS_POUCH_CHANCE = \{([^}]*)\}",s)
    add=",".join("%d:%s"%(ch*20-20+l if False else (ch-1)*10+l,v) for ch in (3,4,5,6) for l,v in ((3,"0.05"),(5,"0.08"),(7,"0.12"),(10,"0.20")))
    s=s.replace(m.group(0),"const BOSS_POUCH_CHANCE = {%s,%s}"%(m.group(1),add))
    open(sys.argv[5],'w').write(s)
