# PVFX Foundry(CC0) 효과를 게임용으로 가져온다. 사용: python3 tools/import_pvfx.py <풀어둔 팩 폴더>
import json, shutil, sys, os
src = sys.argv[1]
OUT = "game/art/fx_pvfx"
PICK = {"snap_a":"movement/grapple-snap","snap_b":"melee/whip-crack","spark":"impacts/hit-spark","crit":"impacts/crit-hit","ring":"impacts/shockwave-ring",
"splash":"water/water-splash","drip":"water/drip-splash","bobber":"crafting/fishing-bobber-splash","dive":"movement/water-dive-splash","ripple":"water/ripple",
"alert":"emotes/alert-exclaim","sweat":"emotes/sweat-drop","lines":"emotes/shock-lines","puff":"crafting/craft-fail-puff","star":"ui/treasure-glint",
"caustic":"ambient/underwater-caustics","motes":"ambient/dust-motes","beam":"ambient/sunbeams","bubble":"water/bubble-burst"}
COOL = {"star", "caustic", "motes", "beam"}  # 금색 → 차가운 청백색(우주 별용)
os.makedirs(OUT, exist_ok=True)
lines = ["# tools/import_pvfx.py가 만든 파일(손대지 않는다). PVFX Foundry v1.3.0, CC0", "const DATA = {"]
for k, p in PICK.items():
    d = f"{src}/effects/{p}/lit/grid"
    m = json.load(open(d + "/manifest.json"))
    if k in COOL:
        from PIL import Image
        im = Image.open(d + "/sprite-sheet.png").convert("RGBA"); px = im.load()
        for y in range(im.height):
            for x in range(im.width):
                r, g, b, a = px[x, y]
                if a:
                    t = min(1.0, (0.3 * r + 0.59 * g + 0.11 * b) / 255.0 * 1.15)
                    px[x, y] = (int(80 + 160 * t), int(130 + 120 * t), int(255 - 10 * (1 - t)), a)
        im.save(f"{OUT}/{k}.png")
    else:
        shutil.copy(d + "/sprite-sheet.png", f"{OUT}/{k}.png")
    fr = [[f["sheet"]["x"], f["sheet"]["y"], f["sheet"]["width"], f["sheet"]["height"], f["duration"]["numerator_ms"]] for f in m["frames"]]
    lines.append(f'\t"{k}": {{"w": {m["source_size"][0]}, "h": {m["source_size"][1]}, "px": {m["pivot"][0]}, "py": {m["pivot"][1]}, "frames": {json.dumps(fr)}}},')
lines.append("}")
open("game/addons/reservoir/fx_pvfx_data.gd", "w").write("\n".join(lines) + "\n")
shutil.copy(src + "/LICENSE.txt", OUT + "/LICENSE.txt")
shutil.copy(src + "/VERSION", OUT + "/VERSION")
print("ok", len(PICK))
