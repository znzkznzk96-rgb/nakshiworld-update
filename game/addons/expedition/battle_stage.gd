extends RefCounted
# 탐험 전투 무대(v2.37). 전투 계산은 model·tier_skills가 하고, 여기서는 그 결과를 읽어 움직임·효과·소리로만 옮긴다.
# 저장하지 않는다. 앱을 다시 열면 그때 상태에서 이어 그린다. 효과 그림 칸은 automation/battle_fx/battle.py와 맞물린다.
# 무대 좌표: 가로 0~236, 세로 0이 땅(위가 음수). 탐험 창과 마을 위쪽 띠가 같은 무대를 크기만 달리해 쓴다.
const SHEETS := {      # 이름: [장수, 칸 너비, 칸 높이, 기준점 x, 기준점 y, 초당 장수]
	"slash": [6, 88, 88, 34, 44, 20.0], "thrust": [6, 112, 40, 100, 20, 20.0], "burst": [7, 72, 72, 36, 36, 22.0], "claw": [7, 96, 96, 48, 48, 18.0], "bolt": [6, 64, 208, 32, 196, 15.0],
	"orb": [4, 28, 28, 14, 14, 14.0], "flask": [8, 18, 18, 9, 9, 18.0], "cloud": [11, 112, 76, 56, 58, 15.0], "dome": [8, 80, 88, 40, 44, 10.0], "heal": [11, 64, 84, 32, 76, 14.0],
	"aura": [8, 80, 88, 40, 84, 12.0], "wave": [11, 168, 112, 84, 104, 14.0], "wall": [8, 72, 86, 36, 82, 12.0], "leaf": [8, 88, 88, 44, 44, 12.0], "moon": [8, 64, 88, 24, 44, 12.0],
	"seal": [8, 96, 50, 48, 25, 10.0], "dust": [8, 48, 30, 24, 26, 18.0], "roar": [7, 100, 80, 92, 40, 14.0], "cross": [7, 96, 96, 48, 48, 18.0], "charge": [8, 128, 96, 64, 48, 14.0]}
const DOT := 0.75      # 효과 도트 한 칸(플립6에서 3px)
const INK := [Color("5ab8ff"), Color("ffc83c"), Color("7ed957"), Color("fff2a8"), Color("b48cf0"), Color("ff6a5a")]      # 물 전기 독 빛 어둠 · 적
# 병사마다 싸우는 방식과 효과 색(효과 그림의 줄)
const KIND := ["thrust", "shot", "bash", "bash", "orb", "slash", "flask", "orb", "bash", "flask", "hammer", "bash", "leaf", "dagger", "moon"]
const ROW := [0, 1, 2, 3, 4, 0, 2, 0, 0, 2, 1, 1, 2, 4, 3]
const MELEE := ["thrust", "bash", "slash", "hammer", "dagger"]
const BODY := [0.0, 45.0, 52.0, 59.0, 63.0, 66.0, 69.0]      # 성급(각성 4~6)마다 선 몸의 긴 쪽 길이
const LEAD := {"thrust": 0.30, "bash": 0.30, "slash": 0.32, "hammer": 0.42, "dagger": 0.34, "shot": 0.34, "orb": 0.36, "flask": 0.42, "leaf": 0.36, "moon": 0.38}
const FLY_TIME := {"shot": 0.13, "orb": 0.22, "flask": 0.34, "leaf": 0.24, "moon": 0.22}
# 적의 때리는 방식. 적지 않은 적은 발톱으로 긋는다
const SLAM := ["1", "2", "3", "8", "11", "12", "17", "23", "24", "25", "28", "35", "36", "41", "44", "46", "47", "50", "61", "64", "66", "67", "70", "82", "85", "87", "90", "104", "106", "107", "109", "110", "3R", "7R", "S3R", "S7R", "T3R", "T5R", "T10R", "U3R", "U5R", "U7R", "U10R", "V5R", "V10R", "W5R"]
const SWOOP := ["4", "5", "9", "10", "18", "29", "30", "38", "48", "63", "68", "88", "101", "108", "5R"]
const BLAST := ["10R", "S10R", "V3R", "W3R", "W7R"]      # 기운을 쏘는 두목
const AIR := [Color("8fd6ff"), Color("a8fff0"), Color("d8c79a"), Color("ff9a4a"), Color("e8efe0"), Color("ff8a9a")]      # 장마다 떠다니는 알갱이
static var bounds: Dictionary = {}
static var art := {}
static var white: Texture2D
class Man:
	var uid := -1;var id := 0;var star := 1;var slot := 0;var home := Vector2.ZERO
	var jobs: Array = []      # 할 동작 {at 첫 타격, kind, hits [{dt, n}], row, heavy, skill, done, shot}
	var hurt := -9.0;var push := 0.0;var dead := -1.0;var cast := -9.0;var cheer := -9.0;var hp := 0.0;var max_hp := 1.0
var view_ref: WeakRef      # 화면이 무대를 들고 있으므로, 거꾸로는 느슨하게 잡아 서로 붙들지 않게 한다
var view:
	get: return view_ref.get_ref() if view_ref else null
	set(value): view_ref = weakref(value) if value != null else null
var now := 0.0
var key := ""
var men: Array = []
var foe := {}
var fx: Array = []
var bits: Array = []      # [자리, 속도, 태어난 때, 수명, 색, 크기, 중력]
var nums: Array = []      # [자리, 글, 색, 크기, 태어난 때, 옆걸음]
var tags: Array = []      # 기술 이름표 [병사, 이름, 색, 태어난 때]
var later: Array = []     # [때, 할 일]
var cut := {}
var shake := 0.0
var flash := 0.0
var flash_ink := Color.WHITE
var stop := 0.0
var slow := 0.0
var last_cut := -99.0
var seen := {}
var loud := false
var cam := Vector2(118, -60)
var zoom := 1.0
var aim := Vector2(118, -60)
var close := 1.0
var R := Rect2()
var k := 1.0
var W := 236.0
var H := 190.0
var ox := 0.0
var G := 164.0
var jolt := Vector2.ZERO
var rng := RandomNumberGenerator.new()

static func tex(name: String) -> Texture2D:
	if not art.has(name): art[name] = load("res://art/expedition/battle/%s.png" % name)
	return art[name]
static func blank() -> Texture2D:
	if white == null: var im := Image.create(2, 2, false, Image.FORMAT_RGBA8);im.fill(Color.WHITE);white = ImageTexture.create_from_image(im)
	return white
static func ease_in(u: float) -> float: return u * u
static func ease_out(u: float) -> float: return 1.0 - (1.0 - u) * (1.0 - u)

# ── 상태 읽기
func reset() -> void:
	key = "";men = [];foe = {};fx = [];bits = [];nums = [];tags = [];later = [];cut = {};shake = 0.0;flash = 0.0;stop = 0.0;slow = 0.0;zoom = 1.0;close = 1.0;seen = {}
## 큰 화면을 보는 동안만 때리는 순간을 잠깐 늦춘다. 전투와 무대가 함께 느려지므로 결과는 같다
func tempo(dt: float) -> float:
	if not loud: return 1.0
	if not cut.is_empty(): return 0.10
	if stop > 0.0: stop -= dt;return 0.04
	if slow > 0.0: slow -= dt;return 0.30
	return 1.0
func _enter(d, b: Dictionary) -> void:
	var first: bool = men.size() != b.fighters.size() or not key.begins_with("%d:" % int(b.round)) or int(b.index) == 0
	key = "%d:%d" % [int(b.round), int(b.index)]
	if first:
		men = [];now = 0.0;last_cut = -99.0;fx = [];bits = [];nums = [];tags = []
		for i in b.fighters.size():
			var f: Dictionary = b.fighters[i];var q := Man.new();q.uid = int(f.uid);q.id = int(f.id);q.star = view.fighter_star(f);q.slot = i;q.home = [Vector2(106, 6), Vector2(64, -6), Vector2(26, 5)][i];q.hp = float(f.hp);q.max_hp = maxf(1.0, float(f.max_hp));q.dead = -1.0 if int(f.hp) > 0 else -9.0;men.append(q)
	later = [];cut = {}
	for q in men: q.jobs = []
	var id: String = str(b.enemy.id) if b.enemy.id is String else str(int(b.enemy.id));foe = _measure(id)
	foe.merge({"jobs": [], "hit": -9.0, "power": 0.0, "hp": float(b.enemy.hp), "owed": 0.0, "dead": -1.0, "born": now, "lane": 0, "rage": -9.0, "bits": []})
	var fs: Dictionary = b.get("fx", {})
	seen = {"ticks": int(b.get("ticks", 0)), "hits": _hits(b), "casts": {}, "pops": {}, "fx": fs, "sup": fs.get("support", []).size(), "wind": false, "foe": false, "charge": false, "smash": int(b.get("smash_count", 0)), "phase": str(b.phase)}
	for c in b.get("skill_casts", []): seen.casts[_ck(c)] = true
	for i in b.get("skill_popups", []).size(): seen.pops[_pk(b.skill_popups[i])] = true
static func _hits(b: Dictionary) -> int:
	var n := 0
	for f in b.fighters: n += int(f.get("hits", 0))
	return n
