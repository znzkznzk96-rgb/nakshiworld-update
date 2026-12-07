from PIL import Image,ImageDraw,ImageFont
ref=Image.open('/home/claude/proj5/art/expedition/approved/route-reference.jpg').convert('RGB')
R=[(817,242,239,111),(1086,242,245,111),(1086,365,245,120),(817,365,239,120),(817,495,239,113),(1086,495,245,113),(1086,619,245,121),(817,619,239,121),(817,750,239,122),(1086,750,245,122)]
NAMES=["미끄러운 입구","텅 빈 샤워실","잠긴 펌프실","물 빠진 얕은 풀","깊은 다이빙 풀","녹슨 사다리 구역","타일 벽 회랑","끝없는 레인","배수구 통로","가라앉은 왕좌"]
font=ImageFont.truetype('/home/claude/proj5/font/Galmuri11.ttf',17)
def cream(p): return p[0]>215 and p[1]>195 and p[2]>150
out=ref.copy()
for i,(x,y,w,h) in enumerate(R):
    card=ref.crop((x,y,x+w,y+h)); px=card.load()
    # plate rows: scan column at w//4 from bottom
    col=w//4
    iscr=lambda r: all(cream(px[c,r]) for c in (w//4,w//2,3*w//4))
    rows=[r for r in range(int(h*.45),h) if iscr(r)]
    top=next(r for r in rows if all(iscr(r+k) for k in range(1,6))); bot=max(rows)
    new=card.copy()
    room=Image.open(f'/home/claude/nakshiworld-update/game/art/expedition/rooms2/room{i+1:02d}.png').convert('RGB')
    L,Rr=(9,8) if w==239 else (11,12)
    ax0,ay0,ax1,ay1=L,6,w-Rr,top-3
    aw,ah=ax1-ax0,ay1-ay0
    cw=min(room.width,round(room.height*aw/ah)); cx=(room.width-cw)//2
    art=room.crop((cx,0,cx+cw,room.height)).resize((aw,ah),Image.LANCZOS)
    new.paste(art,(ax0,ay0))
    # restore badge + skull from the original
    new.paste(card.crop((2,2,56,40)),(2,2))
    if i in (2,4,6): new.paste(card.crop((w-50,3,w-12,42)),(w-50,3))
    if i==9: new.paste(card.crop((w-66,0,w,72)),(w-66,0))
    # re-erase plate text
    d=ImageDraw.Draw(new); c=px[col,(top+bot)//2]
    d.rectangle((14,top+4,w-15,bot-4),fill=c)
    tw=d.textlength(NAMES[i],font=font)
    d.text(((w-tw)/2,(top+bot)/2-9),NAMES[i],font=font,fill=(56,38,25))
    out.paste(new,(x,y))
out.save('/home/claude/nakshiworld-update/game/art/expedition/approved/route2-reference.png')
cards=Image.new('RGB',(4*250,3*130),(255,0,255))
o=Image.open('/home/claude/nakshiworld-update/game/art/expedition/approved/route2-reference.png')
for i,(x,y,w,h) in enumerate(R): cards.paste(o.crop((x,y,x+w,y+h)),((i%4)*250,(i//4)*130))
cards.resize((2000,780),Image.NEAREST).save('/tmp/cards2.png')
