#!/usr/bin/env bash
# Re-fetch the vendored ponytail (https://github.com/DietrichGebert/ponytail, MIT)
# into this plugin's hooks/ and skills/.
#
# Overwrites two deliberate local edits — restore them from git afterwards:
#   hooks/ponytail-mode-tracker.js   /harness: 접두어 처리 (테스트가 잡아준다)
#   skills/ponytail-help/SKILL.md    업데이트 안내를 이 스크립트로 교체
set -euo pipefail

RAW=https://raw.githubusercontent.com/DietrichGebert/ponytail/main
ROOT="$(cd "$(dirname "$0")/.." && pwd)"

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
echo "다음: python -m pytest hooks/ 로 로컬 패치 유실 여부를 확인하고, git diff 를 검토하세요."