static func _ck(c: Dictionary) -> String: return "%d:%.2f" % [int(c.uid), float(c.time)]
static func _pk(p: Dictionary) -> String: return "%d:%.2f" % [int(p.source), float(p.get("skill_at", 0.0))]
## 적의 몸 크기와 발 자리. 두목은 크게
func _measure(id: String) -> Dictionary:
	if bounds.is_empty(): bounds = JSON.parse_string(FileAccess.get_file_as_string("res://addons/expedition/enemy_bounds.json"))
	var q: Array = bounds.get(id, [16, 16, 112, 112, 128, 112]);var boss := id.ends_with("R");var n := float(q[4]);var w := float(q[2]) - float(q[0]);var h := float(q[3]) - float(q[1])
	var u := minf(minf((118.0 if id.ends_with("10R") else 106.0) / h, 128.0 / w), 1.04 * 128.0 / n) if boss else minf(minf(76.0 / h, 88.0 / w), 0.95)
	var style := "slam" if id in SLAM else ("swoop" if id in SWOOP else ("blast" if id in BLAST else "claw"))
	return {"id": id, "boss": boss, "king": id.ends_with("10R"), "n": n, "u": u, "w": w * u, "h": h * u, "foot": Vector2((float(q[0]) + float(q[2])) * 0.5, float(q[5])), "x": minf(188.0, 232.0 - w * u * 0.5), "style": style, "float": 9.0 if style == "swoop" else 0.0}
func man(uid: int) -> Man:
	for q in men: if q.uid == uid: return q
	return null
func mid(q: Man) -> Vector2: return q.home + Vector2(0, -BODY[q.star] * 0.5)
func heart() -> Vector2: return Vector2(foe.x, -float(foe.float) - float(foe.h) * 0.46)
func _snd(name: String, db := -9.0, pitch := 1.0) -> void:
	if loud and game != null: game.audio_feedback.sound(game, name, db, pitch + rng.randf_range(-0.05, 0.05))
var game

## 매 프레임. seen에 적어 둔 것과 달라진 곳에서 일이 벌어진다
func update(m, d, dt: float, big: bool) -> void:
	game = m;loud = big;var b: Dictionary = d.battle
	if b.is_empty() or str(b.get("status", "")) != "running" or not b.has("enemy"): if key != "": reset()
	if b.is_empty() or not b.has("enemy"): return
	if key != "%d:%d" % [int(b.round), int(b.index)] or men.size() != b.fighters.size() or (not men.is_empty() and men[0].uid != int(b.fighters[0].uid)): _enter(d, b)
	now += dt;var phase := str(b.phase)
	for i in range(later.size() - 1, -1, -1):
		if now >= float(later[i][0]): var job: Callable = later[i][1];later.remove_at(i);job.call()
	if phase == "fight": _watch(d, b)
	elif phase == "death" and float(foe.dead) < 0.0: _collect(d, b);_fall(b)
	elif phase == "approach": _arrive(b, float(b.phase_time))
	if phase != seen.phase:
		seen.phase = phase
		if phase == "fight": for q in men: q.cheer = -9.0
	for i in men.size():
		var f: Dictionary = b.fighters[i];var q: Man = men[i];q.hp = move_toward(q.hp, float(f.hp), maxf(1.0, q.max_hp) * dt * 2.4) if absf(q.hp - float(f.hp)) > 0.5 else float(f.hp)
		if int(f.hp) <= 0 and q.dead < 0.0 and q.dead > -5.0: q.dead = now + (0.0 if float(q.hurt) > now - 0.4 else 0.12);q.jobs = []
	for q in men: _run_jobs(q)
	_foe_jobs(b)
	var goal := float(b.enemy.hp) + float(foe.owed);foe.hp = move_toward(float(foe.hp), goal, maxf(1.0, float(b.enemy.max_hp)) * dt * (1.6 if goal < float(foe.hp) else 9.0));foe.trail = maxf(float(foe.hp), float(foe.get("trail", foe.hp)) - maxf(1.0, float(b.enemy.max_hp)) * dt * 0.16)
	fx = fx.filter(func(e): return e.end > now);nums = nums.filter(func(e): return now - float(e[4]) < 0.95);tags = tags.filter(func(e): return now - float(e[3]) < 1.15);bits = bits.filter(func(e): return now - float(e[2]) < float(e[3]))
func ambient(dt: float) -> void:      # 화면 흔들림·카메라는 전투가 느려져도 제 속도로
	shake = maxf(0.0, shake - dt * (3.2 + shake * 5.0));flash = maxf(0.0, flash - dt * 5.0);jolt = Vector2(rng.randf_range(-1, 1), rng.randf_range(-0.7, 0.7)) * shake
	if not cut.is_empty(): cut.t += dt;if cut.t > 0.78: cut = {}
	var u := 1.0 - exp(-dt * 9.0);zoom = lerpf(zoom, close, u);cam = cam.lerp(aim, u);close = lerpf(close, 1.0, 1.0 - exp(-dt * 2.2))
	if absf(close - 1.0) < 0.01: aim = Vector2(118, -60)
func look(at: Vector2, how: float) -> void:
	if loud: aim = at;close = how
func punch(power: float, freeze := 0.0) -> void: shake = maxf(shake, power);stop = maxf(stop, freeze)

func _watch(d, b: Dictionary) -> void:
	var tier: bool = d.TIER_SKILLS.enabled(d);var left: float = d.TICK - float(b.get("normal_time", 0.0) if tier else b.get("clock", 0.0))
	if left < 0.27 and not seen.wind:      # 다음 일반 공격을 미리 준비한다
		seen.wind = true
		var order := 0
		for q in men:
			if q.dead != -1.0: continue
			if not _busy(q, now + left): _plan(q, now + left + 0.03 + order * 0.15, KIND[q.id], [{"dt": 0.0, "n": -1}], ROW[q.id], false, false)
			order += 1
	_collect(d, b)
	var wait := 9.0
	if tier: wait = float(b.get("enemy_ready", 9.0)) + float(b.get("enemy_delay", 0.0)) - float(b.get("skill_time", 0.0))
	else: wait = left
	var lead := 0.95 if bool(b.get("charge", false)) else (0.62 if foe.boss else 0.48)
	if wait < lead and not seen.foe and float(b.get("stun_left", 0.0)) <= 0.0: seen.foe = true;foe.jobs.append({"at": now + wait, "all": bool(b.get("charge", false)), "done": false, "aim": _front(b)})
	if bool(b.get("charge", false)) != seen.charge:
		seen.charge = bool(b.get("charge", false))
		if seen.charge: foe.rage = now;_snd("ex_charge", -7.0);tags.append([null, "강공 준비!", INK[5], now]);look(heart(), 1.06)
	if _hits(b) != seen.hits or int(b.get("smash_count", 0)) != seen.smash: seen.hits = _hits(b);seen.smash = int(b.get("smash_count", 0));_strike(b)
## 새로 생긴 피해·회복·기술을 모은다
func _collect(d, b: Dictionary) -> void:
	var fs: Dictionary = b.get("fx", {})
	if not is_same(fs, seen.fx): seen.fx = fs;seen.sup = 0
	var casts: Array = [];var pops := {}
	for c in b.get("skill_casts", []): if not seen.casts.has(_ck(c)): seen.casts[_ck(c)] = true;casts.append(c)
	for p in b.get("skill_popups", []):
		var id := _pk(p);if seen.pops.has(id): continue
		if not pops.has(id): pops[id] = []
		pops[id].append(int(p.amount))
	for id in pops: seen.pops[id] = true
	var sup: Array = fs.get("support", []).slice(int(seen.sup));seen.sup = fs.get("support", []).size()
	for c in casts:
		var q := man(int(c.uid));if q == null: continue
		var hits: Array = [];for id in pops.keys(): if id == _ck(c): hits = pops[id];pops.erase(id)
		_skill(d, q, hits, sup.filter(func(s): return int(s.source) == q.uid));sup = sup.filter(func(s): return int(s.source) != q.uid)
	for id in pops: _echo(b, man(int(str(id).get_slice(":", 0))), pops[id])
	for s in sup: _aid(s, 0.0)
	if int(b.get("ticks", 0)) != seen.ticks:      # 일반 공격이 들어갔다
		seen.ticks = int(b.ticks);seen.wind = false
		for e in fs.get("attacks", []):
			if e.has("skill_at") or int(e.amount) <= 0: continue
			var q := man(int(e.source));if q == null: continue
			var job: Dictionary = {};for j in q.jobs: if not j.skill and int(j.hits[0].n) < 0 and int(j.done) == 0: job = j
			foe.owed = float(foe.owed) + int(e.amount)
			if job.is_empty(): _hit(q, int(e.amount), {"kind": "", "row": ROW[q.id], "heavy": false, "skill": false}, 0)      # 기술을 쓰느라 손이 바쁘면 숫자만
			else: job.hits[0].n = int(e.amount)
		if int(fs.get("poison_damage", 0)) > 0: _num(heart() + Vector2(-16, 6), "%d" % int(fs.poison_damage), INK[2], 0.8)
func _front(b: Dictionary) -> int:
	for f in b.fighters: if int(f.hp) > 0: return int(f.uid)
	return int(b.fighters[0].uid)
func _busy(q: Man, at: float) -> bool:
	for j in q.jobs: if j.skill and at < float(j.at) + float(j.hits[-1].dt) + 0.30: return true
	return false
func _plan(q: Man, at: float, kind: String, hits: Array, row: int, heavy: bool, skill: bool) -> void:
	if skill: q.jobs = q.jobs.filter(func(j): return int(j.done) > 0 and j.skill)
	q.jobs.append({"at": at, "kind": kind, "hits": hits, "row": row, "heavy": heavy, "skill": skill, "done": 0, "shot": 0, "puff": false})

# ── 때리기
func _run_jobs(q: Man) -> void:
	for j in q.jobs:
		if FLY_TIME.has(j.kind):
			while int(j.shot) < j.hits.size() and now >= float(j.at) + float(j.hits[j.shot].dt) - FLY_TIME[j.kind]: _shoot(q, j, float(j.at) + float(j.hits[j.shot].dt));j.shot = int(j.shot) + 1
		elif not j.puff and now > float(j.at) - 0.12: j.puff = true;_add("dust", 0, q.home, {"sc": 0.8, "back": true})
		while int(j.done) < j.hits.size() and now >= float(j.at) + float(j.hits[j.done].dt):
			var n := int(j.hits[j.done].n)
			if n >= 0: _hit(q, n, j, int(j.done))
			j.done = int(j.done) + 1
	q.jobs = q.jobs.filter(func(j): return now < float(j.at) + float(j.hits[-1].dt) + 0.55)
