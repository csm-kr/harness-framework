---
name: onboard
description: harness 를 쓰기 위한 사용자 환경을 세팅한다 — 글로벌 CLAUDE.md(~/.claude/CLAUDE.md) 설치·병합, claude-md-management 플러그인 설치, CLAUDE.md 정기 감사 루틴(cron) 등록. "온보딩", "글로벌 CLAUDE.md 세팅", "전역 규칙 설치", "새 머신 세팅", "onboard" 요청 시 사용. 프로젝트 CLAUDE.md 가 아니라 사용자 전역 환경을 다룬다.
---

harness 사용자의 **전역 환경**을 세팅한다. 프로젝트 골격(정본 `docs/`·step 실행·가드 훅)은
`harness` 스킬이 담당한다 — 여기선 건드리지 않는다.

세 가지를 세팅한다:

| # | 세팅 | 결과 |
|---|---|---|
| 1 | 글로벌 `~/.claude/CLAUDE.md` | 모든 프로젝트에 적용되는 엔지니어링 규칙 |
| 2 | `claude-md-management` 플러그인 | CLAUDE.md 감사·개선 스킬 |
| 3 | CLAUDE.md 정기 감사 루틴 | CLAUDE.md 가 코드와 어긋나는 걸 주기적으로 잡아 PR |

## 원칙

- **기존 설정을 확인 없이 덮어쓰지 않는다.** 백업 → 차이 제시 → 사용자 선택 순서를 지킨다.
- **사용자가 이미 쓰던 개인 규칙은 보존한다.** 템플릿이 우선이 아니다.
- 각 단계는 **건너뛸 수 있다.** 시작할 때 무엇을 할지 알리고, 원하지 않는 단계는 넘어간다.

---

## 1. 글로벌 CLAUDE.md

템플릿: `${CLAUDE_PLUGIN_ROOT}/skills/onboard/global-rules.md`
(경로가 안 풀리면 `find ~/.claude/plugins -path "*onboard/global-rules.md" | head -1`)

```bash
ls -la ~/.claude/CLAUDE.md 2>/dev/null || echo "NONE"
```

**없으면** — 템플릿을 `~/.claude/CLAUDE.md` 로 복사한다.

**있으면** — 먼저 백업한다:

```bash
cp ~/.claude/CLAUDE.md ~/.claude/CLAUDE.md.bak
```

기존 파일을 읽고 템플릿과 비교해 한국어로 보고한다: **기존에만 있는 규칙**(보존 대상) ·
**템플릿에만 있는 규칙**(추가 대상) · **충돌하는 규칙**(예: 응답 언어, 테스트 정책).
충돌이 있으면 어느 쪽을 택할지 묻는다. 그리고 하나를 고르게 한다:

| 선택 | 결과 |
|---|---|
| **병합** (권장) | 기존 개인 규칙 유지 + 템플릿의 빠진 항목 추가. 충돌은 사용자 선택대로 |
| **덮어쓰기** | 템플릿으로 교체 (백업은 `.bak` 에 남음) |
| **건너뛰기** | 그대로 둔다 |

쓴 뒤 `wc -l ~/.claude/CLAUDE.md` 로 확인한다.
**다음 세션부터 적용된다** — 현재 세션에는 반영되지 않는다는 걸 반드시 알린다.

---

## 2. claude-md-management 플러그인

CLAUDE.md 를 감사·개선하는 스킬(`claude-md-improver`, `revise-claude-md`)을 제공한다.

```bash
claude plugin list 2>&1 | grep -q claude-md-management && echo INSTALLED || echo MISSING
```

`MISSING` 이면 설치를 제안하고, 동의하면:

```bash
claude plugin install claude-md-management@claude-plugins-official
```

설치 후 `claude plugin list` 로 enabled 상태를 확인한다.

---

## 3. CLAUDE.md 정기 감사 루틴

CLAUDE.md 는 코드가 움직이면 조용히 낡는다(옮겨진 경로, 사라진 명령어). 주기적으로 감사해 PR 을 올린다.

**먼저 제약을 설명한다:**

- 루틴은 **Anthropic 클라우드**에서 돈다 — 로컬 파일과 로컬 환경변수는 볼 수 없다.
  따라서 **대상은 GitHub 레포의 `CLAUDE.md`** 다. 글로벌 `~/.claude/CLAUDE.md` 는 대상이 될 수 없다.
- GitHub 레포 접근이 필요하다. 안 되면 `/web-setup` 또는 Claude GitHub App 설치가 선행돼야 한다.
- 클라우드 세션에는 로컬에 설치한 플러그인이 없다. 그래서 프롬프트에 감사 기준을 통째로 넣는다.

**설정 (기본값 — 사용자가 바꾸고 싶어하면 바꾼다):**

| 항목 | 기본값 |
|---|---|
| 대상 | 현재 프로젝트의 GitHub 레포 (`git remote get-url origin` 로 확인) |
| 주기 | 주 1회, 월요일 09:00 KST = `0 0 * * 1` (UTC) |
| 결과 | 브랜치 + PR (자동 머지 안 함) |
| 모델 | `claude-sonnet-5` |

**프롬프트**는 `${CLAUDE_PLUGIN_ROOT}/skills/onboard/claude-md-audit-prompt.md` 를 읽어
`{REPO}` 만 치환해 쓴다. 줄여 쓰지 마라 — 클라우드 세션은 맥락 없이 시작한다.

**등록**: `schedule` 스킬로 위 설정의 루틴을 만든다.
`schedule` 스킬을 못 쓰는 환경이면, 대신 로컬 스케줄을 안내한다(macOS `launchd`, Linux `cron`):

```bash
# 예시 — 매주 월요일 09:00 로컬, 레포에서 실행
claude -p "$(cat <claude-md-audit-prompt.md 경로>)" --permission-mode acceptEdits
```

만든 뒤 루틴 URL(`https://claude.ai/code/routines/{ID}`)을 사용자에게 준다.

---

## 4. 마무리 보고

한국어로, 실제로 한 것만 보고한다:

- 단계별 **한 것 / 건너뛴 것**과 그 이유
- 글로벌 CLAUDE.md: 경로·줄 수·백업 위치, 보존한 규칙 / 추가한 규칙
- 루틴: ID·주기(한국 시간으로 환산해서)·대상 레포·URL
- **다음 세션부터 적용**된다는 안내
- 이어서 프로젝트를 harness 방식으로 시작하려면 `harness` 스킬로 넘어갈 수 있다는 안내 (강요하지 않는다)
