# 컷마다 일이 벌어지는 때(컷이 시작된 뒤 실제로 흐른 초). 그림 쪽 시각은 cutN/main.gd에 있으니 그쪽을 바꾸면 여기도 바꾼다.
import json, os, numpy as np
HOLD = 17 / 30                                   # 2컷 타일 방에서 화면이 멈춰 기다리는 만큼(t는 6.84에 서 있다)
d = [x / 30 for x in (212, 468, 256, 403, 217)]     # 컷 길이
def solve(f, y, a, b):
    for _ in range(50): m = (a + b) / 2; a, b = (m, b) if f(m) < y else (a, m)
    return a
# 1컷
LIGHT = (.60, 1.02, 1.36, 1.62, 1.82, 1.98, 2.10, 2.20, 2.28); FIGURE = (2.70, 3.36); CLOSE = 3.97; PEN = [4.25 + .23 * i for i in range(7)]
# 2컷
DOOR = (.36, .56, .74, .92, 1.10); CAP2 = [1.70 + .09 * i for i in range(7)]; SLAM = 5.78; LIGHT2 = (6.25, 6.40, 6.53)
ARM = 7.05 + HOLD; TICK = (7.70 + HOLD, 8.15 + HOLD); SEEP, SURGE, ZAP = 10.75 + HOLD, 11.45 + HOLD, 14.55 + HOLD
SPIN = [8.45 + HOLD + solve(lambda u: 160 * u + 300 * u ** 3, 25 * j, 0, 1.6) for j in range(1, 53)]      # 초침이 25도 돌 때마다
def _dim():      # main.gd와 같은 공식으로 불이 어두워지는 때
    for k in range(86, 146):
        t = k / 10; h = np.sin(k * 12.9898) * 43758.5453; h -= np.floor(h); lim = .78 if t < 10.75 else (.90 if t < 13.5 else .70)
        if h > lim and (t < 11.35 or t > 12.45): yield t
DIM = list(_dim())
_f = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../cut2/img/flood.json')))
def _hits():      # 물살이 두 부츠에 부딪히는 때: (시각, 세기, 좌우)
    a = sorted([(f, min(1., h * 1.6 + .15), s) for k, s in (('lhit', -1), ('rhit', 1)) for f, h in _f[k] if f / 30 < 3.05]); o = []
    for f, w, s in a:
        if o and f - o[-1][0] <= 1: g = o[-1]; g[2] = (g[2] * g[1] + s * w) / (g[1] + w); g[1] = max(g[1], w)
        else: o.append([f, w, float(s)])
    return [(SURGE + f / 30, w, s * .4) for f, w, s in o]
HITS = _hits()
# 3컷
CRACK = (.35, .455, .54, .605, .655, .695, .73); FALL = .80; FLOOR = [FALL + (2 * z / 7.) ** .5 for z in (1., 3.6, 7.6, 12.6, 18.6)]; VORTEX, LAKE, SPLASH = 3.5, 5.3, 7.4
# 4컷. LID=눈꺼풀이 열린 만큼 소리도 열린다(시각, 이보다 높은 소리는 막힘)
LID = [(0, 220), (.3, 240), (.75, 900), (1., 900), (1.15, 240), (1.4, 260), (1.9, 2600), (2.1, 2600), (2.25, 420), (2.45, 480), (2.9, 9000), (3.3, 17000)]
HEART = (.55, 1.65, 2.5); TXT = 5.3; PAW = [8.28 + .25 * i for i in range(7)] + [10.02 + .25 * i for i in range(7)]; ROD = 11.90; MEW = 12.12
# 5컷
CAP5 = [(2.2 + .1 * i, c == '?') for i, c in enumerate('여기선… 어떻게 탈출해야 하지…?') if c not in ' …']; FISH = (3.25, 4.05); LOGO = 5.0
