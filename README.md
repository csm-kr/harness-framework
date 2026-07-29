# Harness Framework

> 문서를 **정본(source of truth)**으로 삼아, 기획→설계→구현을 **phase·step 단위로 쪼개** Claude 에게 비대화형으로 실행시키는 스펙 주도 개발 하니스.

각 step 은 독립된 Claude 세션에서 실행되고, 정본 문서(`docs/`)와 가드 훅이 매 step 에 주입되어 **맥락 유실·규칙 이탈·검증 누락**을 구조적으로 막는다. "확인 기준"은 step AC(실행 가능 커맨드 자가검증)와 PreToolUse 가드 훅의 2계층으로 강제된다.

---

## 🚀 Quick Start

이 레포는 Claude Code **플러그인**(`harness@harness-framework`)이다. 스킬은 `플러그인명:스킬명` 으로 호출한다.

```
/plugin marketplace add csm-kr/harness-framework
/plugin install harness@harness-framework
```

설치하면 스킬 3개가 붙는다:

| 스킬 | 용도 |
|---|---|
| `/harness:onboard` | **전역 환경 세팅** — 글로벌 `~/.claude/CLAUDE.md`, `claude-md-management` 설치, CLAUDE.md 정기 감사 루틴 |
| `/harness:harness` | A~F 워크플로우 진행 |
| `/harness:review` | 변경 diff 를 정본과 대조하는 수동 통합 리뷰 |

프로젝트 골격(`docs/` 정본 템플릿 · `scripts/execute.py` · 가드 훅)까지 그대로 쓰려면 레포를 클론해 시작한다:

```bash
git clone https://github.com/csm-kr/harness-framework my-project
```

> 개발 중이라 로컬 체크아웃으로 붙이려면 `/plugin marketplace add /경로/harness-framework` 처럼 디렉터리를 직접 등록한다.

`/harness:harness` 를 실행하면 Claude 가 워크플로우(A 설치 → B 준비 → C 논의 → D 설계 → E 파일 생성 → F 실행)를 따라:

1. **C. 논의** 단계에서 무엇을 만들지·기술 스택·검증 방식·켤 가드 훅을 함께 정하고, `CLAUDE.md` 의 placeholder 를 이 프로젝트에 맞게 채운다.
2. **D~E** 에서 작업을 phase·step 으로 쪼개 `phases/{task}/step{N}.md` 를 만들어 승인을 받는다.
3. **F** 에서 비대화형으로 실행한다:

```bash
python scripts/execute.py {task}          # phase 순차 실행 (자가 교정 포함)
python scripts/execute.py {task} --push   # 실행 후 원격에 push
```

