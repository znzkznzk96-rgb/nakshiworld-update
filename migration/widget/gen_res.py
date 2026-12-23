"""수족관 위젯의 물고기 자리별 헤엄 동작·자리 레이아웃을 만든다(결과는 res/에 저장, 손으로 고치지 않는다).
위젯은 앱이 직접 그릴 수 없어, 홈 화면이 대신 돌리는 보기 애니메이션만 쓴다. 자리마다 출발 위치 p(수조 폭 비율)에서
한쪽 유리 앞까지 갔다가 몸을 돌려 반대쪽 유리 앞까지, 다시 돌아 제자리로 오는 한 바퀴를 끝없이 반복한다.
출발·끝이 같은 자리라 동작이 멈추거나 다시 시작해도 물고기는 늘 수조 안에 흩어져 있다."""
import math, pathlib, random
R = pathlib.Path(__file__).parent / 'res'; NS = 'xmlns:android="http://schemas.android.com/apk/res/android"'
SLOTS = 24
UNIT = 0.01                # 끝 값이 아주 작고, 보간기가 그 배수를 돌려줘 실제 위치가 된다
for d in ('anim', 'interpolator', 'layout'):
    (R / d).mkdir(parents=True, exist_ok=True)
    for f in (R / d).glob('fish_*.xml'): f.unlink()
def path(points):          # (시간 0~1, 값) → pathInterpolator. 반드시 0,0에서 시작해 1,1에서 끝난다
    return 'M' + ' L'.join('%.5f,%.2f' % p for p in points)
def put(d, n, s): (R / d / n).write_text('<?xml version="1.0" encoding="utf-8"?>\n' + s + '\n', encoding='utf-8')
def ease(u): return 0.6 * u + 0.4 * u * u * (3 - 2 * u)      # 유리 앞에서 살짝 느려진다
rnd = random.Random(226)
for i in range(SLOTS):
    p = 0.2 + 0.6 * ((i * 0.754878 + 0.35) % 1); left = i % 2 == 1   # left: 왼쪽을 보고 출발
    ms = int(rnd.uniform(24, 42) * 1000); edge = rnd.uniform(0.08, 0.15); turn = 450 / ms; go = 0.5 - turn
    q = 1 - p if left else p                       # 왼쪽 출발은 좌우를 뒤집은 똑같은 길
    u0 = next(n / 10000 for n in range(10001) if edge + (1 - 2 * edge) * ease(n / 10000) >= q)
    keys = []                                      # (시간, 위치, 몸 방향 1=출발 방향 -1=반대)
    for n in range(13): u = u0 + (1 - u0) * n / 12; keys.append(((u - u0) * go, edge + (1 - 2 * edge) * ease(u), 1))
    t = keys[-1][0] + turn
    for n in range(17): keys.append((t + n / 16 * go, 1 - edge - (1 - 2 * edge) * ease(n / 16), -1))
    t = keys[-1][0] + turn
    for n in range(9): u = u0 * n / 8; keys.append((t + u * go, edge + (1 - 2 * edge) * ease(u), 1))
    k = (-1 if left else 1) * 100 / UNIT
    x = [(0, 0)] + [(a, (b - 0.5 - f * (q - 0.5)) * k) for a, b, f in keys[1:-1]] + [(1, 1)]   # 뒤집기가 수조 한가운데 기준이라 그만큼 되돌린다
    flip = [(0, 0)] + [(a, (1 - f) * 10000) for a, b, f in keys[1:-1]] + [(1, 1)]
    bob = [(0, 0)] + [(n / 48, 100 * (1.6 * math.sin(n / 48 * 2 * math.pi * 3) + 0.8 * math.sin(n / 48 * 2 * math.pi * 5))) for n in range(1, 48)] + [(1, 1)]
    for n, pts in (('x', x), ('flip', flip), ('bob', bob)): put('interpolator', f'fish_{n}_{i:02d}.xml', f'<pathInterpolator {NS} android:pathData="{path(pts)}"/>')
    rep = f'android:duration="{ms}" android:repeatCount="infinite" android:repeatMode="restart"'
    put('anim', f'fish_swim_{i:02d}.xml', f'''<set {NS} android:shareInterpolator="false">
    <scale android:fromXScale="1" android:toXScale="0.9999" android:fromYScale="1" android:toYScale="1" android:pivotX="50%" android:pivotY="50%" android:interpolator="@interpolator/fish_flip_{i:02d}" {rep}/>
    <translate android:fromXDelta="0%p" android:toXDelta="{UNIT}%p" android:interpolator="@interpolator/fish_x_{i:02d}" {rep}/>
    <translate android:fromYDelta="0%p" android:toYDelta="{UNIT}%p" android:interpolator="@interpolator/fish_bob_{i:02d}" {rep}/>
</set>''')
    put('anim', f'fish_run_{i:02d}.xml', f'<layoutAnimation {NS} android:delay="0" android:animation="@anim/fish_swim_{i:02d}"/>')
    put('layout', f'fish_slot_{i:02d}.xml', f'''<FrameLayout {NS} android:layout_width="match_parent" android:layout_height="match_parent" android:layoutAnimation="@anim/fish_run_{i:02d}">
    <FrameLayout android:id="@+id/fish_place" android:layout_width="match_parent" android:layout_height="match_parent">
        <ViewFlipper android:layout_width="wrap_content" android:layout_height="wrap_content" android:autoStart="true" android:flipInterval="170">
''' + ''.join(f'            <ImageView android:id="@+id/fish_f{n}" android:layout_width="wrap_content" android:layout_height="wrap_content" android:scaleType="matrix"/>\n' for n in range(6)) + '''        </ViewFlipper>
    </FrameLayout>
</FrameLayout>''')
    print(i, round(p, 3), 'L' if left else 'R', ms)
put('layout', 'fish_widget.xml', f'''<FrameLayout {NS} android:id="@+id/fish_root" android:layout_width="match_parent" android:layout_height="match_parent">
    <ImageView android:id="@+id/fish_tank" android:layout_width="match_parent" android:layout_height="match_parent" android:scaleType="fitXY"/>
    <FrameLayout android:id="@+id/fish_glass" android:layout_width="match_parent" android:layout_height="match_parent">
        <FrameLayout android:id="@+id/fish_water" android:layout_width="match_parent" android:layout_height="match_parent"/>
    </FrameLayout>
</FrameLayout>''')
