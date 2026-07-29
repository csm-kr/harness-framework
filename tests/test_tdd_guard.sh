#!/usr/bin/env bash
# tdd-guard.sh 검증 — 실제 hook JSON 을 파이프해 allow/deny 를 확인한다.
# 사용법: bash hooks/test_tdd_guard.sh [가드-스크립트-경로]  (.sh / .js 모두 가능)

set -u

GUARD="${1:-$(dirname "$0")/../hooks/tdd-guard.js}"
FIX=$(mktemp -d)
trap 'rm -rf "$FIX"' EXIT

mkdir -p "$FIX/src" "$FIX/tests" "$FIX/packages/web/src" "$FIX/packages/api/src"

# 패키지 매니페스트 (루트 = 단일 패키지, packages/* = 모노레포 하위 패키지)
echo '{}' > "$FIX/package.json"
echo '{}' > "$FIX/packages/web/package.json"
echo '{}' > "$FIX/packages/api/package.json"

: > "$FIX/src/utils.ts";   : > "$FIX/src/utils.test.ts"   # 코로케이션
: > "$FIX/src/foo.ts"                                     # 테스트 없음
: > "$FIX/src/latest.ts"                                  # 'latest' 부분 문자열 함정
: > "$FIX/src/central.ts"; : > "$FIX/tests/central.test.ts"
: > "$FIX/packages/web/src/shared.ts"                     # web 엔 테스트 없음
: > "$FIX/packages/api/src/shared.ts"; : > "$FIX/packages/api/src/shared.test.ts"
: > "$FIX/packages/web/src/central2.ts"; : > "$FIX/tests/central2.test.ts"
: > "$FIX/src/mod.py";     : > "$FIX/tests/test_mod.py"
: > "$FIX/src/nomod.py"
# 하이픈 구현체 ↔ 언더스코어 테스트. 파이썬 테스트 모듈은 하이픈을 못 쓰므로 이 조합이 표준이다.
: > "$FIX/src/my-mod.js";  : > "$FIX/tests/test_my_mod.py"
: > "$FIX/src/no_pair.js"

# PROJECT_ROOT 바깥 파일 (플러그인/외부 레포 편집) — 탐색 루트는 그 파일의 디렉터리
OUT=$(mktemp -d)
trap 'rm -rf "$FIX" "$OUT"' EXIT
mkdir -p "$OUT/scripts"
: > "$OUT/scripts/ext.py"; : > "$OUT/scripts/test_ext.py"
: > "$OUT/scripts/bare.py"

pass=0; fail=0

# 구현체 디스패치 — 같은 케이스를 bash 판·Node 판에 그대로 돌려 동작 동일성을 확인한다.
run_guard() {
  case "$GUARD" in
    *.js) node "$GUARD" ;;
    *)    bash "$GUARD" ;;
  esac
}
GUARD_EXT="${GUARD##*.}"

check() {
  local want="$1" rel="$2" out got path
  case "$rel" in /*) path="$rel" ;; *) path="$FIX/$rel" ;; esac
  out=$(printf '{"tool_name":"Write","tool_input":{"file_path":"%s"}}' "$path" \
        | CLAUDE_PROJECT_DIR="$FIX" run_guard 2>/dev/null)
  case "$out" in
    *permissionDecision*deny*) got=deny ;;
    "")                        got=allow ;;
    *)                         got="?? $out" ;;
  esac
  if [ "$got" = "$want" ]; then
    pass=$((pass+1)); printf '  ok   %-34s %s\n' "$rel" "$want"
  else
    fail=$((fail+1)); printf '  FAIL %-34s want=%s got=%s\n' "$rel" "$want" "$got"
  fi
}

echo "== $GUARD =="
check allow src/utils.ts                  # 옆에 테스트 있음
check deny  src/foo.ts                    # 테스트 없음
check deny  src/latest.ts                 # 'latest' 를 테스트 파일로 오인하면 안 됨
check allow src/central.ts                # 루트 tests/ 에 테스트 있음
check deny  packages/web/src/shared.ts    # 이웃 패키지의 동명 테스트는 인정 안 함
check allow packages/api/src/shared.ts    # 자기 패키지에 테스트 있음
check allow packages/web/src/central2.ts  # 루트 tests/ 중앙 배치는 인정
check allow src/utils.test.ts             # 테스트 파일 자체는 통과
check allow src/mod.py                    # tests/test_mod.py
check deny  src/nomod.py                  # 파이썬 테스트 없음
check allow src/my-mod.js                 # test_my_mod.py — 하이픈↔언더스코어 정규화
check deny  src/no_pair.js                # 정규화해도 짝이 없으면 차단
check allow "$OUT/scripts/ext.py"         # 레포 밖 파일: 옆의 test_ext.py 를 인정
check deny  "$OUT/scripts/bare.py"        # 레포 밖 파일도 테스트 없으면 차단

# --- 프로젝트 오버라이드 위임 -------------------------------------------------
# 플러그인이 소유한 가드는 스택별로 못 고치므로, 프로젝트가 자기 것을 두면 그쪽에 넘긴다.
mkdir -p "$FIX/.claude/hooks"
OVERRIDE="$FIX/.claude/hooks/tdd-guard.$GUARD_EXT"

# 무조건 deny 하는 가짜 가드 — 원래 allow 였을 파일이 deny 로 뒤집히면 위임된 것이다.
if [ "$GUARD_EXT" = "js" ]; then
  cat > "$OVERRIDE" <<'STUB'
#!/usr/bin/env node
process.stdout.write(JSON.stringify({hookSpecificOutput:{permissionDecision:"deny"}}));
STUB
else
  cat > "$OVERRIDE" <<'STUB'
#!/usr/bin/env bash
cat >/dev/null
printf '{"hookSpecificOutput":{"permissionDecision": "deny"}}'
STUB
fi
chmod +x "$OVERRIDE"
check deny src/utils.ts                   # 옆에 테스트가 있어도 프로젝트 가드가 막으면 deny

# 프로젝트 가드가 이 가드의 사본이면 서로 exec 하며 무한 재귀할 수 있다.
cp "$GUARD" "$OVERRIDE"
check allow src/utils.ts                  # 재귀 없이 사본이 정상 판정
check deny  src/foo.ts

echo "  --- pass=$pass fail=$fail"
[ "$fail" -eq 0 ]
