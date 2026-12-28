#!/usr/bin/env python3
"""주인전 싸움터에 서는 큰 그림을 만든다: 용오름, 먹구름 소용돌이, 물보라, 몸을 감는 고리, 번개, 붉은 달, 모자이크 문양.
모두 식으로 그린 도트이고 여덟 색 안팎으로 끊는다. 움직이는 그림은 열두 장이 이어져 끝없이 돈다. 배경과 같은 굵기(한 칸 0.75)로 놓는다.
쓰는 법: python3 automation/boss_art/make.py  → game/art/boss/"""
import os, sys
import numpy as np
from PIL import Image
OUT = os.path.join(os.path.dirname(__file__), '..', '..', 'game', 'art', 'boss')
N = 12
TAU = 2 * np.pi
B4 = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0 + 1 / 32
PAL = {
    'water': ['081a34', '0f3159', '185286', '2a7db6', '4fb0dc', '8fdcf3', 'd2f5ff', 'ffffff'],
    'blood': ['1c0410', '40081a', '6e0f22', 'a01c2a', 'd23a34', 'f56e4c', 'ffb48c', 'fff0dc'],
    'glass': ['04222a', '08424a', '0f6a6c', '1f9a92', '46c8b4', '86ecd4', 'c8fff0', 'ffffff'],
    'volt': ['1c0a3c', '3c1670', '6a2aae', '9c4ce0', 'cc80ff', 'eab4ff', 'fbe2ff', 'ffffff'],
    'lamp': ['10180a', '263812', '44601a', '74922a', 'aac646', 'd8ec7c', 'f4ffc0', 'ffffff'],
    'plasma': ['1a0620', '4a1040', '8c2048', 'd0483c', 'f88440', 'ffbc60', 'ffe8a8', 'ffffff'],
    'tile': ['062228', '0c4048', '18686e', '349a9c', '6cc8c4', 'a4ece4', 'dcfff8', 'ffffff'],
    'glitch': ['16081e', '3c0c40', '78105c', 'c01c78', 'ff4fa8', '4ff0ff', 'c8fcff', 'ffffff'],
    'gloom': ['0c0a04', '2a2208', '504010', '80681c', 'b89a30', 'e8cc58', 'fff0a4', 'ffffff'],
    'white': ['2a2f38', '4a525e', '6e7885', '97a2ae', 'bcc6d0', 'dce4ea', 'f4f8fb', 'ffffff'],
    'storm': ['070b16', '0d1526', '15213a', '1f3050', '2e466c', '45628c', '6a8bb2', '9cbcd8'],
    'hex': ['0c0418', '180a2c', '281044', '3e1c62', '5a2e84', '7c48a8', 'a872cc', 'd8a8ee'],
}


def pal(name): return np.array([[int(c[i:i + 2], 16) for i in (0, 2, 4)] for c in PAL[name]], np.uint8)


def grid(rng, h, w): return rng.random((h, w))


def noise(g, y, x):
    """가로세로로 이어지는 부드러운 결. x, y는 격자 칸 단위."""
    h, w = g.shape; x0 = np.floor(x).astype(int); y0 = np.floor(y).astype(int); fx = x - x0; fy = y - y0
    fx = fx * fx * (3 - 2 * fx); fy = fy * fy * (3 - 2 * fy)
    a = g[y0 % h, x0 % w]; b = g[y0 % h, (x0 + 1) % w]; c = g[(y0 + 1) % h, x0 % w]; d = g[(y0 + 1) % h, (x0 + 1) % w]
    return (a + (b - a) * fx) * (1 - fy) + (c + (d - c) * fx) * fy


