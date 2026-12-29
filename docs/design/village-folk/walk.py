# 마을 사람의 걸음(2.46). 옛 네 장면은 0번과 2번이 같은 쪽 다리를 내민 그림이라 절뚝이는 것처럼 보였고, 장면마다 얼굴도 달랐다.
# 새로 그리지 않고 옛 그림(steps4)에서 다리·윗몸·얼굴을 떼어, 두 다리가 번갈아 나가는 여덟 장면과 서 있는 한 장면으로 다시 짠다.
#   python3 walk.py  → game/art/village/folk/folk_<사람>_<벌>.png (324x44: 걷기 8 + 서기 1, 한 칸 36x44)
# 딛고 있는 발은 장면마다 3.375씩 뒤로 가므로 한 바퀴에 27을 걸으면 발이 미끄러지지 않는다(visitors.gd의 STRIDE).
import pathlib, numpy as np, cv2
from PIL import Image
HERE = pathlib.Path(__file__).resolve().parent; OLD = HERE / 'steps4'; DST = HERE.parents[2] / 'game/art/village/folk'
Y, X = np.mgrid[0:40, 0:32]
HIP = [26, 25, 22, 24, 25, 25]                                             # 허리 줄
HEAD = [(3, 15), (2, 16), (0, 13), (2, 15), (1, 15), (2, 15)]              # 얼굴을 가져올 장면, 목 줄
SRC = {'F': (0, 1), 'K': (0, 0), 'f': (1, 1), 'k': (3, 0), 'M': (1, 1)}    # 다리 모양: (옛 장면, 앞다리인가)
STEP = ['F', 'f', 'M', 'k', 'K', 'k', 'M', 'f']                            # 다리 하나가 여덟 장면 동안 지나는 모양
FOOT = [6.75, 3.375, 0, -3.375, -6.75, -5.4, -1.2, 4.4]; LIFT = [0, 0, 0, 0, 0, -1, -2, -1]      # 몸 가운데에서 발까지, 발을 드는 높이
BODY = [0, 0, 1, 3, 3, 3, 1, 0]; BOB = [0, 0, -1, -1, 0, 0, -1, -1]        # 윗몸(팔)은 다리와 엇갈린다. 몸은 두 발이 모일 때 한 칸 솟는다
load = lambda f: np.array(Image.open(OLD / f).convert('RGBA')); cell = lambda a, i: a[:, 32 * i:32 * i + 32]
W, H2, OX, OY = 36, 44, 2, 3      # 테두리와 솟는 머리가 잘리지 않게 둘레에 여유를 둔다
INK = np.array([24, 15, 22.])
BASE = [load('base_%d.png' % p) for p in range(6)]                          # 자리를 가를 때는 물들이기 전 그림을 본다
def hsv(c): h = cv2.cvtColor(c[..., 2::-1].astype(np.float32) / 255, cv2.COLOR_BGR2HSV); return h[..., 0], h[..., 1], h[..., 2]
def legs(p, i):
    f = cell(BASE[p], i); h, s, v = hsv(f); body = ((v > .80) & (s > .45) & (h > 12) & (h < 32) | (v > .55) & (s > .62) & (h > 12) & (h < 24) & (Y < 29)) & (Y < 30)      # 손
    if p == 2: body |= (h > 8) & (h < 34) & (s > .42) & (v > .16) & (Y < 30) & (X >= 13)                                                                                   # 앞치마
    if p == 3: body |= (h > 160) & (h < 210) & (s > .45) & (v > .12) | ((h > 30) & (h < 60) & (v > .3) & (Y < 27))                                                          # 외투
    if p in (0, 3): body |= (h > 195) & (h < 225) & (s > .5) & (Y < 27)
    m = (f[..., 3] > 127) & (Y >= HIP[p]) & ~body; n, lab = cv2.connectedComponents(m.astype(np.uint8), connectivity=4); return np.isin(lab, [c for c in range(1, n) if (lab == c).sum() >= 12])
def split(p, i):      # 가랑이 꼭짓점에서 허리로 올라가는 금으로 앞다리와 뒷다리를 가른다. 앞에 보이는 다리 쪽이 허리를 넓게 갖는다
    m = legs(p, i); gap = {}
    for y in range(HIP[p] + 2, 39):
        xs = np.nonzero(m[y])[0]; d = np.diff(xs) if len(xs) > 1 else np.array([0])
        if d.max() > 1: j = d.argmax(); gap[y] = (xs[j] + xs[j + 1]) / 2
    y0 = min(gap); xs = np.nonzero(m[HIP[p] + 1])[0]; top = xs.min() + (xs.max() - xs.min()) * (.18 if i < 3 else .82)
    line = np.array([gap.get(y, gap[y0]) if y >= y0 else top + (gap[y0] - top) * np.clip((y - HIP[p]) / (y0 - HIP[p]), 0, 1) for y in range(40)]); front = m & (X > line[:, None]); return front, m & ~front, m
