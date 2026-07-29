"""Run: python3 scripts/test_analyze_sessions.py"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from analyze_sessions import encode_repo_path  # noqa: E402


def test_encode_repo_path():
    # Claude Code slugifies '/', '_' and '.' all to '-'.
    assert encode_repo_path("/Users/x/Projects/Foo") == "-Users-x-Projects-Foo"
    assert encode_repo_path("/Users/sungmincho_mac/Desktop/harness") == \
        "-Users-sungmincho-mac-Desktop-harness"
    assert encode_repo_path("/Users/x/my.repo") == "-Users-x-my-repo"


if __name__ == "__main__":
    test_encode_repo_path()
    print("ok")
