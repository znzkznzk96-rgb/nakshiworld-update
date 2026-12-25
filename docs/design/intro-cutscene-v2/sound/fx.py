# 컷신 효과음과 둘레 소리. 실제 녹음(BigSoundBank, CC0)을 겹쳐 쓰고, 녹음으로 안 되는 것만 계산으로 만든다.
# 큰 소리는 세 겹으로: 치는 순간 + 몸통 + 울림. 시각은 cues.py에서 받는다.
from kit import *

def one(n, a, b, r=1., pre=.003, out=.04, th=.18):
    """녹음에서 한 번 나는 소리를 떼어, 치는 순간이 맨 앞에 오게 한다. r배 빠르게(높게)"""
    x = rec(n, a, b); e = np.abs(x); k = max(0, int(np.argmax(e > e.max() * th)) - S(pre)); x = x[k:]; return norm(fade(speed(x, r) if r != 1. else x, .0012, out))
def bed(n, a, b, d=-30., ch=2, r=1.):
    x = rec(n, a, b, ch); x = speed(x, r) if r != 1. else x; return rms(fade(x, .05, .1), d)
def thud(fs, ds, d=1.5, k=2.2, gs=None):
    """낮은 몸통. 배음을 조금 섞어 작은 스피커에서도 들린다"""
    x = pings(S(d), [(0, f, q, (gs or [1.] * 9)[i], -.25, 0, .0015) for i, (f, q) in enumerate(zip(fs, ds))])[:, 0]; return norm(sat(norm(x), k))
def fall_tone(f0, f1, d, k=2.5):
    t = np.arange(S(d)) / SR; f = f1 + (f0 - f1) * np.exp(-t * 5.5 / d); return norm(sat(np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 3.2 / d) * np.clip((d - t) / .15, 0, 1), k))
def cloth(m, t, d, db=-24., i=0, pan=0., **sp):
    a, b = [(.33, .87), (1.36, 1.92), (2.53, 3.12), (3.48, 3.80), (5.05, 5.48), (6.35, 6.78)][i % 6]; x = lp(hp(rec('1104', a, b), 180), 5200); x = speed(x, len(x) / S(d))
    m.add('fx', fade(norm(x) * (.55 + .45 * wander(len(x), 14)), .04, .08), t, db, pan, **(sp or dict(near=-10)))

# ── 형광등 ──
def hum(n, gate, f0=123.47, buzz=.5, ratio=None):
    """웅웅: 형광등이 나(B)음으로 운다. gate는 켜진 정도(0~1), ratio는 높이 변화"""
    f = np.full(n, f0) * (ratio if ratio is not None else 1.) * (1 + .0006 * np.sin(2 * np.pi * .31 * np.arange(n) / SR)); ph = 2 * np.pi * np.cumsum(f) / SR; o = np.zeros((n, 2))
    for k, a in ((1, 1.), (2, .85), (3, .30), (4, .42), (5, .12), (6, .22), (8, .13), (10, .07), (12, .05), (14, .035)):
        for c, det in ((0, .9994), (1, 1.0006)): o[:, c] += a * np.sin(ph * k * det + k * 1.7 + c) * (.82 + .18 * np.sin(2 * np.pi * (.17 * k % .9 + .1) * np.arange(n) / SR + k))
    z = noise2(n); z = bp(z, 1900, 7000) * (np.abs(np.sin(ph / 2)) ** 6)[:, None] * 1.4; return (o * .30 + z * buzz * .5) * gate[:, None]
def lamp(m, t, near, room, db, cue=None):
    """탕 켜짐 → 한 번 깜빡 → 안정. near 1 코앞 ~ 0 저 멀리"""
    i = int(rng.integers(0, 7)); a = [.18, 3.08, 4.62, 6.24, 9.44, 12.54, 14.1][i]; r = rng.uniform(.56, .66); top = 1400 + 9000 * near ** 1.4
    x = np.zeros(S(1.1)); c = one('0540', a, a + .4, r); x[:len(c)] += c * .75; b = thud((96, 148, 231, 342, 505, 760), (13, 16, 22, 30, 42, 60), 1., 1.8, (1., .8, .7, .55, .4, .3)); x[:len(b)] += b * .62
    for d, g in ((0, 1.), (.055, .35), (.110, .55), (.160, .3), (.200, .45)): z = pings(S(.3), [(0, f * rng.uniform(.98, 1.02), q, w, 0, 0, .0003) for f, q, w in ((2310, 42, .5), (3480, 55, .45), (5270, 80, .35), (7050, 110, .25))])[:, 0]; k = S(d); x[k:k + len(z)] += z * .16 * g
    x = lp(norm(x), top, 1); far = 1 - near; m.add('fx', x, t, db, rng.uniform(-.12, .12), dry=-13 * far ** .8, cue=cue, **{room: -7 + 7 * far ** .6})
def tzt(m, t, db=-26., pan=0., **sp):
    """불이 지직 끊기는 소리"""
    a = float(rng.uniform(2.85, 3.5)); x = hp(rec('0952', a, a + .07), 900); m.add('fx', fade(norm(x), .001, .03), t, db, pan, **(sp or dict(corridor=-4)))
def tok(m, t, f=1080., db=-25.):
    """자막 글자: 나무 두드리듯 짧고 둥근 소리"""
    x = pings(S(.12), [(0, f, 95, 1., -.5, 0, .0006), (0, f * 2.42, 170, .35, 0, 0, .0004), (0, f * .5, 80, .3, 0, 0, .0008)])[:, 0]; m.add('fx', norm(lp(x, 4200)), t, db, 0, near=-9, hall=-16, cue='글자')

