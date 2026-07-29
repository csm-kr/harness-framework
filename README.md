# Harness Framework

> 문서를 **정본(source of truth)**으로 삼아, 기획→설계→구현을 **phase·step 단위로 쪼개** Claude 에게 비대화형으로 실행시키는 스펙 주도 개발 하니스. **Claude Code 플러그인**으로 배포된다.

각 step 은 독립된 Claude 세션에서 실행되고, 정본 문서와 가드 훅이 매 step 에 주입되어 **맥락 유실·규칙 이탈·검증 누락**을 구조적으로 막는다.

---

## 🚀 설치 — 그 프로젝트에서만

```bash
cd my-project
claude plugin marketplace add csm-kr/harness-framework --scope project
claude plugin install harness@harness-framework -s project
```

`-s project` 는 `.claude/settings.json` 에 기록되므로 **레포를 클론한 팀원은 아무것도 안 해도 붙는다.**
개인용으로만 쓰려면 `-s local` (`.claude/settings.local.json`, gitignore 대상).
`-s user` 는 모든 프로젝트에 붙는다 — ponytail 룰셋이 따라다니므로 권장하지 않는다.

설치 후 새 Claude 세션에서:

```
/harness:init          # 골격 주입 (프로젝트당 1회)
/harness:harness       # A~F 워크플로우
```

> **`/harness:init` 을 건너뛰지 마라.** 플러그인은 **스킬과 훅만** 준다 — 파일은 복사하지 않는다.
> `docs/` 정본도 `scripts/execute.py` 도 없는 상태에서 워크플로우를 시작하면 B 단계에서 멈춘다.

설치 확인:

```bash
claude plugin list          # harness@harness-framework 가 ✔ enabled 여야 한다
claude plugin details harness
```

---

## 핵심 아이디어

1. **문서 = 정본.** 요구사항·아키텍처·규칙을 `docs/` 에 두고, `CLAUDE.md` 는 그 위의 **얇은 라우터**다. `execute.py` 가 이 둘을 매 step 프롬프트에 통째로 주입한다.
2. **정본은 최소로.** 기본 6개(`PRD`·`USER_FLOW`·`ARCHITECTURE`·`ADR`·`RULES`·`ISSUES`)로 시작하고, 필요한 것만 `docs-catalog/` 에서 꺼낸다. 전부 주입되므로 **안 쓰는 정본은 매 step 토큰을 먹고, 빈 `{placeholder}` 는 실제 스펙으로 오독된다.**
3. **작업을 step 으로 쪼갠다.** 하나의 step = 하나의 레이어/모듈. 각 step 파일은 자기완결적이며 작업·**AC(실행 가능한 검증 커맨드)**·금지사항을 담는다.
4. **비대화형 실행 + 자가 교정.** `execute.py` 가 step 을 순차 실행하고, 실패 시 에러를 피드백해 최대 3회 재시도한다.
5. **가드는 훅으로 강제한다.** TDD·위험 명령·`.env` 접근을 사람의 선의가 아니라 훅으로 막는다.

---

## 플러그인이 주는 것 (스킬 15 + 커맨드 1 + 훅 6)

| 스킬 | 용도 |
|---|---|
| `/harness:init` | 골격 주입 — `template/` → 프로젝트 (프로젝트당 1회) |
| `/harness:harness` | A~F 워크플로우 진행 |
| `/harness:grilling` | 결정을 하나씩 캐묻는다 — C 논의의 기본 진행 방식 |
| `/harness:review` | phase 마무리 — 누적 diff 를 정본과 대조 (7항목) |
| `/harness:ponytail` 외 5 | 과설계 억제 — `-review` `-audit` `-debt` `-gain` `-help` |
| `/harness:claude-md-improver` · `/harness:revise-claude-md` | CLAUDE.md 감사·개선 |
| `/harness:improve-token-efficiency` | 세션 토큰/비용 효율 분석 대시보드 |
| `/harness:ai-readiness-cartography` | 레포 AI-readiness 감사 대시보드 |
| `/harness:design-taste-frontend` · `/harness:redesign-existing-projects` | 프론트엔드 디자인 — AI 슬롭 회피 · 기존 UI 리디자인 |

훅 6개: `SessionStart` 2개(ponytail 주입 · 주간 점검 제안) · `SubagentStart` · `UserPromptSubmit`(ponytail) + `PreToolUse` 2개(TDD 가드 · 위험 명령 차단). **전부 Node 라 mac·Ubuntu·Windows 에서 동일하게 돈다.**

