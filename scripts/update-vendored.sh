#!/usr/bin/env bash
# 흡수한 서드파티 스킬/훅을 업스트림에서 재fetch 한다.
# 로컬 수정은 덮어쓴다 — 실행 후 반드시 `git diff` 로 검토하고 테스트를 돌려라.
#
# 덮어쓰는 의도적 로컬 패치 (재적용 필요):
#   hooks/ponytail-mode-tracker.js   /harness: 접두어 처리 (hooks/ 테스트가 잡아준다)
#   hooks/ponytail-activate.js       statusline 설치 안내 제거 — 아래에서 그 스크립트를
#                                    안 받으므로 없는 파일을 가리킨다 (hooks/ 테스트가 잡아준다)
#   skills/ponytail-help/SKILL.md    업데이트 안내를 플러그인 방식으로 교체 + /harness: 접두어 주석
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"

# --- ponytail (MIT) -----------------------------------------------------------
RAW=https://raw.githubusercontent.com/DietrichGebert/ponytail/main

# statusline.{sh,ps1} 은 받지 않는다 — hooks.json 이 안 걸고, 런타임에 bash 를 남기지 않는다(Windows).
for f in activate config instructions mode-tracker runtime subagent; do
  curl -fsSL "$RAW/hooks/ponytail-$f.js" -o "$ROOT/hooks/ponytail-$f.js"
done
curl -fsSL "$RAW/LICENSE" -o "$ROOT/hooks/ponytail-LICENSE"

for s in ponytail ponytail-audit ponytail-debt ponytail-gain ponytail-help ponytail-review; do
  mkdir -p "$ROOT/skills/$s"
  curl -fsSL "$RAW/skills/$s/SKILL.md" -o "$ROOT/skills/$s/SKILL.md"
done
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

# --- taste-skill (MIT, leonxlnx) -----------------------------------------------
# 13개 중 2개만 쓴다. 나머지는 이미지 생성·스타일 프리셋·구버전이라 안 받는다.
# output-skill 은 특히 받지 마라 — "brevity 를 최적화하지 마라" 라서 ponytail 과 정면 충돌한다.
# 업스트림 디렉토리명과 SKILL 의 name: 이 달라, 여기서 name: 기준으로 맞춰 받는다.
TS=$(mktemp -d)
if git clone --depth 1 -q https://github.com/leonxlnx/taste-skill "$TS" 2>/dev/null; then
  cp "$TS/skills/taste-skill/SKILL.md"    "$ROOT/skills/design-taste-frontend/SKILL.md"
  cp "$TS/skills/redesign-skill/SKILL.md" "$ROOT/skills/redesign-existing-projects/SKILL.md"
  cp "$TS/LICENSE" "$ROOT/vendor/taste-skill-LICENSE"
  echo "taste-skill 갱신 완료"
else
  echo "SKIP: taste-skill clone 실패" >&2
fi
rm -rf "$TS"

# --- team-ai-toolkit (본인 소유) ------------------------------------------------
# 로컬 체크아웃에서 복사한다. 경로는 머신마다 다르므로 HARNESS_AX_SKILLS 로 넘긴다.
AX="${HARNESS_AX_SKILLS:-$ROOT/../ax-plugin/plugins/team-ai-toolkit/skills}"
if [ -d "$AX" ]; then
  # -en 판은 받지 않는다 — 한국어판과 같은 루브릭이고 설명문이 매 세션 컨텍스트를 먹는다.
  for s in improve-token-efficiency ai-readiness-cartography; do
    cp -R "$AX/$s" "$ROOT/skills/"
  done
  echo "team-ai-toolkit 스킬 갱신 완료"
else
  echo "SKIP: team-ai-toolkit 원본 없음 ($AX)" >&2
fi

find "$ROOT/skills" -name "__pycache__" -type d -exec rm -rf {} + 2>/dev/null || true

echo
echo "다음: python3 -m pytest tests/ && bash tests/test_tdd_guard.sh 로 로컬 패치 유실을 확인하고 git diff 를 검토하세요."