# ── 물 ──
def drop(m, t, r=1., db=-18., pan=0., g='fx', **sp):
    k = int(rng.integers(0, 26)); a = [.12, 1.07, 2.01, 2.96, 3.91, 4.86, 5.82, 6.78, 7.75, 8.72, 9.70, 10.68, 11.67, 12.66, 13.64, 14.63, 15.61, 16.58, 17.55, 18.52, 19.48, 20.44, 21.41, 22.37, 23.33, 24.29][k]
    m.add(g, hp(one('1382', a - .06, a + .42, r), 220), t, db, pan, **(sp or dict(tile=0)))
def gush(d, a='0507', s=6., lo=90, hi=9000):
    """쏟아지는 물 한 덩이"""
    return bp(rec(a, s, s + d + .02, 2 if a != '0507' else 1), lo, hi)[:S(d)]
def crash(m, t, w=1., pan=0., cue=None, room='tile', big=False, g='fx'):
    """물이 부딪혀 튀는 소리: 철썩(녹음) + 쏴(물보라) + 쿵(몸통) + 후두둑(떨어지는 방울)"""
    P_ = [(18.02, 18.75), (36.60, 37.35), (9.02, 9.60), (13.98, 14.6), (6.32, 6.95), (26.92, 27.6)]; i, j = rng.permutation(len(P_))[:2]; q = .62 if big else rng.uniform(.80, .98)
    m.add(g, one('0690', *P_[i], q, out=.12), t, -5 + 8 * (w - 1), pan - .15, cue=cue, **{room: -6}); m.add(g, one('0690', *P_[j], q * .72, out=.12), t + .012, -8 + 8 * (w - 1), pan + .2, **{room: -6})
    d = 1.3 if big else .75; z = gush(d, '0871', 5 + 9 * rng.random()); e = curve(len(z), (0, 0), (.012, 1), (.10, .55), (d * .45, .16), (d, 0)); z = sweep(z * e[:, None], curve(len(z), (0, 11000), (d * .5, 3800), (d, 1600)), .7, 0); m.add(g, norm(z), t, -8 + 9 * (w - 1), pan * .5, **{room: -7})
    m.add(g, thud((74, 112, 171), (9, 12, 17), .9, 2.6), t, -9 + 9 * (w - 1), pan * .3, **{room: -9})
    n = int((90 if big else 46) * w); k = np.sort(rng.gamma(2., .13 if big else .09, n)) + .05; m.add(g, pings(S(2.), np.stack([k, rng.uniform(1500, 6800, n) * rng.uniform(.6, 1, n), rng.uniform(70, 190, n), rng.random(n) ** 2.5, rng.uniform(0, 9, n), np.clip(pan + rng.normal(0, .5, n), -1, 1), np.full(n, .0007)], 1)), t, -20 + 6 * (w - 1), **{room: -5})
    m.add(g, norm(bubbles(.8, lambda u: 1100 * w * np.exp(-u * 6), .0012, .012 if big else .008)), t + .05, -15 + 8 * (w - 1), pan, **{room: -8})

# ───────── 1컷 ─────────
def cut1(m, Q):
    n = m.n; T = np.arange(n) / SR
    def on(i):      # 화면의 등과 똑같이 켜지고 깜빡인다
        u = T - Q.LIGHT[i]; g = np.select([u < 0, u < .05, u < .11, u < .16, u < .20], [0., 1.15, .15, .9, .4], 1.)
        if i >= 6: g = np.where((T > 2.62) & (T < 2.70), g * .15, g)
        if i >= 5: g = np.where((T > 3.30) & (T < 3.44), g * .15, g)
        return g
    G = [on(i) for i in range(9)]; near = [1., .86, .72, .60, .49, .39, .30, .22, .15]
    g = sum(a * w for a, w in zip(G, near)) / 3.4; g = lp(np.r_[g], 300, 1); close = np.interp(T, [0, 3.90, 3.98, 99], [1, 1, .5, .5]); g *= close * np.interp(T, [0, Q.d[0] - .06, Q.d[0] + .02, 99], [1, 1, 0, 0])
    r = 1 - .03 * np.where(T > 6.3, np.sin((T - 6.3) * 14) * np.clip((T - 6.3) / .6, 0, 1), 0); m.add('amb', hum(n, g, ratio=r), 0, -21, corridor=-6)
    m.add('amb', rms(bp(noise2(n, 2), 45, 420), -43) * np.interp(T, [0, .5, Q.d[0], Q.d[0] + .3], [0, 1, 1, 0])[:, None], corridor=-10)
    for i, t in enumerate(Q.LIGHT): lamp(m, t, near[i], 'corridor', -4.5 - 1.15 * i, cue='형광등 %d' % (i + 1))
    for t, d, i in ((1.16, .30, 0), (1.95, .34, 2), (2.72, .28, 4)): cloth(m, t, d, -31, i, corridor=-8)      # 고개를 들고 둘러본다
    for t in (2.62, 2.70, 3.30, 3.36, 3.44): tzt(m, t, -25, rng.uniform(-.2, .2), corridor=1)
    # 복도 끝에 선 것: 낮게 차오르다 불이 깜빡이면 뚝 끊긴다
    k = S(.66); u = np.arange(k) / SR; e = (u / .66) ** 2.2; m.add('fx', fade(sat(np.sin(2 * np.pi * (62 - 6 * u) * u) * e, 3.), .01, .015), Q.FIGURE[0], -15, void=-24, cue='복도 끝 사람')
    w = noise(k, 1); w = (sweep(w, 520 + 90 * np.sin(u * 23), 7) + .8 * sweep(w, 1380 + 160 * np.sin(u * 17 + 1), 9) + .5 * sweep(w, 2650, 10)) * e * (.6 + .4 * wander(k, 18)); m.add('fx', fade(norm(w), .01, .012), Q.FIGURE[0], -19, .05, void=-7)
    # 수첩으로 다가감, 연필
    m.add('fx', fade(hp(norm(rec('0164')), 250), .02, .1), Q.CLOSE - .225, -15, .1, near=-8, cue='수첩'); cloth(m, Q.CLOSE + .06, .22, -30, 3, near=-8)
    seg = [(.42, .64), (2.95, 3.17), (4.31, 4.53), (8.02, 8.24), (9.65, 9.87), (12.9, 13.12)]
    for i, t in enumerate(Q.PEN):
        if i == 6: x = np.r_[one('1426', 17.0, 17.05, .7), np.zeros(S(.05))]; x[:S(.03)] += thud((420, 910, 1650), (120, 160, 220), .03, 1.2)[:S(.03)] * .8      # 마침표
        else: x = rec('1426', *seg[i]); x = x * curve(len(x), (0, .2), (.012, 1), (.055, .5), (.075, 1), (.12, .65), (.145, 1), (.172, .5), (.19, 0))
        x = shelf(eq(hp(norm(x), 380), 1100, 5, .8), 7000, -9); m.add('fx', fade(norm(x), .002, .02), t, -13.5 + rng.uniform(-1, 1), -.22 + .075 * i, near=-7, cue='연필 %d' % (i + 1))

