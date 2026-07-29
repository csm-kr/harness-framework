#!/usr/bin/env bash
# weekly-check.js 검증 — 타임스탬프 경과에 따른 제안 출력/침묵을 확인한다.
# 사용법: bash hooks/test_weekly-check.sh [훅-스크립트-경로]

set -u

HOOK="${1:-$(dirname "$0")/../hooks/weekly-check.js}"
pass=0; fail=0

# 새 프로젝트 디렉토리를 만들고, 인자가 있으면 그 일수만큼 과거로 타임스탬프를 심는다.
setup() {
  local days_ago="${1:-}"
  P=$(mktemp -d)
  mkdir -p "$P/.claude"
  if [ -n "$days_ago" ]; then
    printf '%s' "$(( $(date +%s) - days_ago * 86400 ))" > "$P/.claude/.harness-weekly"
  fi
}

check() {
  local want="$1" desc="$2" out got
  out=$(CLAUDE_PROJECT_DIR="$P" node "$HOOK" 2>/dev/null)
  case "$out" in
    "")                     got=silent ;;
    *improve-token-efficiency*) got=suggest ;;
    *)                      got="?? $out" ;;
  esac
  if [ "$got" = "$want" ]; then
    pass=$((pass+1)); printf '  ok   %-42s %s\n' "$desc" "$want"
  else
    fail=$((fail+1)); printf '  FAIL %-42s want=%s got=%s\n' "$desc" "$want" "$got"
  fi
  rm -rf "$P"
}

# 파일 내용을 따로 검사해야 하는 케이스용 (check 가 $P 를 지우므로 분리)
stamp_of() { cat "$P/.claude/.harness-weekly" 2>/dev/null; }

# 1/0 을 돌려주는 술어들. $(case ...) 은 패턴의 ')' 가 명령 치환을 닫아버리므로 함수로 뺀다.
is_suggest() { case "$1" in *improve-token-efficiency*) return 0 ;; *) return 1 ;; esac; }
is_number()  { case "$1" in ''|*[!0-9]*) return 1 ;; *) return 0 ;; esac; }
yn() { if "$@"; then echo 1; else echo 0; fi; }

assert() {
  local cond="$1" desc="$2"
  if [ "$cond" = "1" ]; then
    pass=$((pass+1)); printf '  ok   %s\n' "$desc"
  else
    fail=$((fail+1)); printf '  FAIL %s\n' "$desc"
  fi
}

echo "== $HOOK =="

# 1. 첫 실행 — 조용히 타임스탬프만 만든다 (설치 직후 방해 금지)
setup
out=$(CLAUDE_PROJECT_DIR="$P" node "$HOOK" 2>/dev/null)
assert "$([ -z "$out" ] && echo 1 || echo 0)" "첫 실행: 출력 없음"
assert "$([ -f "$P/.claude/.harness-weekly" ] && echo 1 || echo 0)" "첫 실행: 타임스탬프 생성"
rm -rf "$P"

# 2. 방금 안내함 — 조용
setup 0
check silent "0일 경과"

# 3. 6일 — 아직 조용 (경계 바로 아래)
setup 6
check silent "6일 경과 (기본 주기 7일 미만)"

# 4. 7일 — 제안
setup 7
check suggest "7일 경과 (경계)"

# 5. 30일 — 제안
setup 30
check suggest "30일 경과"

# 6. 제안 후 타임스탬프가 갱신돼 연속으로 두 번 뜨지 않는다
setup 30
CLAUDE_PROJECT_DIR="$P" node "$HOOK" >/dev/null 2>&1
out=$(CLAUDE_PROJECT_DIR="$P" node "$HOOK" 2>/dev/null)
assert "$([ -z "$out" ] && echo 1 || echo 0)" "제안 직후 재실행: 조용 (타임스탬프 갱신됨)"
rm -rf "$P"

# 7. 주기 조정 — HARNESS_WEEKLY_DAYS=1 이면 2일 경과에도 제안
setup 2
out=$(CLAUDE_PROJECT_DIR="$P" HARNESS_WEEKLY_DAYS=1 node "$HOOK" 2>/dev/null)
assert "$(yn is_suggest "$out")" "HARNESS_WEEKLY_DAYS=1: 2일에 제안"
rm -rf "$P"

# 8. 손상된 타임스탬프 — 죽지 않고 조용히 복구
setup
printf 'garbage' > "$P/.claude/.harness-weekly"
out=$(CLAUDE_PROJECT_DIR="$P" node "$HOOK" 2>/dev/null); rc=$?
assert "$([ "$rc" = "0" ] && [ -z "$out" ] && echo 1 || echo 0)" "손상된 타임스탬프: exit 0, 출력 없음"
assert "$(yn is_number "$(stamp_of)")" "손상된 타임스탬프: 숫자로 복구"
rm -rf "$P"

# 9. CLAUDE_PROJECT_DIR 없음 — 세션을 깨뜨리지 않는다
out=$(env -u CLAUDE_PROJECT_DIR node "$HOOK" 2>/dev/null); rc=$?
assert "$([ "$rc" = "0" ] && [ -z "$out" ] && echo 1 || echo 0)" "CLAUDE_PROJECT_DIR 없음: exit 0, 출력 없음"

# 10. 제안 출력이 SessionStart 규약(JSON additionalContext)을 지킨다
setup 30
out=$(CLAUDE_PROJECT_DIR="$P" node "$HOOK" 2>/dev/null)
assert "$(printf '%s' "$out" | python3 -c '
import json,sys
try:
    d=json.load(sys.stdin)
    o=d["hookSpecificOutput"]
    print(1 if o["hookEventName"]=="SessionStart" and "ai-readiness-cartography" in o["additionalContext"] else 0)
except Exception:
    print(0)')" "제안 출력: 유효한 SessionStart JSON"
rm -rf "$P"

echo "  --- pass=$pass fail=$fail"
[ "$fail" -eq 0 ]
