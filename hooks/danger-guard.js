#!/usr/bin/env node
// PreToolUse[Bash] 훅 — 되돌릴 수 없는 파괴적 명령을 실행 직전에 막는다.
//
// Node 로 쓴 이유: mac·Ubuntu·Windows 를 한 벌로 지원해야 한다. 이전엔 hooks.json 안에
// 인라인 bash+python 한 줄이었고, Windows 에선 아예 돌지 않아 가드가 조용히 무력했다.
//
// 프로젝트별 추가 차단은 이 파일을 고치지 말고 프로젝트 .claude/settings.json 에
// PreToolUse[Bash] 훅을 하나 더 등록하면 된다 — 훅은 합쳐지고, deny 는 하나만 나와도 막힌다.

const fs = require('fs');

const PATTERNS = [
  /rm\s+-rf/,
  /git\s+push\s+--force/,
  /git\s+reset\s+--hard/,
  /DROP\s+TABLE/i,
  /db\s+reset/,
];

let input = '';
try {
  input = fs.readFileSync(0, 'utf8');
} catch {
  process.exit(0);
}

let command = '';
try {
  command = JSON.parse(input).tool_input?.command ?? '';
} catch {
  process.exit(0);
}
if (typeof command !== 'string' || !command) process.exit(0);

if (PATTERNS.some((re) => re.test(command))) {
  // exit 2 + stderr 가 Claude Code 의 차단 규약이다.
  process.stderr.write('BLOCKED: 위험한 명령어가 감지되었습니다.\n');
  process.exit(2);
}

process.exit(0);
