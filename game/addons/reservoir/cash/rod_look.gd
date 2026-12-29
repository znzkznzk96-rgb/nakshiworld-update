extends RefCounted
# 자라는 낚싯대를 들고 있는 모습(만선 패스). 큰 그림은 automation/shop_art/rods.py, 여기서는 낚시 화면의 대에 같은 도트로 잎과 꽃을 얹는다.
# 색 순서는 angler_scene.gd의 SKINS와 같다: 겉선, 그늘, 밝은 데, 마디, 손잡이
const SKIN := [["3a2010", "9c6634", "f0cf8e", "4fae3c", "6cb84c"], ["33200f", "7e5028", "cf9a5c", "5cc03c", "8a5a30"], ["3a1c1c", "8a5040", "dba47c", "d8dee8", "e07a9a"], ["331418", "6c3438", "b8705c", "f2c04a", "f090b0"], ["2a1208", "643620", "a8683c", "f2c04a", "c03c30"], ["5a2c06", "c98a1e", "ffe98a", "2fd09a", "1f8a6c"]]
const INK := {"k": "1c1016", "G": "4fae3c", "L": "a8e05a", "D": "256b34", "P": "f5739f", "p": "ffc2d6", "Q": "c23a72", "W": "ffffff", "w": "dfe6f2", "Y": "ffd23e", "R": "ee4a3a", "r": "a81f34", "H": "ffb08c", "O": "ffa32e", "o": "d2641c", "S": "ffe45c", "s": "f2ae2c", "z": "b8701c", "E": "2fd09a", "e": "12806a", "F": "c4ffe6"}
const ART := {
	"leaf": ["..k..", ".kLk.", "kLGk.", "kLGDk", ".kGDk", "..kk."], "side": [".kkk..", "kGLLk.", "kDGGLk", ".kDDk.", "..kk.."], "pair": [".kk...kk.", "kLLk.kLLk", "kGLGkLGGk", ".kGGkGDk.", "..kkGkk.."],
	"bud": ["..k..", ".kpk.", "kpPQk", "kPPQk", "kGQDk", ".kkk."], "tilt": [".kkkk.", "kGPpk.", "kGPPpk", "kDQPk.", ".kkk.."],
	"bloom": [".kk.kk.", "kpPkPPk", "kPPYPQk", ".kYYYk.", "kPPYPQk", "kPQkQQk", ".kk.kk."], "daisy": ["..k..", ".kWk.", "kWYWk", ".kwk.", "..k.."],
	"apple": ["..kLk.", ".kkGk.", "kHRRRk", "kRRRrk", "kRRrrk", ".kkkk."], "orange": ["..kLk.", ".kkGk.", "kYOOOk", "kOOOok", "kOOook", ".kkkk."], "berry": [".kk.", "kRrk", "kRrk", ".kk."],
	"star": ["...k...", "..kSk..", "kkkSkkk", "kSSSssk", ".kSSsk.", "kSskszk", "kk...kk"], "gem": ["..k..", ".kFk.", "kFEek", ".kek.", "..k.."], "gold": ["..k..", ".kSk.", "kSsk.", "kSszk", ".kszk", "..kk."]}
## 단계마다 얹는 것: [그림, 대의 어디쯤(0 손잡이~1 끝), 대에서 떨어진 칸(위가 -)]
const GROW := [
	[["pair", .34, -4], ["leaf", .82, -4]],
	[["leaf", .30, -4], ["side", .41, 4], ["leaf", .52, -4], ["side", .63, 4], ["leaf", .74, -4], ["side", .85, 4], ["leaf", .96, -3]],
	[["leaf", .30, -4], ["bud", .42, -4], ["tilt", .53, 4], ["bud", .66, -4], ["side", .76, 4], ["bud", .90, -4]],
	[["side", .32, 4], ["bloom", .38, -3], ["daisy", .50, 3], ["bloom", .60, -2], ["leaf", .73, -4], ["daisy", .78, 3], ["bloom", .92, -1]],
	[["leaf", .30, -4], ["apple", .38, 4], ["berry", .46, -3], ["orange", .58, -4], ["side", .66, 4], ["apple", .76, 4], ["leaf", .84, -4], ["berry", .95, -1]],
	[["gold", .30, -4], ["gem", .40, 3], ["star", .50, -4], ["gem", .63, -3], ["gold", .74, -4], ["gem", .80, 3], ["star", .96, 0]]]

## cells: 손잡이부터 끝까지 대가 지나는 칸
static func grow(m, cells: Array, k: int, tone: Color) -> void:
	var n := cells.size();if n < 12: return
	for one in GROW[k]:
		var i := clampi(int((n - 1) * float(one[1])), 2, n - 1);var way: Vector2 = (cells[mini(n - 1, i + 4)] - cells[maxi(0, i - 4)]).normalized();var art: Array = ART[one[0]]
		var c: Vector2 = cells[i] + Vector2(-way.y, way.x) * float(one[2]);var at: Vector2 = (c - Vector2(str(art[0]).length(), art.size()) * 0.5).round()
		for y in art.size(): for x in str(art[y]).length(): if art[y][x] != ".": m.draw_rect(Rect2(at + Vector2(x, y), Vector2.ONE), Color(INK[art[y][x]]) * tone)
	if k == 5:      # 황금 나무에서 떨어지는 빛 한두 점
		for j in 3: var u := fposmod(float(m.clock) * 0.45 + j * 0.37, 1.0);var c: Vector2 = cells[int((n - 1) * (.35 + .25 * j))];m.draw_rect(Rect2((c + Vector2(sin(u * 6.0 + j) * 3.0, 3.0 + u * 14.0)).round(), Vector2.ONE), Color(1.0, 0.93, 0.62, (1.0 - u) * 0.9))
	elif k == 3:      # 흩날리는 꽃잎
		for j in 2: var u := fposmod(float(m.clock) * 0.28 + j * 0.5, 1.0);var c: Vector2 = cells[int((n - 1) * (.45 + .35 * j))];m.draw_rect(Rect2((c + Vector2(u * 9.0 + sin(u * 9.0) * 2.0, 2.0 + u * 20.0)).round(), Vector2.ONE), Color(1.0, 0.66, 0.78, 1.0 - u * u))
