# 컷마다 음악·효과음·둘레 소리를 섞어 ../cutN/snd/mix.ogg 로 만든다.  python3 mix.py [컷 번호…]  (전부 약 1분)
import subprocess, sys, time
import cues as Q, fx, score
from kit import *
TAIL = (1.6, 1.8, 3.4, 1.4, 0.)                      # 다음 컷까지 남는 울림
GAIN = dict(mus=3., fx=-1.5, amb=0.); MUS = (-1.5, 0., -1., 1.5, -7.5)      # 컷마다 음악을 더 키우고 줄이는 만큼
CEIL = .84                                           # 가장 큰 자리(-1.5dB)
def follow(x, a, r):
    """소리 크기를 따라가는 선(dB)"""
    k = 240; e = np.sqrt((x[:len(x) // k * k] ** 2).mean(1).reshape(-1, k).mean(1)) + 1e-6; o = np.empty_like(e); v = 1e-6; ca, cr = np.exp(-k / SR / a), np.exp(-k / SR / r)
    for i, q in enumerate(e): v = q + (v - q) * (ca if q > v else cr); o[i] = v
    return np.interp(np.arange(len(x)), np.arange(len(o)) * k, 20 * np.log10(o))
def build(i):
    rng.bit_generator.state = np.random.default_rng(1226 + i).bit_generator.state; m = Mix(Q.d[i], TAIL[i])
    [fx.cut1, fx.cut2, fx.cut3, fx.cut4, fx.cut5][i](m, Q)
    if i == 0: score.cut1(m)
    if i == 1: score.cut2(m, [(t, w) for t, w, _ in Q.HITS if w > .8], Q.ZAP)
    if i == 2: score.cut3(m, Q.FALL, Q.FLOOR, Q.VORTEX, Q.LAKE, Q.SPLASH)
    if i == 3: score.cut4(m, Q.LID)
    if i == 4: score.cut5(m, Q.LOGO)
    T = np.arange(m.n) / SR; b = {g: np.zeros((m.n, 2)) for g in ('mus', 'fx', 'amb')}; gate = lambda t, d, w=.08: amp(np.interp(T, [t, t + w], [0, d]))[:, None]      # t부터 d dB만큼 확 줄인다
    for g in m.dry:
        x = m.bus(g)
        if i == 1 and g in ('wat', 'mus'): x = x * gate(Q.ZAP, dict(wat=-26, mus=-14)[g]) * amp(np.interp(T, [Q.ZAP - .11, Q.ZAP - .06, Q.ZAP - .005, Q.ZAP], [0, -10, -10, 0]))[:, None]      # 불꽃 직전에 숨을 죽였다가, 불이 나가면 물도 음악도 뚝
        if i == 2 and g in ('vor', 'vfx'): x = x * gate(Q.LAKE, -16, .25)                         # 소용돌이를 빠져나오면 확 고요해진다
        k = dict(wat='fx', vfx='fx', vor='mus').get(g, g); b[k] += x * amp(GAIN[k] + (MUS[i] if k == 'mus' else 0))
    # 효과음이 클 때는 음악과 둘레 소리가 살짝 물러난다
    e = follow(b['fx'], .012, .28); b['mus'] *= amp(-np.clip((e + 24) * .45, 0, 6))[:, None]; b['amb'] *= amp(-np.clip((e + 28) * .6, 0, 10))[:, None]
    if i == 2: v = np.interp(T, [0, Q.FALL - .075, Q.FALL - .055, Q.FALL - .006, Q.FALL - .004], [1, 1, .06, .06, 1])[:, None]; b = {g: x * v for g, x in b.items()}      # 꺼지기 직전 숨이 멎는다
    if i == 4: v = np.interp(T, [0, 6.3, 7.0, 7.2], [1, 1, .12, 0])[:, None]; b = {g: x * v for g, x in b.items()}
    elif TAIL[i]: v = np.interp(T, [0, m.dur + TAIL[i] * .35, m.dur + TAIL[i]], [1, 1, 0])[:, None]; b = {g: x * v for g, x in b.items()}
    return m, b
def master(x, g):
    x = shelf(hp(x, 38), 85, -3, False) * amp(g); e = follow(x, .02, .22); x = x * amp(-np.clip(e + 13, 0, 30) * .33)[:, None]      # 큰 데를 눌러 고르게
    up = resample4(x); g_ = np.zeros(len(up)); y = np.ascontiguousarray(up); C.limiter(y, len(y), CEIL, .11, SR * 4, g_, int(.004 * SR * 4), np.zeros(len(y) + 1, np.int64)); return (up * g_[:, None])[::4], g_
def resample4(x):
    from scipy.signal import resample_poly
    return resample_poly(x, 4, 1, axis=0)
def lufs(x):
    import pyloudnorm; return pyloudnorm.Meter(SR).integrated_loudness(x)
def line(parts):
    """컷들을 게임에서처럼 이어 붙인다"""
    s = np.cumsum([0.] + Q.d); o = np.zeros((S(s[-1] + max(TAIL)), 2))
    for i, x in parts.items(): k = S(s[i]); y = x[:len(o) - k]; o[k:k + len(y)] += y
    return o[:S(s[-1])]
if __name__ == '__main__':
    import os, soundfile
    t0 = time.time(); want = [int(a) - 1 for a in sys.argv[1:]] or range(5); G = (4.5, 2., 1.5, 3.5, 3.)      # 컷마다 마지막 크기
    for i in want:
        m, b = build(i); y, g = master(sum(b.values()), G[i]); p = f'{WORK}/cut{i + 1}'; np.savez(p + '.npz', **{k: v.astype(np.float32) for k, v in b.items()}, out=y.astype(np.float32)); soundfile.write(p + '.wav', y, SR, 'PCM_24')
        o = os.path.join(HERE, f'../cut{i + 1}/snd'); os.makedirs(o, exist_ok=True); subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', p + '.wav', '-c:a', 'libvorbis', '-q:a', '6', o + '/mix.ogg'], check=True)
        open(p + '.txt', 'w').write('\n'.join('%.3f %s' % (t, c) for t, c in sorted(m.log)))
        print('%d컷 %.1f초 | %.1f LUFS | 음악 %.1f 효과 %.1f 둘레 %.1f | 최대 %.1f dB | 가장 많이 누른 곳 %.1f dB | %d KB | %.0f초' % (i + 1, len(y) / SR, lufs(y), *(lufs(b[k]) for k in ('mus', 'fx', 'amb')), db(y).max(), db(g.min()), os.path.getsize(o + '/mix.ogg') // 1024, time.time() - t0))
