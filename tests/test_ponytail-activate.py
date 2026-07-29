"""ponytail-activate.js 의 SessionStart 출력 테스트.

업스트림은 `ponytail-statusline.{sh,ps1}` 이 훅 디렉토리에 함께 있다고 전제하고
statusline 설치를 권한다. 이 하니스는 scripts/update-vendored.sh 에서 그 두 파일을
의도적으로 받지 않으므로(런타임에 bash 를 남기지 않는다), 안내를 그대로 두면
존재하지 않는 파일을 statusLine 으로 등록시키게 된다. 이 테스트가 그것을 막는다.
"""

import os
import shutil
import subprocess
from pathlib import Path

import pytest

HOOKS = Path(__file__).parent.parent / "hooks"
HOOK = HOOKS / "ponytail-activate.js"

pytestmark = pytest.mark.skipif(
    shutil.which("node") is None, reason="node 가 없으면 훅을 실행할 수 없다"
)


def run_hook(config_dir):
    r = subprocess.run(
        ["node", str(HOOK)],
        text=True,
        capture_output=True,
        env={
            "CLAUDE_CONFIG_DIR": str(config_dir),
            "XDG_CONFIG_HOME": str(config_dir),  # ponytail config 격리
            "PATH": os.environ["PATH"],
        },
        timeout=10,
        check=True,
    )
    return r.stdout


def test_emits_ruleset(tmp_path):
    assert "PONYTAIL MODE ACTIVE" in run_hook(tmp_path)


def test_no_statusline_nudge(tmp_path):
    """settings.json 이 없어도 statusline 설치를 권하지 않는다."""
    assert "STATUSLINE SETUP NEEDED" not in run_hook(tmp_path)


def test_statusline_scripts_absent():
    """안내를 지운 근거 — 이 파일들은 vendoring 대상이 아니다."""
    assert not (HOOKS / "ponytail-statusline.sh").exists()
    assert not (HOOKS / "ponytail-statusline.ps1").exists()