# ───────── 2컷 ─────────
def tick(m, t, v, r=1., pan=0., big=False, cue=None):
    a = [2.22, 5.18, 3.23, 7.2, 4.2, 6.2][int(rng.integers(0, 6))]; x = one('0007', a, a + (.20 if big else .06), r, out=.03)
    m.add('fx', x, t, v, pan, near=-6, tile=-9 if big else -16, cue=cue)
    m.add('fx', pings(S(.25), [(0, f * r, q, w, 0, pan, .0002) for f, q, w in ((3150, 60, .7), (4870, 75, .6), (7420, 95, .45), (9900, 120, .25))]), t, v - 11, near=-8, tile=-12)
    if big: m.add('fx', one('1567', 3.15, 3.6, 1.25, out=.15), t, v - 3, 0, tile=-8)
def cut2(m, Q):
    n = m.n; T = np.arange(n) / SR
    # 복도의 웅웅 → 문틈으로만 새는 웅웅 → 뚝 → 타일 방 형광등
    corr = np.interp(T, [0, .02, 3.12, 3.40, 3.41], [0, 1, 1, .1, 0]); m.add('amb', hum(n, corr), 0, -21, corridor=-6)
    leak = np.interp(T, [3.50, 3.85, Q.SLAM - .02, Q.SLAM + .03], [0, 1, 1, 0]); m.add('amb', lp(hum(n, leak, buzz=.1), 520), 0, -26, .1, tile=-2)
    m.add('amb', rms(bp(noise2(n, 2), 40, 300), -40) * np.interp(T, [0, .1, Q.d[1], Q.d[1] + .4], [0, 1, 1, 0])[:, None], tile=-12)
    f = np.zeros(n)
    for i, t in enumerate(Q.LIGHT2): u = T - t; f += np.select([u < 0, u < .05, u < .11, u < .16, u < .20], [0., 1., .15, .9, .4], 1.) / 3
    H = Q.HOLD; dims = [t + H for t in Q.DIM]
    for t in dims: f = np.where((T >= t) & (T < t + .1), f * .3, f)
    f = lp(f * np.interp(T, [0, 10.6, 12.0, Q.ZAP, Q.ZAP + .02], [1, 1, .55, .55, 0]), 260, 1); ra = np.interp(T, [0, 8.45 + H, 11.45 + H], [1, 1, .45]); m.add('amb', hum(n, f, buzz=.65, ratio=ra), 0, -19, tile=-8)
    for i, t in enumerate(dims): tzt(m, t, -21, rng.uniform(-.4, .4), tile=-4); (rng.random() < .6) and tzt(m, t + .1, -26, rng.uniform(-.4, .4), tile=-4)
    # 끼익: 문이 다섯 번에 나눠 열린다
    x = rec('0616', .06, 1.34); x = speed(x, .80)[:S(.92)]; e = curve(len(x), (0, .0), (.02, 1), (.10, .45), (.19, .35), (.21, 1), (.30, .5), (.37, .4), (.39, 1), (.48, .5), (.55, .45), (.57, 1.1), (.66, .6), (.73, .5), (.75, 1.2), (.85, .5), (.92, 0)); m.add('fx', norm(lp(x, 6500) * e), Q.DOOR[0], -9, -.35, corridor=-1, cue='문 끼익')
    x = speed(rec('0605', .22, 1.1), .72)[:S(.80)]; m.add('fx', norm(lp(x, 3600) * curve(len(x), (0, 0), (.05, .8), (.18, .3), (.38, .9), (.74, 1.), (.8, 0))), Q.DOOR[0] + .01, -17, -.35, corridor=-2)
    m.add('fx', one('0538', 10.5, 11.3, 1.12, out=.2), Q.DOOR[4], -10, -.35, corridor=-2, cue='문 열림'); m.add('fx', thud((88, 133, 204), (12, 15, 20), .7), Q.DOOR[4], -17, -.3, corridor=-4); cloth(m, 1.17, .14, -24, 3, corridor=-8); cloth(m, 1.45, .26, -27, 1, corridor=-8)
    for i, t in enumerate(Q.CAP2): tok(m, t, 1010 * [1, 1.06, .97, 1.09, 1., 1.05, 1.42][i], -16)
    # 타일 방: 멀리서 똑, 발소리, 쾅
    drop(m, 3.62, .92, -19, .55, dry=-9, tile=0); drop(m, 4.72, 1.2, -23, -.6, dry=-9, tile=0); cloth(m, 3.92, .3, -30, 2, tile=-6)
    for t, a, g, p in ((4.98, 11.1, -14, .10), (5.27, 1.44, -13, .02), (5.56, 15.43, -12, -.04)): m.add('fx', eq(one('0606', a, a + .36, .92), 260, 3), t, g, p, tile=-1, cue='발소리')
    m.add('fx', sweep(noise(S(.12)), curve(S(.12), (0, 300), (.12, 1500)), 1.2) * curve(S(.12), (0, 0), (.10, 1), (.12, .4)), Q.SLAM - .11, -20, tile=-6)
    m.add('fx', one('0538', 21.3, 22.4, .80, out=.3), Q.SLAM, -3, -.05, tile=-1, void=-10, cue='문 쾅'); m.add('fx', one('0538', 31.4, 32.3, .60, out=.3), Q.SLAM, -4, .05, tile=-3); m.add('fx', one('0538', 6.88, 7.7, 1.05, out=.2), Q.SLAM + .008, -8, .1, tile=-3)
    m.add('fx', thud((62, 93, 141, 220, 338), (6.5, 8, 11, 15, 22), 1.4, 2.6, (1., .9, .7, .5, .35)), Q.SLAM, -5, tile=-5, void=-8); x = hp(speed(rec('0616', 15.72, 16.3), .9), 500); m.add('fx', norm(x) * curve(len(x), (0, 0), (.03, .8), (.5, .1), (.64, 0)), Q.SLAM + .03, -20, tile=-3)
    for i, t in enumerate(Q.LIGHT2): lamp(m, t, .95 - .16 * i, 'tile', -4 - 1.4 * i, cue='타일 방 등 %d' % (i + 1))
    # 시계
    cloth(m, Q.ARM + .02, .42, -20, 0, .25, near=-7); cloth(m, Q.ARM + .40, .18, -26, 3, .15, near=-7)
    for t in Q.TICK: tick(m, t, -7, .92, .05, True, cue='째깍')
    for i, u in enumerate(Q.SPIN): z = (u - Q.SPIN[0]) / (Q.SPIN[-1] - Q.SPIN[0]); tick(m, u, -13 + 4 * z + rng.uniform(-1.5, 1.5) - (3 if z > .8 else 0), .95 + .75 * z + rng.uniform(-.05, .05), rng.uniform(-.25, .25))
    d = 10.0 + H + .30 - 9.2; k = S(d); x = speed(rec('1435', .5, 8.), np.linspace(.35, 2.6, k) ** 1.0); x = x[:k] if len(x) >= k else np.r_[x, np.zeros(k - len(x))]
    m.add('fx', norm(bp(x, 700, 9000)) * curve(k, (0, 0), (.7, .25), (d - .32, 1.), (d, 0)), 9.2, -13, .05, near=-8, tile=-10); cloth(m, 10.0 + H, .45, -20, 4, .3, near=-7)
    # 줄눈에서 물이 솟는다
    w0, s0, z0 = Q.SEEP, Q.SURGE, Q.ZAP; d = s0 - w0 + .5
    m.add('wat', norm(bubbles(d, lambda u: 60 + 1500 * (u / d) ** 1.5, .0008, .0045, .9)) * curve(S(d), (0, .3), (d - .25, 1.), (d, 0))[:, None], w0, -17, tile=-6, cue='물이 솟음'); x = hp(rec('0175', 1.05, 1.05 + d), 700); m.add('wat', norm(x) * curve(len(x), (0, 0), (.25, .5), (d - .2, 1), (d, 0)) * (.5 + .5 * wander(len(x), 9)), w0, -20, tile=-6)
    for t, r, p in ((w0 + .02, 1.5, -.6), (w0 + .16, 1.15, .7), (w0 + .29, 1.8, .1), (w0 + .41, 1.35, -.3), (w0 + .55, 1.6, .5)): drop(m, t, r, -17, p, 'wat', tile=-5)
    # 물살: 저 위에서 쏴아 밀려와 부츠를 덮치고, 되튀며 차오른다
    a0 = s0 - .55; d = z0 + .03 - a0; k = S(d); u = np.arange(k) / SR; h0 = Q.HITS[0][0] - a0
    lv = np.interp(u, [0, h0 - .55, h0 - .12, h0, h0 + .25, h0 + .6, d - .5, d], [-46, -25, -11, -6, -13, -19, -13, -8]); fc = np.interp(u, [0, h0 - .3, h0, h0 + .4, d], [380, 1500, 9500, 4200, 7500])
    x = rms(rec('0698', 40, 40 + d + .1, 2)[:k], -14) + rms(rec('0871', 20, 20 + d + .1, 2)[:k], -15); x = sweep(x, fc, .7, 0) * amp(lv)[:, None]; m.add('wat', st(x, 0, 1.25), a0, 3, tile=-8, cue=None)
    x = sat(lp(noise(k, 2), 150, 4) * .7, 2.) * amp(lv + 2); m.add('wat', x, a0, -7, tile=-12); m.log.append((s0, '물살'))
    x = rec('0192', 11.3, 11.3 + 4.2); x = speed(x, .86)[:S(z0 - Q.HITS[0][0] - .1)]; m.add('wat', norm(eq(x, 420, 4)) * curve(len(x), (0, .3), (1.2, .7), (2.6, 1.)), Q.HITS[0][0] + .15, -9, -.3, tile=-5); x = speed(rec('0192', 7.1, 10.6), .74)[:S(z0 - Q.HITS[0][0] - .4)]; m.add('wat', norm(x) * curve(len(x), (0, .3), (2.2, 1.)), Q.HITS[0][0] + .4, -11, .4, tile=-5)
    for t, w, p in Q.HITS: crash(m, t, w, p, cue='물이 부츠에', g='wat')
    k = S(z0 - 12.6); x = rec('0175', 30, 30 + k / SR + .05)[:k]; x = sweep(x, np.linspace(300, 860, k), 3.2); m.add('wat', norm(x) * np.linspace(.2, 1, k) ** 1.4, 12.6, -13, tile=-6)      # 차오를수록 높아지는 울림
    # 팍! 불이 나간다
    x = hp(rec('0952', 2.86, 3.72), 160); m.add('fx', norm(x) * curve(len(x), (0, 1), (.13, 1), (.18, .25), (.30, .5), (.36, .1), (.55, .22), (.86, 0)), z0, 2, 0, tile=-6, cue='불꽃'); x = hp(rec('0952', 8.02, 8.5), 700); m.add('fx', norm(x) * curve(len(x), (0, 1), (.12, .4), (.48, 0)), z0 + .01, -2, .3, tile=-6)
    m.add('fx', hp(one('1591', .05, .9, 1.1), 1300), z0 + .015, -3, -.2, tile=-4); m.add('fx', one('0538', 10.5, 11.2, .7), z0, -7, tile=-5); m.add('fx', fall_tone(130, 48, .5), z0, -7, tile=-10)
    j = 34; m.add('fx', pings(S(1.2), np.stack([rng.gamma(2., .10, j) + .04, rng.uniform(3800, 9000, j), rng.uniform(90, 260, j), rng.random(j) ** 2, np.zeros(j), rng.uniform(-.8, .8, j), np.full(j, .0002)], 1)), z0, -21, tile=-6); x = hp(rec('0202', .22, 1.2), 2500); m.add('fx', norm(x) * curve(len(x), (0, 0), (.12, .8), (.98, 0)), z0 + .12, -24, tile=-6)      # 불똥이 물에 치익
    x = lp(rec('0192', 2.2, 4.4), 1500); m.add('fx', norm(x) * curve(len(x), (0, .4), (.5, 1), (2.1, 0)), z0 + .10, -17, -.2, tile=-3)
    k = S(1.8); u = np.arange(k) / SR; m.add('fx', (np.sin(2 * np.pi * 2960 * u) + .7 * np.sin(2 * np.pi * 2967 * u)) * np.exp(-u * 2.2) * np.minimum(u / .05, 1), z0 + .06, -47)      # 귀가 먹먹