func _shoot(q: Man, j: Dictionary, at: float) -> void:
	var from := q.home + Vector2(BODY[q.star] * 0.42, -BODY[q.star] * 0.52);var to := heart() + Vector2(rng.randf_range(-6, 4), rng.randf_range(-8, 8));var art_name: String = {"shot": "thrust", "flask": "flask", "moon": "slash"}.get(j.kind, "orb")
	var e := _add(art_name, {"flask": 2 if q.id == 6 else 1}.get(j.kind, j.row), from, {"to": to, "until": at, "loop": true, "sc": {"shot": 0.42, "moon": 0.5, "flask": 1.15}.get(j.kind, 1.0) * (1.35 if j.skill else 1.0), "arc": 34.0 if j.kind == "flask" else 0.0, "spin": 14.0 if j.kind == "moon" else 0.0, "hold": 1 if j.kind in ["shot", "moon"] else -1});e.trail = j.row
	_snd({"shot": "ex_shot", "flask": "ex_throw"}.get(j.kind, "ex_cast"), -14.0, 1.1)
	if j.kind == "shot": _spark(from, j.row, 4, 60.0)
## 맞는 순간: 효과 그림, 알갱이, 숫자, 적의 움찔, 소리
func _hit(q: Man, n: int, j: Dictionary, i: int) -> void:
	foe.owed = maxf(0.0, float(foe.owed) - n);var c := heart();var at := c + Vector2(-float(foe.w) * 0.16, 0) + Vector2(rng.randf_range(-7, 7), rng.randf_range(-9, 9));var big: bool = j.heavy;var sc := (1.35 if big else 1.0) * (1.12 if j.skill else 0.92)
	match j.kind:
		"thrust": _add("thrust", j.row, at + Vector2(16, 0), {"sc": sc});_add("burst", j.row, at, {"sc": sc * 0.7})
		"slash": _add("slash", j.row, at, {"sc": sc, "rot": [-0.35, 0.5, -0.9, 0.15][i % 4], "flip": i % 2 == 1})
		"dagger": _add("cross", 0, at, {"sc": sc * 0.9});_add("burst", 4, at, {"sc": sc * 0.55})
		"hammer": _add("burst", j.row, at + Vector2(0, 8), {"sc": sc * 1.15});_add("dust", 0, Vector2(c.x - 12, 2), {"sc": 1.5})
		"flask": _add("cloud", 2 if q.id == 6 else 1, at + Vector2(0, 14), {"sc": sc * 0.85})
		"": pass
		_: _add("burst", j.row, at, {"sc": sc})
	_spark(at, j.row, 16 if big else (10 if j.skill else 6), 170.0 if big else 120.0);foe.hit = now;foe.power = 1.7 if big else (1.1 if j.skill else 0.7)
	if loud or j.skill: _num(at + Vector2(0, -16), _n(n), INK[j.row] if j.skill else Color("fff3d6"), (1.45 if big else 1.15) if j.skill else 0.92)
	punch(4.2 if big else (1.8 if j.skill else 0.9), 0.085 if big else (0.045 if j.skill else 0.022))
	_snd({"thrust": "ex_slash", "slash": "ex_slash", "dagger": "ex_slash", "hammer": "ex_heavy", "flask": "ex_splash", "shot": "ex_zap" if j.skill else "ex_hit"}.get(j.kind, "ex_heavy" if big else "ex_hit"), -7.0 if big else (-9.0 if j.skill else -13.0), 0.9 if big else 1.0)
static func _n(n: int) -> String: return str(n) if n < 100000 else "%d만" % roundi(n / 10000.0)
## 독·안개·되받아치기처럼 기술 뒤에 따라오는 피해
func _echo(b: Dictionary, q: Man, L: Array) -> void:
	if q == null: return
	var n := 0;for v in L: n += int(v)
	if n <= 0: return
	var row: int = 2 if q.id in [2, 13] else ROW[q.id];var c := heart() + Vector2(rng.randf_range(-14, 10), rng.randf_range(-4, 14))
	if q.id == 11 or q.id == 14: _add("thrust" if q.id == 14 else "burst", 3 if q.id == 14 else 5, heart(), {"sc": 1.0});punch(2.4, 0.04);_snd("ex_guard", -9.0, 1.2);foe.hit = now;foe.power = 1.0
	else: _spark(c, row, 5, 40.0, -60.0)
	_num(c, _n(n), INK[row], 0.82)
## 회복·보호막이 닿은 병사
func _aid(s: Dictionary, wait: float) -> void:
	var t := man(int(s.target));if t == null or int(s.amount) <= 0: return
	var ward: bool = s.kind == "ward";var n := int(s.amount)
	var go := func(): _num(mid(t) + Vector2(rng.randf_range(-5, 5), -BODY[t.star] * 0.5), ("◇" if ward else "+") + _n(n), INK[0] if ward else INK[2], 0.80);_spark(mid(t), 0 if ward else 2, 5, 34.0, -70.0)
	if wait <= 0.0: go.call()
	else: later.append([now + wait, go])

# ── 기술: 이름표나 큰 장면으로 알리고, 종류마다 다르게 벌어진다
func _after(sec: float, job: Callable) -> void: later.append([now + sec, job])
func _skill(d, q: Man, hits: Array, sup: Array) -> void:
	var level := clampi(int(_raw(d, q.uid).get("star", 1)), 1, 3);var name: String = d.TIER_SKILLS.info(q.id, level).name;var top := level >= 3;var row: int = ROW[q.id];var total := 0
	for v in hits: total += int(v)
	q.cast = now;foe.owed = float(foe.owed) + total
	if loud and (top or foe.boss) and now - last_cut > 5.5:
		last_cut = now;cut = {"q": q, "name": name, "row": row, "t": 0.0};_snd("ex_cut", -6.0)
	else:
		tags.append([q, name, INK[row], now]);_snd("ex_cast", -10.0, 1.0 + 0.06 * q.slot)
	_add("charge", row, mid(q), {"sc": 0.62, "end": now + 0.3, "loop": true, "back": true});_spark(mid(q), row, 8, 60.0, -90.0)
	var friends: Array = []
	for s in sup:
		var t := man(int(s.target))
		if t != null and not friends.has(t): friends.append(t)
		_aid(s, 0.30)
	if friends.is_empty(): friends = [_weak()] if q.id in [6, 7, 12] and not top else men.filter(func(t): return t.dead == -1.0)
	var strike := func(kind: String, from: float, gap: float, heavy: bool) -> void:
		var L: Array = []
		for i in hits.size(): L.append({"dt": i * gap, "n": hits[i]})
		_plan(q, now + from, kind if not L.is_empty() else "cast", L if not L.is_empty() else [{"dt": 0.0, "n": -1}], row, heavy, true)
	match q.id:
		0:
			if top: _add("wave", 0, Vector2(foe.x - 34, 4), {"sc": 1.25});_snd("ex_wave", -6.0)
			strike.call("thrust", 0.42 if top else 0.28, 0.16, top)
		1:
			strike.call("cast" if top else "shot", 0.30, 0.11, top)
			if top: _after(0.26, _thunder)
		2:
			strike.call("cast", 0.20, 0.1, false)
			_after(0.12, func(): _thorn(top))
		3:
			strike.call("cast", 0.20, 0.1, false);_snd("ex_guard", -8.0)
			_after(0.10, func(): _rock(top))
		4:
			strike.call("orb", 0.34, 0.1, true)
			if hits.is_empty(): _after(0.10, _blaze)
		5:
			strike.call("slash", 0.24, 0.13 if top else 0.17, false)
			if top: _after(0.24 + 0.13 * hits.size(), _storm)
		6, 7, 12:
			strike.call("cast", 0.20, 0.1, false)
			for t in friends: _mend(q.id, t)
			_after(0.26, func(): _snd("ex_heal", -9.0))
		8, 11, 14: strike.call("bash", 0.30, 0.12, top);_snd("ex_guard", -9.0, 1.1)
		9: strike.call("flask", 0.44, 0.1, top)
		10:
			strike.call("hammer", 0.46, 0.14, true)
			_after(0.46, func(): _quake(top))
		13:
			strike.call("dagger", 0.34, 0.18, top)
			if hits.is_empty(): _add("cloud", 2, Vector2(foe.x, -8), {"sc": 0.8})
			elif top: flash = 0.5;flash_ink = Color("2a0f55")
func _sky() -> float: return maxf(0.9, (G + 14.0) / 147.0)      # 천장에서 땅까지 닿는 벼락 크기
func _thunder() -> void: _add("bolt", 0, Vector2(foe.x - 4, 2), {"sc": _sky()});flash = 0.6;flash_ink = Color("fff6c8");_snd("ex_zap", -4.0, 0.8);_add("dust", 0, Vector2(foe.x, 3), {"sc": 1.4})
func _thorn(top: bool) -> void: var t := _near();_add("burst", 2, mid(t), {"sc": 1.2});_add("cloud", 2, Vector2(foe.x - 10, -4) if top else mid(t) + Vector2(0, 16), {"sc": 1.2 if top else 0.7})
func _rock(top: bool) -> void:
	var t := _near();_add("dust", 0, t.home + Vector2(20, 6), {"sc": 1.3})
	if top: _add("wall", 0, t.home + Vector2(BODY[t.star] * 0.62, 7), {"sc": 0.9, "rate": 0.8});punch(2.2)
func _blaze() -> void:
	for t in men:
		if t.dead == -1.0: _add("aura", 4, t.home + Vector2(0, 2), {"sc": BODY[t.star] / 58.0, "end": now + 0.9, "loop": true, "back": true})