> 처음이면 먼저 A 단계에서 gstack·superpowers 플러그인을 설치한다(아래 [워크플로우](#워크플로우--harness) 참고). Claude 가 설치 여부를 확인하고 안내한다.

---

## 핵심 아이디어

1. **문서 = 정본 (LLM Wiki).** 요구사항·아키텍처·디자인·규칙을 `docs/` 에 역할별로 두고 서로 Refs 로 교차연결한다([Karpathy 패턴](https://gist.github.com/karpathy/442a6bf555914893e9891c11519de94f)). `CLAUDE.md` 는 그 위의 **얇은 라우터**다.
2. **작업을 step 으로 쪼갠다.** 하나의 step = 하나의 레이어/모듈. 각 step 파일은 자기완결적이며 읽을 파일·작업·**AC(Acceptance Criteria)**·금지사항을 담는다.
3. **비대화형 실행 + 자가 교정.** `scripts/execute.py` 가 step 을 순차 실행하고, 정본을 가드레일로 주입하고, 실패 시 에러를 피드백해 최대 3회 재시도한다.
4. **가드는 훅으로 강제한다.** TDD·위험 명령·`.env` 접근을 사람의 선의가 아니라 `.claude/` 훅으로 막는다.

## 디렉토리 구조

```
.
├── .claude-plugin/           # 플러그인 매니페스트
│   ├── plugin.json           # 이름·버전·설명 (harness)
│   └── marketplace.json      # 이 레포 자체가 마켓플레이스 (harness-framework)
├── skills/                   # 플러그인 스킬 (각 {name}/SKILL.md)
│   ├── onboard/              # 전역 환경 세팅 — 템플릿·루틴 프롬프트 동봉
│   ├── harness/              # A~F 워크플로우
│   ├── review/               # 정본 대조 통합 리뷰
│   └── ponytail*/            # 과설계 억제 (vendored, MIT — hooks/ponytail-LICENSE)
├── hooks/                    # 플러그인 훅 — ponytail 룰셋 주입
│   ├── hooks.json            # SessionStart · SubagentStart · UserPromptSubmit
│   └── ponytail-*.js         # 주입 런타임
├── CLAUDE.md                 # 얇은 라우터 — non-negotiable 요약 + doc-update 라우팅
├── README.md                 # ← 이 문서 (프레임워크 설명)
├── docs/                     # LLM Wiki (정본, 평탄 구조). 인덱스는 docs/INDEX.md
│   ├── INDEX.md              # 문서 인덱스 (← 정본 탐색의 시작점)
│   ├── LOG.md                # append-only 변경 로그
│   ├── PRD.md · USER_JOURNEY.md · USER_FLOW.md                                  # 제품·사용자
│   ├── ARCHITECTURE.md · API.md · DB.md · CODING_CONVENTION.md · ENV.md · SEQUENCE_DIAGRAM.md  # 구현
│   ├── DESIGN_GUIDE.md · SCREENS.md · SCREEN_FLOW.md                            # 디자인
│   ├── SECURITY.md                                                              # 보안
│   └── ADR.md · RULES.md · STATE.md · ISSUES.md                                 # 아키텍처 결정·규칙·상태·이슈
├── phases/                   # 실행 단위
│   ├── index.json            # 전체 phase 현황
│   └── {task}/               # phase 하나
│       ├── index.json        # step 목록·상태
│       └── step{N}.md        # 각 step 지시서 (읽을 파일·작업·AC·금지)
├── scripts/
│   ├── execute.py            # step 순차 실행기 (가드레일 주입·자가 교정·2단계 커밋)
│   └── update-ponytail.sh    # vendored ponytail 재fetch
└── .claude/                  # 이 레포(및 클론한 프로젝트)의 로컬 설정 — 플러그인과 별개
    ├── settings.json         # 권한·가드 훅 설정
    └── hooks/
        ├── tdd-guard.sh      # 대응 테스트 없는 구현 편집 차단
        ├── test_tdd_guard.sh # ↑ 가드 검증 (hook JSON 을 실제로 파이프해 allow/deny 확인)
        ├── log_prompt.py     # 프롬프트 로깅
        └── test_log_prompt.py
```

> **가드 훅은 플러그인이 아니라 프로젝트(`.claude/`)에 둔다.** 테스트 없는 편집을 막는 규칙은
> 모든 프로젝트에 일괄로 걸 성질이 아니라, 그 프로젝트의 스택·테스트 배치에 맞춰 켜는 것이기 때문이다.
> 반면 ponytail 주입은 스택과 무관하므로 플러그인 훅(`hooks/hooks.json`)으로 딸려온다.

## 워크플로우 — `/harness:harness`

| 단계 | 내용 | 주요 스킬 |
|---|---|---|
| **A. 설치** | gstack·superpowers 플러그인/스킬 설치 | — |
| **B. 준비** | `docs/` 를 읽고 기획·아키텍처·설계 의도 파악 | `Explore` |
| **C. 논의** | 결정 사항·검증 방식·가드 훅을 사용자와 합의, `CLAUDE.md` 완성 | `/office-hours`, `brainstorming` |
| **D. Step 설계** | 검증 도구 우선 → step 초안 작성, AC 는 PRD 에서 도출 | `writing-plans`, `/autoplan` |
| **E. 파일 생성** | `phases/{task}/index.json` + `step{N}.md` 생성 | — |
| **F. 실행** | `python scripts/execute.py {task}` | `subagent-driven-development` |

자세한 내용은 [skills/harness/SKILL.md](./skills/harness/SKILL.md).

## 검증 — "확인 기준"의 2계층

| 계층 | 무엇 | 어디 | 판정 | 시점 |
|---|---|---|---|---|
| ① **Step AC** | 이 step 이 PRD 요구를 충족하는가 (lint·build·test 등 실행 가능 커맨드) | `step{N}.md` §AC | execute.py 세션 자가검증 | step 진행 중 (전방 게이트) |
| ② **PreToolUse 가드 훅** | 테스트 없는 편집·파괴적 명령·비밀 노출을 사전 차단 | `.claude/settings.json` (TDD·위험 명령·`.env`) | 기계 (객관) | 도구 실행 직전 |

**CLAUDE.md §명령어의 검증 커맨드 = 모든 step AC 의 객관적 공통 부분집합**이다. lint·build·test 는 step AC(execute.py 자가검증)로 강제되며, §명령어 를 프로젝트 스택에 맞게 채운다. 정성 리뷰가 필요하면 `/harness:review`(4그룹·14항목 통합 체크리스트)로 누적 diff 를 정본과 대조한다 — 강제 게이트가 아닌 수동 점검이다.

## 가드 훅 (`.claude/`)

- **TDD 가드** (`PreToolUse[Write|Edit]`) — 대응 테스트 파일이 없으면 구현 코드 편집을 차단.
  대상은 `.ts/.tsx/.js/.jsx/.mjs/.py` 이며, 테스트 탐색 범위는 **편집 파일이 속한 패키지 루트**(가장 가까운
  `package.json`·`pyproject.toml`·`Cargo.toml`·`go.mod`) + 레포 루트 `tests/` 다 — 모노레포에서 이웃 패키지의
  동명 테스트를 자기 테스트로 오인하지 않는다. 다른 스택이면 확장자·탐색 규칙을 프로젝트에 맞게 바꾼다.
  검증: `bash .claude/hooks/test_tdd_guard.sh`
- **위험 명령 차단** (`PreToolUse[Bash]`) — `rm -rf`·`git push --force`·`git reset --hard`·`DROP TABLE`·`db reset` 차단.
- **`.env` 접근 차단** (`permissions.deny`) — `.env*` 의 Read/Write/Edit 및 cat/head/tail 류 차단.

## 컨텍스트 주입 훅 — ponytail

과설계를 억제하는 [ponytail](https://github.com/DietrichGebert/ponytail) 룰셋을 매 세션에 주입한다(MIT, `hooks/` 에 vendored). 플러그인 훅(`hooks/hooks.json`)이라 **설치하면 모든 프로젝트에 딸려온다.** 가드 훅과 달리 **차단이 아니라 주입**이다 — YAGNI·stdlib 우선·불필요한 추상화 금지를 상시 규칙으로 건다.

- `SessionStart` — `skills/ponytail/SKILL.md` 를 현재 레벨로 필터링해 주입.
- `SubagentStart` — 서브에이전트에도 동일 주입(SessionStart 컨텍스트는 서브에이전트에 닿지 않는다).
- `UserPromptSubmit` — `/harness:ponytail lite|full|ultra|off` 레벨 전환 감지(접두어 없는 `/ponytail` 도 인식).

Node 가 필요하며, 기본 레벨은 `full` 이다(`PONYTAIL_DEFAULT_MODE` 또는 `~/.config/ponytail/config.json` 의 `defaultMode` 로 변경).

레벨은 `lite`(대안만 제시) < `full`(사다리 강제, 기본) < `ultra`(요구사항 자체를 되묻기) 순이며 `/harness:ponytail {레벨}` 로 전환한다. 함께 딸려오는 스킬 6개:

| 스킬 | 용도 |
|---|---|
| `/harness:ponytail` | 게으른 모드 본체 (레벨 전환도 겸함) |
| `/harness:ponytail-review` | diff 를 **과설계 관점으로만** 리뷰 — 지울 것 목록 |
| `/harness:ponytail-audit` | 레포 전체 과설계 감사 — 삭제 후보 랭킹 |
| `/harness:ponytail-debt` | 코드의 `ponytail:` 주석을 부채 대장으로 수집 |
| `/harness:ponytail-gain` | 벤치마크 중앙값 스코어보드 |
| `/harness:ponytail-help` | 레퍼런스 카드 |

> `/harness:review`(하니스)와 `/harness:ponytail-review`는 역할이 다르다 — 전자는 정본 대조·정합성, 후자는 **과설계만** 본다(정확성·보안·성능은 명시적으로 범위 밖). 상호 보완이므로 둘 다 돌려도 된다.

업스트림 갱신은 `bash scripts/update-ponytail.sh` 로 재fetch 한다. 의도적인 **로컬 패치 2건**이 덮어써지므로 갱신 후 `python -m pytest hooks/` 로 확인하고 `git diff` 로 복원한다:

| 파일 | 패치 | 이유 |
|---|---|---|
| `hooks/ponytail-mode-tracker.js` | `/harness:` 접두어 제거 | 업스트림은 자기 플러그인명(`/ponytail:ponytail`)만 상정 — 없으면 레벨 전환이 조용히 무시된다 (`hooks/test_ponytail-mode-tracker.py` 가 고정) |
| `skills/ponytail-help/SKILL.md` | 업데이트 안내 교체 | 업스트림은 `/plugin` 흐름을 안내하지만 여기선 vendored 라 동작하지 않는다 |

> **주의** — ponytail 의 "trivial 한 코드엔 테스트 생략(YAGNI 는 테스트에도 적용)" 규칙은 이 하니스의 TDD 가드와 방향이 다르다. 충돌하면 `/harness:ponytail lite` 로 낮추거나 `CLAUDE.md` 에 우선순위를 명시한다.

## 명령어

```bash
# 워크플로우 (Claude 세션 안에서)
/harness:onboard  # 전역 환경 세팅 (글로벌 CLAUDE.md · CLAUDE.md 감사 루틴)
/harness:harness  # A~F 워크플로우 진행
/harness:review   # 변경 diff 를 정본과 대조하는 수동 통합 리뷰

# 과설계 억제 (Claude 세션 안에서)
/harness:ponytail ultra   # 게으름 레벨 전환 (lite|full|ultra|off)
/harness:ponytail-review · -audit · -debt · -gain · -help

# 실행 (터미널)
python scripts/execute.py {task}          # phase 순차 실행
python scripts/execute.py {task} --push   # 실행 후 push
python -m pytest scripts/                 # 하니스 자체 테스트
bash .claude/hooks/test_tdd_guard.sh      # TDD 가드 검증
bash scripts/update-ponytail.sh           # vendored ponytail 갱신
```

## 시작하기

0. `/harness:onboard` 로 전역 환경(글로벌 `CLAUDE.md` · CLAUDE.md 감사 루틴)을 세팅한다. 한 번만 하면 된다.
1. 루트에서 `/harness:harness` 를 실행해 A(설치)~C(논의)를 진행하고 `CLAUDE.md` 의 placeholder(기술 스택·아키텍처 규칙·§명령어)를 이 프로젝트에 맞게 채운다.
2. `docs/` 정본을 채운다(인덱스: [docs/INDEX.md](./docs/INDEX.md)).
3. D(설계)~E(파일 생성)로 `phases/{task}/` 를 만든 뒤 `python scripts/execute.py {task}` 로 실행한다.