# ───────── 3컷 ─────────
def crack(m, t, db, pan, r=1., cue=None):
    """물속 타일이 쩍: 금이 달려가며 높은 소리부터 낮은 소리로 번진다"""
    a = [1.70, 13.2, 14.94, 18.6, 25.0, 11.66][int(rng.integers(0, 6))]; m.add('fx', hp(one('1022', a, a + .30, 1.5 * r, out=.08), 260), t, db, pan, tile=-4, cue=cue)
    k = 16; u = np.linspace(0, 1, k); m.add('fx', pings(S(.3), np.stack([.030 * u ** 1.3, 5600 * r * (.13 ** u), 260 - 170 * u, .5 + .5 * rng.random(k), np.full(k, -2.), np.clip(pan + rng.normal(0, .2, k), -1, 1), np.full(k, .0002)], 1)), t, db - 4, tile=-5)
def cut3(m, Q):
    n = m.n; f0, v0, l0, p0 = Q.FALL, Q.VORTEX, Q.LAKE, Q.SPLASH
    x = lp(rec('0192', 2.0, 3.1), 1900); m.add('fx', norm(x) * curve(len(x), (0, 0), (.3, .8), (.95, .5), (1.1, 0)), 0, -16, .2, tile=-3)
    # 금이 간다: 점점 잦고 크게
    x = lp(speed(rec('0616', .1, 1.7), np.linspace(.20, .30, S(.56))), 620); m.add('fx', norm(x) * curve(len(x), (0, 0), (.1, .5), (.5, 1), (.56, 0)), .28, -11, tile=-6)
    for i, t in enumerate(Q.CRACK): crack(m, t, -15 + 1.35 * i, [-.2, .3, -.5, .5, 0, -.35, .4, .1, -.1][i % 9], 1.12 - .03 * i, cue='금 %d' % (i + 1))
    d = f0 - .42; m.add('fx', norm(bubbles(d + .5, lambda u: 160 + 700 * u, .0025, .016, .6)) * curve(S(d + .5), (0, .2), (d, 1), (d + .5, 0))[:, None], .42, -13, tile=-7); k = S(d + .3); m.add('fx', sweep(noise(k, 1), np.linspace(900, 260, k), 3.) * (.55 + .45 * np.sin(2 * np.pi * np.cumsum(np.linspace(9, 21, k)) / SR)) * curve(k, (0, 0), (d, 1), (d + .3, 0)), .42, -15, tile=-8)      # 꾸르륵 빨려 든다
    # 와장창: 타일 + 돌 + 바닥이 꺼지는 울림 + 쏟아지는 물
    m.add('fx', one('0387', .05, 1.45, .70), f0, -2, -.1, tile=-6, void=-9, cue='바닥 꺼짐'); m.add('fx', one('0148', .0, 1.8, .82), f0 + .004, -7, .4, tile=-7); m.add('fx', one('1591', .05, 1.2, .66), f0 + .02, -9, -.5, tile=-7); m.add('fx', one('0771', 1.94, 2.5, .60), f0 + .05, -9, .2, tile=-6)
    for t, a, b, r, g, p in ((0, 16.5, 17.9, .62, -3, 0), (.03, 1.68, 2.5, .70, -5, -.4), (.09, 13.2, 14.0, .55, -6, .45), (.20, 14.93, 15.4, .60, -8, -.6), (.31, 18.6, 19.3, .66, -9, .6), (.45, 25.0, 25.6, .7, -12, -.2), (.60, 11.66, 12.2, .75, -15, .3)): m.add('fx', one('1022', a, b, r), f0 + t, g, p, tile=-8, void=-8)
    m.add('fx', fall_tone(120, 38, 1.1), f0, -5, void=-12); m.add('fx', thud((68, 104, 158, 240), (7, 9, 12, 17), 1.3, 3.), f0, -6, tile=-8)
    z = rms(gush(2.0, '0871', 30), -14); e = curve(len(z), (0, 0), (.02, 1), (.22, .6), (.7, .16), (1.6, 0)); m.add('fx', sweep(z * e[:, None], curve(len(z), (0, 9000), (1.6, 900)), .7, 0), f0, 3, void=-10)
    j = 420; t = np.sort(rng.gamma(1.5, .42, j)); far = np.clip(t / 2.2, 0, 1); m.add('fx', pings(S(3.4), np.stack([t, rng.uniform(1300, 7600, j) * (1 - .35 * far), rng.uniform(45, 150, j), rng.random(j) ** 3 * (1 - .8 * far), np.full(j, -.4), rng.uniform(-1, 1, j), np.full(j, .0002)], 1)), f0, -16, void=-6)      # 흩어지는 조각들
    # 떨어지는 바람: 빠르기의 제곱으로 커진다
    d = v0 + .35 - f0; k = S(d); u = np.arange(k) / SR; v = np.clip(u / (v0 - f0), 0, 1); lv = -46 + 34 * v ** .62; w = noise2(k, 1); buf = (.62 + .38 * wander(k, 9))[:, None]
    x = sweep(w, 240 + 1150 * v ** 1.2, .8) * 1. + .55 * sweep(noise2(k), 1500 + 2600 * v, .9); x = x * buf * amp(lv)[:, None] * np.interp(u, [0, d - .35, d], [1, 1, 0])[:, None]; m.add('fx', x, f0, 1, void=-14); y = speed(rec('0595', 20, 20 + d * 2.2), np.linspace(1., 2.1, k)); y = y[:k]; m.add('fx', rms(y, -16) * amp(lv[:len(y)] + 8) * np.interp(u[:len(y)], [0, d - .35, d], [1, 1, 0]), f0, 1, void=-14)
    t = f0 + .35; i = 0
    while t < v0 - .05: cloth(m, t, .085, -27 + 8 * (t - f0) / (v0 - f0), i, pan=float(rng.uniform(-.5, .5)), near=-6); t += rng.uniform(.085, .13); i += 1      # 옷자락 퍼덕퍼덕
    # 한 층씩 뚫고 지나간다: 다가올 때 높고 지나가면 낮다
    for i, t in enumerate(Q.FLOOR):
        k = S(.9); u = np.arange(k) / SR - .45; dop = 1 / (1 + np.exp(u * 28)); x = sweep(noise2(k), 700 + 3000 * dop, 1.1) * (1 / (1 + (u / (.050 - .005 * i)) ** 2))[:, None]; m.add('fx', norm(x), t - .45, -6 + .7 * i, void=-9)
        m.add('fx', thud((58, 87, 131, 205), (8, 11, 14, 20), 1., 3.), t, -9 + .8 * i, void=-9, cue='층 %d' % (i + 1)); m.add('fx', one('1022', [16.5, 1.68, 13.2, 14.93, 18.6][i], [17.3, 2.4, 13.9, 15.4, 19.2][i], .8), t, -11, [-.5, .5, -.4, .4, 0][i], void=-7)
        k = S(.7); u = np.arange(k) / SR - .35; g = np.exp(-(np.where(u < 0, u / .10, u / .16)) ** 2); rr = .84 + .34 / (1 + np.exp(u * 30))
        if i == 0: y = np.r_[np.zeros(S(.33)), one('0771', 3.86, 4.35, .9)]
        elif i == 1: y = hum(k * 2, np.ones(k * 2), 185., 1.)[:, 0]
        elif i == 2: y = np.r_[np.zeros(S(.30)), one('0690', 18.02, 18.7, 1.1)]
        elif i == 3: y = speed(rec('0616', 23.8, 25.1), .55)
        else: y = np.r_[np.zeros(S(.18)), hp(rec('0040', .1, 1.), 2500)]
        y = speed(np.r_[y, np.zeros(k)], rr)[:k]; m.add('fx', norm(y) * g[:len(y)], t - .35, -11, [.4, 0, -.3, .3, 0][i], void=-6)
    # 소용돌이: 귀 둘레를 점점 빨리 돈다
    d = l0 - v0; k = S(d + .06); u = np.arange(k) / SR; ph = 2 * np.pi * (.9 * u + 1.05 * u ** 2); e = np.interp(u, [0, .06, d - .1, d, d + .06], [.35, .55, 1., 1., 0])
    for q, c, g in ((0, 1, 0), (np.pi, 2.3, -4)): x = sweep(noise(k, 1), 420 * c * (1 + .55 * np.sin(ph * 1.0 + q)) * (1 + .8 * u / d), 2.4) * e * (.75 + .25 * np.sin(ph + q)); m.add('vfx', norm(x), v0, -7 + g, np.sin(ph + q) * .9, void=-7, cue='소용돌이' if q == 0 else None)
    x = sum(sweep(noise(k), f * (1 + .02 * np.sin(ph)), 26.) for f in (370, 554.4, 740, 1108.7)); m.add('vfx', norm(x) * e, v0, -15, -np.sin(ph) * .7, void=-4); m.add('vfx', sat(np.sin(2 * np.pi * 46.25 * u) * (.6 + .4 * np.sin(ph)), 3.) * e, v0, -13)
    j = 60; m.add('vfx', pings(S(d + .3), np.stack([rng.random(j) * d, rng.uniform(1500, 6500, j), rng.uniform(50, 140, j), rng.random(j) ** 2, np.full(j, .5), rng.uniform(-1, 1, j), np.full(j, .0003)], 1)), v0, -22, void=-5)
    # 달밤 하늘: 얇은 바람, 멀리 물가
    d = p0 - l0; k = S(d); u = np.arange(k) / SR; x = sweep(noise2(k, 1), np.linspace(1500, 700, k), .9) * (.6 + .4 * wander(k, 6))[:, None] * np.interp(u, [0, .15, .6, d - .1, d], [.3, 1, .75, .35, 0])[:, None]; m.add('fx', rms(x, -20), l0, -9, lake=-10)
    m.log.append((l0, '하늘')); m.add('amb', night(d + .1), l0, -9)
    # 첨벙, 그리고 물속
    crash(m, p0, 1.15, 0, '첨벙', 'lake', True); m.add('fx', one('0690', 36.6, 37.4, .45, out=.2), p0, -4, lake=-8); m.add('fx', fall_tone(105, 40, 1.0), p0, -4, lake=-9); z = rms(gush(1.3, '0507', 9), -12); m.add('fx', sweep(z * curve(len(z), (0, 0), (.015, 1), (.2, .5), (1.3, 0)), curve(len(z), (0, 10000), (.35, 2200), (1.3, 500)), .7, 0), p0, 2, lake=-9)
    d = 1.2 + m.tail; k = S(d); x = lp(rec('3430', 8, 8 + d, 1)[:k], 520); m.add('fx', norm(x) * curve(len(x), (0, 0), (.35, 1), (1.4, .7), (d, 0)), p0 + .15, -17); m.add('fx', lp(norm(bubbles(d, lambda u: 260 * np.exp(-u * 1.3) + 10, .002, .011, .7)), 1500) * curve(S(d), (0, 0), (.2, 1), (1.6, .5), (d - .5, .1), (d, 0))[:, None], p0 + .12, -13)

