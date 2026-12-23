"""수족관 위젯의 물고기 헤엄 동작·자리 레이아웃을 만든다(결과는 res/에 저장, 손으로 고치지 않는다).
사용: python3 gen_res.py swim.json   (swim.json은 export_swim.gd가 게임의 fish_swim.gd에서 뽑은 것)
위젯은 앱이 직접 그릴 수 없어, 홈 화면이 대신 돌리는 보기 애니메이션만 쓴다. 한 바퀴가 제자리에서 시작해 제자리로 끝나므로
동작이 멈추거나 다시 시작해도 물고기는 늘 수조 안에 흩어져 있다."""
import json, math, pathlib, sys
R = pathlib.Path(__file__).parent / 'res'; NS = 'xmlns:android="http://schemas.android.com/apk/res/android"'
D = json.load(open(sys.argv[1]))
UNIT = 0.01                # 애니메이션 끝 값은 아주 작게 두고, 보간기가 그 배수를 돌려줘 실제 위치가 된다
for d in ('anim', 'interpolator', 'layout'):
    (R / d).mkdir(parents=True, exist_ok=True)
    for f in (R / d).glob('fish_*.xml'): f.unlink()
def put(d, n, s): (R / d / n).write_text('<?xml version="1.0" encoding="utf-8"?>\n' + s + '\n', encoding='utf-8')
def thin(v, tol):          # 직선으로 이어도 tol보다 어긋나지 않는 점만 남긴다
    keep, todo = {0, len(v) - 1}, [(0, len(v) - 1)]
    while todo:
        a, b = todo.pop(); worst, at = tol, 0
        for i in range(a + 1, b):
            e = abs(v[a] + (v[b] - v[a]) * (i - a) / (b - a) - v[i])
            if e > worst: worst, at = e, i
        if at: keep.add(at); todo += [(a, at), (at, b)]
    return sorted(keep)
def curve(name, v, tol, k):   # v: 출발값과의 차이. pathInterpolator는 0,0에서 시작해 1,1에서 끝나야 한다
    n = len(v) - 1; ks = thin(v, tol)[1:-1]
    pts = [(0, 0)] + [(i / n, v[i] * k) for i in ks] + [(1, 1)]
    put('interpolator', name + '.xml', f'<pathInterpolator {NS} android:pathData="M' + ' L'.join('%.5f,%.1f' % p for p in pts) + '"/>')
info = [D['species'], ' '.join('%.3f %.3f' % tuple(l) for l in D['lanes'])]
for t in D['tracks']:
    tag = '%d_%d' % (t['style'], t['variant']); P = t['points']; face = P[0][2]
    cx = [0.1 + 0.8 * p[0] for p in P]; sx = [p[2] / face for p in P]     # 물고기 중심(수조 폭 비율), 출발 방향 기준 몸 폭
    # 뒤집기가 수조 한가운데 기준이라, 그만큼 되돌려 이동한다
    curve('fish_x_' + tag, [x - 0.5 - s * (cx[0] - 0.5) for x, s in zip(cx, sx)], 0.0012, 100 / UNIT)
    curve('fish_flip_' + tag, [1 - s for s in sx], 0.01, 10000)
    curve('fish_y_' + tag, [p[1] - P[0][1] for p in P], 0.003, 100 / UNIT)
    rep = f'android:duration="{int(t["period"] * 1000)}" android:repeatCount="infinite" android:repeatMode="restart"'
    put('anim', f'fish_swim_{tag}.xml', f'''<set {NS} android:shareInterpolator="false">
    <scale android:fromXScale="1" android:toXScale="0.9999" android:fromYScale="1" android:toYScale="1" android:pivotX="50%" android:pivotY="50%" android:interpolator="@interpolator/fish_flip_{tag}" {rep}/>
    <translate android:fromXDelta="0%p" android:toXDelta="{UNIT}%p" android:interpolator="@interpolator/fish_x_{tag}" {rep}/>
    <translate android:fromYDelta="0%p" android:toYDelta="{UNIT}%p" android:interpolator="@interpolator/fish_y_{tag}" {rep}/>
</set>''')
    put('anim', f'fish_run_{tag}.xml', f'<layoutAnimation {NS} android:delay="0" android:animation="@anim/fish_swim_{tag}"/>')
    wag = min((90, 130, 200, 320), key=lambda ms: abs(ms - 2 * math.pi / D['wag'][t['style']] / 6 * 1000))
    put('layout', f'fish_slot_{tag}.xml', f'''<FrameLayout {NS} android:layout_width="match_parent" android:layout_height="match_parent" android:layoutAnimation="@anim/fish_run_{tag}">
    <FrameLayout android:id="@+id/fish_place" android:layout_width="match_parent" android:layout_height="match_parent">
        <ViewFlipper android:layout_width="wrap_content" android:layout_height="wrap_content" android:autoStart="true" android:flipInterval="{wag}">
''' + ''.join(f'            <ImageView android:id="@+id/fish_f{n}" android:layout_width="wrap_content" android:layout_height="wrap_content" android:scaleType="matrix"/>\n' for n in range(6)) + '''        </ViewFlipper>
    </FrameLayout>
</FrameLayout>''')
    info.append('%.4f %d %.4f' % (cx[0], face < 0, P[0][1]))
(R / 'raw' / 'swim.txt').write_text('\n'.join(info) + '\n')      # FishWidget이 읽는 종별 성격·깊이·출발 자리
put('layout', 'fish_widget.xml', f'''<FrameLayout {NS} android:id="@+id/fish_root" android:layout_width="match_parent" android:layout_height="match_parent">
    <ImageView android:id="@+id/fish_tank" android:layout_width="match_parent" android:layout_height="match_parent" android:scaleType="fitXY"/>
    <FrameLayout android:id="@+id/fish_glass" android:layout_width="match_parent" android:layout_height="match_parent">
        <FrameLayout android:id="@+id/fish_water" android:layout_width="match_parent" android:layout_height="match_parent"/>
    </FrameLayout>
    <ImageView android:id="@+id/fish_sign" android:layout_width="wrap_content" android:layout_height="wrap_content" android:layout_gravity="bottom|center_horizontal" android:scaleType="matrix"/>
</FrameLayout>''')
