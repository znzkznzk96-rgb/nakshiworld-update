"""6번 낚시터(우주 바다) 물고기 20종 모션을 4x4 아틀라스(art/space/NN.png)와 catalog.json으로 포장한다.
선택 파일의 frames에 적힌 프레임만 쓴다(불합격 프레임은 이미 제외, 16칸 중 앞에서부터 채움)."""
import json, pathlib, sys
from PIL import Image
repo=pathlib.Path(__file__).resolve().parents[1]
out=pathlib.Path(sys.argv[1])
selection=json.loads((repo/'docs/art/spot6-fish-20261213/APPROVED_MOTION_20_20261214.json').read_text(encoding='utf-8'))
root=out/'art/space';root.mkdir(parents=True,exist_ok=True)
CYCLE=0.96  # 한 바퀴 시간(초). 다른 낚시터 16프레임(1000/60fps)과 같은 길이로 맞춘다
entries=[]
assert len(selection['species'])==20
for item in selection['species']:
    files=[repo/item['motion_dir']/('%02d.png'%i) for i in item['frames']]
    assert 8<=len(files)<=16,(item['name'],len(files))
    frames=[Image.open(f).convert('RGBA') for f in files]
    size=frames[0].size;assert all(f.size==size for f in frames),item['name']
    union=None
    for f in frames:
        box=f.getbbox();assert box is not None,item['name']
        union=box if union is None else (min(union[0],box[0]),min(union[1],box[1]),max(union[2],box[2]),max(union[3],box[3]))
    atlas=Image.new('RGBA',(size[0]*4,size[1]*4))
    for i,f in enumerate(frames):atlas.paste(f,((i%4)*size[0],(i//4)*size[1]))
    atlas.save(root/(item['id']+'.png'))
    for i,f in enumerate(frames):assert atlas.crop(((i%4)*size[0],(i//4)*size[1],(i%4+1)*size[0],(i//4+1)*size[1])).tobytes()==f.tobytes()
    entries.append({'id':item['id'],'name':item['name'],'global_art_id':99+int(item['id']),'canvas':list(size),'used_union':list(union),'frames':len(frames),'fps':len(frames)/CYCLE,'star':item['star'],'motion_source':item['motion_dir']})
(root/'catalog.json').write_text(json.dumps({'art_only':True,'region':5,'species':entries},ensure_ascii=False,indent=2),encoding='utf-8')
print('SPACE_ASSETS_VERIFY failures=[] species=20 frames=%d pixel_preserved=true'%sum(e['frames'] for e in entries))
