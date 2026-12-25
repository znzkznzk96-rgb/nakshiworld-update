# 폭풍 타이틀의 소리. python3 sound.py [music sea arrive thunder giant deep]  → game/sfx/title/*.ogg   (도구와 필요한 것은 ../intro-cutscene-v2/sound/kit.py)
#   music   이음 장면 4.6초 + 73.6초 되돌이. 번개(4.6초마다)의 큰 번쩍임이 두 마디에 한 번씩 첫 박에 떨어진다. 파일 시각 = 타이틀 시각 + 4.6
#   sea     비·파도·바람·배 삐걱임 24초 되돌이      arrive  이음 장면의 밤 물가 → 바람과 첫 빗방울
#   thunder 가까운 천둥 셋, 먼 천둥 둘            giant   거대한 물고기의 낮은 울음 둘
#   deep    캄캄할 때: 먼 데서 들려오는 긴 신음(deep1), 번개 직전까지 조여 오는 현과 거꾸로 부푸는 울림(deep2)
import sys, pathlib, subprocess, time
HERE = pathlib.Path(__file__).resolve().parent; REPO = HERE.parents[2]
sys.path.insert(0, str(HERE.parent / 'intro-cutscene-v2/sound'))
from kit import *
from score import *
import fx as X
from mix import master, lufs, follow
OUT = REPO / 'game/sfx/title'; OUT.mkdir(parents=True, exist_ok=True)
def save(name, x, q=5):
    import soundfile
    soundfile.write(f'{WORK}/t_{name}.wav', x, SR, 'PCM_24'); subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', f'{WORK}/t_{name}.wav', '-c:a', 'libvorbis', '-q:a', str(q), str(OUT / f'{name}.ogg')], check=True)
    print('%-9s %5.1f초 %6.1f LUFS 최대 %5.1f dB %5d KB' % (name, len(x) / SR, lufs(x) if len(x) > SR else -99, db(x).max(), (OUT / f'{name}.ogg').stat().st_size // 1024), flush=True)

# ───────── 음악 ─────────
E8 = 2.3 / 6; LOOP = 73.6; PRE = 4.6
T = lambda k, i=0.: 5.8 + 2.3 * k + i * E8            # k마디 i번째 8분음표(6/8)
Cs3, As3 = 49, 58
Bm, G, A, Em, Fs7, D, Dq, AC, DF = (B1, [B2, Fs3, B3, D4]), (31, [G2, D3, B3, G3]), (33, [A2, E3, A3, Cs4]), (E2, [E3, B3, E4, G3]), (30, [Fs2 + 12, Cs4, E4, As3]), (D2, [D3, A3, D4, Fs3]), (33, [D3, A3, D4, Fs3]), (C2 + 1, [E3, A3, Cs4, A3]), (30, [D3, A3, D4, Fs3])
PROG = [Bm, Bm, G, A, Bm, G, Em, Fs7,  Bm, Dq, G, A, Bm, G, A, D,  D, AC, Bm, G, DF, G, A, A,  Bm, G, D, A, Bm, G, Em, Fs7]
# 가락: (마디, 8분음표 자리, 길이, 음). 컷신의 다섯 음(파#-미-파#-라-시)에서 자란다
MEL_A = [(0, 0, 3, Fs4), (0, 3, 1, E4), (0, 4, 2, Fs4), (1, 0, 2, A4), (1, 2, 4, B4), (2, 0, 3, B4), (2, 3, 1, A4), (2, 4, 2, G4), (3, 0, 3, A4), (3, 3, 3, E4), (4, 0, 3, Fs4), (4, 3, 1, E4), (4, 4, 2, Fs4), (5, 0, 2, A4), (5, 2, 2, B4), (5, 4, 2, D5), (6, 0, 3, E5), (6, 3, 1, D5), (6, 4, 2, B4), (7, 0, 3, Cs5), (7, 3, 3, As4)]
MEL_B = [(8, 0, 3, Fs5), (8, 3, 1, E5), (8, 4, 2, Fs5), (9, 0, 2, A5), (9, 2, 4, B5), (10, 0, 3, B5), (10, 3, 1, A5), (10, 4, 2, G5), (11, 0, 3, E5), (11, 3, 3, A5), (12, 0, 3, Fs5), (12, 3, 1, E5), (12, 4, 2, Fs5), (13, 0, 2, B5), (13, 2, 2, A5), (13, 4, 2, G5), (14, 0, 3, A5), (14, 3, 1, G5), (14, 4, 2, E5), (15, 0, 5.6, Fs5)]
MEL_C = [(16, 0, 4, A5), (16, 4, 2, Fs5), (17, 0, 4, E5), (17, 4, 2, Cs5), (18, 0, 3, D5), (18, 3, 1, Cs5), (18, 4, 2, B4), (19, 0, 4, B4), (19, 4, 2, D5), (20, 0, 4, Fs5), (20, 4, 2, A5), (21, 0, 3, B5), (21, 3, 1, A5), (21, 4, 2, G5), (22, 0, 3, A5), (22, 3, 3, E5), (23, 0, 2, E5), (23, 2, 2, Fs5), (23, 4, 2, G5)]
MEL_D = [(24, 0, 3, Fs5), (24, 3, 1, E5), (24, 4, 2, Fs5), (25, 0, 2, A5), (25, 2, 4, B5), (26, 0, 3, A5), (26, 3, 3, Fs5), (27, 0, 6, E5), (28, 0, 3, Fs5), (28, 3, 1, E5), (28, 4, 2, Fs5), (29, 0, 4, D5), (29, 4, 2, B4), (30, 0, 2, G4), (30, 2, 2, B4), (30, 4, 2, D5), (31, 0, 3, Cs5), (31, 3, 3, As4)]
LV = lambda k: float(np.interp(k, [0, 4, 7.9, 8, 15, 16, 22, 23.9, 24, 28, 30, 32], [-9, -10, -7.5, -10.5, -9.5, -9.5, -8.5, -9, -15, -15.5, -13, -7]))      # 마디마다 전체 세기
def sing(m, sec, notes, up=0, db=0., soft=0., bright=(1700, 9500), g='mel'):
    for j, (k, i, n, p) in enumerate(notes):
        a, b = T(k, i), T(k, i + n); v = LV(k) - soft; top = -1.2 if n >= 3 else -.5
        bow(m, sec, p + up, a, b, [(a, v - 4), (a + min(.18, (b - a) * .4), v - top * 0), (a + (b - a) * .6, v + 1.2 * (n >= 3)), (b, v - 2.5)], SLOW if n >= 3 else FAST, db=db + (5 if n >= 3 else 6), rel=.16, bright=bright, g=g)
def crash(m, t, v, db=0., n=49, d=4.):
    x = play(48, [(0, n, d, v)], d, bank=128); m.add('perc', fade(hp(x, 220), .0005, 1.2), t, db, .15, 1.2, hall=-7)
def swell(m, t0, t1, db=0.):
    """심벌을 문지르듯 부풀리는 소리"""
    n = S(t1 - t0 + .5); x = sweep(noise2(n, .3), curve(n, (0, 1500), (t1 - t0, 6500), (t1 - t0 + .5, 3000)), .55, 1); m.add('perc', rms(x, -26) * (curve(n, (0, 0), (t1 - t0, 1.), (t1 - t0 + .5, 0)) ** 2.2)[:, None], t0, db, 0, 1.2, hall=-8)
def big(m, t, v, db=0.):
    x = play(116, [(0, 36, 2., v)], 2.6, bank=8) + .8 * play(116, [(0, 43, 2., v)], 2.6); x = x + hp(sat(x * 6, 1.5), 150) * .10; m.add('perc', fade(x, .0005, .4), t, db, hall=-4)
def body(m):
    """되돌이 한 바퀴"""
    for k, (lo, ch) in enumerate(PROG):
        a, b = T(k), T(k + 1); v = LV(k); q = k >= 24
        # 바닥: 콘트라베이스 길게, 큰 마디 첫 박에 팀파니
        bow(m, 'cb', lo, a, b, [(a, v - 4), (a + .5, v - 5), (b, v - 7)], SLOW, db=1 if not q else 3, bright=(700, 4200), g='bass', rel=.2)
        # 물결: 첼로가 여섯 음씩 오르내린다. 뒤쪽 여덟 마디는 하프가 맡는다
        r, f, o, t3 = ch; pat = [r, f, o, f, t3 + (12 if t3 < f else 0), f] if k % 2 == 0 else [r, f, o, t3 + (12 if t3 < f else 0), o, f]
        if not q:
            bk, pan = SEC['vc']; x = play(FAST, [(max(0, .02 + rng.normal(0, .004) + i * E8), p, E8 * .82, .62 + (.22 if i in (0, 3) else 0)) for i, p in enumerate(pat)], 2.7, bank=bk); m.add('arp', x, a - .02, v + 14 + 1.5, pan * .8, .7, hall=-7)
            x = play(FAST, [(max(0, .02 + rng.normal(0, .004) + (i + .5) * E8), pat[(i + 1) % 6] + 12, E8 * .4, .42) for i in range(6)], 2.7, bank=SEC['va'][0]); m.add('arp', x, a - .02, v + 14 - 3.5, .3, .7, hall=-7)
        hv = -4 if k < 8 else 1 if k < 24 else 7
        lines(m, 46, [(a + i * E8, p + (0 if i else -12 if p > 47 else 0), .8, .52 + (.1 if i == 0 else 0)) for i, p in enumerate(pat)] + ([(a + (i + .5) * E8, pat[(i + 2) % 6] + 12, .6, .40) for i in range(6)] if k >= 8 else []), v + 6 + hv, .25, hall=-5, g='harp')
        # 받침 화음
        c = sorted({p % 12 for p in ch}); hi = [next(n for n in range(57, 70) if n % 12 == x) for x in c]
        bow(m, 'va', hi[:2], a, b, [(a, v - 6), (a + .7, v - 3), (b, v - 6)], TREM if (k < 8 or 14 <= k < 24) else SLOW, db=-4, bright=(900, 5200), g='pad', rel=.25)
        bow(m, 'v2', hi[1:], a, b, [(a, v - 7), (a + 1.2, v - 3), (b, v - 6)], SLOW, db=-5, bright=(1000, 6000), g='pad', rel=.25)
        if 8 <= k < 24:
            x = play(52, [(0, [p + (0 if p > 55 else 12) for p in hi], 2.25, .6)], 2.9); m.add('pad', shape(x, (0, 0), (.6, .7), (1.8, 1.), (2.6, 0)), a, v - 5 + (3 if k >= 16 else 0), 0, 1.3, hall=-4)
        if not q:
            lines(m, 47, [(a, lo + (12 if lo < 36 else 0), 1., .55 if k % 2 else .8)], v + 5, .3, hall=-6, g='perc')
            if k >= 16: lines(m, 47, [(a + 3 * E8, ch[1] - 12, .5, .5), (a + 5 * E8, lo + (12 if lo < 36 else 0), .4, .45)], v + 3, .3, hall=-6, g='perc')
    sing(m, 'va', MEL_A, 0, 1.5); sing(m, 'vc', MEL_A, -12, .5)
    sing(m, 'vn', MEL_B, 0, 1.); sing(m, 'v2', MEL_B, -12, .5); lines(m, 8, [(T(k, i), p + 12, .4, .5) for k, i, n, p in MEL_B], -9, .15, hall=-4, g='mel')
    sing(m, 'vn', MEL_C, 0, 2.5); sing(m, 'v2', MEL_C, 0, 0.); sing(m, 'va', MEL_C, -12, 1.)
    # 첼로가 받는 가락
    sing(m, 'vc', [(16, 3, 3, Fs3), (17, 0, 6, E3), (18, 0, 3, D3), (18, 3, 3, Fs3), (19, 0, 6, G3), (20, 0, 3, A3), (20, 3, 3, D4), (21, 0, 6, B3), (22, 0, 3, Cs4), (22, 3, 3, B3), (23, 0, 6, A3)], 0, 0., 2., g='pad')
    # 잠잠해진 물 밑: 오르골과 첼레스타
    n = [(T(k, i), p, .9, .62 if i == 0 else .52) for k, i, n_, p in MEL_D]; lines(m, 10, n, 3., -.1, .7, post=lambda x: lp(x, 7500), hall=-3, void=-9, g='mel'); lines(m, 8, n, 0., .15, hall=-3, g='mel')
    sing(m, 'vc', [(24, 0, 6, B2), (25, 0, 3, D3), (25, 3, 3, B2), (26, 0, 6, D3), (27, 0, 6, Cs3), (28, 0, 3, D3), (28, 3, 3, Fs3), (29, 0, 6, G3), (30, 0, 6, G3), (31, 0, 6, Fs3)], 0, 2., -2., g='pad')
    for k, v in ((0, 1.), (8, .85), (16, 1.), (4, .6), (12, .6), (20, .75)): big(m, T(k), v, 1 if v >= .85 else -3)
    for k, v in ((0, .75), (8, .6), (16, .9)): crash(m, T(k), v, -4 if k else -2)
    swell(m, T(7), T(8), 2); swell(m, T(14, 3), T(16), 4)
def pick(m):
    """첫 박으로 밀어 올리는 앞 1.2초"""
    a, b = PRE, 5.8
    for sec, p in (('vn', [Fs5, As5]), ('v2', [Cs5, E5]), ('va', [Fs4, As4])): bow(m, sec, p, a, b, [(a, -24), (b, -5)], TREM, db=-4, rel=.03, g='pad')
    roll(m, Fs2, a, b - .02, .10, .85, 0); swell(m, a, b, 5)
    run = [Fs3, As3, Cs4, E4, Fs4, As4, Cs5, E5, Fs5, As5, Cs6, E6]; lines(m, 46, [(b - .66 + .62 * i / 12, p, .4, .35 + .04 * i) for i, p in enumerate(run)], 1, -.2, hall=-4, g='harp')
def prelude(m):
    """컷신의 라장조 끝 화음을 이어받은 달밤 → 먹구름"""
    n = [(.55, Fs5, 1.1, .55), (1.20, E5, .5, .42), (1.55, Fs5, .7, .48), (2.05, A5, 1.0, .50), (2.75, B5, 1.4, .40)]
    lines(m, 10, n, 4., -.1, .7, post=lambda x: lp(x, 7000), hall=-2, void=-8, g='mel'); lines(m, 8, n, 0, .15, hall=-3, g='mel')
    lines(m, 46, [(.10 + .16 * i, p, 1.2, .34) for i, p in enumerate((D2, A2, D3, Fs3, A3, D4))] + [(2.35 + .16 * i, p, 1., .32) for i, p in enumerate((B1, Fs2, B2, D3, Fs3))], 2, .25, hall=-4, g='harp')
    for sec, p, q in (('va', [Fs4, A4], [Fs4, G4]), ('vc', [D3, A3], [B2, Fs3]), ('cb', D2, B1)):
        bow(m, sec, p, 0., 2.35, [(0, -26), (.9, -17), (2.35, -20)], db=-3, bright=(800, 4200), g='pad'); bow(m, sec, q, 2.3, 4.7, [(2.3, -22), (3.4, -17), (4.7, -11)], TREM if sec != 'cb' else SLOW, db=-3, bright=(800, 5200), g='pad')
    bow(m, 'cb', C2, 3.3, 4.75, [(3.3, -34), (4.7, -10)], TREM, db=0, g='bass'); roll(m, B1 + 12, 3.2, 4.6, .03, .22, -3)
def music():
    rng.bit_generator.state = np.random.default_rng(612).bit_generator.state
    end = PRE + LOOP; m = Mix(end + 8., 0.); body(m); pick(m); p = Mix(end + 8., 0.); prelude(p)
    G_ = dict(mel=-12.5, arp=-7., harp=.5, pad=-9.5, bass=3., perc=0., mus=-3.); st_ = {g: m.bus(g) * amp(G_[g]) for g in G_}; pr = sum(p.bus(g) * amp(G_[g] + 8.) for g in G_)
    # 되돌이 뒤 4.6초를 한 번 더 붙여 울림까지 이어지게 한다: 파일 끝(82.8초) → 9.2초
    fin = S(end + PRE); tot = np.zeros((fin, 2)); z = {}
    for g, x in st_.items(): y = x[:fin].copy(); k = S(end); y[k:] += x[S(PRE):S(PRE) + fin - k]; z[g] = y; tot += y
    tot += pr[:fin]; out, g = master(tot, 3.); print('  세기(묶음):', {k: round(float(lufs(v)), 1) for k, v in z.items() if np.abs(v).max() > 1e-6}, '눌린 곳 %.1f dB' % db(g.min()))
    for a, b, w in ((0, 4.6, '이음'), (5.8, 24.2, '가'), (24.2, 42.6, "가'"), (42.6, 61, '나'), (61, 77.1, '다')): print('  %s %.1f' % (w, lufs(out[S(a):S(b)])), end='')
    print(); np.savez(f'{WORK}/t_music.npz', **{k: v.astype(np.float32) for k, v in z.items()}); j = S(9.2); print('  이음매 차이 %.1f dB' % db(np.abs(out[-1] - out[j - 1]).max())); save('music', out, 5)

# ───────── 비와 바다 ─────────
def ring(x, L, X_):
    """끝을 앞에 겹쳐 이음매를 없앤다"""
    t = np.linspace(0, np.pi / 2, X_)[:, None]; y = x[:L].copy(); y[:X_] = x[:X_] * np.sin(t) + x[L:L + X_] * np.cos(t); return y
def drops(d, rate, f=(2600, 8500), q=(260, 700), lv=1., pan=.95):
    """물 위에 떨어지는 빗방울 하나하나. rate는 초마다 몇 개(함수도 된다)"""
    n = int(d * 4000); p = np.array([rate(i / 4000) for i in range(n)]) if callable(rate) else np.full(n, float(rate)); k = np.nonzero(rng.random(n) < p / 4000)[0]; m = len(k); w = rng.random(m) ** 2.6
    return pings(S(d), np.stack([k / 4000 + rng.random(m) / 4000, np.exp(rng.uniform(np.log(f[0]), np.log(f[1]), m)), rng.uniform(*q, m), lv * (.12 + w), rng.uniform(-.2, .5, m), rng.uniform(-pan, pan, m), np.full(m, .0003)], 1))
def shower(d):
    """쏴아 하는 바탕: 실제 물줄기 녹음 두 가지의 높은 쪽만 겹친다"""
    a = rec('0507', 1., 27.5, 2); b = rec('0871', 8., 66., 2); t = lambda x: np.vstack([x] * (int(np.ceil((d + 1) * SR / len(x))) + 0))[:S(d)]
    return rms(shelf(bp(t(fade(a, .3, .3)), 1500, 9500), 5200, -3), -24) + rms(bp(np.roll(t(fade(b, .3, .3)), S(3.1), 0)[:, ::-1], 900, 6000), -29)
def sea():
    rng.bit_generator.state = np.random.default_rng(88).bit_generator.state; L, X_ = S(24.), S(3.); d = 27.; n = L + X_
    w = rms(shelf(bp(rec('0266', 6., 6. + d, 2), 60, 5200), 180, 2, False), -23) + rms(bp(rec('0698', 40., 40. + d, 2), 90, 3800), -27)
    r = shower(d) + drops(d, 420, lv=.030) + drops(d, 46, (700, 2100), (90, 200), .030, .5)      # 큰 방울은 배의 나무에 떨어진다
    g = rec('0595', 14., 14. + d, 2); v = sweep(rms(g, -24), 260 + 520 * wander(n, .5), 1.1, 1); v = rms(v, -29) * (.45 + .75 * wander(n, .35))[:, None]
    x = ring(w + r + v, L, X_)
    k = rec('0538', 0., 36., 1); e = follow(np.stack([k, k], 1), .01, .2); t0 = int(np.argmax(e[:S(30)])); c = lp(speed(k[max(0, t0 - S(.3)):t0 + S(1.2)], .62), 2600); c = norm(fade(c, .15, .5))
    for t, p, q in ((4.3, -.35, 1.), (12.9, -.2, .8), (19.6, -.4, .65)): j = S(t); y = st(c, p) * amp(-31) * q; m = min(len(y), L - j); x[j:j + m] += y[:m]
    x = np.tanh(x * 1.6) / 1.6; x *= amp(-22 - lufs(x)); print('  이음매 %.1f dB' % db(np.abs(x[0] - x[-1]).max())); save('sea', x, 4)
def arrive():
    """밤 물가 4.6초 + 폭풍에 묻히는 1.8초"""
    rng.bit_generator.state = np.random.default_rng(99).bit_generator.state; d = 6.6; n = S(d); T_ = np.arange(n) / SR; m = Mix(d, 0.)
    e = lambda *p: curve(n, *p)[:, None]
    k = rec('1046', 0., 130., 2); u = (k[:S(129)] ** 2).mean(1).reshape(-1, S(.25)).mean(1); c = [u[i:i + 26].max() / u[i:i + 26].mean() for i in range(len(u) - 27)]; i = int(np.argmin(c)) * S(.25)
    m.add('a', rms(k[i:i + n], -25) * e((0, 0), (.8, 1), (3.2, .9), (5.2, .5), (6.6, 0))); m.add('a', rms(bp(rec('1020', 4., 4. + d, 2), 2500, 9000), -34) * e((0, 0), (.7, 1), (2.2, .8), (3.6, 0), (6.6, 0)), lake=-8)
    w = sweep(rms(rec('0595', 30., 30. + d, 2), -20), curve(n, (0, 220), (2.2, 300), (4.8, 1100), (6.6, 700)), 1.3, 1); m.add('a', rms(w, -22) * e((0, 0), (1.6, .05), (3.4, .55), (4.9, 1.), (5.8, .9), (6.6, 0)))
    m.add('a', drops(d, lambda t: 420 * np.clip((t - 2.9) / 2.2, 0, 1) ** 2, lv=.035) * e((0, 1), (5.4, 1), (6.6, 0))); m.add('a', drops(d, lambda t: 14 * np.clip((t - 2.6) / 1.4, 0, 1), (650, 2100), (80, 190), .09, .6) * e((0, 1), (5.4, 1), (6.6, 0)))
    m.add('a', shower(d) * amp(1) * e((0, 0), (3.4, 0), (5., .8), (5.8, .9), (6.6, 0)))
    x = m.bus('a'); x *= .5 / max(.5, np.abs(x).max()) if np.abs(x).max() > .5 else 1.; x *= amp(-21 - lufs(x)); save('arrive', x, 5)
# ───────── 천둥 ─────────
def bolt(seed, dist, d, top=4200., hf=1.):
    """번개 줄기를 짧은 토막으로 나누고, 토막마다 낸 충격파가 거리만큼 늦게 닿는 것을 모두 더한다"""
    g = np.random.default_rng(seed); n = S(d); o = np.zeros(n); lo = np.zeros(n); P = []
    def walk(p, z1, step, k):
        v = np.array([0., 0., 1.])
        while p[2] < z1 and k > 0:
            u = np.array([g.normal(0, .55), g.normal(0, .55), 1.]); v = .55 * v + .45 * u; q = p + v / np.linalg.norm(v) * step; P.append((p.copy(), q.copy(), k)); p = q
            if g.random() < .012 and k > .4: b = p.copy(); a = g.uniform(0, 6.28); hor = np.array([np.cos(a), np.sin(a), .15]); [P.append((b + hor * step * i, b + hor * step * (i + 1) + g.normal(0, 2, 3), k * .55)) for i in range(int(g.integers(30, 120)))]
        return p
    p = walk(np.array([dist, 0., 0.]), top, 6., 1.); a = g.uniform(0, 6.28)
    for i in range(int(2600 / 8)): q = p + np.array([np.cos(a) * 8, np.sin(a) * 8, g.normal(0, 3)]) + g.normal(0, 2.5, 3); P.append((p.copy(), q, .75)); p = q; a += g.normal(0, .22)
    A = np.array([x[0] for x in P]); B = np.array([x[1] for x in P]); K = np.array([x[2] for x in P]); M = (A + B) / 2; r = np.linalg.norm(M, axis=1); t = r / 340.; t -= t.min(); u = (B - A) / np.linalg.norm(B - A, axis=1)[:, None]; c = np.abs((u * M).sum(1) / r)
    w = K * np.exp(-(c / .42) ** 2) * (dist / r) ** 1.1 * g.uniform(.4, 1.2, len(r)); j = np.round((t + .02) * SR + g.uniform(-40, 40, len(r))).astype(int); ok = j < n - 1200; near = np.clip(1 - (r - dist) / 1500., 0, 1)
    np.add.at(o, j[ok], (w * near)[ok]); np.add.at(lo, j[ok], (w * (1 - near * .6))[ok])
    N = lambda ms: np.r_[np.linspace(1, -1, int(SR * ms / 1000))]
    x = fftconvolve(o, N(2.2))[:n] * hf * 1.3 + fftconvolve(o, N(6.5))[:n] * .8 + lp(fftconvolve(lo, N(13.))[:n], 420, 1) * 1.1 + lp(fftconvolve(lo, N(26.))[:n], 160, 1) * .8; return x
def thunder():
    for i, (sd, dist, d, hf, tone, nm) in enumerate(((5, 190., 5.2, 1., 9000, 'thunder1'), (12, 260., 5.0, .8, 7000, 'thunder2'), (23, 330., 5.4, .7, 6000, 'thunder3'), (31, 2300., 4.2, .1, 900, 'rumble1'), (44, 3000., 4.4, .08, 700, 'rumble2'))):
        rng.bit_generator.state = np.random.default_rng(sd).bit_generator.state; x = bolt(sd, dist, d, hf=hf); y = bolt(sd + 100, dist * 1.08, d, hf=hf); x, y = norm(x), norm(y); z = np.stack([x + .55 * y, y + .55 * x], 1); z = lp(z, tone, 1); n = len(z)
        if i < 3:
            far = np.stack([norm(bolt(sd + q, 1500., d, hf=.12)) for q in (200, 300)], 1); far = lp(far, 1500, 1); e_ = curve(n, (0, .10), (.35, .5), (1.4, .42), (3., .24), (d, .0))[:, None]; z = norm(z) + rms(far, -14) * e_ * 1.5
        if i < 3:      # 찢어지는 첫 순간과 가슴을 치는 몸통
            r = sweep(noise2(S(.32), .4), curve(S(.32), (0, 6500), (.32, 1500)), .5, 1) * (np.exp(-np.arange(S(.32)) / SR * 13) * (np.random.default_rng(sd).random(S(.32)) > .55))[:, None]; z = norm(z); z[:len(r)] += norm(lp(r, 9000)) * .42
            b = X.thud((44, 61, 87, 132, 190), (4.5, 5, 7, 11, 16), 1.6, 2.2); z[:len(b)] += st(b) * .42
        m = Mix(d, 0.); m.add('fx', z, 0, 0, lake=-6 if i < 3 else -3, hall=-10); z = m.bus('fx'); z = sat(norm(hp(z, 32)) * (1.5 if i < 3 else 1.), 1.7); z = fade(z, .001 if i < 3 else .12, 1.6); save(nm, norm(z, -1.5 if i < 3 else -3.), 4)
# ───────── 거대한 물고기 ─────────
def giant():
    """쇠문이 천천히 울리는 녹음을 네다섯 배 늘여 만든 울음 + 가슴 밑의 떨림 + 물방울"""
    k = rec('0616', 0., 82., 1); e = follow(np.stack([k, k], 1), .02, .3)
    for nm, sd, a, r, d, f in (('giant1', 3, None, .17, 4.6, (62, 78, 41)), ('giant2', 8, 41., .13, 5.6, (47, 63, 33))):
        rng.bit_generator.state = np.random.default_rng(sd).bit_generator.state; n = S(d); t0 = int(np.argmax(e)) if a is None else S(a) + int(np.argmax(e[S(a):S(a + 25)])); y = speed(k[max(0, t0 - S(.12)):t0 + S(d * r + .5)], r)[:n]; y = np.r_[y, np.zeros(n - len(y))]; y = norm(lp(hp(y, 45), 620, 2))
        T_ = np.arange(n) / SR; fr = np.interp(T_, [0, d * .38, d], f) * (1 + .012 * np.sin(2 * np.pi * 4.3 * T_) * np.clip(T_ - .6, 0, 1)); ph = 2 * np.pi * np.cumsum(fr) / SR; v = sum(g * np.sin(ph * h_ + h_) for h_, g in ((1, 1.), (2, .8), (3, .55), (4, .42), (5, .26), (6, .20), (8, .10))); v = sweep(v, 170 + 260 * np.sin(np.pi * np.clip(T_ / d, 0, 1)) ** 2, 1.2, 0)
        env_ = curve(n, (0, 0), (.25, .35), (d * .36, 1.), (d * .55, .55), (d * .75, .25), (d, 0)); x = norm((norm(v) * .62 + y * .95) * (1 - .42 * lp(np.abs(noise(n)), 24, 2) / .8 * np.clip(T_ / .5, 0, 1))) * env_; m = Mix(d, 0.); m.add('fx', x, 0, 0, void=-7, lake=-9); b = bubbles(d - .4, lambda t: 60 * np.exp(-((t - 1.) / .8) ** 2), .0012, .009, .6); m.add('fx', norm(b), .2, -21, lake=-10)
        z = m.bus('fx'); z = sat(norm(hp(z, 34)), 1.5); save(nm, norm(fade(z, .05, .8), -3.), 4)

def deep():
    rng.bit_generator.state = np.random.default_rng(21).bit_generator.state; d = 3.4; n = S(d); T_ = np.arange(n) / SR; k = rec('0616', 0., 82., 1)
    fr = np.interp(T_, [0, .55, 1.5, 2.7, d], [148, 185, 196, 139, 131]) * (1 + .010 * np.sin(2 * np.pi * 5.2 * T_) * np.clip(T_ - .4, 0, 1)); ph = 2 * np.pi * np.cumsum(fr) / SR; v = sum(g * np.sin(ph * h_ + h_ * 1.7) for h_, g in ((1, 1.), (2, .62), (3, .40), (4, .18), (5, .12), (7, .05)))
    y = speed(k[S(17.):S(17.) + S(d * .30 + .6)], .30)[:n]; y = norm(bp(np.r_[y, np.zeros(max(0, n - len(y)))], 120, 900)); e = curve(n, (0, 0), (.6, .55), (1.4, 1.), (2.5, .25), (3.0, 0), (d, 0)); m = Mix(d, 0.); m.add('fx', (norm(v) * .8 + y * .55) * e, 0, -9, void=0, lake=-6); save('deep1', norm(fade(sat(norm(m.bus('fx')), 1.3), .05, .5), -4.), 4)
    d = 2.27; n = S(d); h = Mix(d, 0.); h.add('fx', fade(play(0, [(0, [35, 36, 42, 48], 2.2, .9)], d), .002, .2), 0, 0, void=-1); m = Mix(d, 0.); m.add('fx', norm(h.bus('fx')[:n][::-1]) * curve(n, (0, .0), (1.2, .35), (d, 1.))[:, None], 0, -8)
    for sec, p, g in (('v2', [Fs4, 67], -2), ('vn', [B4, 72], -5), ('va', [B3, 60], -3), ('vc', [B2, 48], 0)): bow(m, sec, p, 0., d, [(0, -34), (1.3, -20), (2.0, -10), (d, -5)], TREM, db=g, bright=(700, 6500), g='st', rel=.01)
    x = norm(m.bus('fx')[:n]) * .55 + norm(m.bus('st')[:n]) * .75; save('deep2', norm(fade(hp(x, 60), .1, .012), -4.), 4)

if __name__ == '__main__':
    for w in sys.argv[1:] or ['music', 'sea', 'arrive', 'thunder', 'giant', 'deep']: t0 = time.time(); globals()[w](); print('  %.0f초' % (time.time() - t0))
