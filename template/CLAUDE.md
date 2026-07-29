# 프로젝트: {프로젝트명}

> {한 줄 제품 설명 (예: 로그인한 팀원이 함께 쓰는 프라이빗 워크스페이스 — web 풀스택)}

## 📚 LLM Wiki — 이 CLAUDE.md 는 얇은 라우터다

`docs/` 가 **정본(source of truth)**인 라이브 위키다([패턴](https://gist.github.com/karpathy/442a6bf555914893e9891c11519de94f)). 세부 규칙·근거는 docs에 있고, 여기엔 **non-negotiable 요약 + 라우팅**만 둔다. 3계층: **원천**(요구사항 원문·외부 자료, 불변) · **위키**(`docs/`, LLM이 소유·Refs로 교차연결) · **스키마**(이 파일).

1. **Read order** — ① CLAUDE.md → ② [docs/INDEX.md](./docs/INDEX.md)(인덱스) → ③ `phases/index.json`(현재 진행 step) → ④ 관련 정본(아래 라우팅) → ⑤ 필요 시 세부 문서 → ⑥ 변경 시 해당 정본 + [docs/LOG.md](./docs/LOG.md) 갱신.
2. **불변 규칙 우선** — 모든 작업은 [docs/RULES.md](./docs/RULES.md)와 이 파일의 CRITICAL을 최우선으로 지킨다.
3. **유지보수 루프 (ingest → query → lint)** — 결정/변경이 생기면 ⓐ 관련 정본을 갱신하고 ⓑ 문서 상단 `> **Refs**:` 교차링크를 보강하고 ⓒ [docs/LOG.md](./docs/LOG.md)에 한 줄 append. 주기적으로 모순·낡은 내용·끊긴 Refs(고아)·누락 교차링크를 lint 한다.
4. **Doc-update 라우팅** — 무엇을 바꾸면 어느 정본을 갱신하는가:

   | 변경 종류 | 갱신할 정본 |
   |---|---|
   | 아키텍처/구조 | `docs/ARCHITECTURE.md` |
   | API/엔드포인트 | `docs/API.md` |
   | DB/스키마 | `docs/DB.md` (+ 마이그레이션) |
   | 코딩 규칙 | `docs/CODING_CONVENTION.md` |
   | 환경/시크릿 | `docs/ENV.md` |
   | 보안/인증/권한 | `docs/SECURITY.md` |
   | 디자인/토큰/화면 | `docs/DESIGN_GUIDE.md` · `SCREENS.md` · `SCREEN_FLOW.md` |
   | 제품/요구사항 | `docs/PRD.md` · `USER_JOURNEY.md` · `USER_FLOW.md` |
   | 주요 결정 | `docs/ADR.md` (append) |
   | 개발 중 이슈 | `docs/ISSUES.md` (3회 반복 → RULES 승격) |
   | 불변 규칙 | `docs/RULES.md` |
   | 상태 모델 | `docs/STATE.md` |

5. **Ref 규칙** — 각 문서는 상단에 `> **Refs**: [문서](상대경로) · …` 한 줄로 관련 정본을 가리킨다. Refs가 끊기면 lint에서 고아로 잡는다.
6. **Completion summary** — 작업 끝에: 바꾼 것 · 읽은 문서 · 갱신한 문서 · 돌린 검증 · 남은 위험 · LOG append 여부.

> 이 파일의 아래 카테고리(기술 스택·아키텍처 규칙·개발 프로세스)는 `/harness:harness` **C. 논의 후, D. Step 설계 전에** 합의 내용으로 채워 완성한다.

## 기술 스택
- {프레임워크 (예: Next.js 15)}
- {언어 (예: TypeScript strict mode)}
- {스타일링 (예: Tailwind CSS)}

## 아키텍처 규칙
- CRITICAL: {절대 지켜야 할 규칙 1 (예: 모든 API 로직은 app/api/ 라우트 핸들러에서만 처리)}
- CRITICAL: {절대 지켜야 할 규칙 2 (예: 클라이언트 컴포넌트에서 직접 외부 API를 호출하지 말 것)}
- {일반 규칙 (예: 컴포넌트는 components/ 폴더에, 타입은 types/ 폴더에 분리)}

## 개발 프로세스
- CRITICAL: 새 기능 구현 시 반드시 테스트를 먼저 작성하고, 테스트가 통과하는 구현을 작성할 것 (TDD)
- 커밋 메시지는 conventional commits 형식을 따를 것 (feat:, fix:, docs:, refactor:)
- 파괴적 명령(`rm -rf`·`git push --force`·`git reset --hard`·`DROP TABLE`·`db reset`)과 테스트 없는 구현 편집은 harness 플러그인의 `PreToolUse` 훅이 차단한다. `.env` 접근은 `.claude/settings.json` 의 `permissions.deny` 가 막는다.
- TDD 가드를 이 스택에 맞게 바꾸려면 `.claude/hooks/tdd-guard.sh` 를 두면 된다 — 있으면 플러그인 기본 가드 대신 그쪽이 실행된다.

## 명령어
> 아래는 **웹/Node 스택 예시**다. 프로젝트 스택에 맞게 교체한다(게임=엔진 빌드·구동, 이미지 생성=생성 결과 검증 등). 화면/플로우가 있으면 E2E(`npx playwright test`)도 둔다.

npm run dev          # 개발 서버
npm run build        # 프로덕션 빌드
npm run lint         # ESLint
npm run test         # 단위/컴포넌트/통합 (Vitest + RTL)
npx playwright test  # E2E (헤드리스) — 화면/플로우가 있을 때

## 플러그인 스킬
이 프로젝트는 **`harness` 플러그인 하나**로 필요한 스킬을 모두 받는다(이 프로젝트에서만 활성 — `.claude/settings.json` 참조).

| 스킬 | 용도 |
|---|---|
| `/harness:harness` | A~F 워크플로우 진행 |
| `/harness:init` | 하니스 골격 주입 (최초 1회) |
| `/harness:review` | 누적 diff 를 정본과 대조하는 통합 리뷰 |
| `/harness:ponytail*` | 과설계 억제 (6개 — 본체·review·audit·debt·gain·help) |
| `/harness:claude-md-improver` | CLAUDE.md 감사·개선 |
| `/harness:improve-token-efficiency` | 세션 토큰/비용 효율 분석 |
| `/harness:ai-readiness-cartography` | 레포 AI-readiness 감사 대시보드 |

**선택 설치** — 없어도 A~F 는 그대로 돈다. 필요할 때만 깐다.
- gstack: UI step 을 `/design-review` 로 검증하고 싶을 때.
- superpowers: C 논의에서 `brainstorming` 으로 대안을 발산하고 싶을 때.
