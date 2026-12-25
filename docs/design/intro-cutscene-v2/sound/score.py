# 컷신 음악. 나단조의 불안(백룸) → 떨어짐 → 사장조·라장조의 달밤. 마지막은 라장조로 끝나 타이틀 음악으로 이어진다.
# 주제는 다섯 음: 파#-미-파#-라-시. 1컷 오르골(으스스) → 4컷 피아노(따뜻) → 5컷 현악(달) 순으로 자란다.
from kit import *
B1, C2, D2, E2, Fs2, G2, A2, As2, B2, C3, D3, E3, Fs3, G3, A3, B3, C4, Cs4, D4, E4, F4, Fs4, G4, A4, As4, B4, C5, Cs5, D5, E5, F5, Fs5, G5, A5, As5, B5, C6, Cs6, D6, E6, F6, Fs6, G6, A6, B6 = (
    35, 36, 38, 40, 42, 43, 45, 46, 47, 48, 50, 52, 54, 55, 57, 59, 60, 61, 62, 64, 65, 66, 67, 69, 70, 71, 72, 73, 74, 76, 77, 78, 79, 81, 82, 83, 84, 85, 86, 88, 89, 90, 91, 93, 95)
# 자리: 무대에 앉은 순서대로
SEC = dict(vn=(20, -.42), v2=(25, -.16), va=(30, .20), vc=(40, .22), cb=(50, .08)); SLOW, FAST, TREM, PIZZ = 49, 48, 44, 45
h = lambda t, s=.006: t + rng.normal(0, s)

def bow(m, sec, notes, t0, t1, pts, how=SLOW, vel=.7, db=0., bright=(1800, 9000), hall=-5., bend=(), g='mus', rel=.35, **sp):
    """활로 길게: pts=(초, dB) 점으로 세기를 그리고, 셀수록 밝아진다"""
    bk, pan = SEC[sec]; d = t1 - t0 + max(rel, .012); x = play(how, [(0., p, t1 - t0, vel) for p in (notes if hasattr(notes, '__len__') else [notes])], d, bank=bk, bend=[(b[0] - t0, b[1]) for b in bend])
    e = curve(len(x), *[(p[0] - t0, p[1]) for p in pts]); k = np.clip((e + 30) / 30, 0, 1); x = sweep(x, bright[0] * (bright[1] / bright[0]) ** k, .75, 0) * amp(e)[:, None]
    m.add(g, fade(x, .01, max(rel, .012)), t0, db + 14, pan * .8, .7, hall=hall, **sp)      # +14: 활 소리는 뜯는 소리보다 작게 담겨 있다
def lines(m, prog, notes, db=0., pan=0., width=1., bank=0, dur=None, post=None, hall=-6., g='mus', **sp):
    """건반·하프처럼 뜯고 치는 음들"""
    t0 = min(n[0] for n in notes) - .05; d = dur or max(n[0] + n[2] for n in notes) - t0 + 2.2
    x = play(prog, [(max(0., h(n[0]) - t0), n[1], n[2], n[3] * rng.uniform(.95, 1.05)) for n in notes], d, bank=bank); x = post(x) if post else x
    m.add(g, fade(x, .001, .3), t0, db, pan, width, hall=hall, **sp)
def tape(x, dep=.004, hz=.8, det=0.):
    """늘어진 테이프처럼 높이가 출렁이고 먹먹하다"""
    n = len(x); r = 2 ** (det / 1200) * (1 + dep * np.sin(2 * np.pi * hz * np.arange(n) / SR + 1.) + dep * .5 * np.sin(2 * np.pi * hz * 2.7 * np.arange(n) / SR)); y = speed(x, r); return np.vstack([y, np.zeros((n - len(y), 2))]) if len(y) < n else y[:n]
def drum(m, t, v, db=0., low=True, hall=-7., **sp):
    """큰북 + 북. 작은 스피커에서도 들리도록 가죽 치는 소리를 살린다"""
    x = play(116, [(0, 36, 2., v)], 2.6, bank=8) * 1.0 + play(116, [(0, 43, 2., v)], 2.6) * .8; x = x + hp(sat(x * 6, 1.5), 150) * .10
    m.add('mus', fade(x if low else hp(x, 90), .0005, .4), t, db, hall=hall, **sp)