func _storm() -> void: _add("slash", 0, heart(), {"sc": 1.9, "rot": -0.2});punch(3.6, 0.06);_spark(heart(), 0, 18, 180.0)
func _quake(top: bool) -> void:
	_add("wall", 0, Vector2(foe.x - 6, 6), {"sc": 0.62, "rate": 1.7});_add("dust", 0, Vector2(foe.x - 24, 4), {"sc": 1.7})
	if top: punch(6.0, 0.10)
func _mend(id: int, t: Man) -> void:
	if id == 7: _add("orb", 0, t.home + Vector2(0, -BODY[t.star] - 46), {"to": mid(t), "until": now + 0.28, "loop": true, "sc": 1.6}).trail = 0
	_after(0.26, func():
		_add("heal", 1 if id == 7 else 0, t.home + Vector2(0, 5), {"sc": BODY[t.star] / 50.0})
		if id == 12: _add("leaf", 0, mid(t), {"sc": BODY[t.star] / 62.0, "end": now + 1.0, "loop": true}))
func _raw(d, uid: int) -> Dictionary:
	for f in d.battle.fighters: if int(f.uid) == uid: return f
	return {}
func _near() -> Man:
	for q in men: if q.dead == -1.0: return q
	return men[0]
func _weak() -> Man:
	var best: Man = _near()
	for q in men: if q.dead == -1.0 and q.hp / q.max_hp < best.hp / best.max_hp: best = q
	return best

# ── 적
func _foe_jobs(b: Dictionary) -> void: foe.jobs = foe.jobs.filter(func(j): return now < float(j.at) + 0.60 and not (float(b.get("stun_left", 0.0)) > 0.0 and now < float(j.at)))
## 적의 공격이 들어간 순간
func _strike(b: Dictionary) -> void:
	seen.foe = false;var fs: Dictionary = b.get("fx", {});var t := man(int(fs.get("hit_uid", -1)));if t == null: t = _near()
	if not foe.jobs.any(func(j): return absf(float(j.at) - now) < 0.25): foe.jobs = [{"at": now, "all": fs.has("smash"), "done": true, "aim": t.uid}]
	var all: Array = fs.get("smash", []);var hard: bool = not all.is_empty()
	if not hard: all = [{"uid": t.uid, "n": int(fs.get("incoming", 0)), "block": int(fs.get("blocked", 0))}]
	for e in all:
		var q := man(int(e.uid));if q == null: continue
		var at := mid(q);q.hurt = now;q.push = 1.8 if hard else (1.2 if foe.boss else 0.8)
		if foe.style == "claw" or (hard and not foe.style in ["slam", "blast"]): _add("claw", 1 if foe.king else 0, at, {"sc": 1.05 if foe.boss else 0.78})
		elif foe.style == "blast": _add("bolt", 1, q.home + Vector2(0, 4), {"sc": _sky()});_add("burst", 4, at, {"sc": 0.9})
		else: _add("burst", 5, at, {"sc": 1.1 if foe.boss else 0.85});_add("dust", 0, q.home + Vector2(0, 5), {"sc": 1.2})
		if int(e.block) > 0: _add("dome", 0, at, {"sc": BODY[q.star] / 62.0, "at": 7});_num(at + Vector2(-14, -6), "◇%d" % int(e.block), INK[0], 0.78)
		if int(e.n) > 0: _num(at + Vector2(0, -10), "-" + _n(int(e.n)), Color("ff7a68"), 1.25 if hard else 1.0)
		_spark(at, 5, 14 if hard else 8, 130.0)
	punch(7.0 if hard else (3.4 if foe.boss else 1.8), 0.11 if hard else (0.05 if foe.boss else 0.03));_snd("ex_heavy" if foe.boss else "ex_hit", -5.0 if hard else -9.0, 0.8 if foe.boss else 0.9)
	if hard: flash = 0.42;flash_ink = Color("ff5a48");_add("dust", 0, Vector2(84, 6), {"sc": 2.4});_snd("ex_break", -5.0, 0.8)
	elif foe.boss: flash = 0.25;flash_ink = Color("ff5a48")
## 쓰러지는 순간. 마지막 타격이 닿은 뒤 조각으로 흩어진다
func _fall(b: Dictionary) -> void:
	var wait := 0.0
	for q in men: for j in q.jobs: if int(j.done) < j.hits.size() and int(j.hits[-1].n) >= 0: wait = maxf(wait, float(j.at) + float(j.hits[-1].dt) - now)
	foe.dead = now + minf(wait, 0.55) + (0.62 if foe.boss else 0.10);foe.jobs = [];foe.owed = 0.0;var c := heart();slow = maxf(slow, 0.55 if foe.boss else 0.22);look(c, 1.22 if foe.boss else 1.10)
	if foe.boss:
		for i in 4: later.append([foe.dead - 0.60 + i * 0.15, func(): _add("burst", [3, 5, 1, 3][i], heart() + Vector2([-26, 20, -8, 14][i], [-18, 10, 16, -26][i]), {"sc": 1.1});punch(2.6);foe.hit = now;foe.power = 1.0;_snd("ex_hit", -8.0, 0.9 + i * 0.08)])
	later.append([foe.dead, func():
		_add("burst", 3, heart(), {"sc": 2.3 if foe.boss else 1.35, "rate": 0.8});_add("dust", 0, Vector2(foe.x, 4), {"sc": 2.2 if foe.boss else 1.4});_spark(heart(), 3, 30 if foe.boss else 14, 190.0);punch(6.0 if foe.boss else 2.6);_shatter();_snd("ex_break", -4.0 if foe.boss else -9.0, 0.85 if foe.boss else 1.1)
		if foe.boss: flash = 0.6;flash_ink = Color("fff6d8");tags.append([null, "격파!", Color("ffe08a"), now])
		for q in men: if q.dead == -1.0: q.cheer = now + 0.25 + q.slot * 0.09])
## 쓰러진 모습을 작은 조각으로 나눠 날린다
func _shatter() -> void:
	var step := 10.0 * float(foe.n) / 128.0 * (1.25 if foe.boss else 1.0);var out: Array = [];var u: float = foe.u;var q: Array = bounds.get(foe.id, [16, 16, 112, 112, 128]);var y := float(q[1])
	while y < float(q[3]):
		var x := float(q[0])
		while x < float(q[2]):
			var p := Vector2(x + step * 0.5, y + step * 0.5);var o := Vector2((p.x - foe.foot.x) * u, (p.y - foe.foot.y) * u - float(foe.float));var away := (o - Vector2(0, -float(foe.h) * 0.4)) / 40.0
			out.append([Rect2(x, y, minf(step, float(q[2]) - x), minf(step, float(q[3]) - y)), Vector2(foe.x, 0) + o, away * rng.randf_range(40, 95) + Vector2(rng.randf_range(-12, 38), rng.randf_range(-120, -30)), rng.randf_range(-7, 7), rng.randf_range(0.45, 0.95)]);x += step
		y += step
	foe.bits = out
## 다가오는 장면: 발소리에 맞춰 흔들리고 두목은 포효한다
func _arrive(_b: Dictionary, t: float) -> void:
	var step := int(t / 0.24)
	if step != int(seen.get("step", -1)):
		seen.step = step
		if t < 3.0: for q in men: if q.dead == -1.0 and (step + q.slot) % 3 == 0: _add("dust", 0, q.home + Vector2(-10, 4), {"sc": 0.55, "back": true})
	if foe.boss:
		for w in [1.15, 1.65, 2.15]:
			if t >= w and float(seen.get("stomp", 0.0)) < w: seen.stomp = w;punch(3.4);_add("dust", 0, Vector2(foe.x - 14, 5), {"sc": 1.8});_snd("ex_heavy", -8.0, 0.75)
		if t >= 2.55 and not seen.get("roar", false): seen.roar = true;_add("roar", 0, heart() + Vector2(-float(foe.w) * 0.34, -float(foe.h) * 0.2), {"sc": 1.6, "rate": 0.7});punch(5.0);flash = 0.45;flash_ink = Color("ff5a48");look(heart() + Vector2(-10, 0), 1.16);_snd("ex_roar", -4.0)
	elif t >= 2.75 and not seen.get("land", false): seen.land = true;_add("dust", 0, Vector2(foe.x, 4), {"sc": 1.2});punch(1.6);_snd("ex_step", -10.0)

# ── 알갱이와 글자
func _add(name: String, row: int, p: Vector2, o: Dictionary = {}) -> Dictionary:
	var s: Array = SHEETS[name];var rate: float = o.get("rate", 1.0);var e := {"k": name, "row": row, "p": p, "t": now - float(o.get("at", 0)) / float(s[5]), "sc": o.get("sc", 1.0), "rot": o.get("rot", 0.0), "flip": o.get("flip", false), "rate": rate, "loop": o.get("loop", false), "back": o.get("back", false), "slide": o.get("slide", 0.0), "arc": o.get("arc", 0.0), "spin": o.get("spin", 0.0), "hold": o.get("hold", -1), "trail": -1, "a": 1.0}
	e.end = float(o.get("until", o.get("end", now + float(s[0]) / float(s[5]) / rate)))
	if o.has("to"): e.to = o.to;e.born = now
	fx.append(e);return e
func _spark(p: Vector2, row: int, n: int, speed: float, grav := 260.0) -> void:
	if bits.size() > 260: return
	for i in n:
		var a := rng.randf_range(0, TAU);var c: Color = INK[row].lerp(Color.WHITE, rng.randf_range(0.0, 0.75));bits.append([p + Vector2(cos(a), sin(a)) * rng.randf_range(0, 6), Vector2(cos(a), sin(a) - 0.35) * speed * rng.randf_range(0.35, 1.0), now, rng.randf_range(0.25, 0.6), c, [0.75, 0.75, 1.5, 1.5, 2.25][rng.randi() % 5], grav])
