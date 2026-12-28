extends RefCounted
# 자라는 낚싯대를 들고 있는 모습(만선 패스). 큰 그림은 automation/shop_art/rods.py, 여기서는 낚시 화면의 대에 한 도트씩 잎과 꽃을 얹는다.
# 색 순서는 angler_scene.gd의 SKINS와 같다: 겉선, 그늘, 밝은 데, 마디, 손잡이
const SKIN := [["4a2a12", "9a6430", "e8bc78", "4ea245", "7a4a28"], ["3c2410", "85522a", "cf9458", "4ea245", "6a4024"], ["3c2410", "875030", "dca870", "f0709e", "a8703e"], ["4a2018", "8a4e38", "e6b088", "eaa827", "b85c70"], ["33180a", "733e20", "c88a48", "eaa827", "5a3020"], ["5a2c06", "c07a14", "ffe272", "2cc08a", "1c5c4c"]]
const INK := {"G": "4ea245", "g": "86cc58", "d": "2a6e30", "P": "f0709e", "p": "ffb4cc", "q": "c8427c", "W": "ffffff", "w": "dcd0e4", "Y": "ffd040", "R": "dc3a30", "r": "a81c26", "H": "ffb0a0", "O": "f4921c", "o": "c8640c", "S": "ffe06a", "s": "f6bc34", "L": "fff8d0", "E": "2cc08a", "e": "128064", "F": "b4ffe0"}
const ART := {
	"leaf": [".Gg", "GGg", "dG."], "fael": ["gG.", "gGG", ".Gd"], "down": ["dG.", "GGg", ".Gg"], "sprout": ["gG.Gg", "GGdGG", "..d..", "..d.."],
	"bud": [".pP", "pPP", "dq."], "dub": ["Pp.", "PPp", ".qd"], "white": [".Ww", "WWw", "dw."],
	"flower": [".PpP.", "pPPPp", "PPYPP", "qPPPq", ".q.q."], "daisy": [".W.", "WYW", ".w."],
	"apple": [".dG.", "HRRr", "RRRr", ".Rr."], "orange": [".d.", "HOo", "OOo", ".o."], "berry": ["HR", "Rr"],
	"star": ["..S..", "SSLSS", ".SLS.", ".SsS.", "S...S"], "gem": [".F.", "FEe", ".e."], "gold": [".Ss", "SSs", "sS."], "dlog": ["sS.", "sSS", ".Ss"]}
## 단계마다 얹는 것: [그림, 대의 어디쯤(0 손잡이~1 끝), 대에서 떨어진 칸(위가 -)]
const GROW := [
	[["sprout", .30, -5], ["leaf", .62, -3], ["fael", .84, -3]],
	[["leaf", .28, -3], ["down", .38, 2], ["leaf", .48, -3], ["down", .58, 2], ["leaf", .68, -3], ["down", .78, 2], ["leaf", .88, -3]],
	[["leaf", .27, -3], ["bud", .37, -3], ["down", .46, 2], ["white", .54, -3], ["bud", .67, -3], ["down", .74, 2], ["white", .82, -3], ["bud", .92, -3]],
	[["down", .30, 2], ["flower", .33, -3], ["daisy", .45, 2], ["flower", .52, -4], ["down", .61, 2], ["daisy", .67, -3], ["flower", .77, -3], ["daisy", .84, 2], ["daisy", .92, -2]],
	[["leaf", .27, -3], ["apple", .35, -3], ["down", .42, 2], ["orange", .48, 3], ["orange", .54, -3], ["leaf", .62, -3], ["apple", .70, -3], ["berry", .76, 2], ["down", .83, 2], ["orange", .88, -3]],
	[["gold", .27, -3], ["star", .37, -4], ["dlog", .44, 2], ["gem", .52, -3], ["gold", .59, 2], ["star", .68, -4], ["gem", .75, 2], ["gold", .83, -3], ["gem", .90, -2]]]

## cells: 손잡이부터 끝까지 대가 지나는 칸
static func grow(m, cells: Array, k: int, tone: Color) -> void:
	var n := cells.size();if n < 12: return
	for one in GROW[k]:
		var i := clampi(int((n - 1) * float(one[1])), 2, n - 3);var way: Vector2 = (cells[mini(n - 1, i + 4)] - cells[maxi(0, i - 4)]).normalized();var art: Array = ART[one[0]]
		var c: Vector2 = cells[i] + Vector2(-way.y, way.x) * float(one[2]);var at: Vector2 = (c - Vector2(str(art[0]).length(), art.size()) * 0.5).round()
		for y in art.size(): for x in str(art[y]).length(): if art[y][x] != ".": m.draw_rect(Rect2(at + Vector2(x, y), Vector2.ONE), Color(INK[art[y][x]]) * tone)
	if k == 5:      # 황금 나무에서 떨어지는 빛 한두 점
		for j in 3: var u := fposmod(float(m.clock) * 0.45 + j * 0.37, 1.0);var c: Vector2 = cells[int((n - 1) * (.35 + .25 * j))];m.draw_rect(Rect2((c + Vector2(sin(u * 6.0 + j) * 3.0, 3.0 + u * 14.0)).round(), Vector2.ONE), Color(1.0, 0.93, 0.62, (1.0 - u) * 0.9))
	elif k == 3:      # 흩날리는 꽃잎
		for j in 2: var u := fposmod(float(m.clock) * 0.28 + j * 0.5, 1.0);var c: Vector2 = cells[int((n - 1) * (.45 + .35 * j))];m.draw_rect(Rect2((c + Vector2(u * 9.0 + sin(u * 9.0) * 2.0, 2.0 + u * 20.0)).round(), Vector2.ONE), Color(1.0, 0.66, 0.78, 1.0 - u * u))
