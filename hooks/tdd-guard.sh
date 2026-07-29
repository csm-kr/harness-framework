#!/usr/bin/env bash
# TDD Guard Hook — PreToolUse[Edit|Write|apply_patch]
# Blocks implementation edits when no corresponding test file exists.
#
# Based on:
# https://github.com/jha0313/YOUTUBE/blob/main/harness_demo/scripts/hooks/tdd-guard.sh
#
# 병합 개선판:
# - Claude Code(Edit/Write)의 file_path + Codex(apply_patch)의 command 패치 파싱 모두 지원
# - 대상 언어: ts/tsx/js/jsx/mjs + Python(.py)
# - 테스트 탐색: 위치 하드코딩 대신 find (이름/케밥케이스 매칭) — 어떤 레포 구조든 동작
#   범위는 파일이 속한 패키지 루트 + 레포 루트 tests/ 로 한정 (모노레포 동명 테스트 오탐 방지)
# - 테스트 파일 skip 패턴을 정확한 형태로 제한 (latest.ts 같은 오탐 방지)

set -u

# 이 가드는 플러그인이 소유하므로 프로젝트가 직접 고칠 수 없다(고쳐도 업데이트 때 유실된다).
# 스택별로 구현 확장자·테스트 배치가 다르니, 프로젝트가 자기 가드를 두면 그쪽에 넘긴다.
# TDD_GUARD_DELEGATED: 프로젝트 가드가 이 파일의 사본일 때 서로 exec 하며 무한 재귀하는 것을 막는다.
if [ -z "${TDD_GUARD_DELEGATED:-}" ] && [ -x "${CLAUDE_PROJECT_DIR:-}/.claude/hooks/tdd-guard.sh" ]; then
  export TDD_GUARD_DELEGATED=1
  exec "${CLAUDE_PROJECT_DIR}/.claude/hooks/tdd-guard.sh"
fi

INPUT=$(cat)

if [ -z "$INPUT" ]; then
  exit 0
fi

# Pick a working Python. On Windows, `python3` may resolve to the Microsoft Store
# stub (App Execution Alias) which does nothing; fall back to `python` if so.
PYBIN=python3
"$PYBIN" -c '' >/dev/null 2>&1 || PYBIN=python
export PYTHONIOENCODING=utf-8  # ensure the (Korean) deny reason is emitted as UTF-8

PROJECT_ROOT="${CLAUDE_PROJECT_DIR:-$(git rev-parse --show-toplevel 2>/dev/null || pwd)}"

deny() {
  local reason="$1"
  "$PYBIN" - "$reason" <<'PY'
import json
import sys

print(json.dumps({
    "hookSpecificOutput": {
        "hookEventName": "PreToolUse",
        "permissionDecision": "deny",
        "permissionDecisionReason": sys.argv[1],
    }
}, ensure_ascii=False))
PY
}

PATHS=$(
  "$PYBIN" - "$INPUT" <<'PY'
import json
import re
import sys

try:
    payload = json.loads(sys.argv[1])
except Exception:
    sys.exit(0)

tool_input = payload.get("tool_input") or {}
items = []

for key in ("file_path", "path", "filename"):
    value = tool_input.get(key)
    if isinstance(value, str) and value:
        items.append(("update", value))

command = tool_input.get("command") or tool_input.get("cmd") or ""
if isinstance(command, str):
    for line in command.splitlines():
        match = re.match(r"^\*\*\* (Add|Update|Delete) File: (.+)$", line)
        if match:
            items.append((match.group(1).lower(), match.group(2).strip()))
            continue
        match = re.match(r"^\*\*\* Move to: (.+)$", line)
        if match:
            items.append(("update", match.group(1).strip()))

seen = set()
for action, path in items:
    key = (action, path)
    if key in seen:
        continue
    seen.add(key)
    print(f"{action}\t{path}")
PY
)

if [ -z "$PATHS" ]; then
  exit 0
fi