func _num(p: Vector2, text: String, ink: Color, sc: float) -> void:
	foe.lane = (int(foe.lane) + 1) % 6;nums.append([p + Vector2([0, 24, -22, 11, -11, 34][int(foe.lane)], [0, -9, -13, -24, 9, 5][int(foe.lane)]), text, ink, sc, now, rng.randf_range(-7, 9)])
	if nums.size() > 26: nums.pop_front()

# ── 그리기. 무대 좌표 → 화면, 무대 밖은 잘라 낸다
func _p(v: Vector2) -> Vector2: return R.position + (Vector2(ox, G) + (v - cam) * zoom + cam + jolt) * k
func _cut(pts: PackedVector2Array, uvs: PackedVector2Array) -> Array:
	for side in 4:
		var a := PackedVector2Array();var b := PackedVector2Array();var n := pts.size()
		for i in n:
			var p := pts[i];var q := pts[(i + 1) % n];var dp: float = [p.x - R.position.x, R.end.x - p.x, p.y - R.position.y, R.end.y - p.y][side];var dq: float = [q.x - R.position.x, R.end.x - q.x, q.y - R.position.y, R.end.y - q.y][side]
			if dp >= 0.0: a.append(p);b.append(uvs[i])
			if (dp >= 0.0) != (dq >= 0.0): var u := dp / (dp - dq);a.append(p.lerp(q, u));b.append(uvs[i].lerp(uvs[(i + 1) % n], u))
		pts = a;uvs = b
		if pts.size() < 3: break
	return [pts, uvs]
func _poly(m, pts: PackedVector2Array, uvs: PackedVector2Array, ink: Color, t: Texture2D) -> void:
	var box := Rect2(pts[0], Vector2.ZERO)
	for p in pts: box = box.expand(p)
	if not R.intersects(box) or ink.a <= 0.004: return
	if not R.encloses(box): var c := _cut(pts, uvs);pts = c[0];uvs = c[1]
	if pts.size() < 3: return
	var order := PackedInt32Array()
	for i in range(1, pts.size() - 1): order.append(0);order.append(i);order.append(i + 1)
	m.ui_commands.append(["triangles", order, pts, PackedColorArray([ink]), uvs, t])
## at = pivot이 놓일 무대 자리, pivot = 그림 칸 안의 도트, sc = 도트 한 칸 크기(음수면 뒤집힘)
func _spr(m, t: Texture2D, region: Rect2, at: Vector2, pivot: Vector2, sc: Vector2, rot: float, ink: Color) -> void:
	var ax := Vector2(cos(rot), sin(rot)) * sc.x;var ay := Vector2(-sin(rot), cos(rot)) * sc.y;var o := at - ax * pivot.x - ay * pivot.y;var a := _p(o);var b := _p(o + ax * region.size.x);var d := _p(o + ay * region.size.y);var size := t.get_size();var u0 := region.position / size;var u1 := region.end / size
	_poly(m, PackedVector2Array([a, b, b + d - a, d]), PackedVector2Array([u0, Vector2(u1.x, u0.y), u1, Vector2(u0.x, u1.y)]), ink, t)
func _box(m, r: Rect2, ink: Color) -> void:      # 화면 좌표의 네모. 무대 안쪽만
	var c := r.intersection(R)
	if c.has_area() and ink.a > 0.004: m._ui_rect(c, ink)
func _word(m, text: String, at: Vector2, sc: float, ink: Color, edge := Color(0.06, 0.05, 0.09), fat := 0.55) -> void:
	var f: Font = m.fonts[3];var w: float = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x * sc;var x := clampf(at.x - w * 0.5, R.position.x + 2.0, maxf(R.position.x + 2.0, R.end.x - w - 2.0));var y := clampf(at.y, R.position.y + 12.0 * sc, R.end.y - 2.0);edge.a = ink.a
	for d in [Vector2(-fat, 0), Vector2(fat, 0), Vector2(0, -fat), Vector2(0, fat)]: m.text_items.append([f, Vector2(x, y) + d, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, edge, sc])
	m.text_items.append([f, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ink, sc])
func draw(m, d, r: Rect2) -> void:
	var b: Dictionary = d.battle;R = r;k = clampf(r.size.y / 172.0, 0.5, 1.0);W = r.size.x / k;H = r.size.y / k;ox = (W - 236.0) * 0.5;G = H - (27.0 if k > 0.7 else 17.0)
	if not b.has("enemy"): return
	if key != "%d:%d" % [int(b.round), int(b.index)] or men.size() != b.fighters.size(): _enter(d, b)      # 창을 막 열었을 때
	var phase := str(b.phase);_room(m, d, b);_air(m, int(b.round) - 1)
	if not cut.is_empty(): _box(m, R, Color(0.02, 0.02, 0.07, 0.55 * _cut_in()))
	for q in men: _shadow(m, _pose(q, now).p + q.home, BODY[q.star] * 0.5, 1.0 if q.dead == -1.0 else 0.0)
	var fp := _foe_pose(now, b);_shadow(m, Vector2(float(foe.x) + fp.p.x, 3), float(foe.w) * 0.46 * clampf(1.0 + fp.p.y / 90.0, 0.5, 1.0), fp.a * (0.0 if foe.dead > 0.0 and now > foe.dead else 1.0))
	_status_back(m, b)
	for e in fx: if e.back: _effect(m, e)
	var front: bool = foe.jobs.any(func(j): return absf(now - float(j.at)) < 0.30)
	if not front: _foe_draw(m, fp, phase)
	var line: Array = men.duplicate();line.sort_custom(func(a, c): return a.home.y + (20.0 if not a.jobs.is_empty() else 0.0) < c.home.y + (20.0 if not c.jobs.is_empty() else 0.0))
	for q in line: _man_draw(m, q)
	if front: _foe_draw(m, fp, phase)
	_status_front(m, b)
	for e in fx: if not e.back: _effect(m, e)
	_grains(m);_bars(m, b)
	if flash > 0.0: _box(m, R, Color(flash_ink, minf(0.75, flash * 0.8)))
	for e in nums:
		var a: float = now - float(e[4]);var u := a / 0.95;_word(m, e[1], _p(e[0] + Vector2(float(e[5]) * u, -26.0 * ease_out(u))), float(e[3]) * (1.0 + 0.55 * maxf(0.0, 1.0 - a / 0.09)) * lerpf(0.72, 1.0, k), Color(e[2], 1.0 - smoothstep(0.62, 0.95, a)))
	for e in tags: _tag(m, e)
	if not cut.is_empty(): _cut_draw(m)
	if phase == "approach": _title(m, d, b)
	elif phase == "defeat": _box(m, R, Color(0.03, 0.02, 0.05, 0.6 * clampf(float(b.phase_time), 0.0, 1.0)))
func _room(m, d, b: Dictionary) -> void:
	var t: Texture2D = view.textures.get("room%d" % (int(b.round) - 1), view.textures["room0"]);var go := 1.0
	if str(b.phase) == "approach": go = 1.0 - pow(1.0 - clampf(float(b.phase_time) / 4.0, 0, 1), 2)
	var s: Rect2 = view.room_window(t.get_size(), R.size, go);var z := maxf(zoom, 1.0) * 1.03;var f := (Vector2(ox, G) + cam) * k / R.size;var size := s.size / z;var at := s.position + (s.size - size) * f.clamp(Vector2.ZERO, Vector2.ONE) - jolt * k * s.size.x / R.size.x
	m._ui_texture_rect_region(t, R, Rect2(at.clamp(s.position, s.position + s.size - size), size))
	_box(m, Rect2(R.position.x, _p(Vector2(0, 6)).y, R.size.x, 1), Color(0, 0, 0, 0.18))
	for i in 5: _box(m, Rect2(R.position.x, R.position.y + i * 3.0 * k, R.size.x, 3.0 * k), Color(0, 0, 0.03, 0.30 - i * 0.055));_box(m, Rect2(R.position.x, R.end.y - (i + 1) * 3.0 * k, R.size.x, 3.0 * k), Color(0, 0, 0.03, 0.30 - i * 0.055))
func _air(m, round_no: int) -> void:      # 방마다 떠다니는 먼지·물방울·불티
	var c: Color = AIR[clampi(round_no / 10, 0, 5)];var rise := round_no / 10 in [1, 3];var P := PackedVector2Array();var K := PackedColorArray()
	for i in 14:
		var s := float((i * 73) % 97) / 97.0;var v := now * (5.0 + s * 9.0);var y := fposmod((-v if rise else v * 0.6) + s * 331.0, H);var x := fposmod(float(i) * 47.0 + sin(now * 0.7 + i) * 9.0 - now * 3.0, W);_dot(P, K, R.position + Vector2(x, y) * k, (1.5 if i % 4 == 0 else 0.75) * k, Color(c, 0.18 + 0.30 * absf(sin(now * 1.3 + i * 2.0))))
	_dots(m, P, K)
func _dot(P: PackedVector2Array, K: PackedColorArray, at: Vector2, s: float, c: Color) -> void:
	if not R.has_point(at) or not R.has_point(at + Vector2(s, s)): return
	P.append(at);P.append(at + Vector2(s, 0));P.append(at + Vector2(s, s));P.append(at + Vector2(0, s))
	for i in 4: K.append(c)
func _dots(m, P: PackedVector2Array, K: PackedColorArray) -> void:
	if P.is_empty(): return
	var order := PackedInt32Array();var uv := PackedVector2Array();uv.resize(P.size());uv.fill(Vector2(0.5, 0.5))
	for i in range(0, P.size(), 4): for j in [0, 1, 2, 0, 2, 3]: order.append(i + j)
	m.ui_commands.append(["triangles", order, P, K, uv, blank()])