# ───────── 4·5컷: 밤 저수지 ─────────
def night(d, a=0.):
    """귀뚜라미 셋, 개구리 둘, 찰랑이는 물, 풀바람. 멀고 가까움이 다르다"""
    k = S(d); o = np.zeros((k, 2)); ir = space('lake')
    def lay(x, db_, pan, wet):
        x = np.r_[x, np.zeros(max(0, k - len(x)))][:k]; y = st(x, pan) * amp(db_); w = np.stack([fftconvolve(y[:, c], ir[:, c])[:k] for c in (0, 1)], 1); return y * amp(-wet) + w * amp(wet - 8)
    for s, r, g, p, w in ((23.55, .93, -30, -.75, 5), (.1, 1.04, -35, .65, 9), (14.4, 1.12, -39, .10, 12)): x = lp(hp(rec('1020', s + a * .5, min(36.5, s + a * .5 + d * r + .2)), 2200), 7600); x = speed(x, r); x = np.tile(x, int(np.ceil(k / len(x)))); o += lay(rms(x, 0), g, p, w)
    for s, r, g, p in ((5.25, .92, -33, .55), (12.75, .78, -37, -.45)): x = np.tile(bp(rec('0819', s, s + (4.7 if s < 10 else 1.8)), 260, 4600), 6); o += lay(rms(speed(x, r), 0), g, p, 8)
    x = hp(rec('1046', 42 + a, 42 + a + d + .1, 2)[:k], 170); o[:len(x)] += rms(x, -33); x = bp(rec('0908', 34 + a, 34 + a + d + .1, 2)[:k], 200, 3200); o[:len(x)] += rms(x, -39); return fade(o, .03, .05)
