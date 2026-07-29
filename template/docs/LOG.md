# LOG (append-only)

docs 위키의 변경 로그. 의미 있는 변경마다 한 줄을 **추가만** 한다(기존 줄 수정·삭제 금지).
형식: `## [YYYY-MM-DD] {종류} | {요약}` — 종류: `ingest`(새 정본/결정) · `update`(정본 갱신) · `lint`(정합성 점검) · `promote`(ISSUE→RULES 승격).

## [2026-06-13] ingest | 역할별 docs 위키 구성(user·dev·design·security·agent) + LLM Wiki 라우팅·Refs·LOG 도입
## [2026-07-29] update | TDD 가드 개선 — 대상에 `.mjs`·`.py` 추가, 테스트 파일 skip 을 부분 문자열(`*test*`)에서 정확 패턴으로 교체(`latest.ts` 오탐 제거), 탐색 범위를 패키지 루트 + 루트 `tests/` 로 한정(모노레포 동명 테스트 오인 방지). 검증 `.claude/hooks/test_tdd_guard.sh` 12/12
## [2026-07-29] ingest | 레포를 Claude Code 플러그인으로 패키징 — `.claude-plugin/{plugin,marketplace}.json`, 스킬을 `skills/` 로 이동(harness·review·ponytail*), ponytail 훅을 플러그인 훅(`hooks/hooks.json`)으로 전환. 가드 훅은 스택 의존이라 프로젝트 `.claude/` 에 유지
## [2026-07-29] ingest | `onboard` 스킬 추가 — 글로벌 `~/.claude/CLAUDE.md` 설치·병합, `claude-md-management` 설치, CLAUDE.md 정기 감사 루틴(주 1회·PR) 등록
