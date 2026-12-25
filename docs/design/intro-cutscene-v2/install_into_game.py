# 새 컷신을 게임에 넣는다: cutN·watch.gd → game/art/intro2, player.gd → game/addons/reservoir/intro_cutscene.gd
# 게임 쪽 사본은 직접 고치지 말고 여기를 고친 뒤 다시 돌린다. 새 파일이 생기면 고도로 한 번 읽어 .import도 저장소에 넣는다.
import pathlib, shutil
here = pathlib.Path(__file__).resolve().parent; game = here.parents[2] / 'game'; dst = game / 'art/intro2'
MARK = '# 게임용 사본: docs/design/intro-cutscene-v2/install_into_game.py 가 만든다. 직접 고치지 말고 시안을 고친 뒤 다시 돌린다.\n'
def put(a, b):
    b.parent.mkdir(parents=True, exist_ok=True)
    if a.suffix == '.gd': head, rest = a.read_text().split('\n', 1); b.write_text(head + '\n' + MARK + rest)
    else: shutil.copy(a, b)
want = {dst / f.relative_to(here): f for n in range(1, 6) for f in sorted((here / f'cut{n}').rglob('*')) if f.is_file()}
want[dst / 'watch.gd'] = here / 'watch.gd'
for b, a in want.items(): put(a, b)
put(here / 'player.gd', game / 'addons/reservoir/intro_cutscene.gd')
for f in dst.rglob('*'):      # 이제 안 쓰는 파일은 지운다(.import·.uid는 짝이 있을 때만 남긴다)
    if f.is_file() and f not in want and pathlib.Path(str(f).removesuffix('.import').removesuffix('.uid')) not in want: f.unlink(); print('지움', f.relative_to(game))
print(len(want) + 1, '개 넣음')