def cut4(m, Q):
    n = m.n; T = np.arange(n) / SR; fc = curve(n, *Q.LID)
    nt = night(m.dur + m.tail); m.add('amb', sweep(nt, fc, .75, 0) * np.interp(T, [0, .3, 1.0, 2.6, m.dur, m.dur + .6, n / SR], [0, .5, .8, 1, 1, .4, 0])[:, None], 0, -8)
    x = lp(rec('3430', 16, 19.4), 700); m.add('fx', norm(x) * curve(len(x), (0, .7), (1.2, .5), (2.9, 0)), 0, -20); m.add('fx', lp(norm(bubbles(2.4, lambda u: 26 * np.exp(-u) + 5, .002, .011, .7)), 1700) * curve(S(2.4), (0, 1), (2., .5), (2.4, 0))[:, None], 0, -18)
    k = S(2.8); u = np.arange(k) / SR; m.add('fx', (np.sin(2 * np.pi * 2960 * u) + .6 * np.sin(2 * np.pi * 2966 * u)) * np.interp(u, [0, .3, 2.8], [0, 1, 0]), 0, -50)
    for i, t in enumerate(Q.HEART):      # 두근: 녹음 + 배음을 섞은 낮은 소리
        x = one('0218', .0, .62, 1., th=.3); m.add('fx', norm(lp(x, 900)), t, -9 + i, near=-10, cue='심장 %d' % (i + 1)); m.add('fx', thud((52, 78, 117), (16, 20, 26), .5, 3.), t, -11 + i); m.add('fx', thud((60, 90, 135), (20, 25, 30), .4, 3.), t + .25, -14 + i)
    x = rec('0192', 4.05, 5.6); m.add('fx', norm(lp(x, 4500)) * curve(len(x), (0, 0), (.25, 1), (1.2, .7), (1.55, 0)), 3.25, -21, -.2, lake=-8); cloth(m, 4.62, .42, -23, 5, .25, near=-8)      # 물속에서 발을 추스르고 팔을 든다
    for t, r, p in ((4.95, 1.3, .3), (5.12, 1.7, .4), (5.62, 1.45, .2), (6.12, 1.2, .3)): drop(m, t, r, -25, p, lake=-8)
    # 위치 불명: 번쩍 → 지직 → 삐빅
    def beep(t, f, d, g): k = S(d); u = np.arange(k) / SR; x = sum(a * np.sin(2 * np.pi * f * h_ * u) for h_, a in ((1, 1.), (3, .28), (5, .10))); m.add('fx', fade(lp(x, 6500), .002, .008), t, g, .08, near=-8, lake=-14)
    tzt(m, Q.TXT, -20, .1, near=-8); k = S(.18); u = np.floor(np.arange(k) / SR * 9000) / 9000; x = np.sign(np.sin(2 * np.pi * (240 + 900 * np.floor(u * 40) % 7 * 130) * u)) * (np.floor(np.arange(k) / S(.0166)) % 3 > 0); m.add('fx', bp(x, 500, 5200), Q.TXT + .03, -33, .1, near=-8); m.log.append((Q.TXT, '시계 화면'))
    for t, g in ((Q.TXT + .20, -13), (Q.TXT + .92, -17)): beep(t, 1174.7, .075, g); beep(t + .10, 1174.7, .075, g)
    m.log.append((Q.TXT + .20, '위치 불명'))
    t = 6.95
    while t < 13.0:      # 젖은 옷에서 똑똑
        if not 8.1 < t < 9.95: drop(m, t, rng.uniform(1.5, 2.3), -31 + rng.uniform(-3, 2), rng.uniform(-.35, .1), lake=-8)
        t += rng.uniform(.28, .62)
    # 고양이: 사뿐사뿐
    for i, t in enumerate(Q.PAW): a = float(rng.choice([1.42, 3.05, 5.83, 9.7, 12.05, 16.0, 19.95, 24.2])); x = hp(rec('0854', a, a + .17), 300); g = t < 9.9; pan = .25 - .2 * (t - 8.2) if g else float(np.interp(t, [10, 11.55], [.85, .15])); m.add('fx', fade(norm(speed(x, 1.35)), .012, .05), t, (-21 if g else -18) + rng.uniform(-1.5, 1.5), pan, near=-10, cue='고양이 발' if i in (0, 8) else None); m.add('fx', thud((165, 260), (60, 80), .12, 1.4), t + .012, -25, pan)
    # 낚싯대 툭
    m.add('fx', one('1588', 0, .36, 1.30), Q.ROD, -11, .1, lake=-9, near=-8, cue='낚싯대'); m.add('fx', one('1588', 0, .36, 1.62), Q.ROD + .10, -19, .05, lake=-9, near=-8); m.add('fx', thud((190, 415, 780, 1240), (26, 34, 48, 70), .4, 1.2, (1., .8, .5, .3)), Q.ROD, -14, .1, near=-8)
    x = hp(rec('0854', 9.68, 10.1), 400); m.add('fx', fade(norm(x), .004, .15), Q.ROD + .01, -20, .1); x = hp(speed(rec('1435', 3.0, 3.5), 1.2), 1500); m.add('fx', norm(x) * curve(len(x), (0, 1), (.4, 0)), Q.ROD + .02, -25, .15, near=-8)
    x = speed(rec('0098', 1.09, 1.76), 1.10); m.add('fx', fade(norm(lp(hp(x, 260), 7000)), .03, .10), Q.MEW, -12, .2, lake=-8, near=-10, cue='야옹')