func _grains(m) -> void:
	var P := PackedVector2Array();var K := PackedColorArray()
	for e in bits:
		var a: float = now - float(e[2]);var u: float = a / float(e[3]);var p: Vector2 = e[0] + e[1] * a * (1.0 - 0.35 * u) + Vector2(0, 0.5 * float(e[6]) * a * a);_dot(P, K, _p(p), float(e[5]) * k * (1.0 if u < 0.6 else 0.6), Color(e[4], 1.0 - smoothstep(0.6, 1.0, u)))
	_dots(m, P, K)
func _shadow(m, at: Vector2, half: float, a: float) -> void:
	if a <= 0.01: return
	for i in 3: var w := half * (1.0 - i * 0.24);var c := _p(Vector2(at.x, 3.0 + at.y * 0.2 if at.y > -3.0 else 3.0));_box(m, Rect2(c.x - w * k * zoom, c.y - (2.4 - i * 0.8) * k, w * 2.0 * k * zoom, (4.8 - i * 1.6) * k), Color(0.02, 0.02, 0.06, 0.16 * a))
func _effect(m, e: Dictionary) -> void:
	var s: Array = SHEETS[e.k];var age: float = now - float(e.t);var f := int(age * float(s[5]) * float(e.rate));if e.loop: f = (3 + posmod(f, 4)) if e.k in ["dome", "moon"] else posmod(f, int(s[0]))
	if int(e.hold) >= 0: f = int(e.hold)
	if f < 0 or f >= int(s[0]): return
	var at: Vector2 = e.p;var rot: float = e.rot
	if e.has("to"):
		var u := clampf((now - float(e.born)) / maxf(0.01, float(e.end) - float(e.born)), 0, 1);at = e.p.lerp(e.to, u) - Vector2(0, float(e.arc) * 4.0 * u * (1.0 - u));rot += float(e.spin) * (now - float(e.born))
		if int(e.trail) >= 0 and bits.size() < 260: bits.append([at, Vector2(rng.randf_range(-30, 0), rng.randf_range(-14, 14)), now, 0.24, INK[int(e.trail)].lerp(Color.WHITE, 0.4), 1.5, 0.0])
	var z := DOT * float(e.sc);_spr(m, tex(e.k), Rect2(f * int(s[1]), int(e.row) * int(s[2]), s[1], s[2]), at, Vector2(s[3], s[4]), Vector2(z, -z if e.flip else z), rot, Color(1, 1, 1, e.a))

# ── 병사
var forms := {}
func _form(id: int, star: int) -> Dictionary:      # 그림에서 선 몸의 자리와 움직임 범위
	var c := id * 10 + star
	if not forms.has(c):
		var spec: Dictionary = view.data.catalog.soldiers[id];var idle: Rect2;var motion: Rect2;var name: String = spec.id;var w := int(spec.frame_size[0])
		if star >= 2: var a: Dictionary = view.tier_art(star)[spec.id];idle = Rect2(a.idle_bounds[0], a.idle_bounds[1], a.idle_bounds[2] - a.idle_bounds[0], a.idle_bounds[3] - a.idle_bounds[1]);motion = Rect2(a.motion_bounds[0], a.motion_bounds[1], a.motion_bounds[2] - a.motion_bounds[0], a.motion_bounds[3] - a.motion_bounds[1]);name += "_tier%d" % star;w = int(a.size[0])
		else: idle = Rect2(view.base_idle_bounds[spec.id]);motion = Rect2(0, 0, spec.frame_size[0], spec.frame_size[1])
		var u: float = BODY[star] / maxf(idle.size.x, idle.size.y)
		if star == 2: u = minf(BODY[2] / idle.size.y, 60.0 / idle.size.x)      # 긴 무기에 몸이 작아지지 않게
		forms[c] = {"t": name, "w": w, "n": view.frame_count(id, star), "motion": motion, "foot": Vector2(idle.get_center().x, idle.end.y), "u": u, "reach": (motion.end.x - idle.get_center().x) * u}
	return forms[c]
func _frame(n: int, a: float, lead: float) -> int:      # 준비 → 타격 장면에서 잠깐 멈춤 → 돌아옴
	var peak := int(n * 0.44)
	if a < 0.0: return clampi(int(remap(a, -lead, 0.0, 0.0, peak)), 0, peak)
	if a < 0.13: return mini(n - 1, peak + int(a / 0.045))
	return mini(n - 1, int(remap(minf(a, 0.42), 0.13, 0.42, peak + 3, n - 1)))
func _job(q: Man, at: float) -> Array:      # 지금 하는 동작과 가장 가까운 타격에서 흐른 시간
	for i in range(q.jobs.size() - 1, -1, -1):
		var j: Dictionary = q.jobs[i];var from := float(j.at) - float(LEAD.get(j.kind, 0.22))
		if at < from or at > float(j.at) + float(j.hits[-1].dt) + 0.44: continue
		var a := at - float(j.at);var turn := 0
		for h in j.hits.size(): if at >= float(j.at) + float(j.hits[h].dt) - 0.06: a = at - float(j.at) - float(j.hits[h].dt);turn = h
		return [j, a, turn]
	return []
func _pose(q: Man, at: float) -> Dictionary:
	var g := _form(q.id, q.star);var o := {"p": Vector2.ZERO, "f": 0, "r": 0.0, "s": Vector2.ONE, "a": 1.0, "flip": false, "c": Color.WHITE, "dash": false};var breath := sin(at * 3.1 + q.slot * 1.9);o.s = Vector2(1.0 - breath * 0.012, 1.0 + breath * 0.02)
	if str(seen.get("phase", "")) == "approach":      # 달려 들어온다
		var t: float = float(view.data.battle.phase_time);var hop := absf(sin(at * 11.0 + q.slot * 0.9));var fade := 1.0 - smoothstep(2.9, 3.4, t);o.p = Vector2(-90.0 * (1.0 - ease_out(clampf(t / 1.3 - q.slot * 0.12, 0, 1))) if int(view.data.battle.index) == 0 else 0.0, -5.0 * hop * fade);o.r = 0.07 * fade;o.s = Vector2(1.0 + 0.04 * (1.0 - hop) * fade, 1.0 - 0.05 * (1.0 - hop) * fade);return o
	var J := _job(q, at)
	if not J.is_empty():
		var kind: String = J[0].kind;var a: float = J[1];var turn: int = J[2];var lead: float = LEAD.get(kind, 0.22);o.f = _frame(int(g.n), a, lead)
		if kind in MELEE:
			var far: float = float(foe.x) - float(foe.w) * 0.42 - q.home.x - minf(float(g.reach) * 0.62, 34.0);var dash := 0.12 if kind != "hammer" else 0.17;var last: bool = turn == J[0].hits.size() - 1
			if a < -dash and turn == 0: var u := clampf((a + lead) / (lead - dash), 0, 1);o.p.x = -8.0 * sin(u * PI * 0.5);o.s = Vector2(1.0 + 0.07 * u, 1.0 - 0.09 * u);o.r = -0.07 * u
			elif a < 0.0 and turn == 0: var u := (a + dash) / dash;o.p.x = lerpf(-8.0, far, ease_in(u));o.s = Vector2(1.12, 0.90);o.r = 0.10;o.dash = true
			elif a < 0.13 or not last: o.p.x = far + (2.0 * sin(a * 90.0) if a < 0.08 else 0.0) - (9.0 * sin(clampf(a / 0.13, 0, 1) * PI) if not last else 0.0);o.r = 0.05;o.dash = not last
			else: var u := clampf((a - 0.13) / 0.29, 0, 1);o.p = Vector2(lerpf(far, 0.0, smoothstep(0.0, 1.0, u)), -13.0 * sin(u * PI));o.r = -0.10 * sin(u * PI)
			match kind:
				"slash": if a < 0.0 and a >= -dash and turn == 0: o.p.y -= 20.0 * sin((a + dash) / dash * PI * 0.8)
				"hammer":
					if turn == 0 and a < 0.0: var u := clampf((a + lead) / lead, 0, 1);o.p.y -= 34.0 * sin(minf(1.0, u * 1.02) * PI * 0.92);o.r = -0.30 * sin(u * PI)
				"dagger":      # 사라졌다가 등 뒤에서
					var back: float = float(foe.x) + float(foe.w) * 0.30 - q.home.x
					if turn == 0 and a < 0.0: o.p.x = lerpf(0.0, 30.0, clampf((a + lead) / 0.12, 0, 1));o.a = 1.0 - clampf((a + lead - 0.06) / 0.08, 0, 1);o.dash = o.a > 0.0
					elif a < 0.16 or not last: o.p = Vector2(back if turn % 2 == 0 else far, -4);o.flip = turn % 2 == 0;o.r = 0.0
					else: var u := clampf((a - 0.16) / 0.26, 0, 1);o.a = absf(u * 2.0 - 1.0);o.p = Vector2(back if u < 0.5 else -10.0 * (1.0 - u) * 2.0, 0);o.flip = u < 0.5
		elif kind == "cast": var u := clampf((a + 0.22) / 0.22, 0, 1);o.p.y = -9.0 * sin(clampf((a + 0.22) / 0.55, 0, 1) * PI);o.s = Vector2(1.0 - 0.06 * u, 1.0 + 0.08 * u)
		else: var u := clampf((a + lead) / lead, 0, 1);var kick := exp(-maxf(0.0, a + float(FLY_TIME.get(kind, 0.2))) * 13.0) if a > -float(FLY_TIME.get(kind, 0.2)) else 0.0;o.p.x = -4.0 * u * (1.0 - kick) - 6.0 * kick;o.r = -0.05 * u - 0.10 * kick
	var h := at - q.hurt
	if h >= 0.0 and h < 0.42: var u := h / 0.42;o.p.x -= 15.0 * q.push * sin(u * PI) * (1.0 - u * 0.4);o.r -= 0.16 * q.push * sin(u * PI);o.s *= Vector2(1.0 - 0.10 * (1.0 - u), 1.0 + 0.05 * (1.0 - u));o.c = Color(3.2, 2.6, 2.4) if h < 0.04 else Color(1.0, 0.62, 0.58).lerp(Color.WHITE, u)
	if at - q.cast < 0.5 and at >= q.cast: o.c = o.c * Color.WHITE.lerp(INK[ROW[q.id]].lerp(Color(2.2, 2.2, 2.2), 0.5), 0.55 * (1.0 - (at - q.cast) / 0.5))
	if q.cheer > 0.0 and at > q.cheer and at < q.cheer + 1.1: var u := fmod((at - q.cheer) / 0.55, 1.0);o.p.y -= 11.0 * sin(u * PI);o.s = Vector2(1.0 - 0.05 * sin(u * PI), 1.0 + 0.07 * sin(u * PI))
	if q.dead != -1.0: var u := clampf((at - q.dead) / 0.75, 0, 1) if q.dead > -5.0 else 1.0;o.p += Vector2(-16.0 * ease_out(u), -15.0 * sin(minf(1.0, u * 1.5) * PI));o.r = -1.25 * ease_out(u);o.a = 1.0 - smoothstep(0.45, 1.0, u);o.c = o.c * Color(0.72, 0.72, 0.85)
	return o
