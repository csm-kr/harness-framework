#!/usr/bin/env bash
# 흡수한 서드파티 스킬/훅을 업스트림에서 재fetch 한다.
# 로컬 수정은 덮어쓴다 — 실행 후 반드시 `git diff` 로 검토하고 테스트를 돌려라.
#
# 덮어쓰는 의도적 로컬 패치 (재적용 필요):
#   hooks/ponytail-mode-tracker.js   /harness: 접두어 처리 (hooks/ 테스트가 잡아준다)
#   skills/ponytail-help/SKILL.md    업데이트 안내를 이 스크립트로 교체
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"

# --- ponytail (MIT) -----------------------------------------------------------
RAW=https://raw.githubusercontent.com/DietrichGebert/ponytail/main

for f in activate config instructions mode-tracker runtime subagent statusline.sh statusline.ps1; do
  case "$f" in *.sh|*.ps1) n="ponytail-$f" ;; *) n="ponytail-$f.js" ;; esac
  curl -fsSL "$RAW/hooks/$n" -o "$ROOT/hooks/$n"
done
curl -fsSL "$RAW/LICENSE" -o "$ROOT/hooks/ponytail-LICENSE"

for s in ponytail ponytail-audit ponytail-debt ponytail-gain ponytail-help ponytail-review; do
  mkdir -p "$ROOT/skills/$s"
  curl -fsSL "$RAW/skills/$s/SKILL.md" -o "$ROOT/skills/$s/SKILL.md"
done
chmod +x "$ROOT/hooks/ponytail-statusline.sh"
echo "ponytail 갱신 완료."

# --- claude-md-management (Apache 2.0) ----------------------------------------
# 로컬 플러그인 캐시에서 복사한다. 없으면 먼저:
#   claude plugin install claude-md-management@claude-plugins-official
CMM=$(find ~/.claude/plugins/cache -type d -name "claude-md-management" -maxdepth 3 2>/dev/null | head -1)
CMM=$(find "${CMM:-/nonexistent}" -maxdepth 1 -mindepth 1 -type d 2>/dev/null | sort -V | tail -1)
if [ -n "${CMM:-}" ] && [ -d "$CMM" ]; then
  cp -R "$CMM/skills/claude-md-improver" "$ROOT/skills/"
  cp "$CMM/commands/revise-claude-md.md" "$ROOT/commands/"
  cp "$CMM/LICENSE" "$ROOT/vendor/claude-md-management-LICENSE"
  echo "claude-md-management 갱신 완료 ($CMM)"
else
  echo "SKIP: claude-md-management 캐시 없음 — claude plugin install 후 다시 실행" >&2
fi

# --- team-ai-toolkit (본인 소유) ------------------------------------------------
AX=/Users/sungmincho_mac/Desktop/ax-plugin/plugins/team-ai-toolkit/skills
if [ -d "$AX" ]; then
  for s in improve-token-efficiency ai-readiness-cartography ai-readiness-cartography-en; do
    cp -R "$AX/$s" "$ROOT/skills/"
  done
  echo "team-ai-toolkit 스킬 갱신 완료"
else
  echo "SKIP: team-ai-toolkit 원본 없음 ($AX)" >&2
fi

find "$ROOT/skills" -name "__pycache__" -type d -exec rm -rf {} + 2>/dev/null || true

echo
echo "다음: python3 -m pytest hooks/ && bash hooks/test_tdd_guard.sh 로 로컬 패치 유실을 확인하고 git diff 를 검토하세요."
