# 소리 만드는 공용 도구: 녹음 읽기, 거르기, 울림(공간), 악기 연주, 컷 하나를 섞는 판.
# 소리는 모두 48kHz 실수. (길이,)는 한 줄, (길이,2)는 좌우. 시각은 컷 시작부터 잰 초.
import ctypes, functools, os, subprocess, numpy as np
from scipy.signal import butter, fftconvolve, sosfilt
SR = 48000
HERE = os.path.dirname(os.path.abspath(__file__))
WORK = os.environ.get('SNDW', '/home/claude/sndw')          # 내려받은 녹음(bsb/번호.mp3)과 dsp.so를 두는 곳(저장소 밖)
SF = '/usr/share/sounds/sf3/MuseScore_General_Full.sf3'      # 악기 소리(MIT). apt install fluidsynth musescore-general-soundfont
so = os.path.join(WORK, 'dsp.so')
if not os.path.exists(so) or os.path.getmtime(so) < os.path.getmtime(HERE + '/dsp.c'):
    subprocess.run(['gcc', '-O3', '-march=native', '-ffast-math', '-shared', '-fPIC', '-o', so, HERE + '/dsp.c', '-lm'], check=True)
C = ctypes.CDLL(so)
D = np.ctypeslib.ndpointer(np.float64, flags='C'); I = ctypes.c_int64; F = ctypes.c_double
C.svf.argtypes = [D, D, I, D, D, ctypes.c_int, F]; C.pings.argtypes = [D, I, D, I, F]; C.limiter.argtypes = [D, I, F, F, F, D, I, np.ctypeslib.ndpointer(np.int64, flags='C')]
rng = np.random.default_rng(1226)
S = lambda t: int(round(t * SR))
amp = lambda d: 10 ** (np.asarray(d, float) / 20)
db = lambda x: 20 * np.log10(np.maximum(np.abs(x), 1e-9))

# ── 녹음 ──
@functools.lru_cache(None)
def rec(n, a=0., b=None, ch=1):
    """BigSoundBank 녹음 n번의 a~b초"""
    c = ['ffmpeg', '-v', 'error', '-ss', str(a)] + (['-t', str(b - a)] if b else []) + ['-i', f'{WORK}/bsb/{n}.mp3', '-ac', str(ch), '-ar', str(SR), '-f', 'f32le', '-']
    x = np.frombuffer(subprocess.run(c, capture_output=True, check=True).stdout, np.float32).astype(np.float64); return x if ch == 1 else x.reshape(-1, ch)

# ── 거르기와 모양 ──
def _f(x, f, kind, o): return sosfilt(butter(o, np.clip(f, 5, SR * .49) if np.isscalar(f) else f, kind, fs=SR, output='sos'), x, axis=0)
def hp(x, f, o=2): return _f(x, f, 'high', o)
def lp(x, f, o=2): return _f(x, f, 'low', o)
def bp(x, a, b, o=2): return lp(hp(x, a, o), b, o)
def eq(x, f, g, q=1.):
    """f 둘레를 g dB 만큼 올리거나 내린다"""
    A = 10 ** (g / 40); w = 2 * np.pi * f / SR; al = np.sin(w) / (2 * q); c = np.cos(w)
    b = np.array([1 + al * A, -2 * c, 1 - al * A]); a = np.array([1 + al / A, -2 * c, 1 - al / A]); return sosfilt([np.r_[b / a[0], a / a[0]]], x, axis=0)
def shelf(x, f, g, high=True):
    A = 10 ** (g / 40); w = 2 * np.pi * f / SR; c = np.cos(w); al = np.sin(w) / 2 * np.sqrt(2.); r = 2 * np.sqrt(A) * al; s = 1 if high else -1
    b = np.array([A * ((A + 1) + s * (A - 1) * c + r), -s * 2 * A * ((A - 1) + s * (A + 1) * c), A * ((A + 1) + s * (A - 1) * c - r)])
    a = np.array([(A + 1) - s * (A - 1) * c + r, s * 2 * ((A - 1) - s * (A + 1) * c), (A + 1) - s * (A - 1) * c - r]); return sosfilt([np.r_[b / a[0], a / a[0]]], x, axis=0)