세션당 상시 비용은 **~2,500 토큰**이다(`claude plugin details harness` 로 실측). 스킬은 **description 만 상시**고 본문은 부를 때만 로드된다.

### 선택 설치 — 없어도 A~F 는 그대로 돈다

- **gstack** — UI step 을 `/design-review` 로 검증하고 싶을 때.
  `git clone --single-branch --depth 1 https://github.com/garrytan/gstack.git ~/.claude/skills/gstack && cd ~/.claude/skills/gstack && ./setup`
- **superpowers** — C 논의에서 `brainstorming` 으로 대안을 발산하고 싶을 때.
  `/plugin install superpowers@claude-plugins-official`

---

## 워크플로우 — `/harness:harness`

| 단계 | 내용 |
|---|---|
| **A. 골격 확인** | `docs/`·`CLAUDE.md`·`execute.py` 유무 확인 → 없으면 `/harness:init` |
| **B. 준비** | 프로젝트에 **실제로 있는** 정본만 읽고 설계 의도 파악 |
| **C. 논의** | `/harness:grilling` 으로 **뭘 만드는지**부터 스택·검증·가드까지 하나씩 합의. 선택 정본을 꺼내고 `CLAUDE.md`·`PRD.md` 를 채운다 |
| **D. Step 설계** | 검증 도구 우선 → step 초안, AC 는 PRD 에서 도출 |
| **E. 파일 생성** | `phases/{task}/index.json` + `step{N}.md` |
| **F. 실행** | `python3 scripts/execute.py {task}` |
| **G. 마무리** | 모든 step 완료 후 `/harness:review` — 누적 diff 점검 (건너뛰지 않는다) |

```bash
python3 scripts/execute.py {task}          # phase 순차 실행 (자가 교정 포함)
python3 scripts/execute.py {task} --push   # 실행 후 원격에 push
```

execute.py 가 자동 처리하는 것: `feat-{task}` 브랜치 · 가드레일 주입(CLAUDE.md + docs) · 완료 step summary 누적 · 실패 시 3회 재시도 · 2단계 커밋(코드/메타데이터 분리) · 타임스탬프 기록.

자세한 내용은 [skills/harness/SKILL.md](./skills/harness/SKILL.md).

---

## 검증 — "확인 기준"의 2계층

| 계층 | 무엇 | 어디 | 시점 |
|---|---|---|---|
| ① **Step AC** | 이 step 이 PRD 요구를 충족하는가 (lint·build·test 등 실행 가능 커맨드) | `step{N}.md` §AC | step 진행 중 (전방 게이트) |
| ② **PreToolUse 가드 훅** | 테스트 없는 편집·파괴적 명령·비밀 노출 사전 차단 | 플러그인 훅 + 프로젝트 `permissions.deny` | 도구 실행 직전 |

**`CLAUDE.md` §명령어의 검증 커맨드 = 모든 step AC 의 객관적 공통 부분집합**이다.

여기에 **③ phase 마무리 점검**이 붙는다 — 워크플로우 G 단계에서 `/harness:review` 로 누적 diff 를 정본과 대조한다. step 검증은 그 step 하나만 보므로, step 10개가 개별적으로 다 통과해도 합쳐진 결과가 PRD 와 어긋날 수 있다. 빠진 유저 플로우 분기 · `completed` 로 표시됐지만 미완인 step · 갱신 안 된 정본은 누적 diff 를 봐야 보인다.

### 가드 3종 — 고치는 위치가 다르다

| 가드 | 어디서 오나 | 이 프로젝트에 맞추려면 |
|---|---|---|
| **TDD 가드** (`Write`\|`Edit`) | 플러그인 훅 | 프로젝트에 `.claude/hooks/tdd-guard.js` 를 두면 **그쪽이 대신 실행된다** (`.sh` 도 되지만 Windows 에선 안 돈다) |
| **위험 명령 차단** (`Bash`) | 플러그인 훅 | 프로젝트 `settings.json` 에 훅을 **추가** (훅은 합쳐진다) |
| **`.env` 접근 차단** | 프로젝트 `settings.json` 의 `permissions.deny` | 대개 그대로 (플러그인은 권한 설정을 주입할 수 없다) |

기본 TDD 가드는 `.ts/.tsx/.js/.jsx/.mjs/.py` 를 대상으로 하고, 테스트를 **편집 파일이 속한 패키지 루트 + 레포 루트 `tests/`** 범위에서 찾는다. 다른 스택(`.go`·`.rs`·`.gd` 등)이면 프로젝트 가드를 만들어야 한다 — 안 만들면 그 스택에선 아무것도 막지 못한다.

