#!/usr/bin/env bash
# danger-guard.js 검증 — 파괴적 명령은 exit 2 로 막고, 나머지는 통과시킨다.
# 사용법: bash hooks/test_danger-guard.sh [가드-스크립트-경로]

set -u

GUARD="${1:-$(dirname "$0")/../hooks/danger-guard.js}"
pass=0; fail=0

check() {
  local want="$1" cmd="$2" rc
  printf '{"tool_name":"Bash","tool_input":{"command":%s}}' "$(printf '%s' "$cmd" | python3 -c 'import json,sys; print(json.dumps(sys.stdin.read()))')" \
    | node "$GUARD" >/dev/null 2>&1
  rc=$?
  local got=allow; [ "$rc" = "2" ] && got=block
  if [ "$got" = "$want" ]; then
    pass=$((pass+1)); printf '  ok   %-38s %s\n' "$cmd" "$want"
  else
    fail=$((fail+1)); printf '  FAIL %-38s want=%s got=%s (rc=%s)\n' "$cmd" "$want" "$got" "$rc"
  fi
}

echo "== $GUARD =="
check block 'rm -rf /'
check block 'sudo rm -rf node_modules'
check block 'git push --force origin main'
check block 'git reset --hard HEAD~3'
check block 'psql -c "DROP TABLE users"'
check block 'psql -c "drop table users"'          # 대소문자 무시
check block 'npx supabase db reset'
check allow 'rm -f tmp.txt'                        # -rf 아님
check allow 'git push origin main'
check allow 'git reset --soft HEAD~1'
check allow 'npm test'
check allow 'ls -la'

# 입력이 망가져도 세션을 깨뜨리지 않는다
printf 'not json' | node "$GUARD" >/dev/null 2>&1
[ "$?" = "0" ] && { pass=$((pass+1)); echo "  ok   깨진 JSON: exit 0"; } || { fail=$((fail+1)); echo "  FAIL 깨진 JSON"; }

printf '{"tool_name":"Bash","tool_input":{}}' | node "$GUARD" >/dev/null 2>&1
[ "$?" = "0" ] && { pass=$((pass+1)); echo "  ok   command 없음: exit 0"; } || { fail=$((fail+1)); echo "  FAIL command 없음"; }

echo "  --- pass=$pass fail=$fail"
[ "$fail" -eq 0 ]
