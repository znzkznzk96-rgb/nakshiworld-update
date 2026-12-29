extends RefCounted
# Stable global indices: reservoir 0..19, valley 20..39, tile sea 40..59, rift 60..79, deep office 80..99, space sea 100..119,
# eroded tile sea 120..139, broken tile sea 140..159(erosion.gd).
const NAMES = ["피라미", "붕어", "송사리", "미꾸라지", "블루길", "버들치", "납작붕어", "소금쟁이 피라미", "잉어", "메기", "빠가사리", "향어", "배스", "장어 새끼", "쏘가리", "가물치", "뱀장어", "황금잉어", "달빛붕어", "청룡잉어", "버들치", "쉬리", "조약돌고기", "나뭇잎꼬리", "오름피라미", "물방울송사리", "거꾸로미꾸리", "이끼붕어", "산천어", "송어", "열목어", "폭포오름잉어", "구름피라미", "돌등고기", "무지개송어", "황쏘가리", "하늘연어", "거꾸로잉어", "구름메기", "배후의 산천어", "망둥어", "줄눈전갱이", "고등어", "학꽁치", "깨진타일놀래미", "복어", "타일망둥", "수영모해파리", "균열도자기우럭", "감성돔", "청소솔쥐치", "모자이크가자미", "튜브복어", "유령락스장어", "참돔", "농어", "바둑판가오리", "유리타일돌돔", "배수구 대왕장어", "심청유리 실러캔스", "쌍혜성 두꼬리꽁치", "균열정어리", "네날개날치", "가시등전어", "균열장막 오징어", "쥐포쥐치", "금간정어리", "빛멸치", "균열갑주 방어", "유영리본 삼치", "균열칼날 갈치", "균열꽃 광어", "틈새결정 복어", "거울날개 날치", "차원결정 참치", "월식 개복치", "뇌광 삼치", "차원창 청새치", "균열유리 상어", "폭풍다랑어", "랜턴피시", "명태", "플래시라이트피시", "바이퍼피시", "눈볼대", "금눈돔", "그린피쉬", "곰팡이카펫 쥐치", "배럴아이", "풍선피시", "누런벽지 숭어", "민태", "유령고기", "황금오징어", "쿠키커터상어", "초롱아귀", "유령 가오리", "산갈치", "메가마우스상어", "심해 용고기", "금성흰동가리", "초승달나비고기", "별엔젤피시", "은하블루탱", "천왕성앵무고기", "혜성오스카", "성운틸라피아", "유성빨판상어", "금성쏠배감펭", "화성만새기", "토성디스커스", "해왕성아로와나", "명왕성피라냐", "수성곰치", "성운철갑상어", "은하피라루크", "혜성가아", "오로라고래상어", "초신성그루퍼", "블랙홀백상아리", "침식 망둥어", "침식 줄눈전갱이", "침식 고등어", "침식 학꽁치", "침식 깨진타일놀래미", "침식 복어", "침식 타일망둥", "침식 수영모해파리", "침식 균열도자기우럭", "침식 감성돔", "침식 청소솔쥐치", "침식 모자이크가자미", "침식 튜브복어", "침식 유령락스장어", "침식 참돔", "침식 농어", "침식 바둑판가오리", "침식 유리타일돌돔", "침식 배수구 대왕장어", "침식 심청유리 실러캔스", "오류 망둥어", "오류 줄눈전갱이", "오류 고등어", "오류 학꽁치", "오류 깨진타일놀래미", "오류 복어", "오류 타일망둥", "오류 수영모해파리", "오류 균열도자기우럭", "오류 감성돔", "오류 청소솔쥐치", "오류 모자이크가자미", "오류 튜브복어", "오류 유령락스장어", "오류 참돔", "오류 농어", "오류 바둑판가오리", "오류 유리타일돌돔", "오류 배수구 대왕장어", "오류 심청유리 실러캔스"]
const MEANS = [12, 25, 5, 12, 18, 10, 15, 8, 60, 50, 25, 50, 40, 35, 45, 70, 80, 90, 60, 200, 10, 12, 20, 20, 11, 6, 12, 18, 35, 50, 55, 60, 15, 30, 60, 50, 80, 100, 140, 180, 10, 12, 20, 20, 11, 6, 12, 18, 35, 50, 55, 60, 15, 30, 60, 50, 80, 100, 140, 180, 30, 18, 32, 22, 45, 25, 20, 12, 70, 55, 80, 60, 65, 95, 130, 150, 180, 230, 220, 400, 15, 50, 35, 35, 40, 35, 30, 45, 70, 60, 85, 100, 90, 80, 150, 170, 190, 280, 250, 450, 12, 20, 25, 30, 40, 35, 35, 45, 45, 100, 25, 90, 30, 150, 200, 250, 200, 600, 200, 500, 10, 12, 20, 20, 11, 6, 12, 18, 35, 50, 55, 60, 15, 30, 60, 50, 80, 100, 140, 180, 10, 12, 20, 20, 11, 6, 12, 18, 35, 50, 55, 60, 15, 30, 60, 50, 80, 100, 140, 180]
const VALLEY_MAX = [18, 22, 35, 35, 20, 10, 22, 32, 60, 85, 95, 105, 28, 55, 100, 85, 140, 180, 240, 300]
const BY_STAR = [[0,1,2,3,4,5,6,7],[8,9,10,11,12,13],[14,15,16],[17,18],[19]]
static func star_of(sp: int) -> int:
	for star in BY_STAR.size():
		if sp % 20 in BY_STAR[star]: return maxi(star, sp / 20 - 5) if sp >= 120 else star      # 침식은 ★2, 오류는 ★3부터
	return 0
## 침식·오류 물고기의 원래 물고기와, 풍경으로 삼을 낚시터
static func base(sp: int) -> int: return 40 + sp % 20 if sp >= 120 else sp
static func scenery(sp: int) -> int: return 2 if sp >= 120 else sp / 20
## 머리가 왼쪽을 보게 그려진 타일 바다 그림
static func tile_art(sp: int) -> bool: return sp >= 40 and sp < 60 or sp >= 120
static func key(sp: int) -> String:
	return "r%d:s%02d" % [sp / 20, sp % 20]
static func region(sp: int) -> int: return sp / 20
static func by_star(area: int, star: int) -> Array:
	var out: Array = []
	if area < 0 or area > 5 or star < 0 or star > 4: return out
	for local in BY_STAR[star]: out.append(area * 20 + local)
	return out
static func migrate(records: Dictionary, counts: bool = false) -> bool:
	var changed := false
	for sp in 20:
		var old: String = NAMES[sp]
		if not records.has(old): continue
		var stable := key(sp)
		if not records.has(stable): records[stable] = records[old]
		elif records[stable] is Array and records[old] is Array:
			if counts:
				for g in mini(records[stable].size(),records[old].size()): records[stable][g] = maxi(int(records[stable][g]),int(records[old][g]))
			else:
				for g in records[old]:
					if g not in records[stable]: records[stable].append(g)
		elif records[stable] is float or records[stable] is int: records[stable] = maxf(float(records[stable]),float(records[old]))
		records.erase(old);changed = true
	return changed
