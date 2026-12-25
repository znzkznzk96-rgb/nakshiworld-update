# 마을을 걷는 사람들. 같은 그림체로 그려 둔 주민 여섯(art/people/resident_*)의 옷·머리 색만 바꿔 24벌로 만든다. 선과 모양은 손대지 않는다.
#   python3 folk.py  → game/art/village/folk/folk_<사람>_<벌>.png (걷는 네 장면을 옆으로 이은 128x40)
import colorsys, pathlib, numpy as np
from PIL import Image
REPO = pathlib.Path(__file__).resolve().parents[3]; SRC = REPO.parent / 'proj5/art/people'; DST = REPO / 'game/art/village/folk'; DST.mkdir(parents=True, exist_ok=True)
hx = lambda s: np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)], float) / 255
# 옷감 색: 어두운 데 → 밝은 데
RAMP = {k: [hx(c) for c in v.split()] for k, v in dict(navy='0c2340 17406b 2a639a 5b94c4', green='12301f 24542e 3f7a3f 78a858', red='4a1420 8c2430 c8433c ee8058', teal='0b3a40 14606a 238a90 5cc0b4', plum='2c1840 4e2c6c 7a4a9c b080cc', gold='5a3410 9a6418 d49a2c f4cf62', rust='4e1c10 8e3c18 cc6428 f09a4c', rose='4c1a34 8e3a5c cc6684 f0a4b0', sky='1e4460 3c7698 6cacc8 aedcea', slate='1c222e 343e4e 56647a 8c9cb0', cream='6e5a44 a88e68 d8c298 f6eccc', brown='2c1810 502e1c 7c4c2c b07c4c', tan='5c4028 94703f c49a60 e6c88c', moss='26301a 46542a 6c7c3e a0ac64', coal='14141c 26262e 403e46 66626a', white='7c7c8c b0b0bc dcdce2 fafaff', ginger='5a220c 9c4414 d06c24 f4a050', blond='6a4614 aa7c28 dcb048 f8e08c', black='101018 20202c 36364a 5a5a74', silver='565664 84848e b4b0b4 e2dedc', auburn='38100e 6a2018 9c3a24 cc6844', violet='20103c 43207a 6c3aa8 a070d4').items()}
# 사람마다: 바꿀 곳 = (색상각 범위, 채도 아래끝, 세로 범위, 밝기 범위), 벌마다 넣을 색
H = lambda a, b, s=.25, y=(0, 40), v=(.13, 1.): (a, b, s, y, v)
FOLK = {
    0: (dict(top=H(195, 235), pants=H(18, 48, .15, (22, 34), (.45, 1.))), [dict(), dict(top='red', pants='cream'), dict(top='teal', pants='slate'), dict(top='white', pants='navy')]),
    1: (dict(hair=H(0, 32, .3, (0, 16), (.13, .72)), top=H(70, 160), pants=H(0, 32, .3, (22, 34), (.13, .75))), [dict(), dict(hair='blond', top='sky', pants='slate'), dict(hair='black', top='red', pants='coal'), dict(hair='ginger', top='plum', pants='navy')]),
    2: (dict(top=H(5, 26, .76, (8, 24), (.55, 1.))), [dict(), dict(top='sky'), dict(top='moss'), dict(top='cream')]),
    3: (dict(hair=H(250, 300), coat=H(165, 200)), [dict(), dict(hair='auburn', coat='rose'), dict(hair='black', coat='gold'), dict(hair='blond', coat='navy')]),
    4: (dict(top=H(60, 165, .2, (8, 22)), pants=H(60, 190, .1, (22, 34), (.1, .5))), [dict(top='red', pants='tan'), dict(top='rust', pants='brown'), dict(top='navy', pants='slate'), dict(top='plum', pants='coal')]),
    5: (dict(hair=H(0, 34, .3, (0, 13), (.13, .62)), top=H(250, 320, .15), pants=H(18, 48, .38, (21, 34), (.4, 1.))), [dict(), dict(hair='ginger', top='teal', pants='brown'), dict(hair='black', top='gold', pants='slate'), dict(hair='blond', top='red', pants='navy')]),
}
def pick(im, sel):
    a = np.array(im).astype(float) / 255; h = np.zeros(a.shape[:2]); s = h.copy(); v = h.copy()
    for y in range(a.shape[0]):
        for x in range(a.shape[1]): h[y, x], s[y, x], v[y, x] = colorsys.rgb_to_hsv(*a[y, x, :3])
    Y = np.arange(a.shape[0])[:, None]; lo, hi, sat, ys, vs = sel; m = (a[..., 3] > .5) & (h * 360 >= lo) & (h * 360 <= hi) & (s >= sat) & (Y >= ys[0]) & (Y < ys[1]) & (v >= vs[0]) & (v <= vs[1])
    m &= ~((v > .84) & (s > .42) & (s < .8) & (h * 360 > 12) & (h * 360 < 33))      # 살은 그대로
    return m, v
def main():
    for p, (parts, looks) in FOLK.items():
        fr = [Image.open(SRC / f'resident_{p}_{i}.png').convert('RGBA') for i in range(4)]; strip = Image.new('RGBA', (128, 40)); [strip.paste(f, (32 * i, 0)) for i, f in enumerate(fr)]
        for k, look in enumerate(looks):
            a = np.array(strip).astype(float) / 255; out = a.copy()
            for part, name in look.items():
                m, v = pick(strip, parts[part]); q = np.sort(v[m]); r = np.stack(RAMP[name]); t = np.searchsorted(q, v[m]) / max(1, len(q) - 1) * 3; i = np.clip(np.round(t).astype(int), 0, 3); out[m, :3] = r[i]
            Image.fromarray((out * 255 + .5).astype(np.uint8)).save(DST / f'folk_{p}_{k}.png')
if __name__ == '__main__': main()