def paint(lum, alpha, name):
    """밝기(0~1)를 색 단계로 끊는다. 단계 사이는 네 칸 무늬로 섞는다. alpha도 켜짐/꺼짐으로만 쓴다."""
    p = pal(name); h, w = lum.shape; b = np.tile(B4, (h // 4 + 1, w // 4 + 1))[:h, :w]
    k = np.clip(np.floor(np.clip(lum, 0, 1) * (len(p) - 1) + 0.25 + b * 0.5), 0, len(p) - 1).astype(int)
    out = np.zeros((h, w, 4), np.uint8); out[..., :3] = p[k]; out[..., 3] = np.where(alpha > b, 255, 0); return out


def tiled(frames):      # 가로로 너무 길면 오래된 폰이 못 읽는다. 네 장씩 줄을 바꾼다
    c = 4 if len(frames) == N else len(frames); return np.concatenate([np.concatenate(frames[i:i + c], 1) for i in range(0, len(frames), c)], 0)


def sheet(frames, name):
    os.makedirs(OUT, exist_ok=True); im = tiled(frames); Image.fromarray(im).save(os.path.join(OUT, name + '.png')); print(name, im.shape[1], im.shape[0], len(frames))


def disc(lum, al, x, y, r, base, top=0.35):
    """빛이 왼쪽 위에서 드는 동그란 거품"""
    h, w = lum.shape; x0, x1, y0, y1 = int(max(0, x - r - 1)), int(min(w, x + r + 2)), int(max(0, y - r - 1)), int(min(h, y + r + 2))
    if x0 >= x1 or y0 >= y1: return
    yy, xx = np.mgrid[y0:y1, x0:x1]; dx = (xx - x) / r; dy = (yy - y) / r; d = dx * dx + dy * dy; m = d <= 1
    lit = base + top * (-0.55 * dx - 0.83 * dy) * np.sqrt(np.clip(d, 0, 1)) + 0.10 * (1 - d)
    lum[y0:y1, x0:x1][m] = lit[m]; al[y0:y1, x0:x1][m] = 1


# ── 용오름: 좁은 허리에서 위로 벌어지는 회오리. 비스듬한 물살이 앞면을 돌며 올라간다
def spout(name, seed, W=150, H=336):
    rng = np.random.default_rng(seed); g1 = grid(rng, 12, 10); g2 = grid(rng, 24, 20); g3 = grid(rng, 16, 8); out = []
    drops = [(rng.random(), rng.random(), 1.06 + 0.55 * rng.random(), rng.integers(1, 3), rng.integers(1, 4)) for _ in range(150)]
    for f in range(N):
        t = f / N; yy, xx = np.mgrid[0:H, 0:W].astype(float); u = 1 - yy / H
        c = W / 2 + (10 * np.sin(TAU * (u * 0.9 + t)) + 5 * np.sin(TAU * (u * 1.7 - t))) * (0.25 + 0.75 * u)
        R = 11 + 43 * u ** 2.1 + 9 * (1 - u) ** 5 + 3.0 * np.sin(TAU * (u * 3 - t * 2))
        d0 = (xx - c) / R; a0 = np.arcsin(np.clip(d0, -1, 1)) / TAU
        R = R * (0.94 + 0.16 * noise(g3, u * 34 - t * 16, a0 * 8 - t * 8)); d = (xx - c) / R; th = np.arcsin(np.clip(d, -1, 1)); a = th / TAU + u * 1.6
        n1 = noise(g1, u * 14 - t * 12, a * 10 - t * 10); n2 = noise(g2, u * 40 - t * 24, a * 20 - t * 20)
        band = np.sin(TAU * (3 * a - 3 * t + 0.35 * n1)); thin = np.sin(TAU * (7 * a - 7 * t + 0.5 * n2))
        lum = 0.40 + 0.26 * np.cos(th + 0.75) - 0.20 * np.clip(d, 0, 1) ** 2 + 0.17 * band + 0.10 * thin + 0.26 * (n2 - 0.5)
        lum = np.where(band > 0.86, lum + 0.24, lum)                       # 물마루를 따라 흰 거품
        lum = np.where(np.abs(d) > 0.90, np.maximum(lum, 0.66 + 0.4 * (n2 - 0.4)), lum)      # 가장자리는 빛이 비쳐 밝다
        lum = np.where((np.abs(d) > 0.80) & (np.abs(d) <= 0.90), lum - 0.12, lum)
        al = (np.abs(d) <= 1).astype(float); al *= np.clip((yy + 2) / 26, 0, 1); al = np.where((np.abs(d) > 0.93) & (n2 < 0.42), 0, al)
        for q0, ang, far, spin, up in drops:      # 회오리에서 떨어져 나와 도는 방울
            q = (q0 + t * up) % 1; w = TAU * (ang + t * spin); y = H * (1 - q); rr = (11 + 43 * q ** 2.1 + 9 * (1 - q) ** 5) * far
            cx = W / 2 + (10 * np.sin(TAU * (q * 0.9 + t)) + 5 * np.sin(TAU * (q * 1.7 - t))) * (0.25 + 0.75 * q); x = cx + np.sin(w) * rr
            if np.cos(w) < -0.2 and abs(x - cx) < rr / far: continue
            s = 2 if np.cos(w) > 0.3 else 1; xi, yi = int(x), int(y + np.cos(w) * 3)
            if 0 <= xi < W - s and 0 <= yi < H - s: lum[yi:yi + s, xi:xi + s] = 0.88 if s == 2 else 0.66; al[yi:yi + s, xi:xi + s] = 1
        out.append(paint(lum, al, name))
    sheet(out, 'spout_' + name)


# ── 먹구름 소용돌이: 비스듬히 올려다본 구름 원반. 가운데로 갈수록 빨리 감긴다
def swirl(name, seed, W=400, H=128):
    rng = np.random.default_rng(seed); g1 = grid(rng, 10, 12); g2 = grid(rng, 20, 24); g3 = grid(rng, 40, 48); out = []
    for f in range(N):
        t = f / N; yy, xx = np.mgrid[0:H, 0:W].astype(float); dx = (xx - W / 2) / (W / 2); dy = (yy - H * 0.52) / (H * 0.46)
        r = np.sqrt(dx * dx + dy * dy) + 1e-6; p = np.arctan2(dy, dx) / TAU + 0.62 * np.log(r + 0.10)
        turn = p * 12 - t * 4      # 격자 열두 칸 가운데 네 칸씩: 세 갈래 구름띠
        fb = 0.50 * noise(g1, r * 5, turn) + 0.30 * noise(g2, r * 11, turn * 2) + 0.20 * noise(g3, r * 23, turn * 4)
        arm = 0.5 + 0.5 * np.cos(TAU * (3 * p - t)); fb2 = 0.50 * noise(g1, r * 5 - 0.35, turn + 0.25) + 0.30 * noise(g2, r * 11 - 0.7, turn * 2 + 0.5) + 0.20 * noise(g3, r * 23 - 1.0, turn * 4 + 0.8)
        lum = 0.30 + 0.55 * (fb - 0.5) + 0.30 * arm + 1.5 * (fb - fb2) - 0.10 * dy + 0.16 * np.exp(-((r - 0.24) / 0.09) ** 2)
        lum = np.where(r < 0.15, 0.05 + 0.15 * r / 0.15, lum)
        al = np.clip((1.02 - r - 0.55 * (0.62 - fb) - 0.16 * (1 - arm)) * 5.5, 0, 1); out.append(paint(lum, al, name))
    sheet(out, 'swirl_' + name)


# ── 물보라: 회오리 밑동에서 거품이 솟아 바깥으로 무너진다
def spray(name, seed, W=190, H=104):
    rng = np.random.default_rng(seed); out = []; g = grid(rng, 16, 24)
    puffs = sorted([(rng.random(), rng.uniform(-1, 1), rng.uniform(0.35, 1.0), rng.uniform(3, 8.5), rng.random()) for _ in range(230)], key=lambda q: q[4])
    bits = [(rng.random(), rng.uniform(-1, 1), rng.uniform(0.5, 1.3), rng.random()) for _ in range(150)]
    for f in range(N):
        t = f / N; lum = np.zeros((H, W)); al = np.zeros((H, W)); yy, xx = np.mgrid[0:H, 0:W].astype(float)
        e = ((xx - W / 2) / (W * 0.49)) ** 2 + ((yy - (H - 9)) / 8.5) ** 2; w = np.sin(np.sqrt(e) * 26 - TAU * t * 2 + 2 * noise(g, yy / 5, xx / 9)); m = e < 1; lum[m] = 0.36 + 0.34 * (w[m] > 0.5) + 0.2 * (w[m] > 0.9); al[m] = np.clip(1.5 - 1.3 * e[m], 0, 1)
        at = []
        for q0, side, high, big, dep in puffs:      # 안쪽은 높이 솟고 바깥은 낮게 깔린다
            q = (q0 + t) % 1; x = W / 2 + side * (13 + 62 * q ** 0.8); y = H - 14 + dep * 8 - high * (78 * (1 - 0.72 * abs(side))) * 4 * q * (1 - q); r = big * np.sin(np.pi * min(1, 0.12 + q * 0.88)) * (1.25 - 0.5 * abs(side))
            if r > 1: at.append((x, y, r, dep, q))
        for x, y, r, dep, q in at: disc(lum, al, x, y, r + 1.1, 0.16, 0.0)
        for x, y, r, dep, q in at: disc(lum, al, x, y + 0.5, r, 0.46 + 0.18 * dep, 0.10)
        for x, y, r, dep, q in at: disc(lum, al, x - 0.25 * r, y - 0.34 * r, r * 0.62, 0.80 + 0.16 * dep, 0.14)
        rough = noise(g, yy / 3.1 + t * 16, xx / 3.4); lum = np.where((al > 0) & (lum > 0.4), lum - 0.30 * np.clip(rough - 0.62, 0, 1) - 0.14 * np.clip((yy - H * 0.62) / (H * 0.38), 0, 1), lum)
        for q0, side, high, c in bits:
            q = (q0 + t) % 1; x = int(W / 2 + side * (8 + 84 * q)); y = int(H - 10 - high * 88 * 4 * q * (1 - q) * (1 - 0.45 * abs(side))); k = 2 if c > 0.55 else 1
            if 0 <= x < W - 2 and 0 <= y < H - 2: lum[y:y + k, x:x + k] = 0.98 if c > 0.3 else 0.7; al[y:y + k, x:x + k] = 1
        out.append(paint(lum, al, name))
    sheet(out, 'spray_' + name)


# ── 몸을 감는 고리: 나선 두 바퀴. 윗줄은 몸 뒤, 아랫줄은 몸 앞
def coil(name, kind, seed, W=330, H=150):
    rng = np.random.default_rng(seed); M = 2200 if kind == 'ribbon' else 900; rag = grid(rng, 15, 12); bits = [(rng.random(), rng.uniform(-1, 1), rng.uniform(-1, 1), rng.integers(1, 3)) for _ in range(120)]
    wob = grid(rng, 1, 14); tw = grid(rng, 1, 40)
    for front in (False, True):
        fr = []
        for f in range(N):
            t = f / N; lum = np.zeros((H, W)); al = np.zeros((H, W)); s = np.linspace(0, 1, M); ph = TAU * (2.0 * s - t); env = np.sin(np.pi * s) ** 0.6
            x = W / 2 + (s - 0.5) * W * 0.90 + 13 * np.sin(ph); y = H / 2 + np.cos(ph) * H * 0.36 * (0.45 + 0.55 * env); z = np.sin(ph); order = np.argsort(z)
            if kind == 'ribbon':      # 넓적한 물살이 비틀리며 감긴다. 가장자리는 해지고 흰 거품이 인다
                K = 34; v = np.linspace(-1.25, 1.25, K)[None, :]; S = s[:, None]; tx = np.gradient(x); ty = np.gradient(y); L = np.hypot(tx, ty) + 1e-6; nx, ny = -ty / L, tx / L
                th = (2.5 + 13.5 * env) * (0.52 + 0.48 * np.abs(np.cos(ph * 0.5 + 0.6))) * (0.86 + 0.20 * z) * (0.75 + 0.5 * noise(wob, s * 0, s * 14 - t * 14))
                px = (x[:, None] + nx[:, None] * v * th[:, None]); py = (y[:, None] + ny[:, None] * v * th[:, None]); n1 = noise(rag, S * 90 - t * 30, (v + 2) * 4); n2 = noise(rag, S * 44 - t * 15, (v + 2) * 2.3 + 5)
                flow = np.sin(TAU * (v * 1.7 + S * 9 - t * 4) + 3.2 * n2); up = np.sign(ny + 1e-6)[:, None] * v
                l2 = 0.50 - 0.24 * up + 0.16 * flow + 0.30 * (n1 - 0.5); l2 = np.where(flow > 0.80, l2 + 0.26, l2); l2 = np.where(np.abs(v) > 0.74, np.maximum(l2, 0.74 + 0.5 * (n1 - 0.4)), l2); l2 = np.where((flow < -0.72) & (np.abs(v) < 0.7), 0.12, l2)
                a2 = (np.abs(v) < 1.18 - 0.62 * n1 - 0.25 * (1 - env[:, None])) & (th[:, None] > 2.2); side = ((z >= 0) == front)
                order = order[side[order]]; X = np.floor(px[order]).astype(int); Y = np.floor(py[order]).astype(int); A = a2[order] & (X >= 0) & (X < W) & (Y >= 0) & (Y < H); lum[Y[A], X[A]] = (l2 if front else l2 * 0.80)[order][A]; al[Y[A], X[A]] = 1
                for q0, ox, oy, sp in bits:      # 물살에서 튀어 나가는 방울
                    i = int(((q0 + t * sp / 3) % 1) * (M - 1)); q = (q0 * 7 + t * 2) % 1; far = th[i] * (1.0 + 1.5 * q); g = 1 if ox > 0 else -1; xi, yi = int(x[i] + nx[i] * far * g), int(y[i] + ny[i] * far * g + 10 * q * q)
                    if side[i] and th[i] > 5 and 0 <= xi < W - 2 and 0 <= yi < H - 2: k = 2 if q < 0.45 else 1; lum[yi:yi + k, xi:xi + k] = 0.95 - 0.3 * q; al[yi:yi + k, xi:xi + k] = 1
            elif kind == 'arc':      # 번개: 마디마다 튀는 줄 세 가닥
                r2 = np.random.default_rng(seed * 100 + f)
                for k in range(3):
                    j = np.interp(s, np.linspace(0, 1, 46), r2.uniform(-1, 1, 46)) * (5 + 4 * k); y2 = y + j; on = (z >= 0) == front
                    for wide, lu in ((5.2, 0.26), (3.4, 0.52), (1.7, 1.0)) if k == 0 else ((2.6, 0.40), (1.1, 0.92)):
                        for i in range(0, M, 2):
                            if on[i] and env[i] > 0.12 and (k == 0 or noise(tw, np.zeros(1), np.array([s[i] * 40 + k * 9 + f * 3.3]))[0] > 0.45): disc(lum, al, x[i], y2[i], wide, lu, 0.0)
            else:      # 조각: 유리·타일·깨진 화면이 줄지어 돈다
                k = 48
                for c in range(k):
                    i = int(((c + 0.5) / k) * M); u = (s[i] + t / k * 4) % 1; q = TAU * (2.0 * u - t); e = np.sin(np.pi * u) ** 0.6; zz = np.sin(q)
                    if (zz >= 0) != front: continue
                    cx = W / 2 + (u - 0.5) * W * 0.90 + 13 * np.sin(q) + 16 * (rng_at(seed, c + 90) - 0.5); cy = H / 2 + np.cos(q) * H * 0.36 * (0.45 + 0.55 * e) + 20 * (rng_at(seed, c + 180) - 0.5); r = (3.5 + 9.5 * e) * (0.75 + 0.35 * zz) * (0.7 + 0.6 * rng_at(seed, c)); a = q * 1.5 + c
                    shape(lum, al, cx, cy, r, a, kind, 0.55 + 0.35 * zz, c)
            for q0, ox, oy, sp in (bits if kind != 'ribbon' else []):
                i = int(((q0 + t * sp / 6) % 1) * (M - 1))
                if (z[i] >= 0) != front: continue
                xi, yi = int(x[i] + ox * 15), int(y[i] + oy * 12)
                if 0 <= xi < W - 2 and 0 <= yi < H - 2 and al[yi, xi] == 0: k = 2 if q0 > 0.6 else 1; lum[yi:yi + k, xi:xi + k] = 0.72 + 0.28 * q0; al[yi:yi + k, xi:xi + k] = 1
            if not front and kind != 'ribbon': lum = lum * 0.72
            fr.append(paint(lum, al, name))
        sheet(fr, 'coil_%s_%s' % (name, 'front' if front else 'back'))


def rng_at(seed, i): return np.random.default_rng(seed * 1000 + i).random()


def shape(lum, al, cx, cy, r, a, kind, base, c):
    h, w = lum.shape; R = int(r * 1.7 + 2); yy, xx = np.mgrid[int(cy) - R:int(cy) + R + 1, int(cx) - R:int(cx) + R + 1]; ok = (yy >= 0) & (yy < h) & (xx >= 0) & (xx < w); dx = xx - cx; dy = yy - cy
    if kind == 'shard':
        ca, sa = np.cos(a), np.sin(a); p = dx * ca + dy * sa; q = -dx * sa + dy * ca; q = q / max(0.25, abs(np.cos(a * 1.7))); d = np.abs(p) / 1.5 + np.abs(q + 0.25 * p) / 0.85; body = d < r; lit = base + np.where(q > 0, -0.24, 0.20) + np.where(d > r - 1.3, 0.28, 0)
    else:
        flat = max(0.30, abs(np.cos(a))) if kind == 'plate' else 1.0; body = (np.abs(dx) < r * flat) & (np.abs(dy) < r); edge = (np.abs(dx) > r * flat - 1.2) | (np.abs(dy) > r - 1.2); lit = np.where(edge, base + 0.35, base - 0.16 + 0.10 * ((xx + yy) % 5 < 2))
    m = body & ok; lum[yy[m], xx[m]] = np.clip(lit[m] if np.ndim(lit) else lit, 0.03, 1); al[yy[m], xx[m]] = 1


# ── 번개: 가지를 치며 내리꽂힌다. 흰 심지와 두 겹 빛
def bolt(seed=5, W=150, H=300, count=5):
    out = []; ink = np.array([[120, 150, 255], [176, 206, 255], [255, 255, 255]])
    for k in range(count):
        rng = np.random.default_rng(seed + k); core = np.zeros((H, W)); lines = []
        def walk(x, y, till, lean, power):
            pts = [(x, y)]
            while y < till:
                y += rng.uniform(7, 20); x += rng.uniform(-11, 11) + lean; pts.append((x, y))
                if power > 0.4 and rng.random() < 0.34: walk(x, y, min(H - 12, y + rng.uniform(34, 100) * power), rng.choice([-1, 1]) * rng.uniform(4, 9), power * 0.5)
            lines.append((pts, power))
        walk(W * rng.uniform(0.40, 0.60), -4, H - 4, rng.uniform(-0.8, 0.8), 1.0); yy, xx = np.mgrid[0:H, 0:W].astype(float); near = np.full((H, W), 99.0)
        for pts, power in lines:
            for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
                v = np.array([x1 - x0, y1 - y0]); L = v @ v; s = np.clip(((xx - x0) * v[0] + (yy - y0) * v[1]) / L, 0, 1); near = np.minimum(near, np.hypot(xx - x0 - s * v[0], yy - y0 - s * v[1]) / (0.35 + 0.65 * power))
        b = np.tile(B4, (H // 4 + 1, W // 4 + 1))[:H, :W]; im = np.zeros((H, W, 4), np.uint8); im[..., :3] = np.where((near < 1.7)[..., None], ink[2], np.where((near < 3.4)[..., None], ink[1], ink[0]))
        im[..., 3] = np.where(near < 1.7, 255, np.where(near < 3.4, 215, np.where((1 - near / 15) * 0.95 > b, 96, 0))); out.append(im)
    sheet(out, 'bolt')


# ── 붉은 달: 구덩이가 패인 달. 둘레에 옅은 달무리
def moon(R=66, W=184):
    rng = np.random.default_rng(3); yy, xx = np.mgrid[0:W, 0:W].astype(float); c = W / 2; dx = (xx - c) / R; dy = (yy - c) / R; d = np.hypot(dx, dy); g = grid(rng, 9, 9); g2 = grid(rng, 18, 18)
    nz = np.sqrt(np.clip(1 - d * d, 0, 1)); lum = 0.42 + 0.34 * (-0.45 * dx - 0.55 * dy + 0.7 * nz) + 0.34 * (noise(g, yy / 21, xx / 21) - 0.5) + 0.14 * (noise(g2, yy / 9, xx / 9) - 0.5)
    for _ in range(26):
        a = rng.uniform(0, TAU); q = np.sqrt(rng.random()) * 0.88; x, y, r = np.cos(a) * q, np.sin(a) * q, rng.uniform(0.05, 0.20) * (1.1 - 0.5 * q); e = np.hypot((dx - x) / np.sqrt(1 - q * q * 0.6 * np.cos(a) ** 2), (dy - y) / np.sqrt(1 - q * q * 0.6 * np.sin(a) ** 2)) / r
        lum = np.where(e < 0.86, lum - 0.15 + 0.13 * ((dx - x) + (dy - y)) / r, lum); lum = np.where((e >= 0.86) & (e < 1.14), lum + 0.17 * (-(dx - x) - (dy - y)) / r * -1 * 0.8, lum)
    im = paint(np.where(d <= 1, lum, 0.62), np.where(d <= 1, 1, np.clip((1.38 - d) / 0.38, 0, 1) * 0.62), 'blood'); im[..., 3] = np.where(d <= 1, 255, np.where(im[..., 3] > 0, 120, 0)); Image.fromarray(im).save(os.path.join(OUT, 'moon.png')); print('moon', W)


# ── 모자이크 문양: 물속 바닥에서 도는 둥근 돌문양. 고리마다 반대로 돈다(빛살 없이 네모 돌만)
def seal(W=400, H=132):
    out = []; rng = np.random.default_rng(8); tone = rng.random((8, 64)); gap = [28, 34, 0, 40, 46, 0, 58]
    for f in range(N):
        t = f / N; yy, xx = np.mgrid[0:H, 0:W].astype(float); dx = (xx - W / 2) / (W / 2 - 2); dy = (yy - H / 2) / (H / 2 - 6); r = np.hypot(dx, dy); p = (np.arctan2(dy, dx) / TAU) % 1; k = np.floor(r * 7).astype(int); fr = (r * 7) % 1; lum = np.zeros((H, W)); al = np.zeros((H, W))
        for i, n in enumerate(gap):
            m = k == i
            if n == 0: lum[m] = np.where((fr[m] > 0.30) & (fr[m] < 0.72), 0.80 + 0.2 * np.sin(TAU * (p[m] * 6 + t)), 0.10); al[m] = np.where((fr[m] > 0.16) & (fr[m] < 0.84), 1, 0); continue
            q = (p[m] * n + (1 if i % 2 else -1) * t) ; j = np.floor(q).astype(int); g = q % 1; seam = (g < 0.12) | (fr[m] < 0.12); glow = 0.5 + 0.5 * np.sin(TAU * (t + i / 7.0)); lum[m] = np.where(seam, 0.06, 0.26 + 0.34 * tone[i, j % n] + 0.26 * glow * (tone[i, (j + 3) % n] > 0.55) + 0.10 * (fr[m] < 0.30)); al[m] = 1
        al[r > 1] = 0; out.append(paint(lum, al, 'glass'))
    sheet(out, 'seal')


# ── 충격파: 주인이 분노할 때 퍼지는 물결 고리. 한 번 퍼지고 사라진다(밝기만 있어 주인의 색으로 물들인다)
def shock(W=360, H=264):
    out = []; rng = np.random.default_rng(6); g = grid(rng, 6, 40); g2 = grid(rng, 12, 90); bits = [(rng.random(), rng.uniform(0.82, 1.22), rng.random()) for _ in range(260)]
    for f in range(N):
        q = (f + 1) / N; e = 1 - (1 - q) ** 2.4; yy, xx = np.mgrid[0:H, 0:W].astype(float); dx = (xx - W / 2) / (W / 2 - 14); dy = (yy - H / 2) / (H / 2 - 12); d = np.hypot(dx, dy); p = (np.arctan2(dy, dx) / TAU) % 1
        lum = np.zeros((H, W)); al = np.zeros((H, W))
        for lag, thick in ((0.0, 0.115), (0.24, 0.055)):
            R = max(0.0, e - lag) * (0.95 + 0.07 * noise(g, np.full_like(p, 1.0 + lag * 9), p * 40)); T = thick * (1 - q) ** 0.6 + 0.012; m = (d < R) & (d > R - T) & (R > 0.05); v = np.clip((R - d) / T, 0, 1); n2 = noise(g2, v * 5, p * 90)
            m &= (n2 > 0.15 + 0.75 * max(0, q - 0.45)) | (v < 0.22); l = np.where(v < 0.22, 1.0, 0.74 - 0.55 * v + 0.3 * (n2 - 0.5)); lum[m] = l[m]; al[m] = 1
        for a, far, s0 in bits:
            rr = e * far * 1.02; x, y = int(W / 2 + np.cos(a * TAU) * rr * (W / 2 - 14)), int(H / 2 + np.sin(a * TAU) * rr * (H / 2 - 12)); k = 2 if s0 > 0.6 and q < 0.7 else 1
            if s0 > q * 0.9 and 0 <= x < W - 2 and 0 <= y < H - 2 and al[y, x] == 0: lum[y:y + k, x:x + k] = 0.95; al[y:y + k, x:x + k] = 1
        out.append(paint(lum, al, 'white'))
    sheet(out, 'shock')


# ── 어둠 속의 눈 한 쌍: 안쪽이 처진 사나운 눈매와 세로 동공. 첫 장은 감은 눈, 마지막 장은 부릅뜬 눈
def gaze(W=72, H=30):
    out = []
    for f in range(N):
        o = (f + 1) / N; yy, xx = np.mgrid[0:H, 0:W].astype(float); lum = np.zeros((H, W)); al = np.zeros((H, W))
        for side in (-1, 1):
            x = (xx - W / 2 - side * 17) * side; y = yy - H / 2 + 0.30 * x      # 바깥으로 갈수록 올라간다
            up = 7.5 * o * (1 - (np.abs(x) / 13.0) ** 1.6); low = 5.0 * o * (1 - (np.abs(x + 2) / 14.0) ** 2.2); ins = (y > -up) & (y < low) & (np.abs(x) < 13)
            glow = np.exp(-((x / 15.0) ** 2 + (y / 9.0) ** 2)) * o * 0.42; m = glow > al; al[m] = glow[m]; lum[m] = 0.34
            r = np.hypot(x + 1.5, y * 1.05); l = np.clip(0.98 - r / 15.0, 0.42, 1.0); l = np.where((r > 5.4) & (r < 6.8), 0.52, l); l = np.where((np.abs(x + 1.5) < 1.5 - 0.10 * np.abs(y)) & (np.abs(y) < 6.5), 0.0, l); l = np.where(np.hypot(x - 1.2 * side * -1 - 1.0, y + 2.6) < 1.2, 1.0, l)
            rim = ins & ((y < -up + 1.3) | (y > low - 0.9)); lum[ins] = l[ins]; lum[rim] = 0.08; al[ins] = 1
        out.append(paint(lum, al, 'lamp'))
    sheet(out, 'gaze')


JOBS = {'shock': shock, 'gaze': gaze, 'spout': lambda: (spout('water', 11), spout('volt', 12)), 'swirl': lambda: (swirl('storm', 21), swirl('hex', 22), swirl('blood', 23)), 'spray': lambda: (spray('water', 31), spray('volt', 32)),
        'coil': lambda: (coil('water', 'ribbon', 41), coil('blood', 'ribbon', 42), coil('glass', 'shard', 43), coil('volt', 'arc', 44), coil('lamp', 'arc', 45), coil('plasma', 'ribbon', 46), coil('tile', 'plate', 47), coil('glitch', 'plate', 48), coil('gloom', 'arc', 49)), 'bolt': bolt, 'moon': moon, 'seal': seal}
if __name__ == '__main__':
    for key in sys.argv[1:] or JOBS: JOBS[key]()
