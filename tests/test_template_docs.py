"""template/docs 의 기본 정본 6개가 배포 가능한 상태인지 검증한다.

이 파일들은 execute.py 가 매 step 프롬프트에 통째로 주입한다. 그래서
① 없는 문서를 가리키는 링크와 ② 특정 스택을 전제한 규칙이 그대로 남으면
모든 step 이 깨진 참조와 틀린 제약을 읽는다.
"""

import re
from pathlib import Path

import pytest

DOCS = Path(__file__).resolve().parent.parent / "template" / "docs"

# `{...}` 는 사용자가 채울 placeholder다. 그 안의 예시는 스택을 전제해도 된다.
PLACEHOLDER = re.compile(r"\{[^{}]*\}", re.DOTALL)

# 기본 정본에 하드코딩되면 안 되는, 특정 스택을 전제하는 표현.
STACK_TOKENS = ["app/api/", "route handler", "services/", "TypeScript", "SQL"]

MD_LINK = re.compile(r"\]\(\./([^)]+\.md)\)")


def _docs():
    return sorted(DOCS.glob("*.md"))


@pytest.mark.parametrize("doc", _docs(), ids=lambda p: p.name)
def test_links_resolve_to_installed_docs(doc):
    """init 이 깔지 않는 선택 정본을 가리키면 초기 상태에서 깨진 링크가 된다."""
    text = doc.read_text(encoding="utf-8")
    missing = [t for t in MD_LINK.findall(text) if not (DOCS / t).exists()]
    assert not missing, f"{doc.name} 이 설치되지 않는 문서를 링크한다: {missing}"


@pytest.mark.parametrize("doc", _docs(), ids=lambda p: p.name)
def test_stack_tokens_only_inside_placeholders(doc):
    """스택 종속 표현은 `{예: ...}` 안에만 둔다 — 밖에 있으면 불변 규칙으로 읽힌다."""
    stripped = PLACEHOLDER.sub("", doc.read_text(encoding="utf-8"))
    found = [t for t in STACK_TOKENS if t in stripped]
    assert not found, f"{doc.name} 에 placeholder 밖 스택 종속 표현이 있다: {found}"