# 편집 파일에서 위로 올라가며 가장 가까운 패키지 매니페스트를 찾는다.
# 모노레포에서 이웃 패키지의 동명 테스트를 자기 테스트로 오인하지 않게 탐색 범위를 좁힌다.
package_root_for() {
  local dir
  dir=$(dirname "$1")
  while [ -n "$dir" ] && [ "$dir" != "/" ] && [ "$dir" != "." ]; do
    if [ -f "$dir/package.json" ] || [ -f "$dir/pyproject.toml" ] \
       || [ -f "$dir/Cargo.toml" ] || [ -f "$dir/go.mod" ]; then
      printf '%s' "$dir"
      return
    fi
    [ "$dir" = "$PROJECT_ROOT" ] && break
    dir=$(dirname "$dir")
  done
  # 매니페스트를 못 찾은 경우: 레포 안이면 레포 루트, 레포 밖(플러그인·외부 경로)이면
  # 그 파일의 디렉터리 — PROJECT_ROOT 로 되돌리면 옆에 둔 테스트를 못 본다.
  case "$1" in
    "$PROJECT_ROOT"/*) printf '%s' "$PROJECT_ROOT" ;;
    *)                 printf '%s' "$(dirname "$1")" ;;
  esac
}

has_test_for() {
  local file_path="$1" base_name kebab pkg_root
  base_name=$(basename "$file_path")
  base_name="${base_name%.*}"
  # CamelCase → kebab-case (예: MomentDateDialog → moment-date-dialog)
  kebab=$(printf '%s' "$base_name" \
    | sed -E 's/([a-z0-9])([A-Z])/\1-\2/g; s/([A-Z]+)([A-Z][a-z])/\1-\2/g' \
    | tr '[:upper:]' '[:lower:]')

  # 탐색 범위: 해당 패키지 + (하위 패키지일 때) 레포 루트의 중앙 tests/
  pkg_root=$(package_root_for "$file_path")
  local roots=("$pkg_root")
  if [ "$pkg_root" != "$PROJECT_ROOT" ] && [ -d "$PROJECT_ROOT/tests" ]; then
    roots+=("$PROJECT_ROOT/tests")
  fi

  find "${roots[@]}" \
    \( -name node_modules -o -name .git -o -name .next -o -name dist -o -name build \
       -o -name .venv -o -name __pycache__ \) -prune \
    -o -type f \
    \( -name "${base_name}.test.*" -o -name "${base_name}.spec.*" \
       -o -name "test_${base_name}.*" -o -name "${base_name}_test.*" \
       -o -name "${kebab}.test.*" -o -name "${kebab}.spec.*" \) \
    -print -quit 2>/dev/null | grep -q .
}

while IFS=$'\t' read -r action file_path; do
  [ -z "$file_path" ] && continue
  [ "$action" = "delete" ] && continue

  base=$(basename "$file_path")

  # 테스트 파일 자체는 허용 — 정확한 패턴만 매칭 (latest.ts, contest.tsx 오탐 방지)
  case "$base" in
    *.test.*|*.spec.*|test_*|*_test.*|conftest.py) continue ;;
  esac
  case "$file_path" in
    */__tests__/*|*/tests/*|*/test/*) continue ;;
  esac

  # 설정/문서/스타일 등 비구현 파일 허용
  case "$file_path" in
    *.json|*.css|*.scss|*.md|*.yml|*.yaml|*.env*|*.config.*|*tailwind*|*postcss*|*next.config*|*tsconfig*) continue ;;
  esac

  case "$file_path" in
    */types/*|*/types.ts|*.d.ts) continue ;;
  esac

  # Next.js 특수 파일 — 테스트 없이 두는 게 관례
  case "$file_path" in
    */layout.tsx|*/layout.ts|*/page.tsx|*/page.ts|*/loading.tsx|*/error.tsx|*/not-found.tsx|*/globals.css) continue ;;
  esac

  # Python 관례상 테스트 없이 두는 파일
  case "$base" in
    __init__.py|setup.py) continue ;;
  esac

  case "$file_path" in
    *.ts|*.tsx|*.js|*.jsx|*.mjs|*.py)
      if ! has_test_for "$file_path"; then
        base_name="${base%.*}"
        deny "TDD GUARD: '${base_name}'에 대한 테스트 파일이 존재하지 않습니다. 구현 코드를 작성하기 전에 테스트를 먼저 작성하세요. (예: ${base_name}.test.ts 또는 test_${base_name}.py)"
        exit 0
      fi
      ;;
  esac
done <<< "$PATHS"

exit 0
