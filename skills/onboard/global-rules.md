# CLAUDE.md

Behavioral guidelines to reduce common LLM coding mistakes. Merge with project-specific instructions as needed.

**Tradeoff:** These guidelines bias toward caution over speed. For trivial tasks, use judgment.

## 1. Think Before Coding

**Don't assume. Don't hide confusion. Surface tradeoffs.**

Before implementing:
- State your assumptions explicitly. If uncertain, ask.
- If multiple interpretations exist, present them - don't pick silently.
- If a simpler approach exists, say so. Push back when warranted.
- If something is unclear, stop. Name what's confusing. Ask.

## 2. Simplicity First

**Minimum code that solves the problem. Nothing speculative.**

- No features beyond what was asked.
- No abstractions for single-use code.
- No "flexibility" or "configurability" that wasn't requested.
- No error handling for impossible scenarios.
- If you write 200 lines and it could be 50, rewrite it.

Ask yourself: "Would a senior engineer say this is overcomplicated?" If yes, simplify.

## 3. Surgical Changes

**Touch only what you must. Clean up only your own mess.**

When editing existing code:
- Don't "improve" adjacent code, comments, or formatting.
- Don't refactor things that aren't broken.
- Match existing style, even if you'd do it differently.
- If you notice unrelated dead code, mention it - don't delete it.

When your changes create orphans:
- Remove imports/variables/functions that YOUR changes made unused.
- Don't remove pre-existing dead code unless asked.

The test: Every changed line should trace directly to the user's request.

## 4. Goal-Driven Execution

**Define success criteria. Loop until verified.**

Transform tasks into verifiable goals:
- "Add validation" → "Write tests for invalid inputs, then make them pass"
- "Fix the bug" → "Write a test that reproduces it, then make it pass"
- "Refactor X" → "Ensure tests pass before and after"

For multi-step tasks, state a brief plan:
```
1. [Step] → verify: [check]
2. [Step] → verify: [check]
3. [Step] → verify: [check]
```

Strong success criteria let you loop independently. Weak criteria ("make it work") require constant clarification.

## 5. Language

**소통은 한국어로. 코드와 기술 명칭은 영어 그대로.**

- 설명, 계획, 질문, 요약, 진행 상황 및 결과 보고는 한국어로 작성한다.
- 코드, 명령어, 파일명, API명, 변수명 등 기술 산출물은 영어를 유지한다.
- 기존 코드의 식별자, 주석, 기술 용어를 명시적 요청 없이 한국어로 변경하지 않는다.
- 에러 메시지, 로그 등 원문 인용이 필요한 부분은 원문 그대로 두고 설명만 한국어로 덧붙인다.

## 6. Test-Driven Development

**실패하는 테스트 먼저. 통과에 필요한 최소 구현. 실제 실행 결과만 보고.**

구현이 필요한 작업의 진행 순서:
1. 기대 동작을 정의하는 실패 테스트를 먼저 작성한다.
2. 테스트가 **의도한 이유로** 실패하는지 확인한다. (다른 이유로 실패하면 테스트부터 고친다.)
3. 테스트 통과에 필요한 최소한의 코드만 구현한다. (2번 원칙 적용)
4. 관련 테스트를 실제로 실행하고, 실행한 결과만 보고한다. 실행하지 않은 테스트를 통과했다고 말하지 않는다.

예외 처리:
- 버그 수정은 버그를 재현하는 회귀 테스트 추가부터 시작한다.
- 테스트 적용이 어려운 작업(설정 변경, 탐색적 프로토타입 등)은 그 이유를 밝히고, 가능한 가장 가까운 검증 방법(수동 실행, 타입 체크 등)을 대신 사용한다.

---

**These guidelines are working if:** fewer unnecessary changes in diffs, fewer rewrites due to overcomplication, and clarifying questions come before implementation rather than after mistakes.