---

## ponytail — 과설계 억제

[ponytail](https://github.com/DietrichGebert/ponytail) 룰셋(MIT)을 vendored 해 매 세션 주입한다. 가드 훅과 달리 **차단이 아니라 주입**이다 — YAGNI·stdlib 우선·불필요한 추상화 금지를 상시 규칙으로 건다. Node 가 필요하며 기본 레벨은 `full`, `/ponytail lite|full|ultra|off` 로 전환한다.

> **주의** — ponytail 의 "trivial 한 코드엔 테스트 생략" 규칙은 이 하니스의 TDD 가드와 방향이 다르다. 충돌하면 `/ponytail lite` 로 낮추거나 `CLAUDE.md` 에 우선순위를 명시한다.
>
> **디자인 스킬과도 방향이 다르다.** `design-taste-frontend` 는 *"순수 텍스트 페이지는 미니멀리즘이 아니라 미완성"* 이라고 본다 — ponytail 의 "최소 코드" 와 UI step 에서 부딪힌다. **디자인 스킬을 명시적으로 부른 step 에서는 그쪽이 우선한다** (ponytail 도 "명시적으로 요청된 것은 간소화하지 않는다"). 계속 걸리면 그 step 동안 `/ponytail lite`.
>
> `/harness:review` 와 `/harness:ponytail-review` 는 역할이 다르다 — 전자는 정본 대조·정합성, 후자는 **과설계만** 본다(정확성·보안·성능은 명시적 범위 밖). 상호 보완이므로 둘 다 돌려도 된다.

---

## 레포 구조 — 3개 영역

```
harness-framework/
├── .claude-plugin/           # ① 플러그인 매니페스트 (plugin.json · marketplace.json)
├── skills/                   # ① 스킬 15개
├── hooks/                    # ① 훅 (전부 Node — mac·Ubuntu·Windows 공용)
├── commands/                 # ① /revise-claude-md
│
├── template/                 # ② /harness:init 이 프로젝트로 복사하는 것 (전부)
│   ├── CLAUDE.md             #     얇은 라우터 (placeholder)
│   ├── docs/                 #     기본 정본 6개
│   ├── scripts/execute.py    #     step 실행기 (+ 테스트)
│   └── .claude/settings.json #     .env 차단
│
├── docs-catalog/             # ③ 선택 정본 12개 — C 논의에서 골라 꺼낸다
├── vendor/                   # ③ 흡수한 서드파티 라이선스
├── scripts/                  # ③ 레포 유지보수 (update-vendored.sh)
├── CLAUDE.md                 # ③ 이 레포 개발 규칙 (template/CLAUDE.md 와 다르다)
└── README.md                 # ③ 이 문서
```

**`template/` 안 = 사용자에게 간다. 밖 = 안 간다.** init 의 복사 규칙이 이 한 줄이라, 정본을 추가해도 스킬을 고칠 필요가 없다.

---

## 개발

```bash
python3 -m pytest template/scripts/ hooks/ .claude/hooks/   # 파이썬 테스트
bash hooks/test_tdd_guard.sh                                # TDD 가드 15케이스
bash hooks/test_danger-guard.sh                             # 위험 명령 차단 14케이스
bash hooks/test_weekly-check.sh                             # 주간 점검 훅 12케이스
claude plugin marketplace update harness-framework          # 플러그인 캐시 갱신
claude plugin list                                          # ✔ enabled 확인
bash scripts/update-vendored.sh                             # 흡수한 서드파티 스킬·훅 갱신
```

> 플러그인을 고친 뒤에는 **반드시 `claude plugin list` 로 `✔ enabled` 를 확인한다.**
> manifest 오류는 조용히 플러그인 전체를 로드에서 제외한다.

## 라이선스

- ponytail — MIT, [hooks/ponytail-LICENSE](./hooks/ponytail-LICENSE)
- design-taste-frontend / redesign-existing-projects — MIT, [vendor/taste-skill-LICENSE](./vendor/taste-skill-LICENSE) ([leonxlnx/taste-skill](https://github.com/leonxlnx/taste-skill) 13개 중 2개만 사용)
- claude-md-improver / revise-claude-md — Apache 2.0, [vendor/claude-md-management-LICENSE](./vendor/claude-md-management-LICENSE)
