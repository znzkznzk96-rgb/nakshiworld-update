#!/bin/bash
# 공개 전 로컬 검증: CI와 같은 테스트(전체·네이티브·팩 검증)를 미리 돌려 실패를 한 번에 잡는다.
# game/ 은 기준 프로젝트 위에 덮는 변경분이라, 기준 전체 프로젝트(BASE)가 필요하다.
# 사용: BASE=/기준프로젝트 GODOT=/경로/Godot_v4.4.1-stable_linux.x86_64 bash automation/precheck.sh
set -u
ROOT=$(cd "$(dirname "$0")/.." && pwd)
GODOT=${GODOT:-/home/claude/tools/godot/Godot_v4.4.1-stable_linux.x86_64}
BASE=${BASE:-/home/claude/proj5}
WORK=${WORK:-/tmp/precheck}
PROJ=$WORK/project
rm -rf "$WORK" && mkdir -p "$WORK/out" "$PROJ"
cp -r "$BASE/." "$PROJ/" && cp -r "$ROOT/game/." "$PROJ/"
# 기준 프로젝트에만 있는 임시 실험·미리보기 스크립트는 가져오기 오류를 만들 수 있어 제외한다
for f in "$PROJ"/tests/*.gd; do [ -e "$ROOT/game/tests/$(basename "$f")" ] || rm -f "$f"; done
echo "== 1. 리소스 가져오기"
timeout 300 "$GODOT" --headless --path "$PROJ" --import > "$WORK/import.log" 2>&1 || true
timeout 240 "$GODOT" --headless --editor --path "$PROJ" --import >> "$WORK/import.log" 2>&1 || true
if grep -E 'SCRIPT ERROR:|Parse Error' "$WORK/import.log" | head -5 | grep .; then echo "FAIL import"; exit 1; fi
run_one() {
  t=$1; GODOT=$2; PROJ=$3; WORK=$4
  out=$(XDG_DATA_HOME=$(mktemp -d) timeout 150 xvfb-run -a "$GODOT" --headless --path "$PROJ" --script tests/$t.gd 2>&1)
  if echo "$out" | grep -qE "failures=\[\]" && ! echo "$out" | grep -qE "SCRIPT ERROR|Assertion failed|failures=\[[^]]"; then echo "ok   $t"; else echo "FAIL $t"; echo "$out" | grep -E "SCRIPT ERROR|Assertion|failures=\[[^]]" | head -3 | cut -c1-200 | sed 's/^/     /'; fi
}
export -f run_one
echo "== 2. 일반 테스트 $(wc -l < "$ROOT/automation/precheck_tests.txt")개"
xargs -P2 -I{} bash -c 'run_one {} "$0" "$1" "$2"' "$GODOT" "$PROJ" "$WORK" < "$ROOT/automation/precheck_tests.txt" | tee "$WORK/tests.txt" | grep -v "^ok"
out=$(XDG_DATA_HOME=$(mktemp -d) timeout 120 "$GODOT" --headless --path "$PROJ" --script tests/soldier_skill_cues_parity.gd -- "$PROJ/tests/soldier_skill_cues_baseline.json" verify 2>&1)
if echo "$out" | grep -q "failures=\[\]"; then echo "ok   soldier_skill_cues_parity"; else echo "FAIL soldier_skill_cues_parity (수치를 일부러 바꿨으면 기준 파일 갱신)"; fi | tee -a "$WORK/tests.txt" | grep -v "^ok"
echo "== 3. 네이티브 렌더 테스트"
for t in bundle_next_unlock_native_verify night_play_native_verify regional_night_native_verify tile107_native_verify valley_native_verify; do
  out=$(XDG_DATA_HOME=$(mktemp -d) timeout 150 xvfb-run -a "$GODOT" --audio-driver Dummy --rendering-method gl_compatibility --path "$PROJ" --script tests/$t.gd -- "$WORK/out/$t" 2>&1)
  if echo "$out" | grep -qE "failures=\[\]" && ! echo "$out" | grep -qE "SCRIPT ERROR|Assertion failed"; then echo "ok   $t"; else echo "FAIL $t"; echo "$out" | tail -3 | cut -c1-200 | sed 's/^/     /'; fi
done | tee -a "$WORK/tests.txt" | grep -v "^ok"
echo "== 4. 팩 내보내기와 팩 검증"
XDG_DATA_HOME=$(mktemp -d) timeout 400 "$GODOT" --headless --path "$PROJ" --export-pack Android "$WORK/full.pck" > "$WORK/export.log" 2>&1
mkdir -p "$WORK/packchk" && echo 'config_version=5' > "$WORK/packchk/project.godot"
VER=$(python3 -c 'import json;print(json.load(open("'"$ROOT"'/automation/release.json"))["name"])')
for t in art tile rift; do
  A="$WORK/full.pck"; [ $t = art ] && A="$WORK/full.pck $VER"
  out=$(XDG_DATA_HOME=$(mktemp -d) timeout 120 "$GODOT" --headless --path "$WORK/packchk" --script "$ROOT/automation/verify_packed_$t.gd" -- $A 2>&1)
  if echo "$out" | grep -qE "VERIFY failures=\[\]" && ! echo "$out" | grep -qE "SCRIPT ERROR|Assertion failed|ERROR:"; then echo "ok   packed_$t"; else echo "FAIL packed_$t"; echo "$out" | tail -3 | cut -c1-200 | sed 's/^/     /'; fi
done | tee -a "$WORK/tests.txt" | grep -v "^ok"
echo "== 결과"
if grep -q "^FAIL" "$WORK/tests.txt"; then echo "실패 $(grep -c '^FAIL' "$WORK/tests.txt")건 — 위 목록을 모두 고친 뒤 검증 요청"; exit 1; else echo "전부 통과 $(grep -c '^ok' "$WORK/tests.txt")건 — 검증 요청해도 됩니다"; fi
