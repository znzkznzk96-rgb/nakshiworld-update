# 각성1·2·초월 모션 프레임(9장, 256x256)을 게임용 가로 시트(tier4/5/6)로 묶는다.
import json,os,sys
from PIL import Image
QA='docs/qa';OUT='game/art/expedition'
IDS=["angler","carp","catfish","crescent","crucian","eel","flounder","flying","healer","herbalist","loach","perch","pharmacist","puffer","rogue"]
def src(tier,i):
    if tier==4:
        if i=="perch": return QA+"/awakening1-motion/perch3"
        if i in("eel","crucian","angler","catfish"): return QA+"/awakening1-motion-redo/"+i
        if i=="carp": return QA+"/awakening-fx/carp1_redo2"
        return QA+"/awakening1-motion/"+i
    if tier==5:
        if i in("eel","carp"): return QA+"/awakening2-motion-redo/"+i
        if i=="pharmacist": return QA+"/awakening2-motion-redo/pharmacist_c"
        return QA+"/awakening2-motion/"+i
    return QA+"/transcend-motion/"+i
for tier in (4,5,6):
    man={};os.makedirs(f"{OUT}/tier{tier}",exist_ok=True)
    for i in IDS:
        fr=[Image.open(f"{src(tier,i)}_{n:02d}.png").convert("RGBA") for n in range(9)]
        sheet=Image.new("RGBA",(256*9,256),(0,0,0,0))
        for n,f in enumerate(fr): sheet.paste(f,(256*n,0))
        sheet.save(f"{OUT}/tier{tier}/{i}.png")
        def bb(im):
            a=im.getchannel("A").point(lambda v:255 if v>8 else 0);return list(a.getbbox())
        b0=bb(fr[0]);bs=[bb(f) for f in fr]
        man[i]={"size":[256,256],"frames":9,"idle_bounds":b0,"motion_bounds":[min(b[0] for b in bs),min(b[1] for b in bs),max(b[2] for b in bs),max(b[3] for b in bs)]}
    json.dump(man,open(f"{OUT}/tier{tier}/manifest.json","w"),indent=1)
    print(tier,len(man))
