# 마을 고양이와 강아지, 가게 주인의 테두리(2.46). 반쯤 비치던 가장자리를 또렷하게 자르고, 끊긴 테두리를 걷어 낸 뒤 한 칸 두께로 다시 두른다. 걷는 사람은 walk.py가 한다.
#   python3 rim.py  → game/art/rift/pet_<이름>_walk.json (여덟 장면, 칸마다 둘레가 한 칸씩 넓어진다), game/art/village/k_*.png, game/art/shops/keeper_*.png
import base64, io, pathlib, numpy as np
from PIL import Image
HERE = pathlib.Path(__file__).resolve().parent; DST = HERE.parents[2] / 'game/art/rift'
INK = np.array([24, 15, 22.]); CUT = {'cat1': 62, 'cat2': 46, 'dog1': 48, 'dog2': 60}      # 이보다 어두운 가장자리는 옛 테두리로 본다
def near(m): q = np.pad(m, 1); return q[:-2, 1:-1].astype(int) + q[2:, 1:-1] + q[1:-1, :-2] + q[1:-1, 2:]
def mid(c, m, y, x):
    w = [c[b, d, :3] for b in range(max(0, y - 1), min(m.shape[0], y + 2)) for d in range(max(0, x - 1), min(m.shape[1], x + 2)) if m[b, d] and (b, d) != (y, x)]; return sorted(w, key=lambda v: int(v.astype(int).sum()))[len(w) // 2]
def outline(c, cut, thin=2):
    m = c[..., 3] > 120; v = c[..., :3].max(2).astype(int); m &= ~((v < cut) & (near(m) < 4))
    for _ in range(2):
        for y, x in zip(*np.nonzero(~m & (near(m) >= 3))): c[y, x, :3] = mid(c, m, y, x); m[y, x] = True
        m &= near(m) >= thin
    o = np.zeros_like(c); o[m] = c[m]; o[m, 3] = 255
    for y, x in zip(*np.nonzero(~m & (near(m) > 0))): o[y, x] = (*np.round(INK * .82 + mid(c, m, y, x) * .18), 255)
    return o
KEEPER = {'k_bait': 40, 'k_up': 40, 'k_work': 40, 'k_aqua': 40, 'k_museum': 40, 'keeper_captain': 40, 'keeper_chief': 40}
if __name__ == '__main__':
    for n, cut in KEEPER.items():      # 윗몸 그림이라 아랫줄에는 두르지 않는다
        a = np.array(Image.open(HERE / 'keepers' / (n + '.png')).convert('RGBA')); a = np.pad(a, ((1, 0), (1, 1), (0, 0))); q = np.vstack([a, a[-1:]]); Image.fromarray(outline(q, cut, 1)[:-1]).save(DST.parent / ('shops' if n.startswith('keeper') else 'village') / (n + '.png'))
    for n, cut in CUT.items():
        a = np.array(Image.open(HERE / 'animals' / (n + '.png')).convert('RGBA')); h, w = a.shape[0], a.shape[1] // 8; out = np.zeros((h + 2, (w + 2) * 8, 4), np.uint8)
        for i in range(8): out[:, (w + 2) * i:(w + 2) * (i + 1)] = outline(np.pad(a[:, w * i:w * i + w], ((1, 1), (1, 1), (0, 0))), cut)
        b = io.BytesIO(); Image.fromarray(out).save(b, 'PNG'); (DST / ('pet_%s_walk.json' % n)).write_text(base64.b64encode(b.getvalue()).decode())