def roll(m, p, t0, t1, a, b, db=0.):
    """팀파니 굴리기"""
    k = np.arange(t0, t1, .058); lines(m, 47, [(t + rng.normal(0, .004), p, .12, a + (b - a) * ((t - t0) / (t1 - t0)) ** 1.6) for t in k], db, .3, .6, hall=-6)

# ───────── 1컷: 형광등 복도 ─────────
def cut1(m):
    bow(m, 'cb', B1, .3, 6.3, [(.3, -40), (2.2, -14), (4., -13), (6.3, -20)], db=-3, void=-10)
    bow(m, 'vc', [B2, Fs3], 1.6, 6.2, [(1.6, -40), (3.2, -20), (4.2, -22), (6.2, -34)], db=-6, void=-8)
    # 복도 끝에 누가 서 있는 동안: 살갗이 곤두서는 높은 떨림, 불이 깜빡이면 뚝
    bow(m, 'vn', [B5, C6], 2.68, 3.36, [(2.68, -34), (3.05, -17), (3.36, -6)], TREM, db=-5, rel=.02, void=-3)
    bow(m, 'va', [F4 + 12, Fs4 + 12], 2.72, 3.36, [(2.72, -36), (3.36, -8)], TREM, db=-7, rel=.02, void=-3)
    # 수첩: "구역 이상 없음"에 맞춘 오르골 주제
    n = [(4.25, Fs5, .6, .55), (4.71, E5, .4, .42), (4.94, Fs5, .5, .48), (5.40, A5, .6, .56), (5.86, B5, 1.4, .50)]
    lines(m, 10, n, 7., -.1, .6, post=lambda x: lp(tape(x, .0035, .7, -14), 6500), hall=-3, void=-6)
    lines(m, 8, n, -2., .1, .6, post=lambda x: lp(tape(x, .0035, .7, 6), 4200), hall=-3, void=-6)
    for s, p in (('cb', G2), ('vc', [D3, Fs3]), ('va', B3)): bow(m, s, p, 4.15, 6.1, [(4.15, -30), (5.3, -13), (6.1, -26)], db=-10, bright=(900, 4500))
    # 괜찮지 않다
    bow(m, 'cb', C2, 6.2, 7.5, [(6.2, -34), (7.1, -11), (7.5, -26)], TREM, db=-1, void=-8); lines(m, 0, [(6.42, [As4 - 12, B3], 1.5, .30)], -2, .25, bank=8, post=lambda x: lp(tape(x, .006, .9, -20), 2600), void=-4)