def leg(p, a, i, front):      # 다리 하나: 손에 가린 자리는 옆 바지색으로 메우고, 바지 안의 검은 티와 얼룩을 지운다
    H = HIP[p]; q = split(p, i)[0 if front else 1].copy(); im = cell(a, i)[..., :3].astype(int)
    for y in range(H, 34):
        xs = np.nonzero(q[y])[0]
        for x in range(xs[0], xs[-1]) if len(xs) else []:
            if not q[y, x]: q[y, x] = True; im[y, x] = 0
    pant = q & (Y < 34); ok = pant & (im.max(2) > 38); hole = pant & ~ok & np.roll(q, 1, 1) & np.roll(q, -1, 1); ys, xs = np.nonzero(ok)
    for y, x in zip(*np.nonzero(hole)): k = np.argsort(np.abs(ys - y) * 1.5 + np.abs(xs - x))[:3]; im[y, x] = cell(a, i)[ys[k], xs[k], :3].astype(int).mean(0)
    ok |= hole
    for _ in range(3 if p == 4 else 1):
        was = im.copy()
        for y, x in zip(*np.nonzero(ok)): w = np.array([was[b, c] for b in range(y - 1, y + 2) for c in range(max(0, x - 1), min(32, x + 2)) if ok[b, c]]); im[y, x] = w[np.argsort(w.sum(1))[len(w) // 2]]
    top = [y for y in range(H, 36) if q[y].sum() >= 3][0]
    for y in range(top - 1, H - 3, -1): im[y] = im[y + 1]; q[y] = q[y + 1]      # 앞치마나 외투에 가린 윗다리는 위로 이어 준다
    return im, q, X[q & (Y >= H) & (Y < H + 3)].mean(), X[q & (Y >= 35)].mean()
def dress(p, k):      # 물들일 때 잘못 묻은 점을 되돌린다: 손목의 바지색, 소매 끝에 남은 붉은 점
    a = load('folk_%d_%d.png' % (p, k)); b = BASE[p]; h, s, v = hsv(b); row = np.mgrid[0:40, 0:128][0]; new = (a[..., :3] != b[..., :3]).any(2); own = np.hstack([split(p, i)[2] for i in range(4)])
    if p in (1, 5): m = new & (h < 50) & (row >= 20) & ~own; a[m] = b[m]
    if p == 2 and k: c = a[new][:, :3]; m = ~new & (h < 15) & (s > .74) & (v > .28) & (v < .57) & (row > 11) & (row < 25); a[m, :3] = c[c.max(1).argmin()]
    return a
def move(a, dx, dy=0):
    o = np.zeros_like(a); h, w = a.shape[:2]; o[max(0, dy):min(h, h + dy), max(0, dx):min(w, w + dx)] = a[max(0, -dy):min(h, h - dy), max(0, -dx):min(w, w - dx)]; return o
def bodies(p, a):      # 윗몸 네 벌. 얼굴은 한 장면 것으로 통일하고 머리가 늘 같은 자리에 오게 맞춘다
    h, n = HEAD[p]; src = cell(a, h); out = []
    for i in range(4):
        f = cell(a, i).copy(); f[split(p, i)[2]] = 0; bs, bf = cell(BASE[p], h).astype(int), cell(BASE[p], i).astype(int)
        gap = {(dx, dy): np.abs(move(bs, dx, dy)[:n] - bf[:n]).sum() + 2500 * abs(dy) for dx in range(-4, 5) for dy in (-1, 0, 1)}; dx, dy = min(gap, key=gap.get)
        f[:n] = 0; f = move(f, -dx, -dy); face = src.copy(); face[n:] = 0; f[face[..., 3] > 0] = face[face[..., 3] > 0]; out.append(f)
    return out
def tone(im, q, want, k):      # 바지와 장화 색을 앞다리의 색으로 통일하고(밝은 순서대로 옮긴다) k를 곱한다(먼 다리는 어둡게). 짙은 테두리는 그대로
    c = im.astype(float); v = c.max(2)
    for part, w in zip((q & (Y < 34) & (v > 38), q & (Y >= 34) & (v > 40)), want):
        n = part.sum()
        if n: rank = np.argsort(np.argsort(v[part], kind='stable'), kind='stable') / max(1, n - 1); c[part] = w[np.round(rank * (len(w) - 1)).astype(int)] * k
    return np.clip(c, 0, 255)
def near(m): q = np.pad(m, 1); return q[:-2, 1:-1].astype(int) + q[2:, 1:-1] + q[1:-1, :-2] + q[1:-1, 2:]      # 위아래좌우에 몇 칸이 차 있나
def around(c, m, y, x):      # 둘레에서 가장 가운데 밝기인 색
    w = [c[b, d, :3] for b in range(max(0, y - 1), min(H2, y + 2)) for d in range(max(0, x - 1), min(W, x + 2)) if m[b, d] and (b, d) != (y, x)]; return sorted(w, key=lambda v: int(v.astype(int).sum()))[len(w) // 2]
def outline(c, neck, hip):
    """끊겨 있던 검은 테두리 조각을 걷어 내고, 튀어나온 점과 파인 홈을 고른 뒤, 한 칸 두께로 끊김 없이 다시 두른다"""
    m = c[..., 3] > 0; v = c[..., :3].max(2).astype(int)
    for _ in range(2): m &= ~((v < 30) & (near(m) < 4))
    for _ in range(2):
        for y, x in zip(*np.nonzero(~m & (near(m) >= 3))): c[y, x, :3] = around(c, m, y, x); m[y, x] = True
        m &= near(m) >= 2
    y = np.nonzero(m.any(1))[0][0]; xs = np.nonzero(m[y])[0]      # 평평하게 잘린 정수리는 한 줄 얹어 둥글게
    if xs[-1] - xs[0] >= 9 and y > 1: c[y - 1, xs[0] + 2:xs[-1] - 1] = c[y, xs[0] + 2:xs[-1] - 1]; m[y - 1, xs[0] + 2:xs[-1] - 1] = True
    v = c[..., :3].max(2).astype(int); dark = m & (v < 34); q = np.pad(dark, 1).astype(int); crowd = sum(np.roll(q, (a, b), (0, 1)) for a in (-1, 0, 1) for b in (-1, 0, 1) if a or b)[1:-1, 1:-1]
    n, lab, st, _ = cv2.connectedComponentsWithStats(dark.astype(np.uint8), connectivity=4); low = np.arange(H2)[:, None] >= hip
    small = np.isin(lab, [i for i in range(1, n) if st[i, cv2.CC_STAT_AREA] <= 3]) & low | dark & (crowd == 0) & (np.arange(H2)[:, None] >= neck)      # 바지와 장화의 검은 얼룩, 옷 위에 홀로 튄 점
    lit = m & ~small
    for y, x in zip(*np.nonzero(small)): c[y, x, :3] = around(c, lit if lit[max(0, y - 1):y + 2, max(0, x - 1):x + 2].any() else m, y, x)
    o = np.zeros_like(c); o[m] = c[m]; o[m, 3] = 255; rim = ~m & (near(m) > 0)
    for y, x in zip(*np.nonzero(rim)): o[y, x] = (*np.round(INK * .82 + around(c, m, y, x) * .18), 255)      # 옆 색이 살짝 도는 짙은 테두리
    return o
def strip(p, k):
    a = dress(p, k); H = HIP[p]; o = {n: leg(p, a, *v) for n, v in SRC.items()}; up = bodies(p, a); im, q, _, _ = o['F']; v = im.max(2)
    want = [m[np.argsort(m.max(1), kind='stable')] for m in (im[q & (Y < 34) & (v > 38)], im[q & (Y >= 34) & (v > 40)])]; cx = np.mean([X[(u[..., 3] > 0) & (Y >= 17) & (Y < H) & (X > 9) & (X < 23)].mean() for u in up]); out = np.zeros((H2, W * 9, 4), np.uint8)
    def put(c, name, foot, lift, near, b):
        im, q, hx, fx = o[name]; t = tone(im, q, want, 1. if near else .72); d0 = cx + .26 * foot - hx; d1 = cx + foot - fx      # 허리와 발의 자리를 맞추고 그 사이는 줄마다 조금씩 민다
        for y in range(H - 2, 40):
            dx = int(np.floor(d0 + (d1 - d0) * np.clip((y - H) / (34. - H), 0, 1) + .5)); yy = y + lift
            for x in np.nonzero(q[y])[0]:
                if 0 <= x + dx < 32 and H - 2 + b <= yy < 40: c[yy + OY, x + dx + OX] = (*t[y, x], 255)
    for ph in range(9):
        c = np.zeros((H2, W, 4), np.uint8); b = BOB[ph] if ph < 8 else 0
        for near in (False, True):
            my = (ph if near else ph + 4) % 8
            if ph == 8: put(c, 'M', 1.3 if near else -1.5, 0, near, 0)      # 서 있을 때
            else: put(c, STEP[my], FOOT[my], LIFT[my], near, b)
        u = np.zeros_like(c); u[OY + b:OY + b + 40, OX:OX + 32] = up[BODY[ph] if ph < 8 else 1]; c[u[..., 3] > 0] = u[u[..., 3] > 0]; out[:, ph * W:ph * W + W] = outline(c, OY + b + HEAD[p][1], OY + HIP[p] + 2)
    return out
if __name__ == '__main__':
    for p in range(6):
        for k in range(4): Image.fromarray(strip(p, k)).save(DST / ('folk_%d_%d.png' % (p, k)))