def cut5(m, Q):
    n = m.n; T = np.arange(n) / SR; g = np.interp(T, [0, .4, 2.4, 4.4, 5.0, 6.2, 7.0], [.4, 1, .85, .7, .55, .4, 0]); m.add('amb', night(m.dur + m.tail, 14.) * g[:, None], 0, -8)
    x = lp(rec('0908', 5.2, 5.2 + 5.4, 2), 5200); m.add('amb', rms(x, -22) * curve(len(x), (0, 0), (.9, 1), (2.2, .35), (4., .6), (5.4, 0))[:, None], 0, -7); x = rec('0192', .0, 6.); m.add('fx', norm(lp(x, 2600)) * curve(len(x), (0, 0), (.5, .8), (4.5, .7), (6., 0)), .1, -31, -.4, lake=-6)      # 부두 밑에서 찰랑
    for t, q in Q.CAP5: tok(m, t, 880 * [1, 1.06, .95, 1.03, 1.1, .98][int(t * 10) % 6] * (1.42 if q else 1.), -14)
    # 물고기: 톡 튀어 올랐다가 퐁당
    a, b = Q.FISH; m.add('fx', one('0690', 9.02, 9.6, 1.45, out=.12), a, -20, .5, lake=-7, cue='물고기 솟음'); drop(m, a + .01, 1.35, -17, .5, lake=-7)
    j = 22; m.add('fx', pings(S(1.), np.stack([rng.uniform(.05, .8, j), rng.uniform(1800, 5600, j), rng.uniform(80, 180, j), rng.random(j) ** 2, rng.uniform(2, 9, j), rng.uniform(.2, .9, j), np.full(j, .0006)], 1)), a, -28, lake=-6)
    drop(m, b, .62, -10, .75, lake=-6); m.add('fx', one('0690', 13.98, 14.6, 1.0, out=.15), b, -14, .7, lake=-7, cue='퐁당'); m.add('fx', norm(bubbles(.7, lambda u: 300 * np.exp(-u * 6), .0015, .009, .3)), b + .05, -21, .7, lake=-7)
    k = S(.62); u = np.arange(k) / SR; m.add('fx', sweep(noise2(k, 1), 350 + 3600 * (u / .62) ** 2, 1.1) * ((u / .6) ** 2.4 * (u < .6))[:, None], Q.LOGO - .6, -21, hall=-6)
    x = hp(rec('0040', .1, 2.2), 2800); m.add('fx', fade(norm(x), .002, .5), Q.LOGO + .03, -25, 0, hall=-3, cue='로고')