func _man_draw(m, q: Man) -> void:
	var o := _pose(q, now)
	if o.a <= 0.01: return
	if o.dash:
		for i in [3, 2, 1]: var g := _pose(q, now - 0.020 * i);_body(m, q, g, Color(INK[ROW[q.id]], 0.16 * (4 - i)) * Color(1.3, 1.3, 1.3, 1))
	_body(m, q, o, Color(o.c, o.a))
func _body(m, q: Man, o: Dictionary, ink: Color) -> void:
	var g := _form(q.id, q.star);var r: Rect2 = g.motion;var u: float = g.u;r.position.x += int(o.f) * int(g.w);_spr(m, view.textures[g.t], r, q.home + o.p, g.foot - g.motion.position, Vector2(-u if o.flip else u, u) * o.s, o.r, ink)

# ── 적
func _foe_pose(at: float, b: Dictionary) -> Dictionary:
	var boss: bool = foe.boss;var fly: bool = foe.style == "swoop";var beat := sin(at * (5.2 if fly else 2.6))
	var o := {"p": Vector2(0, -float(foe.float) + (beat * 3.0 if fly else 0.0)), "row": 0, "f": int(at * 7.0) % 6 if boss else 0, "r": 0.0, "s": Vector2(1.0 - beat * 0.014, 1.0 + beat * 0.022), "a": 1.0, "c": Color.WHITE}
	if str(b.phase) == "approach":
		var t: float = float(b.phase_time);var far := 236.0 - float(foe.x) + float(foe.w)
		if boss:      # 세 걸음에 걸쳐 쿵쿵 들어와 포효한다
			var u := clampf((t - 0.9) / 1.35, 0, 1)
			if u < 1.0:
				o.p.x = (1.0 - (floorf(u * 3.0) + smoothstep(0.0, 0.7, fmod(u * 3.0, 1.0))) / 3.0) * far;o.p.y -= 7.0 * absf(sin(u * 3.0 * PI))
			elif t > 2.45 and t < 3.4:
				o.row = 1;o.f = 1;o.s = Vector2(1.05, 1.06) + Vector2(1, 1) * 0.015 * sin(at * 50.0);o.r = 0.04
		else:
			var u := clampf((t - 1.7) / 1.05, 0, 1)
			o.p.x = (1.0 - ease_out(u)) * far;o.p.y -= sin(u * PI) * 46.0 if fly else absf(sin(u * PI * 3.0)) * 20.0 * (1.0 - u)
		return o
	for j in foe.jobs:
		var a: float = at - float(j.at);var hard: bool = j.all;var lead := 0.95 if hard else (0.62 if boss else 0.48)
		if a < -lead or a > 0.55: continue
		var t := man(int(j.aim));var to := -14.0
		if foe.style != "blast": to = (t.home.x + BODY[t.star] * 0.45 if t != null else 128.0) + float(foe.w) * 0.38 - float(foe.x)
		if a < -0.13:      # 뒤로 물러나며 힘을 모은다
			var u := ease_out(clampf((a + lead) / (lead - 0.13), 0, 1))
			o.p.x += 11.0 * u;o.s = Vector2(1.0 + 0.05 * u, 1.0 - 0.06 * u);o.r = 0.07 * u;o.row = 1;o.f = (1 if u > 0.35 else 0) if boss else 1
			if hard: o.p.x += sin(at * 70.0) * 1.4 * u;o.s = Vector2(1.0 + 0.08 * u, 1.0 + 0.10 * u)
		elif a < 0.0:      # 덮친다
			var u := (a + 0.13) / 0.13
			o.p.x += lerpf(11.0, to, ease_in(u));o.p.y -= (34.0 if foe.style == "slam" else (-8.0 if fly else 5.0)) * sin(u * PI);o.r = -0.12 * u;o.row = 1;o.f = 1 if boss else 2;o.s = Vector2(1.08, 0.95)
		elif a < 0.16:
			o.p.x += to + sin(a * 80.0) * 1.5;o.r = -0.06;o.row = 1;o.f = 2 if boss else 3;o.s = Vector2(1.10, 0.90) if foe.style == "slam" else Vector2(1.03, 0.98)
		else:
			var u := clampf((a - 0.16) / 0.39, 0, 1)
			o.p.x += lerpf(to, 0.0, smoothstep(0, 1, u));o.p.y -= 9.0 * sin(u * PI)
			if boss and u < 0.6: o.row = 1;o.f = 4
	var h := at - float(foe.hit)
	if h >= 0.0 and h < 0.34:
		var u := h / 0.34;var w: float = foe.power
		if foe.jobs.is_empty() or h < 0.08:
			o.p.x += 13.0 * w * sin(u * PI) * (1.0 - u * 0.5);o.r += 0.07 * w * sin(u * PI)
			if foe.jobs.is_empty() and w > 0.6 and h < 0.24: o.row = 2;o.f = int(u * 4.0) if boss else 4
		o.s *= Vector2(1.0 - 0.10 * w * (1.0 - u) * cos(u * 9.0), 1.0 + 0.08 * w * (1.0 - u) * cos(u * 9.0));o.c = (Color(3.2, 3.2, 3.2) if w > 1.0 else Color(1.9, 1.8, 1.8)) if h < 0.030 else Color(1.0 + 0.45 * w, 1.15, 1.1).lerp(Color.WHITE, u)
	if float(b.get("stun_left", 0.0)) > 0.0: o.p.x += sin(at * 60.0) * 1.0;o.c = o.c * Color(1.25, 1.2, 0.7)
	if foe.dead > 0.0:
		var a: float = at - float(foe.dead)
		if a >= 0.0: o.a = 0.0
		else: o.row = 3 if boss else 0;o.f = 0 if boss else 5;o.p.x += sin(at * 95.0) * (2.2 if boss else 1.0);if a > -0.07: o.c = Color(5, 5, 5)
	return o
func _foe_draw(m, o: Dictionary, _phase: String) -> void:
	var fit := minf(1.0, (G - 5.0) / (float(foe.h) + float(foe.float)));var t = view.enemy_tex(foe.id);var n := float(foe.n)
	if o.a > 0.01:
		var region := Rect2(int(o.f) * n, int(o.row) * n, n, n) if foe.boss else Rect2(0, 0, n, n);var u: float = foe.u * fit;_spr(m, t if foe.boss else t[int(o.f)], region, Vector2(foe.x, 2) + o.p, foe.foot, Vector2(u, u) * o.s, o.r, Color(o.c, o.a))
	elif not foe.bits.is_empty():
		var a: float = now - float(foe.dead)
		if a < 1.0:
			var sheet: Texture2D = t if foe.boss else t[5];var base := Vector2(0, 3 * n) if foe.boss else Vector2.ZERO
			for c in foe.bits:
				var life: float = c[4]
				if a > life: continue
				var p: Vector2 = c[1] + c[2] * a + Vector2(0, 230.0 * a * a);_spr(m, sheet, Rect2(c[0].position + base, c[0].size), p, c[0].size * 0.5, Vector2(foe.u, foe.u) * (1.0 - 0.5 * a / life), c[3] * a, Color(1.0 + 2.0 * maxf(0.0, 1.0 - a * 6.0), 1.0 + 2.0 * maxf(0.0, 1.0 - a * 6.0), 1.0 + 2.0 * maxf(0.0, 1.0 - a * 6.0), 1.0 - smoothstep(0.6, 1.0, a / life)))

# ── 걸려 있는 효과
func _loop(m, name: String, row: int, at: Vector2, sc: float, a := 1.0, flip := false) -> void:
	_effect(m, {"k": name, "row": row, "p": at, "t": 0.0, "sc": sc, "rot": 0.0, "flip": flip, "rate": 1.0, "loop": true, "hold": -1, "a": a})
func _on(b: Dictionary, kind: String) -> Array: return b.get("skill_effects", []).filter(func(e): return str(e.kind) == kind and float(e.until) > float(b.get("skill_time", 0.0)))
func _status_back(m, b: Dictionary) -> void:
	if str(b.phase) != "fight": return
	if not _on(b, "seal").is_empty(): _loop(m, "seal", 0, Vector2(foe.x, 3), float(foe.w) / 74.0, 0.9)
	if bool(b.get("charge", false)): _loop(m, "aura", 5, Vector2(foe.x, 4), float(foe.h) / 62.0, 0.85);_loop(m, "seal", 1, Vector2(64, 5), 2.1, 0.55 + 0.35 * sin(now * 14.0))
	elif foe.boss and float(b.enemy.hp) < float(b.enemy.max_hp) * 0.4: _loop(m, "aura", 5, Vector2(foe.x, 4), float(foe.h) / 74.0, 0.38)
	if not _on(b, "imbue").is_empty():
		for q in men: if q.dead == -1.0: _loop(m, "aura", 4, q.home + _pose(q, now).p + Vector2(0, 2), BODY[q.star] / 66.0, 0.42)