# ───────── 2컷: 문, 타일 방, 시계, 물 ─────────
HOLD = 17 / 30
def cut2(m, hits, zap):
    bow(m, 'cb', [B1, C2], .1, 1.14, [(.1, -30), (1.14, -8)], TREM, db=-3, rel=.03); bow(m, 'vc', [B2, F4 - 12], .4, 1.14, [(.4, -34), (1.14, -10)], TREM, db=-5, rel=.03)
    # "!"
    lines(m, 45, [(1.15, [B3, F4, C5, Fs5], .3, .95)], 5, -.1, hall=-4); lines(m, 45, [(1.15, B2, .3, .95)], 4, .4, bank=40, hall=-4); lines(m, 13, [(1.15, [C6, Fs6], .2, .55)], -6, .2, hall=-3)
    bow(m, 'vn', [Fs5, G5], 1.15, 3.2, [(1.15, -9), (1.5, -20), (2.6, -22), (3.2, -40)], TREM, db=-4); bow(m, 'va', [C5, Cs5], 1.15, 3.2, [(1.15, -10), (1.5, -21), (3.2, -40)], TREM, db=-5); drum(m, 1.15, .45, -6, hall=-5)
    # 캄캄한 타일 방, "?"
    bow(m, 'cb', B1, 3.45, 5.70, [(3.45, -26), (4.2, -14), (5.7, -18)], db=-2, rel=.05, void=-5)
    q = [(4.00, B4, .2, .50), (4.17, F5, .9, .58)]; lines(m, 46, q, -2, .1, hall=-5, tile=-7); lines(m, 11, q, -6, -.1, post=lambda x: lp(x, 3200), hall=-5, tile=-7); lines(m, 45, [(4.00, B2, .3, .5), (4.17, F4 - 12, .3, .55)], 3, .35, bank=40, tile=-6)
    # 쾅
    drum(m, 5.78, 1., 2, hall=-4, void=-6); lines(m, 0, [(5.78, [23, 24, 30], 3., .95)], -3, 0, tile=-4, void=-6)
    # 시계: 째깍마다 깊은 북
    a = HOLD      # 타일 방에서 화면이 멈춰 기다리는 만큼 뒤로 밀린다
    for t in (7.70 + a, 8.15 + a): drum(m, t, .32, -5, hall=-3, void=-8)
    # 바늘이 미쳐 돈다: 끌어올리는 떨림
    s, e = 8.45 + a, 10.0 + a; up = [(s + (e - s) * k / 24, 14 * (k / 24) ** 1.8) for k in range(25)]
    for sec, p in (('vn', [B4, C5]), ('v2', [F5, Fs5]), ('va', [Fs4, G4])): bow(m, sec, p, s, e, [(s, -32), (s + .8, -17), (e, -4)], TREM, db=-10, rel=.02, bend=up)
    roll(m, Fs2, s + .4, e, .12, .75, -2); drum(m, e, .8, 0, hall=-4, void=-5); lines(m, 0, [(e, [23, 29], 2., .7)], -6, 0, void=-4)
    bow(m, 'cb', [B1, C2], e + .1, 11.6, [(e + .1, -28), (11.6, -12)], TREM, db=-2)
    # 물이 찬다: 여섯 걸음에 1초씩 조여 온다
    g = lambda k: 12.45 + k / 6; pat = {-6: [B1, B1, C2, B1, B1, C2], 0: [B1, B1, C2, B1], 4: [B1, D2, C2, B1], 8: [E2, E2, F4 - 24, E2], 12: [Fs2, Fs2, G2, As2]}
    lo = [(g(k + i), p, .10, .42 + .55 * ((k + i + 6) / 22) ** 1.1 + (.12 if i == 0 else 0)) for k, L in pat.items() for i, p in enumerate(L)]
    for sec, up8, d in (('cb', 0, 0), ('vc', 12, 1)):
        bk, pan = SEC[sec]; x = play(FAST, [(max(0, h(n[0], .004) - 11.4), n[1] + up8, n[2], min(1, n[3])) for n in lo], 4.6, bank=bk); m.add('mus', shape(x, (0, .5), (1., .8), (3.72, 1.25), (3.73, 0.)), 11.4, 1 + d, pan * .8, .7, hall=-8)
    x = play(45, [(max(0, h(n[0], .004) - 11.4), n[1] + 24, .1, min(1, n[3])) for n in lo], 4.6, bank=40); m.add('mus', shape(x, (0, .7), (3.72, 1.2), (3.73, 0.)), 11.4, 3, .3, hall=-8)
    for sec, L in (('vn', [(-6, 0, B4), (0, 4, C5), (4, 8, E5), (8, 12, G5), (12, 16, [As5, E6])]), ('va', [(-6, 0, Fs4), (0, 4, G4), (4, 8, B4), (8, 12, Cs5), (12, 16, E5)])):
        for a0, b0, p in L: q = lambda k: -26 + 24 * ((k + 6) / 22) ** 1.2; bow(m, sec, p, g(a0), g(b0), [(g(a0), q(a0) - 3), (g(b0), q(b0))], TREM, db=-6, rel=.02 if b0 == 16 else .12)
    for t, w in hits: drum(m, t, .55 + .45 * w, -3 + 3 * w, hall=-5)
    roll(m, Fs2, 14.0, zap - .02, .15, .95, -1)

