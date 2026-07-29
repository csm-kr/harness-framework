# LOG (append-only)

> 대개는 필요 없다 — `git log` 와 `phases/{task}/index.json` 의 `summary` 가 같은 일을 한다.
> 커밋 메시지로 담기 어려운 서사가 필요할 때만 꺼내 쓴다.

의미 있는 변경마다 한 줄을 **추가만** 한다(기존 줄 수정·삭제 금지).
형식: `## [YYYY-MM-DD] {종류} | {요약}` — 종류: `ingest`(새 정본/결정) · `update`(정본 갱신) · `promote`(ISSUE→RULES 승격).

## [{YYYY-MM-DD}] ingest | {첫 항목}