func _status_front(m, b: Dictionary) -> void:
	if str(b.phase) != "fight": return
	for i in men.size():
		var q: Man = men[i];if q.dead != -1.0: continue
		var f: Dictionary = b.fighters[i];var at: Vector2 = q.home + _pose(q, now).p + Vector2(0, -BODY[q.star] * 0.5);var z: float = BODY[q.star] / 60.0
		if int(f.shield) > 0: _loop(m, "dome", 1, at, z, 0.55)
		for e in b.get("skill_effects", []):
			if int(e.target) != q.uid or float(e.until) <= float(b.get("skill_time", 0.0)): continue
			match str(e.kind):
				"veil": _loop(m, "dome", 0, at, z * 1.06, 0.6)
				"mirror", "parry": _loop(m, "moon", 0, at + Vector2(BODY[q.star] * 0.42, 0), z * 0.9, 0.85)
				"thorns": if int(now * 9.0) % 3 == 0: _spark(at, 2, 1, 30.0, -20.0)
				"regen", "herb_hot": if int(now * 60.0) % 9 == 0: _spark(at + Vector2(0, 12), 2, 1, 18.0, -90.0)
	if not (_on(b, "poison").is_empty() and _on(b, "fog").is_empty()) and int(now * 60.0) % 5 == 0: _spark(heart() + Vector2(rng.randf_range(-22, 22), 18), 2, 1, 14.0, -80.0)
	if float(b.get("stun_left", 0.0)) > 0.0:
		for i in 3: var a := now * 6.0 + i * TAU / 3.0;_effect(m, {"k": "orb", "row": 1, "p": Vector2(foe.x, -float(foe.h) - 6) + Vector2(cos(a) * 20.0, sin(a) * 6.0), "t": 0.0, "sc": 0.5, "rot": 0.0, "flip": false, "rate": 1.0, "loop": true, "hold": -1, "a": 1.0})

# ── 막대·이름표·큰 장면
func _bar(m, c: Vector2, w: float, h: float, u: float, ink: Color, guard := 0.0) -> void:
	var r := Rect2(c.x - w * 0.5, c.y, w, h);_box(m, r, Color("1a1218"));var i := r.grow(-minf(1.0, h * 0.25));_box(m, i, Color("4a3434"));_box(m, Rect2(i.position, Vector2(i.size.x * clampf(u, 0, 1), i.size.y)), ink);_box(m, Rect2(i.position, Vector2(i.size.x * clampf(u, 0, 1), i.size.y * 0.35)), Color(1, 1, 1, 0.28))
	if guard > 0.0: _box(m, Rect2(i.position, Vector2(i.size.x * clampf(guard, 0, 1), maxf(0.75, i.size.y * 0.4))), Color("8fdcff"))
func _bars(m, b: Dictionary) -> void:
	for i in men.size():
		var q: Man = men[i];if q.dead != -1.0: continue
		var u := q.hp / q.max_hp;_bar(m, _p(q.home + Vector2(0, 8)), 34.0 * k, 4.5 * k, u, Color("e2574b") if u < 0.28 else (Color("f0b340") if u < 0.6 else Color("6fd36a")), float(b.fighters[i].shield) / q.max_hp)
	if k <= 0.7 and str(b.phase) == "fight": _bar(m, _p(Vector2(foe.x, 8)), 62.0 * k, 5.0 * k, float(foe.hp) / maxf(1.0, float(b.enemy.max_hp)), Color("e0473c"))
func _tag(m, e: Array) -> void:
	var a: float = now - float(e[3]);var on := clampf(a / 0.10, 0, 1) * (1.0 - smoothstep(0.85, 1.15, a))
	if e[0] == null: _word(m, e[1], _p(Vector2(118, -H * 0.60)), (1.25 + 0.5 * maxf(0.0, 1.0 - a / 0.12)) * lerpf(0.55, 1.0, k), Color(e[2], on), Color(0.10, 0.02, 0.04), 0.9);return
	if k <= 0.7: return
	var q: Man = e[0];var w: float = m._text_w(e[1], 9) + 12.0;var c := _p(q.home + Vector2(0, -BODY[q.star] - 14.0 - 5.0 * ease_out(clampf(a / 0.3, 0, 1))));var r := Rect2(clampf(c.x - w * 0.5, R.position.x + 2, R.end.x - w - 2), clampf(c.y - 8, R.position.y + 2, R.end.y - 16), w * minf(1.0, a / 0.10), 13);_box(m, r, Color(0.07, 0.06, 0.12, 0.86 * on));_box(m, Rect2(r.position, Vector2(3, 13)), Color(e[2], on));_box(m, Rect2(r.position + Vector2(0, 12), Vector2(r.size.x, 1)), Color(e[2], on))
	if a > 0.08: m._text(e[1], Vector2(r.position.x + 7, r.position.y + 9.5), 9, Color(Color("fff6e0"), on))
func _cut_in() -> float: return clampf(float(cut.t) / 0.09, 0, 1) * (1.0 - smoothstep(0.60, 0.78, float(cut.t)))
func _cut_draw(m) -> void:
	var t: float = cut.t;var on := _cut_in();var ink: Color = INK[int(cut.row)];var mid_y := R.position.y + R.size.y * 0.47;var half := 33.0 * on;var lean := 16.0;var P := PackedVector2Array([Vector2(R.position.x - 20, mid_y - half + lean), Vector2(R.end.x + 20, mid_y - half - lean), Vector2(R.end.x + 20, mid_y + half - lean), Vector2(R.position.x - 20, mid_y + half + lean)]);var uv := PackedVector2Array([Vector2(0.5, 0.5), Vector2(0.5, 0.5), Vector2(0.5, 0.5), Vector2(0.5, 0.5)]);_poly(m, P, uv, Color(ink.darkened(0.72), 0.95), blank())
	for i in 13: var s := float((i * 61) % 100) / 100.0;var x := R.end.x + 40.0 - fposmod(t * (520.0 + 300.0 * s) + s * 400.0, R.size.x + 110.0);var y := mid_y - half * 0.92 + half * 1.84 * float((i * 37) % 100) / 100.0;var l := 26.0 + 40.0 * s;var dy := -lean * 2.0 / (R.size.x + 40.0);var y0 := y + lean + (x - R.position.x + 20) * dy;_poly(m, PackedVector2Array([Vector2(x, y0), Vector2(x + l, y0 + l * dy), Vector2(x + l, y0 + l * dy + 1.0 + s), Vector2(x, y0 + 0.6)]), uv, Color(ink.lerp(Color.WHITE, s * 0.7), 0.65 * on), blank())
	for e in [-1.0, 1.0]: _poly(m, PackedVector2Array([Vector2(R.position.x - 20, mid_y + half * e + lean - 1.0), Vector2(R.end.x + 20, mid_y + half * e - lean - 1.0), Vector2(R.end.x + 20, mid_y + half * e - lean + 1.0), Vector2(R.position.x - 20, mid_y + half * e + lean + 1.0)]), uv, Color(ink.lerp(Color.WHITE, 0.5), on), blank())
	var q: Man = cut.q;var g := _form(q.id, q.star);var r: Rect2 = g.motion;var f := mini(_frame(int(g.n), clampf(t - 0.16, -0.2, -0.01), 0.22), int(g.n * 0.44) - 1);r.position.x += f * int(g.w);var z: float = 96.0 / BODY[q.star] * float(g.u);var x0 := lerpf(-90.0, 58.0, ease_out(clampf(t / 0.16, 0, 1))) + t * 9.0;var feet := Vector2(R.position.x + x0, mid_y + 47.0);var size: Vector2 = view.textures[g.t].get_size();var a: Vector2 = feet - (g.foot - g.motion.position) * z;var u0 := r.position / size;var u1 := r.end / size;_poly(m, PackedVector2Array([a, a + Vector2(r.size.x * z, 0), a + r.size * z, a + Vector2(0, r.size.y * z)]), PackedVector2Array([u0, Vector2(u1.x, u0.y), u1, Vector2(u0.x, u1.y)]), Color(1, 1, 1, on), view.textures[g.t])
	var tx := R.position.x + R.size.x * 0.69 + 70.0 * (1.0 - ease_out(clampf((t - 0.05) / 0.15, 0, 1)));_word(m, cut.name, Vector2(tx, mid_y + 3.0), 1.22, Color(Color("fff8e6"), on), ink.darkened(0.6), 1.0);_word(m, view.data.catalog.soldiers[q.id].name, Vector2(tx, mid_y - 14.0), 0.56, Color(ink.lerp(Color.WHITE, 0.35), on), Color(0.05, 0.04, 0.09), 0.5)
func _title(m, _d, b: Dictionary) -> void:
	var t: float = float(b.phase_time)
	if not foe.boss: return
	var a := smoothstep(2.45, 2.65, t) * (1.0 - smoothstep(3.55, 3.85, t))
	if a <= 0.0: return
	var y := R.position.y + R.size.y * 0.30;var h := 17.0 * k * a;_box(m, Rect2(R.position.x, y - h, R.size.x, h * 2.0), Color(0.09, 0.01, 0.03, 0.80 * a))
	for s in [-1, 1]: _box(m, Rect2(R.position.x, y + h * s - 0.5, R.size.x, 1), Color(Color("ff5a48"), a))
	_word(m, preload("res://addons/expedition/route_ui.gd").enemy_name(view, foe.id), Vector2(R.get_center().x, y + 7.0 * k), (1.35 if foe.king else 1.15) * lerpf(0.55, 1.0, k), Color(Color("ffd9b0"), a), Color(0.25, 0.02, 0.04), 0.9)