# ───────── 3컷: 바닥이 꺼지고 끝없이 떨어진다 ─────────
def cut3(m, fall, floors, vort, lake, spl):
    bow(m, 'vn', [B5, C6], .05, fall - .07, [(.05, -34), (fall - .07, -10)], db=-6, rel=.0, void=-5)
    drum(m, fall, 1., 4, hall=-4, void=-5); lines(m, 0, [(fall, [23, 24, 35], 3., 1.)], 1, 0, hall=-5, void=-6)
    for sec, p in (('cb', [B1, Fs2]), ('vc', [B2, C3])): bow(m, sec, p, fall, fall + .45, [(fall, 0), (fall + .45, -8)], FAST, vel=1., db=-9)
    dn = [(fall + 1.0 * k / 24, -20 * (k / 24) ** 1.3) for k in range(25)]
    for sec, p in (('vn', [Fs6, G6]), ('v2', [C6, B5]), ('va', [F5, Fs5])): bow(m, sec, p, fall, fall + 1.0, [(fall, -3), (fall + .5, -8), (fall + 1.0, -26)], TREM, db=-3, rel=.03, bend=dn)
    # 끝없이 내려가는 음계: 옥타브로 겹친 목소리가 위에서 들어오고 아래로 사라져 계속 떨어지는 것처럼 들린다
    sc = [11, 9, 7, 6, 4, 2, 1]; st_ = .0833; t = fall + .25; k = 0; L = {'vn': [], 'vc': []}
    while t < vort - .03:
        base = sc[k % 7] - 12 * (k // 7); z = (t - fall) / (vort - fall)
        for o in range(12):
            p = base + 12 * o + 12
            w = np.exp(-((p - 71) / 13) ** 2)
            if w < .08 or not 38 <= p <= 100: continue
            L['vn' if p >= 60 else 'vc'].append((t - fall, p, .075, np.clip(w * (.40 + .55 * z) * (1.15 if k % 4 == 0 else .95), .02, 1)))
        t += st_; k += 1
    for sec, n in L.items(): bk, pan = SEC[sec]; x = play(FAST, n, vort - fall + .6, bank=bk); m.add('mus', shape(x, (0, .3), (.6, .55), (2.6, 1.15), (2.75, .0)), fall, 5, pan * .6, .9, hall=-9)
    x = play(46, [(a, p, .4, v) for a, p, _, v in L['vn'] if p >= 66], vort - fall + 1.2); m.add('mus', shape(x, (0, .5), (2.6, 1.), (3.2, 0)), fall, -2, .2, hall=-6)
    # 한 층 뚫을 때마다 합창이 한 계단씩 가라앉는다
    ch = [[B3, D4, Fs4], [A3, Cs4, E4], [G3, B3, D4], [Fs3, A3, Cs4], [E3, G3, B3], [D3, Fs3, A3]]; T = [fall] + list(floors) + [vort]
    for i, c in enumerate(ch):
        d = T[i + 1] - T[i]; x = lp(play(52, [(0, c + [q + 12 for q in c], d, .85)], d + 1.), 4200, 1); g = -11 + 1.2 * i; m.add('mus', shape(x, (0, .7), (.06, 1.), (d, .75), (d + .25, 0)), T[i], g, 0, 1.2, hall=-3, void=-7)
    for i, t in enumerate(floors): drum(m, t, .72 + .06 * i, -1 + .8 * i, hall=-5)
    # 소용돌이: 풀리지 않은 채 부풀어 오른다
    d = lake - vort
    for a0, b0, c in ((0, .5, [Fs3, Cs4, Fs4, B4, Cs5]), (.5, 1., [Fs3, Cs4, Fs4, As4, Cs5, Fs5])):
        x = play(52, [(0, c, d * (b0 - a0), .9)], d * (b0 - a0) + 1.); m.add('vor', shape(x, (0, .55 + a0 * .6), (d * (b0 - a0), .9 + a0 * .8), (d * (b0 - a0) + .18, 0)), vort + d * a0, -4, 0, 1.3, hall=-3, void=-5)
    for sec, p in (('vn', [Fs5, Cs6]), ('va', [Cs5, Fs4]), ('vc', [Fs3, Cs4]), ('cb', Fs2)): bow(m, sec, p, vort, lake, [(vort, -16), (lake, -1)], TREM if sec != 'cb' else SLOW, db=-8, rel=.04, g='vor')
    gl = [Fs3, As4 - 12, B3, Cs4, E4, Fs4, As4, B4, Cs5, E5, Fs5, As5, B5, Cs6, E6, Fs6]
    for i in range(3): t = vort + d * i / 3; lines(m, 46, [(t + d / 3 * (j / 16) ** .9, p, .5, .45 + .12 * i + .02 * j) for j, p in enumerate(gl)], -3 + i, -.3 + .3 * i, hall=-3, dur=2.5, g='vor')
    roll(m, Fs2, vort + .5, lake - .02, .15, .9, -1)
    # 달밤 하늘로 툭: 갑자기 넓고 고요하다
    for sec, p in (('vn', [Fs6, D6]), ('v2', [Cs6, B5]), ('va', [Fs4, B4]), ('vc', [G2, D3])): bow(m, sec, p, lake, spl - .35, [(lake, -14), (lake + .5, -11), (spl - .6, -19), (spl - .3, -40)], db=-4, rel=.1, void=-10)
    drum(m, lake, .5, -6, hall=-3)
    ar = [B6, A6, Fs6, D6, B5, A5, Fs5, D5, B4, A4, Fs4, D4]; n = [(lake + .22 + 1.62 * (k / 11) ** .66, p, .5, .62 - .022 * k) for k, p in enumerate(ar)]
    lines(m, 8, n, 6, -.15, hall=-3, void=-7); lines(m, 46, n, 3, .2, hall=-3)
    # 물속: 먹먹한 사장조
    for sec, p in (('vc', [G2, D3]), ('va', [B3, Fs4]), ('cb', G2 - 12)): bow(m, sec, p, spl + .25, spl + 3.6, [(spl + .25, -34), (spl + 1.2, -12), (spl + 2.6, -16), (spl + 3.6, -40)], db=-6, bright=(260, 520))

# ───────── 4컷: 눈을 뜨니 달밤의 물가 ─────────
W3 = .41667
def cut4(m, lid):
    n = S(3.7); fc = curve(n, *lid)
    for sec, p in (('cb', G2 - 12), ('vc', [G2, D3]), ('va', [Fs3, B3]), ('v2', D4)):
        bk, pan = SEC[sec]; x = play(SLOW, [(0, q, 3.2, .6) for q in (p if hasattr(p, '__len__') else [p])], 3.7, bank=bk); m.add('mus', sweep(shape(x, (0, .0), (.9, .30), (2.9, .42), (3.3, .30), (3.7, 0)), fc, .8, 0), 0, 1, pan * .8, .8, hall=-4, void=-8)
    pn = lambda L, db=3., **k: lines(m, 0, L, db, k.pop('pan', 0), .8, bank=8, post=lambda x: shelf(lp(x, 5200), 250, 1.5, False), hall=-5, **k)
    pn([(1.55, Fs5, 1.6, .30), (2.62, A5, 1.2, .34)], 1, void=-3)
    t = 3.2; b = lambda k: t + W3 * k
    pn([(b(0), Fs5, 1.25, .60), (b(3), E5, .42, .48), (b(4), Fs5, .42, .52), (b(5), A5, .5, .58), (b(6), B5, 1.25, .64), (b(9), A5, .42, .54), (b(10), Fs5, .42, .48), (b(11), E5, .6, .46)], 5)
    pn([(b(0), G2, 1.2, .42), (b(1), D3, 1., .32), (b(2), B3, .8, .34), (b(3), Fs3, 1., .32), (b(4), D3, .8, .30), (b(5), B3, .6, .32), (b(6), E2, 1.2, .42), (b(7), B2, 1., .32), (b(8), G3, .8, .34), (b(9), A2, 1.2, .40), (b(10), E3, .8, .32), (b(11), D4, .7, .34)], 4)
    for sec, p, q, r in (('v2', B3, B3, D4), ('va', [D3 + 12, Fs3], [G3, D4], [E4, G3]), ('vc', G2, E3, A2), ('cb', G2 - 12, E2, A2 - 12)):
        for c, a0, b0, e in ((p, 0, 6, (-24, -16, -18)), (q, 6, 9, (-18, -14, -17)), (r, 9, 12.2, (-17, -15, -30))): bow(m, sec, c, b(a0), b(b0), [(b(a0), e[0]), (b((a0 + b0) / 2), e[1]), (b(b0), e[2])], db=-7, bright=(1100, 5200))
    # 고양이 걸음: 뜯는 현과 클라리넷. 셋째 마디 끝에 낚싯대가 툭
    s = 8.2; e = (11.9 - s) / 18; c = lambda k: s + e * k
    lines(m, 45, [(c(k), p, .12, .55) for k, p in ((0, D3), (3, A2), (6, G2), (9, D3), (12, E3), (15, A2), (18, D3))], 3.5, .35, bank=40, hall=-7)
    lines(m, 45, [(c(k), p, .1, .40) for k, p in ((2, [Fs4, A4]), (5, [Fs4, A4]), (8, [G4, B4]), (11, [G4, B4]), (14, [G4, Cs5]), (17, [G4, Cs5]))], 1, -.2, bank=25, hall=-7)
    tune = [(c(k), p, d * e, v) for k, p, d, v in ((0, Fs5, 1.6, .60), (2, E5, .7, .46), (3, Fs5, 1.5, .55), (5, A5, .7, .55), (6, B5, 1.6, .64), (8, A5, .7, .50), (9, Fs5, 1.5, .52), (11, D5, .7, .46), (12, E5, 1.6, .56), (14, Fs5, .7, .48), (15, E5, 1.4, .50), (17, A4, .7, .44), (18, D5, .8, .56))]
    lines(m, 45, tune, 5, -.15, bank=20, hall=-6); lines(m, 8, [(a, p + 12, .3, v * .7) for a, p, _, v in tune], 0, .15, hall=-4); lines(m, 46, [(a, p, .3, v * .7) for a, p, _, v in tune], 1, .05, hall=-6)
    lines(m, 9, [(c(0), Fs6, .3, .3), (c(6), B6, .3, .3), (c(12), E6, .3, .28)], -6, .3, hall=-3)
    # 갸우뚱, 그리고 달로 이어지는 숨
    lines(m, 45, [(12.32, A4, .12, .40), (12.53, D5, .12, .45)], 5, -.1, bank=25, hall=-5)
    for sec, p in (('v2', [E4, G4]), ('va', D4), ('vc', [A2, E3])): bow(m, sec, p, 12.35, 13.45, [(12.35, -34), (13.45, -13)], db=-6, rel=.25, bright=(900, 5000))
    lines(m, 46, [(12.95 + .52 * (j / 12), p, .5, .22 + .02 * j) for j, p in enumerate((A3, D4, E4, G4, A4, D5, E5, G5, A5, D6, E6, G6))], 1, .3, hall=-3)

# ───────── 5컷: 커다란 달, 낚시월드 ─────────
def cut5(m, logo):
    b = lambda k: W3 * k; end = 6.95
    # 노래는 현, 첼레스타가 한 옥타브 위에서 반짝인다
    mel = [(0, 3, Fs5), (3, 4, E5), (4, 5, Fs5), (5, 6, A5), (6, 9, B5), (9, 10, A5), (10, 11, B5), (11, 12, Cs6)]
    lv = lambda k: -17 + 9 * (k / 12) ** 1.5
    for a0, b0, p in mel:
        for sec, q, d in (('vn', p, 1), ('v2', p - 12, -1)): bow(m, sec, q, b(a0), b(b0), [(b(a0), lv(a0) - 3), (b(a0) + .15, lv(a0)), (b(b0), lv(b0) - 1.5)], SLOW if b0 - a0 > 1 else FAST, db=d + (5 if b0 - a0 > 1 else 6), rel=.14, bright=(1700, 10000))
    lines(m, 8, [(b(a0), p + 12, .5, .36 + .015 * a0) for a0, b0, p in mel], 0, .15, hall=-3)
    # 배 젓듯 흔들리는 하프
    lines(m, 46, [(b(k), p, .9, .50 + .015 * k) for k, p in enumerate((G2, D3, B3, Fs4, B3, D3, E2, B2, G3, A2, E3, G3))], -1, .25, hall=-4)
    lines(m, 46, [(b(k) + W3 / 2, p, .5, .34 + .012 * k) for k, p in enumerate((B3, Fs4, D5, B4, Fs4, B3, G3, D4, B4, E4, Cs5, E5))], -1, .35, hall=-4)
    for sec, L in (('va', [(0, 6, [B3, D4]), (6, 9, [G3, D4]), (9, 12, [G3, Cs4])]), ('vc', [(0, 6, [G2, D3]), (6, 9, [E3, B2]), (9, 12, [A2, E3])]), ('cb', [(0, 6, G2 - 12), (6, 9, E2), (9, 12, A2 - 12)])):
        for a0, b0, p in L: bow(m, sec, p, b(a0), b(b0), [(b(a0), lv(a0) - 5), (b(b0), lv(b0) - 3)], db=-6, rel=.2, bright=(1200, 7000))
    x = play(53, [(0, [B3, D4, Fs4], b(6), .5), (b(6), [B3, D4, G4], b(3), .6), (b(9), [Cs4, E4, A4], b(3), .8)], 6.); m.add('mus', shape(x, (0, 0), (1.2, .22), (3.7, .42), (5., .85), (5.12, 0)), 0, -4, 0, 1.3, hall=-3)
    roll(m, A2, 4.1, logo - .01, .08, .55, -3)
    lines(m, 46, [(logo - .62 + .6 * (j / 14), p, .5, .30 + .03 * j) for j, p in enumerate((A3, B3, Cs4, E4, G4, A4, B4, Cs5, E5, G5, A5, B5, Cs6, E6))], 2, -.2, hall=-3)
    # 로고: 라장조로 활짝, 네 음 종소리
    dn = [(logo, -1), (logo + .7, -5), (end - .5, -17), (end, -50)]
    for sec, p in (('vn', [D6, A5]), ('v2', [Fs5, D5]), ('va', [A4, Fs4]), ('vc', [D3, A3]), ('cb', D2)): bow(m, sec, p, logo, end, dn, FAST if sec in ('vn', 'v2', 'vc') else SLOW, vel=.85, db=-1, rel=.05, bright=(1500, 9500))
    x = play(52, [(0, [D4, Fs4, A4, D5], 1.8, .8)], 2.2); m.add('mus', shape(x, (0, .7), (.2, 1.), (1.2, .45), (1.95, 0)), logo, -4, 0, 1.3, hall=-3)
    drum(m, logo, .80, 2, hall=-3); lines(m, 47, [(logo, D3 - 12, 1., .6)], 0, .3, dur=2.)
    bell = [(logo + .02, A5, 1.2, .72), (logo + .14, D6, 1.2, .74), (logo + .26, Fs6, 1.2, .76), (logo + .42, A6, 1.5, .80)]
    lines(m, 9, bell, 4, .1, dur=2.); lines(m, 8, bell, 6, -.1, dur=2.); lines(m, 11, [(logo, [D5, A5, E6], 1.8, .5)], 0, 0, dur=2.)
    lines(m, 46, [(logo + .03 * j, p, 1.8, .7) for j, p in enumerate((D2, A2, D3, Fs3, A3, D4, Fs4, A4, D5, Fs5))], 1, .15, dur=2.)
    lines(m, 0, [(logo, [D2, D3, A3], 1.9, .6), (logo, [Fs4, A4, D5], 1.9, .5)], 2, 0, bank=8, dur=2.)
