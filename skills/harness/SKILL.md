---
name: harness
description: Harness 스펙 주도 개발 워크플로우(A 골격확인 → B 준비 → C 논의 → D step 설계 → E 파일 생성 → F 비대화형 실행 → G 마무리 점검)를 진행할 때 사용. 기획→설계→구현을 phase·step 단위로 쪼개 실행하거나 이 프로젝트를 harness 방식으로 시작할 때.
---

이 프로젝트는 Harness 프레임워크를 사용한다. 아래 워크플로우에 따라 작업을 진행하라.

> 원본: [jha0313/harness_framework](https://github.com/jha0313/harness_framework) `.claude/commands/harness.md`.
> 여기에 A(골격 확인)·G(마무리 점검)·검증 도구 우선·가드 3계층·정본 최소화·grilling 을 더했다.

---

## 워크플로우

> 필요한 스킬은 **`harness` 플러그인 하나에 전부 들어 있다.** gstack·superpowers 는 선택이며,
> 없다고 멈추지 마라 — 없으면 그 단계를 직접 수행한다.

### A. 골격 확인

`docs/` · `CLAUDE.md` · `scripts/execute.py` 가 이 프로젝트에 있는지 먼저 본다.

```bash
ls CLAUDE.md docs/ scripts/execute.py 2>&1
```

**없으면 `/harness:init` 을 먼저 실행한다.** 이유: 플러그인은 스킬과 훅만 주고 파일을 복사하지 않는다.
골격 없이 B 로 넘어가면 읽을 정본도, 실행할 스크립트도 없어 워크플로우가 성립하지 않는다.

**선택 플러그인** — 없어도 A~G 는 그대로 돈다. 사용자가 원하거나 아래 상황에 해당할 때만 설치를 제안한다.

- gstack (`/design-review` — UI step 화면 검증):
  `git clone --single-branch --depth 1 https://github.com/garrytan/gstack.git ~/.claude/skills/gstack && cd ~/.claude/skills/gstack && ./setup`
- superpowers (`brainstorming` — C 논의 대안 발산): `/plugin install superpowers@claude-plugins-official`

### B. 준비

`docs/` 정본을 읽고 프로젝트의 기획·아키텍처·설계 의도를 파악한다.

**기본 정본은 6개다** — `PRD` · `USER_FLOW` · `ARCHITECTURE` · `ADR` · `RULES` · `ISSUES`.
그 외 12개(`DB` · `API` · `SECURITY` · `CODING_CONVENTION` · `ENV` · `SEQUENCE_DIAGRAM` · `STATE` ·
`USER_JOURNEY` · `DESIGN_GUIDE` · `SCREENS` · `SCREEN_FLOW` · `LOG`)는 **선택**이고, 필요한 것만 C 논의에서 꺼낸다.
목록과 판단 기준은 플러그인의 `docs-catalog/README.md` 에 있다
(`find ~/.claude/plugins -path "*harness*/docs-catalog/README.md" | head -1`).

`ls docs/` 로 **이 프로젝트에 실제로 있는 것만** 읽는다. 없는 문서를 읽으려 하지 마라.
필요시 Explore 에이전트를 병렬로 사용한다.

### C. 논의

구현을 위해 구체화하거나 기술적으로 결정해야 할 사항이 있으면 사용자에게 제시하고 논의한다.
**이 프로젝트가 무엇을 만드는 것인지부터 시작한다** — `/harness:init` 은 복사만 하므로 `CLAUDE.md` 의 `{프로젝트명}`·`{한 줄 제품 설명}` 과 `docs/PRD.md` 가 아직 비어 있다.

- **진행 방식은 `/harness:grilling` 이다.** 한 번에 하나씩 묻고, 각 질문에 추천 답을 함께 주고, 파일을 뒤져 알 수 있는 **사실은 직접 조사**하고 **결정만** 사용자에게 묻는다. 합의 전에 실행하지 마라. 질문을 뭉텅이로 던지면 사용자가 답을 못 한다.
- 이 단계에서는 ponytail 의 "기본값으로 정할 수 있으면 묻지 말고 진행" 보다 grilling 이 우선한다. 이유: 대신 정한 값이 `ADR.md`·`CLAUDE.md` 에 근거 없이 박히면 이후 모든 step 이 그 위에서 돈다.
- 결정된 사항은 `docs/ADR.md`에 기록한다. 설치돼 있으면 gstack `/office-hours`(전문가 상담)나 superpowers `brainstorming`(대안 발산)을 곁들여도 된다 — **없으면 그냥 진행한다. 설치를 강요하지 마라.**
- **필요한 선택 정본 결정**: 이 프로젝트에 `DB`·`API`·`SECURITY`·`DESIGN_GUIDE` 등이 필요한지 판단해 사용자에게 제시하고, 합의된 것만 `docs-catalog/` 에서 `docs/` 로 꺼낸다. 꺼낸 문서는 `CLAUDE.md` §코드를 고쳤으면 문서도 고친다 표에 한 줄 추가하고, 상단 `> **Refs**:` 줄은 지운다. **채울 것만 꺼내라** — 안 채운 `{placeholder}` 는 매 step 주입되어 토큰을 먹고 실제 스펙으로 오독된다.
- **검증 방식·가드 합의**: 프로젝트 유형(웹/모바일/게임/이미지 생성 등)에 따라 산출물을 어떻게 검증할지를 정하고, **어떤 검증 도구가 먼저 필요한지, 어떤 가드 훅(TDD 가드·위험 명령 차단·`.env` 접근 차단 등)을 켤지 사용자에게 알리고 합의한다**. 이 결정은 D 설계의 "검증 도구·훅 우선" 원칙으로 이어진다.
- **CRITICAL — 프레임워크 기본 검증/가드는 web 종속이다. 이 프로젝트 성격(PRD·스택)에 맞게 전부 교체해야 한다**: 기본 제공물은 모두 웹/Node 전제로 짜여 있다. 이 논의에서 아래를 **무엇으로 바꿀지** 합의하고, **실제 교체는 D 설계의 첫 설정 step(가드 훅·도구 설정)에서 구현**한다.
  - **lint·build·test 커맨드** (`CLAUDE.md §명령어`) — 웹=`npm run lint/build/test`. 게임=엔진 빌드·구동, 이미지 생성=생성 결과 검증, 파이썬=`ruff`/`pytest` 등으로 교체. 이 커맨드는 각 step AC(execute.py 자가검증)의 객관적 공통 부분집합이다.
  - **TDD 가드** — 플러그인 훅이 소유하며 기본 대상은 `.ts/.tsx/.js/.jsx/.mjs/.py` 다. 그 밖의 구현 확장자(`.gd`·`.rs`·`.go` 등)를 쓰면 **프로젝트에 `.claude/hooks/tdd-guard.js` 를 두면 플러그인 기본 가드 대신 그쪽이 실행된다**(플러그인 파일은 직접 못 고친다 — 업데이트 때 유실된다). 안 바꾸면 그 스택에선 TDD 가드가 무력해진다.
  - **위험 명령 차단** — 플러그인 훅이 `rm -rf`·`git push --force`·`git reset --hard`·`DROP TABLE`·`db reset` 을 막는다. 이 프로젝트만의 파괴적 명령(예: 엔진 `clean`, 데이터셋 삭제 스크립트)은 프로젝트 `.claude/settings.json` 에 `PreToolUse[Bash]` 훅을 **추가**해 막는다(훅은 합쳐지므로 덮어쓸 필요가 없다).
  - **phase 마무리 점검**(G 단계 `/harness:review` 7항목) — 6번 항목이 "이 프로젝트가 꺼내둔 선택 정본과의 정합" 이므로, 여기서 꺼내기로 한 정본이 곧 그 점검 범위가 된다.
- **CRITICAL — 기본 정본도 web 전제 빈칸이다**: `docs/ARCHITECTURE.md` 의 디렉토리 구조와 `docs/RULES.md` 의 `{...}` 규칙(R1 경계·R5 데이터)은 **웹 예시가 들어간 placeholder** 다. 이 프로젝트의 구조·경계 규칙으로 바꾸고, 해당 없는 규칙은 줄째 지운다. 이유: 이 둘은 매 step 프롬프트에 주입되는 데다 G 단계 `/harness:review` 4·5번 항목의 판정 기준이다 — 안 바꾸면 게임·CLI·파이썬 프로젝트가 웹 규칙으로 검사받는다.
- **CLAUDE.md 완성 (D 설계 전 선행)**: 논의에서 합의된 내용으로 `CLAUDE.md`의 해당 카테고리 placeholder를 이 개발에 맞게 채워 완성한다:
  - **기술 스택 · 아키텍처 CRITICAL 규칙 · 개발 프로세스** — 합의된 값으로 채운다.
  - **명령어** — 프로젝트 스택에 맞게 교체한다(웹=npm/playwright, 게임=엔진 빌드·구동, 이미지 생성=생성 결과 검증 등). 웹 전용 예시를 그대로 두지 마라.
  - **플러그인 스킬** — 이 개발에서 실제로 쓸 스킬만 남긴다. 안 쓸 선택 플러그인 줄은 지운다.
  - §문서 규칙(불변 규칙 우선 · 갱신 표 · Completion summary)은 그대로 둔다. 갱신 표에는 C 논의에서 꺼내기로 한 선택 정본만 추가한다. 이유: D. Step 설계가 확정된 규칙 위에서 이뤄져야 한다.

### D. Step 설계

사용자가 구현 계획 작성을 지시하면 여러 step으로 나뉜 초안을 작성해 피드백을 요청한다.

step 초안의 구조·원칙·파일 형식은 아래 §설계 원칙과 E 단계 템플릿에 전부 있다. 그대로 따르면 된다.
superpowers `writing-plans` 나 gstack `/autoplan` 이 설치돼 있으면 초안 작성에 써도 되지만 **필수가 아니다.**
step 구현 위임은 F 단계의 `execute.py` 가 담당한다(각 step 을 독립 `claude -p` 세션으로 실행) — 별도 위임 스킬이 필요 없다.

> **검증 도구 우선 (Verification tooling first)**: 각 phase의 기능 step에 앞서, 그 프로젝트 유형에 맞는 **검증/시뮬레이션 도구**가 먼저 존재해야 한다. phase의 첫 step(들)에서 이 도구를 만들고 실제로 동작하는지 확인한 뒤에 기능 step으로 진행한다. 검증 도구 없이 기능을 구현하지 마라. 이유: 비대화형(headless)으로 산출물을 검증할 수단이 없으면 AC가 형식적이 되고 execute.py가 통과 여부를 판단할 수 없다. 어떤 도구가 필요한지는 C. 논의에서 사용자에게 알리고 합의한 내용을 따른다.
>
> | 프로젝트 유형 | 먼저 갖출 검증 도구 |
> |---|---|
> | 웹 | Playwright + Chromium 헤드리스 E2E (`docs/USER_FLOW.md` 핵심 경로 재현) |
> | 모바일 / 웹 UI·UX | UI/UX 시뮬레이션·검증 도구 — 실제 화면 흐름을 자동 재현·확인 |
> | 게임 | 동일 엔진에서 빌드·구동되는지 확인하는 검증 하니스 |
> | 이미지 생성 | 생성 결과 검증 도구 — 기준 대비 비교·품질 체크 |
> | 그 외 | 산출물을 headless로 검증할 수 있는 전용 도구 |

**가드 훅·도구 설정 (논의 후, 첫 설정 step)**: C 논의에서 합의한 검증 도구·가드 교체안을 phase의 **첫 설정 step**에서 실제로 구현하고, 동작을 확인한 뒤 기능 step으로 넘어간다.

가드는 3계층이고 **고치는 위치가 각각 다르다**:

| 가드 | 어디서 오나 | 이 프로젝트에 맞추려면 |
|---|---|---|
| **TDD 가드** (`PreToolUse[Write|Edit]`) | 플러그인 훅 | 프로젝트에 `.claude/hooks/tdd-guard.js` 를 두면 **그쪽이 대신 실행된다**(`.sh` 도 되지만 Windows 에선 안 돈다). 만든 뒤 실제 편집으로 allow/deny 를 확인 |
| **위험 명령 차단** (`PreToolUse[Bash]`) | 플러그인 훅 | 프로젝트 `.claude/settings.json` 에 훅을 **추가**한다 (훅은 합쳐진다) |
| **`.env` 접근 차단** (`permissions.deny`) | 프로젝트 `.claude/settings.json` | 대개 그대로 둔다 (스택 무관) |

플러그인 기본 TDD 가드의 판정 규칙: 대상 확장자 `.ts/.tsx/.js/.jsx/.mjs/.py`, 인정하는 테스트 이름 `{name}.test.*`·`{name}.spec.*`·`test_{name}.*`·`{name}_test.*`(+ CamelCase→kebab, 하이픈↔언더스코어 변환), 탐색 범위는 **편집 파일이 속한 패키지 루트**(가장 가까운 `package.json`·`pyproject.toml`·`Cargo.toml`·`go.mod`) + 레포 루트 `tests/`.

> **CRITICAL: 다른 스택(`.gd`·`.rs`·`.go` 등)이면 이 step 에서 프로젝트 가드를 반드시 만들어라.** 안 만들면 그 스택에선 TDD 가드가 아무것도 막지 못한다.

> step에서 이 가드를 우회하지 마라. 이유: TDD·안전 규칙은 `docs/RULES.md`의 불변 규칙이며, 훅이 막은 작업은 규칙 위반 신호다.

> **확인 기준은 3계층이다** — ① **step AC**(step{N}.md, execute.py 세션이 자가검증하는 전방 게이트: lint·build·test 등 실행 가능 커맨드) · ② **PreToolUse 가드 훅**(TDD 가드·위험 명령 차단·`.env` 접근 차단) · ③ **phase 마무리 점검**(G 단계 `/harness:review`, 누적 diff 7항목). **CLAUDE.md §명령어의 검증 커맨드 = 모든 step AC의 객관적 공통 부분집합**이다. ①은 "이 step이 제 일을 했는가", ②는 도구 실행 직전 사전 차단, ③은 "합쳐진 결과가 PRD와 맞는가" — ①②는 범위가 좁아 누적 결과의 어긋남을 못 본다.

설계 원칙:

1. **Scope 최소화** — 하나의 step에서 하나의 레이어 또는 모듈만 다룬다. 여러 모듈을 동시에 수정해야 하면 step을 쪼갠다.
2. **자기완결성** — 각 step 파일은 독립된 Claude 세션에서 실행된다. "이전 대화에서 논의한 바와 같이" 같은 외부 참조는 금지한다. 필요한 정보는 전부 파일 안에 적는다.
3. **사전 준비 강제** — 관련 문서 경로와 이전 step에서 생성/수정된 파일 경로를 명시한다. 세션이 코드를 읽고 맥락을 파악한 뒤 작업하도록 유도한다.
4. **시그니처 수준 지시** — 함수/클래스의 인터페이스만 제시하고 내부 구현은 에이전트 재량에 맡긴다. 단, 설계 의도에서 벗어나면 안 되는 핵심 규칙(멱등성, 보안, 데이터 무결성 등)은 반드시 명시한다.
5. **AC는 PRD에서 도출한다** — 각 step의 Acceptance Criteria는 `docs/PRD.md`의 목표·핵심 기능을 리뷰하여, 해당 step이 어떤 요구사항을 충족하는지 근거를 두고 작성한다. "~가 동작해야 한다" 같은 추상적 서술이 아닌 `npm run build && npm test` 같은 실제 실행 가능한 검증 커맨드로 표현한다.
6. **주의사항은 구체적으로** — "조심해라" 대신 "X를 하지 마라. 이유: Y" 형식으로 적는다.
7. **네이밍** — step name은 kebab-case slug로, 해당 step의 핵심 모듈/작업을 한두 단어로 표현한다 (예: `project-setup`, `api-layer`, `auth-flow`).

### E. 파일 생성

사용자가 승인하면 아래 파일들을 생성한다.

#### E-1. `phases/index.json` (전체 현황)

여러 task를 관리하는 top-level 인덱스. 이미 존재하면 `phases` 배열에 새 항목을 추가한다.

```json
{
  "phases": [
    {
      "dir": "0-mvp",
      "status": "pending"
    }
  ]
}
```

- `dir`: task 디렉토리명.
- `status`: `"pending"` | `"completed"` | `"error"` | `"blocked"`. execute.py가 실행 중 자동으로 업데이트한다.
- 타임스탬프(`completed_at`, `failed_at`, `blocked_at`)는 execute.py가 상태 변경 시 자동 기록한다. 생성 시 넣지 않는다.

#### E-2. `phases/{task-name}/index.json` (task 상세)

```json
{
  "project": "<프로젝트명>",
  "phase": "<task-name>",
  "steps": [
    { "step": 0, "name": "project-setup", "status": "pending" },
    { "step": 1, "name": "core-types", "status": "pending" },
    { "step": 2, "name": "api-layer", "status": "pending" }
  ]
}
```

필드 규칙:

- `project`: 프로젝트명 (CLAUDE.md 참조).
- `phase`: task 이름. 디렉토리명과 일치시킨다.
- `steps[].step`: 0부터 시작하는 순번.
- `steps[].name`: kebab-case slug.
- `steps[].status`: 초기값은 모두 `"pending"`.

상태 전이와 자동 기록 필드:

| 전이 | 기록되는 필드 | 기록 주체 |
|------|-------------|----------|
| → `completed` | `completed_at`, `summary` | Claude 세션 (summary), execute.py (timestamp) |
| → `error` | `failed_at`, `error_message` | Claude 세션 (message), execute.py (timestamp) |
| → `blocked` | `blocked_at`, `blocked_reason` | Claude 세션 (reason), execute.py (timestamp) |

`summary`는 step 완료 시 산출물을 한 줄로 요약한 것으로, execute.py가 다음 step 프롬프트에 컨텍스트로 누적 전달한다. 따라서 다음 step에 유용한 정보(생성된 파일, 핵심 결정 등)를 담아야 한다.

`created_at`은 execute.py가 최초 실행 시 task 레벨에 한 번만 기록한다. step 레벨의 `started_at`도 execute.py가 각 step 시작 시 자동 기록한다. 생성 시 넣지 않는다.

#### E-3. `phases/{task-name}/step{N}.md` (각 step마다 1개)

```markdown
# Step {N}: {이름}

## 읽어야 할 파일

- {이전 step에서 생성/수정된 파일 경로}

이전 step에서 만들어진 코드를 꼼꼼히 읽고, 설계 의도를 이해한 뒤 작업하라.

> `CLAUDE.md` 와 `docs/*.md` 는 execute.py 가 이 프롬프트에 **이미 전부 주입한다.** 다시 읽으라고 적지 마라.
> 여기엔 주입되지 않는 것 — **이전 step 의 산출 코드 경로**만 적는다.

## 작업

{구체적인 구현 지시. 파일 경로, 클래스/함수 시그니처, 로직 설명을 포함.
코드 스니펫은 인터페이스/시그니처 수준만 제시하고, 구현체는 에이전트에게 맡겨라.
단, 설계 의도에서 벗어나면 안 되는 핵심 규칙은 명확히 박아넣어라.}

## Acceptance Criteria

AC는 **실제로 실행 가능한 커맨드**여야 하며, step의 레이어에 맞는 것만 포함한다(불필요한 커맨드를 전부 넣지 말 것). execute.py는 비대화형으로 돌므로 모든 커맨드는 헤드리스로 통과해야 한다. 각 step의 AC는 `docs/PRD.md`의 목표·핵심 기능을 리뷰하여, 이 step이 충족하는 요구사항에 근거해 작성한다.

> 아래 커맨드는 **웹/Node 스택 예시**다. 게임·이미지 생성·모바일 등 다른 유형은 D의 "검증 도구 우선" 표에 맞는 검증 도구/커맨드(엔진 빌드·구동 확인, 생성 결과 비교 등)로 대체한다.

```bash
# 공통 (모든 step)
npm run build                 # 타입/컴파일 에러 없음

# 로직/단위·통합 레이어 (types, lib, api)
npm test                      # Vitest + RTL, TDD

# 화면/플로우 레이어 (app 라우트, 화면 전환)
npx playwright test           # 헤드리스 E2E — 사용자 흐름이 실제로 동작하는지

# 스타일/규칙이 핵심이면
npm run lint
```

> **화면 step의 E2E는 Selenium이 아니라 Playwright를 쓴다.** 헤드리스 실행·자동 대기·스크린샷 비교가 execute.py의 비대화형 실행과 정합하고 설정이 가볍다. 단, 단위/컴포넌트 검증까지 E2E로 하지 말 것 — 그 레이어는 Vitest + RTL이 담당한다. E2E는 `docs/USER_FLOW.md`의 핵심 경로(로그인→업로드→분석 등) 검증에만 쓴다.

UI를 변경하는 step이면 아래 **디자인 리뷰 AC**도 통과해야 한다:

- AI 슬롭 안티패턴을 사용하지 않는다: backdrop-filter blur(글래스모피즘), gradient-text, "Powered by AI" 배지, 네온 글로우 애니메이션, 보라/인디고 브랜드 색, 균일한 rounded-2xl, 배경 gradient orb.
- `docs/DESIGN_GUIDE.md` · `docs/SCREENS.md` 가 **이 프로젝트에 있으면** 그 토큰·컴포넌트 규격·카피와 일치한다. **정본이 스킬보다 우선한다** — DESIGN_GUIDE 가 폰트·색을 정했으면 스킬 기본값을 따르지 마라.
- 새 화면을 만들면 `/harness:design-taste-frontend`, 기존 화면을 고치면 `/harness:redesign-existing-projects` 를 쓴다.
  단 전자는 **랜딩·포트폴리오·리디자인 전용**이다 — 대시보드·데이터 테이블·다단계 제품 UI 는 대상 밖이니 그럴 땐 부르지 마라.
- gstack 이 설치돼 있으면 `/design-review` 로 변경 화면을 검증한다.

> 디자인 스킬은 ponytail(최소 코드)과 방향이 다르다. **이 AC 로 디자인 스킬을 부른 step 에서는 디자인 스킬이 우선한다.**

## 검증 절차

1. **AC 리뷰·보정** — 실행 전에 이 step의 AC가 `docs/PRD.md`의 관련 요구사항을 충분히 검증하는지 점검한다. 기준:
   - AC가 의존하는 **검증 도구가 이미 이 phase에 구축되어 있는가?** 없으면 그 도구 구축을 선행 step으로 분리하고(또는 먼저 만들고) 진행한다 — 검증 도구 우선 원칙.
   - PRD의 어떤 핵심 기능/목표를 이 step이 충족하는지 매핑되는가? 매핑이 비면 AC를 추가한다.
   - step 레이어에 맞는 커맨드만 있는가? (로직=`npm test`, 화면=`npx playwright test`) 무관한 커맨드는 제거하고, 빠진 레이어 검증은 보강한다.
   - AC가 추상적 서술이 아니라 실행 가능한 커맨드/체크리스트로 표현되어 있는가?
   - 보정이 필요하면 step 파일의 AC를 갱신한 뒤 진행한다.
2. 위 AC 커맨드를 실행한다.
3. 아키텍처 체크리스트를 확인한다. **주입된 정본에 있는 항목만 확인한다** — 없는 문서는 건너뛴다:
   - `docs/RULES.md` 불변 규칙과 CLAUDE.md CRITICAL 규칙을 위반하지 않았는가? (항상)
   - `docs/ARCHITECTURE.md` 디렉토리 구조를 따르는가? (항상)
   - `docs/ADR.md` 결정과 기술 스택을 벗어나지 않았는가? (항상)
   - `docs/CODING_CONVENTION.md` 규칙을 지켰는가? (있을 때)
   - 권한/비밀을 다뤘다면 `docs/SECURITY.md`를 위반하지 않았는가? (있을 때)
   - (UI 변경 시) 위 디자인 리뷰 AC를 모두 통과하는가?
4. 코드를 고쳤으면 `CLAUDE.md` §코드를 고쳤으면 문서도 고친다 표에 따라 해당 정본을 갱신한다.
   빼먹으면 다음 step 이 낡은 정본을 주입받는다.
5. 결과에 따라 `phases/{task-name}/index.json`의 해당 step을 업데이트한다:
   - 성공 → `"status": "completed"`, `"summary": "산출물 한 줄 요약"`
   - 수정 3회 시도 후에도 실패 → `"status": "error"`, `"error_message": "구체적 에러 내용"`
   - 사용자 개입 필요 (API 키, 외부 인증, 수동 설정 등) → `"status": "blocked"`, `"blocked_reason": "구체적 사유"` 후 즉시 중단

## 금지사항

- {이 step에서 하지 말아야 할 것. "X를 하지 마라. 이유: Y" 형식}
- 기존 테스트를 깨뜨리지 마라
```

### F. 실행

```bash
python3 scripts/execute.py {task-name}        # 순차 실행
python3 scripts/execute.py {task-name} --push  # 실행 후 push
```

**방법이 두 가지다. 사용자에게 어느 쪽인지 묻고 진행한다.**

#### 방법 1 — 이 세션에서 실행 (기본)

Bash 도구를 **`run_in_background: true`** 로 띄운다. 완료되면 알림이 오고, 그대로 G 로 넘어간다.

> **절대 foreground 로 돌리지 마라.** `execute.py` 는 step 마다 `claude -p` 자식 세션을 띄우고
> **step 당 최대 30분**(`timeout=1800`)을 기다린다. Bash 도구의 최대 타임아웃은 10분이라 잘린다.
> 백그라운드는 이 제한을 받지 않는다.

진행 상황을 물으면 **`phases/{task-name}/index.json` 을 읽어 보고한다** — 각 step 의 `status` 와
`summary` 가 실시간 갱신된다. 로그를 tail 하는 것보다 정확하다.

```bash
python3 -c "import json;d=json.load(open('phases/{task-name}/index.json'));[print(f\"  {s['step']} {s['name']}: {s['status']}\") for s in d['steps']]"
```

**폴링하지 마라.** 완료 알림이 자동으로 온다. 사용자가 물을 때만 위 커맨드로 확인한다.

#### 방법 2 — 사용자가 터미널에서 실행

세션을 닫아도 계속 돌고, 스피너로 실시간 진행이 보인다. 오래 걸리는 phase 나 세션을 끝내고
싶을 때 이쪽이 낫다. 커맨드를 안내하고, 끝나면 G 로 돌아오라고 알린다.

#### 종료 코드로 결과가 갈린다

| 코드 | 뜻 | 다음 행동 |
|---|---|---|
| `0` | 전부 완료 | **G. 마무리 점검**으로 |
| `1` | `error` step 있음 | `error_message` 를 읽고 원인을 진단해 사용자에게 보고. 고친 뒤 그 step 을 `pending` 으로 되돌리고 재실행 |
| `2` | `blocked` step 있음 | `blocked_reason` 은 대개 API 키·외부 인증 등 **사용자만 풀 수 있는 것**이다. 무엇이 필요한지 알리고 기다린다 |

execute.py가 자동으로 처리하는 것:

- `feat-{task-name}` 브랜치 생성/checkout
- 가드레일 주입 — CLAUDE.md + docs/**/*.md(README 제외) 내용을 매 step 프롬프트에 포함
- 컨텍스트 누적 — 완료된 step의 summary를 다음 step 프롬프트에 전달
- 자가 교정 — 실패 시 최대 3회 재시도하며, 이전 에러 메시지를 프롬프트에 피드백
- 2단계 커밋 — 코드 변경(`feat`)과 메타데이터(`chore`)를 분리 커밋
- 타임스탬프 — started_at, completed_at, failed_at, blocked_at 자동 기록

에러 복구:

- **error 발생 시**: `phases/{task-name}/index.json`에서 해당 step의 `status`를 `"pending"`으로 바꾸고 `error_message`를 삭제한 뒤 재실행한다.
- **blocked 발생 시**: `blocked_reason`에 적힌 사유를 해결한 뒤, `status`를 `"pending"`으로 바꾸고 `blocked_reason`을 삭제한 뒤 재실행한다.

이슈 기록·승격:

- step 실행 중 발생한 이슈(`error_message`·`blocked_reason`, 반복되는 실수)는 `docs/ISSUES.md`의 이슈 로그에 남긴다.
- 같은 이슈가 **3회 이상 반복되면** `docs/RULES.md`의 불변 규칙으로 승격해, 이후 step이 같은 실수를 되풀이하지 않도록 한다.

### G. phase 마무리 점검 (CRITICAL — 건너뛰지 마라)

모든 step 이 `completed` 가 되면 **끝내기 전에 `/harness:review` 를 실행한다.**

```bash
python3 -c "import json;d=json.load(open('phases/{task-name}/index.json'));print([s['status'] for s in d['steps']])"
```

전부 `completed` 면 → `/harness:review`

**이유: step 검증은 그 step 하나만 본다.** step 10개가 개별적으로 다 통과해도 합쳐진 결과가
PRD 요구와 어긋날 수 있다 — 빠진 유저 플로우 분기, `completed` 로 표시됐지만 실제로는 미완인 step,
코드는 고쳤는데 갱신 안 된 정본. 이것들은 누적 diff 를 봐야만 보인다.

리뷰에서 `❌` 가 나오면:

- **AC 누락(3번)** → 해당 step 의 `status` 를 `pending` 으로 되돌리고 `execute.py` 재실행
- **정본 갱신 누락(7번)** → 해당 정본을 지금 갱신한다. 안 하면 다음 phase 가 낡은 정본을 주입받는다
- 그 외 → 수정 후 재점검

`/harness:review` 를 돌리지 않고 "완료" 라고 보고하지 마라.