def curve(n, *pts):
    """(초, 값) 점들을 잇는 선. n은 표본 수"""
    t, v = zip(*pts); return np.interp(np.arange(n) / SR, t, v)
def shape(x, *pts): e = curve(len(x), *pts); return x * (e if x.ndim == 1 else e[:, None])
def fade(x, i=.004, o=.02):
    x = x.copy(); a, b = min(S(i), len(x) // 2), min(S(o), len(x) // 2); w = np.r_[np.sin(np.linspace(0, np.pi / 2, a)) ** 2, np.ones(len(x) - a - b), np.cos(np.linspace(0, np.pi / 2, b)) ** 2]
    return x * (w if x.ndim == 1 else w[:, None])
def sweep(x, fc, q=1., mode=1):
    """거르는 높이가 시간 따라 바뀐다. mode 0 낮은 쪽만, 1 그 둘레만, 2 높은 쪽만"""
    n = len(x); fc = np.broadcast_to(np.asarray(fc, float), n).copy(); q = np.broadcast_to(np.asarray(q, float), n).copy(); f = lambda c: (lambda y: (C.svf(np.ascontiguousarray(c), y, n, fc, q, mode, SR), y)[1])(np.zeros(n))
    return f(x) if x.ndim == 1 else np.stack([f(x[:, 0].copy()), f(x[:, 1].copy())], 1)
def at(x, pos):
    """x를 임의의 자리 pos(표본)에서 부드럽게 읽는다"""
    i = np.floor(pos).astype(int); f = pos - i; g = lambda k: np.where((i + k >= 0) & (i + k < len(x)), x[np.clip(i + k, 0, len(x) - 1)], 0.) if x.ndim == 1 else np.where(((i + k >= 0) & (i + k < len(x)))[:, None], x[np.clip(i + k, 0, len(x) - 1)], 0.)
    if x.ndim == 2: f = f[:, None]
    a, b, c, d = g(-1), g(0), g(1), g(2); return b + .5 * f * (c - a + f * (2 * a - 5 * b + 4 * c - d + f * (3 * (b - c) + d - a)))
def speed(x, r):
    """r배 빠르게(높게). r이 줄이면 때마다 다른 빠르기"""
    if np.isscalar(r):
        if r > 1.02: x = lp(x, SR * .46 / r, 4)
        return at(x, np.arange(int(len(x) / r)) * r)
    p = np.cumsum(r) - r[0]; return at(x, p[p < len(x) - 1])
def norm(x, d=0.): return x * amp(d) / max(np.abs(x).max(), 1e-9)
def rms(x, d=-20.): return x * amp(d) / max(np.sqrt(np.mean(x ** 2)), 1e-9)
def sat(x, k=2.): return np.tanh(x * k) / np.tanh(k)      # 낮은 소리에 배음을 보태 작은 스피커에서도 들리게
def st(x, pan=0., width=1.):
    """좌우 자리. pan -1 왼쪽 ~ 1 오른쪽(줄이면 움직인다)"""
    a = (np.asarray(pan, float) + 1) * np.pi / 4; l, r = np.cos(a) * 2 ** .5, np.sin(a) * 2 ** .5
    if x.ndim == 1: return np.stack([x * l, x * r], 1)
    m, s = x.mean(1), (x[:, 0] - x[:, 1]) / 2 * width; return np.stack([(m + s) * l, (m - s) * r], 1)
def noise(n, color=0.):
    """color 0 흰, 1 분홍, 2 갈색"""
    s = np.fft.rfft(rng.standard_normal(n)); f = np.maximum(np.fft.rfftfreq(n, 1 / SR), 20.); s *= (f / 1000) ** (-color / 2); x = np.fft.irfft(s, n); return x / np.std(x)
def noise2(n, color=0.): return np.stack([noise(n, color), noise(n, color)], 1)
def wander(n, hz, lo=0., hi=1.):
    """천천히 떠도는 값"""
    m = max(4, int(n / SR * hz) + 4); return np.clip(np.interp(np.arange(n) / n * (m - 3) + 1, np.arange(m), rng.random(m)), 0, 1) * (hi - lo) + lo
def pings(n, ev):
    """[시작초, 높이, 잦아듦, 세기, 높이변화, pan, 부풂] 목록 → 좌우 소리"""
    e = np.asarray(ev, float); o = np.zeros((n, 2)); a = (np.clip(e[:, 5], -1, 1) + 1) * np.pi / 4
    q = np.stack([np.round(e[:, 0] * SR), e[:, 1], e[:, 2], e[:, 3], e[:, 4], np.cos(a) * 2 ** .5, np.sin(a) * 2 ** .5, e[:, 6]], 1); C.pings(o, n, np.ascontiguousarray(q), len(q), SR); return o
def bubbles(dur, rate, r0=.0006, r1=.006, pan=.8, rise=.12, t0=0., slope=2.2):
    """물방울 무리. rate는 초마다 몇 개(함수도 된다), r은 방울 반지름(m)"""
    n = int(dur * 4000); p = np.array([rate(i / 4000) for i in range(n)]) if callable(rate) else np.full(n, float(rate)); k = np.nonzero(rng.random(n) < p / 4000)[0]; m = len(k)
    if not m: return np.zeros((S(dur), 2))
    u = rng.random(m); a = 1 - slope; r = (r0 ** a + u * (r1 ** a - r0 ** a)) ** (1 / a); f = 3.26 / r; d = .13 / r + .0072 * r ** -1.5
    return pings(S(dur), np.stack([t0 + k / 4000 + rng.random(m) / 4000, f, d * .75, (r / r1) ** 1.1 * rng.random(m) ** 1.6, rng.random(m) ** 3 * d * rise, rng.uniform(-pan, pan, m), np.full(m, .0006)], 1))

# ── 공간 ──
TRIM = dict(hall=-2., corridor=-1., tile=-2., void=-3., lake=0., near=0.)      # 울림을 통째로 줄이고 키우는 손잡이
def _ir(t60, pre=.0, build=.004, er=(), seed=1, corr=.0, top=16000, low=170):
    """t60: 125·500·2k·8kHz의 잦아드는 시간. 옥타브마다 따로 잦아드는 잡음 + 첫 되울림"""
    g = np.random.default_rng(seed); L = max(t60); n = int((pre + L * 1.05) * SR); t = np.arange(n) / SR; o = np.zeros((n, 2)); w = g.standard_normal((n, 2)); w[:, 1] = corr * w[:, 0] + (1 - corr ** 2) ** .5 * w[:, 1]
    c = [62, 125, 250, 500, 1000, 2000, 4000, 8000, 16000]; T = np.interp(np.log2(c), np.log2([125, 500, 2000, 8000]), t60); W = np.fft.rfft(w, axis=0); f = np.maximum(np.fft.rfftfreq(n, 1 / SR), 1.)
    for k, (fc, tt) in enumerate(zip(c, T)):
        x = np.log2(f / fc); b = np.where(np.abs(x) < 1, np.cos(np.pi / 2 * np.clip(x, -1, 1)) ** 2, 0.)
        if k == 0: b = np.where(x < 0, 1., b)
        if k == len(c) - 1: b = np.where(x > 0, 1., b)
        o += np.fft.irfft(W * b[:, None], n, axis=0) * np.exp(-6.91 * np.maximum(t - pre, 0) / tt)[:, None]
    o *= (np.clip((t - pre) / build, 0, 1) ** 1.5)[:, None]; o = hp(lp(o, top), low); o /= np.sqrt((o ** 2).sum() / 2)
    for d, a, p in er: k = S(d); s = lp(np.r_[1., np.zeros(255)], 9000 / (1 + d * 30), 1); th = (p + 1) * np.pi / 4; o[k:k + 256, 0] += a * np.cos(th) * s; o[k:k + 256, 1] += a * np.sin(th) * s
    H = (np.abs(np.fft.rfft(o, 1 << 19, axis=0)) ** 2).mean(1); q = np.fft.rfftfreq(1 << 19, 1 / SR); b = (q > 250) & (q < 4000); return o / np.sqrt((H[b] / q[b]).sum() / (1 / q[b]).sum())      # 귀가 밝은 250~4000Hz에서 들어간 만큼 나오게 맞춘다
def _box(L, W, H, src, ear, refl, order=3, c=343.):
    """네모난 방의 벽에 되튄 첫 소리들(시각, 세기, 좌우)"""
    o = []; d0 = np.linalg.norm(np.subtract(src, ear))
    for i in range(-order, order + 1):
        for j in range(-order, order + 1):
            for k in range(-order, order + 1):
                m = abs(i) + abs(j) + abs(k)
                if not 0 < m <= order: continue
                p = [(2 * ((i + 1) // 2) * W + (-1) ** (i % 2) * src[0]), (2 * ((j + 1) // 2) * H + (-1) ** (j % 2) * src[1]), (2 * ((k + 1) // 2) * L + (-1) ** (k % 2) * src[2])]
                v = np.subtract(p, ear); d = np.linalg.norm(v); o.append(((d - d0) / c, refl ** m * d0 / d * .5, float(np.clip(v[0] / d * 1.2, -1, 1))))
    return [x for x in o if x[0] > .0008]
@functools.lru_cache(None)
def space(n):
    if n == 'hall': return _ir((2.9, 2.6, 2.0, 1.1), pre=.022, build=.05, seed=3)                                                              # 음악
    if n == 'corridor': return _ir((1.9, 1.5, 1.1, .55), pre=.012, build=.03, er=_box(30, 2.8, 2.7, (1.5, 2.5, 9), (1.4, 1.6, 2), .72, 4), seed=5)          # 카펫 깔린 긴 복도
    if n == 'tile': return _ir((2.8, 2.9, 2.4, 1.2), pre=.010, build=.02, er=_box(14, 8, 5, (4.6, .2, 8), (3.6, 1.6, 3), .93, 4), seed=7)                  # 빈 타일 방
    if n == 'void': return _ir((5.0, 5.0, 3.8, 1.6), pre=.03, build=.25, seed=9)                                                               # 허공
    if n == 'lake': return _ir((1.6, 1.3, .9, .4), pre=.09, build=.30, er=[(.31, .10, -.7), (.47, .07, .8), (.68, .05, -.2)], seed=11, top=5000)         # 밤 저수지(먼 산에 되울림)
    if n == 'near': return _ir((.35, .30, .24, .16), pre=.002, build=.002, seed=13)                                                             # 코앞

# ── 악기 ──
fl = ctypes.CDLL('libfluidsynth.so.3'); P = ctypes.c_void_p; ci = ctypes.c_int
for nm, res, a in [('new_fluid_settings', P, []), ('new_fluid_synth', P, [P]), ('delete_fluid_synth', None, [P]), ('fluid_settings_setnum', ci, [P, ctypes.c_char_p, F]), ('fluid_settings_setint', ci, [P, ctypes.c_char_p, ci]), ('fluid_synth_sfload', ci, [P, ctypes.c_char_p, ci]),
                   ('fluid_synth_program_select', ci, [P, ci, ci, ci, ci]), ('fluid_synth_noteon', ci, [P, ci, ci, ci]), ('fluid_synth_noteoff', ci, [P, ci, ci]), ('fluid_synth_cc', ci, [P, ci, ci, ci]), ('fluid_synth_pitch_bend', ci, [P, ci, ci]), ('fluid_synth_pitch_wheel_sens', ci, [P, ci, ci]),
                   ('fluid_synth_system_reset', ci, [P]), ('fluid_synth_all_sounds_off', ci, [P, ci]), ('fluid_synth_write_float', ci, [P, ci, P, ci, ci, P, ci, ci])]:
    q = getattr(fl, nm); q.restype = res; q.argtypes = a
_syn = None
def _synth():
    global _syn
    if _syn is None:
        s = fl.new_fluid_settings(); fl.fluid_settings_setnum(s, b'synth.sample-rate', SR); fl.fluid_settings_setnum(s, b'synth.gain', 1.); fl.fluid_settings_setint(s, b'synth.polyphony', 512)
        for k in (b'synth.reverb.active', b'synth.chorus.active'): fl.fluid_settings_setint(s, k, 0)
        y = fl.new_fluid_synth(s); _syn = (y, fl.fluid_synth_sfload(y, SF.encode(), 1)); assert _syn[1] >= 0
    return _syn
def play(prog, notes, dur, bank=0, cc=(), bend=(), tune=0.):
    """notes: (시각, 음(하나나 여럿), 길이, 세기 0~1[, 센트]). cc: (시각, 번호, 값). bend: (시각, 반음). 좌우 소리를 돌려준다"""
    y, sf = _synth(); fl.fluid_synth_all_sounds_off(y, -1); fl.fluid_synth_system_reset(y); ev = []; w = np.ones((9600, 2), np.float32)
    while np.abs(w[-960:]).max() > 1e-7: fl.fluid_synth_write_float(y, 9600, w.ctypes.data, 0, 2, w.ctypes.data, 1, 2)      # 앞에 연주한 소리가 남지 않게 비운다
    fl.fluid_synth_program_select(y, 0, sf, bank, prog); fl.fluid_synth_pitch_wheel_sens(y, 0, 24)
    for x in notes:
        for p in (x[1] if hasattr(x[1], '__len__') else [x[1]]): ev += [(x[0], 1, p, int(np.clip(x[3] * 127, 1, 127))), (x[0] + x[2], 0, p, 0)]
    ev += [(t, 2, k, int(v)) for t, k, v in cc] + [(t, 3, int(np.clip(8192 + v / 24 * 8192, 0, 16383)), 0) for t, v in (bend or [(0, tune)])]
    ev.sort(key=lambda e: (e[0], e[1])); n = S(dur); o = np.zeros((n, 2), np.float32); i = 0
    def run(m):
        nonlocal i
        while i < m:
            k = min(m - i, 4096); fl.fluid_synth_write_float(y, k, o.ctypes.data + i * 8, 0, 2, o.ctypes.data + i * 8, 1, 2); i += k
    for t, k, a, b in ev:
        run(min(n, max(i, S(t))))
        if k == 1: fl.fluid_synth_noteon(y, 0, a, b)
        elif k == 0: fl.fluid_synth_noteoff(y, 0, a)
        elif k == 2: fl.fluid_synth_cc(y, 0, a, b)
        else: fl.fluid_synth_pitch_bend(y, 0, a)
    run(n); return o.astype(np.float64)

# ── 컷 하나를 섞는 판 ──
class Mix:
    def __init__(s, dur, tail): s.dur, s.tail, s.n, s.dry, s.wet, s.log = dur, tail, S(dur + tail), {}, {}, []
    def add(s, g, x, t=0., db=0., pan=0., width=1., dry=0., cue=None, **sp):
        """g=묶음(mus·fx·amb), t에 놓는다. 공간=dB를 주면 그 공간의 울림으로도 보낸다"""
        x = (x if x.ndim == 2 and np.isscalar(pan) and pan == 0 and width == 1 else st(x, pan, width)) * amp(db); k = S(t)
        if k < 0: x = x[-k:]; k = 0
        x = x[:max(0, s.n - k)]; b = s.dry.setdefault(g, np.zeros((s.n, 2)))
        if dry is not None: b[k:k + len(x)] += x * amp(dry)
        for q, d in sp.items(): w = s.wet.setdefault((g, q), np.zeros((s.n, 2))); w[k:k + len(x)] += x * amp(d)
        if cue: s.log.append((t, cue))
    def bus(s, g):
        o = s.dry.get(g, np.zeros((s.n, 2))).copy()
        for (h, q), w in s.wet.items():
            if h == g:
                r = space(q) * amp(TRIM[q])
                for c in (0, 1): o[:, c] += fftconvolve(w[:, c] * .8 + w[:, 1 - c] * .2, r[:, c])[:s.n]
        return o
