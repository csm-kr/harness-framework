# harness-framework

> Claude Code 플러그인. 문서를 정본으로 삼아 기획→설계→구현을 phase·step 으로 쪼개 비대화형으로 실행하는 스펙 주도 개발 하니스.

**이 파일은 이 레포(플러그인 소스)를 개발할 때의 규칙이다.** 사용자 프로젝트에 배포되는 라우터는 `template/CLAUDE.md` 다 — 둘을 헷갈리지 마라.

## 이 레포의 3개 영역

| 영역 | 경로 | 성격 |
|---|---|---|
| **플러그인 본체** | `.claude-plugin/` · `skills/` · `hooks/` | Claude Code 가 로드하는 것. 여기 것은 사용자 프로젝트에 복사되지 않는다 |
| **배포 템플릿** | `template/` | `/harness:init` 이 사용자 프로젝트로 복사하는 것 |
| **레포 자체** | `README.md` · 이 파일 · `scripts/` · `.claude/` | 아무 데도 안 간다 |

- CRITICAL: **`template/` 안의 파일은 "남의 프로젝트 것"이다.** 여기에 harness 자신의 내용을 쓰지 마라. 이유: 그대로 복사되어 사용자 프로젝트를 오염시킨다.
- CRITICAL: **`template/` 밖의 파일은 사용자에게 가지 않는다.** 사용자 프로젝트에 있어야 할 것을 여기 두지 마라. 이유: `/harness:init` 이 복사하지 않아 워크플로우가 깨진다.
- 플러그인이 못 하는 것 둘 — ① `permissions.deny` 는 프로젝트 `settings.json` 전용(`template/.claude/settings.json`) ② 파일 복사는 플러그인이 안 해준다(`/harness:init` 담당).

## 스택

- Python 3 (표준 라이브러리만) — `template/scripts/execute.py`
- Node — 훅 전부 (`hooks/*.js`). mac·Ubuntu·Windows 를 한 벌로 지원하려면 bash 를 쓰면 안 된다
- Node — vendored ponytail 훅 (`hooks/ponytail-*.js`)
- 테스트: pytest + 셸 스크립트

## 개발 프로세스

- CRITICAL: 구현 전 실패하는 테스트를 먼저 작성한다(TDD). 훅 자신도 예외가 아니다 — `tests/test_tdd_guard.sh` 참조.
- 테스트는 `tests/` 에 둔다. `hooks/` 안에 두면 플러그인 배포물에 그대로 실려 간다.
- 커밋 메시지는 conventional commits (`feat:`, `fix:`, `docs:`, `chore:`, `refactor:`).
- vendored 코드(`hooks/ponytail-*`, 흡수한 서드파티 스킬)는 직접 고치지 말고 `scripts/update-vendored.sh` 로 재fetch 한다. 불가피한 로컬 패치는 스크립트 상단에 명시한다.

## 명령어

```bash
python3 -m pytest tests/ template/scripts/ .claude/hooks/   # 파이썬 테스트
bash tests/test_tdd_guard.sh                                # TDD 가드 검증
bash tests/test_danger-guard.sh                             # 위험 명령 차단 검증
bash tests/test_weekly-check.sh                             # 주간 점검 훅 검증
claude plugin marketplace update harness-framework          # 플러그인 캐시 갱신
claude plugin list                                          # 로드 상태 확인 (✔ enabled 여야 한다)
bash scripts/update-vendored.sh                             # 흡수한 서드파티 스킬·훅 갱신
```

> 플러그인을 고친 뒤에는 **반드시 `claude plugin list` 로 `✔ enabled` 를 확인한다.** manifest 오류는 조용히 플러그인 전체를 로드에서 제외한다.
