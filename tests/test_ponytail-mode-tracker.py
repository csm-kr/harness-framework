"""ponytail-mode-tracker.js 의 슬래시 커맨드 인식 테스트.

ponytail 은 `harness` 플러그인 안에 vendoring 되어 있으므로 Claude Code 의
정규화된 호출 형식은 `/harness:ponytail*` 이다. 업스트림은 자기 플러그인명
(`/ponytail:ponytail`)만 상정하므로 로컬 패치가 필요하고, 이 테스트가 그것을 고정한다.
"""

import json
import os
import shutil
import subprocess
from pathlib import Path

import pytest

HOOK = Path(__file__).parent.parent / "hooks" / "ponytail-mode-tracker.js"

pytestmark = pytest.mark.skipif(
    shutil.which("node") is None, reason="node 가 없으면 훅을 실행할 수 없다"
)


def run_hook(prompt, config_dir):
    """훅에 프롬프트를 넣고, 훅이 기록한 모드를 돌려준다 (미기록이면 None)."""
    subprocess.run(
        ["node", str(HOOK)],
        input=json.dumps({"prompt": prompt}),
        text=True,
        capture_output=True,
        env={"CLAUDE_CONFIG_DIR": str(config_dir), "PATH": os.environ["PATH"]},
        timeout=10,
        check=True,
    )
    flag = config_dir / ".ponytail-active"
    return flag.read_text().strip() if flag.exists() else None


@pytest.mark.parametrize(
    "prompt,expected",
    [
        ("/ponytail ultra", "ultra"),          # 업스트림 형식
        ("/harness:ponytail ultra", "ultra"),  # 플러그인 정규화 형식
        ("/harness:ponytail lite", "lite"),
        ("/harness:ponytail-review", "review"),
    ],
)
def test_mode_switch(prompt, expected, tmp_path):
    assert run_hook(prompt, tmp_path) == expected


def test_unrelated_prompt_leaves_mode_unset(tmp_path):
    assert run_hook("ponytail 이야기를 해보자", tmp_path) is None
