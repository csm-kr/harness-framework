#!/usr/bin/env node
// SessionStart 훅 — 주기적으로 돌려야 할 점검 스킬을 세션 시작 때 한 번 알린다.
//
// 왜 훅인가: 이 스킬들은 크론(클라우드 루틴)으로 못 돈다.
//   improve-token-efficiency 는 ~/.claude/projects/**/*.jsonl — 로컬 세션 로그를 읽는데
//   클라우드 루틴엔 그 파일이 없다. 그래서 "세션을 열었을 때" 가 유일하게 확실한 시점이다.
//
// 왜 Node 인가: mac·Ubuntu·Windows 를 한 벌로 지원해야 하고, 이 플러그인은 ponytail 훅 때문에
//   이미 Node 를 요구한다. bash 로 쓰면 Windows 용 PowerShell 사본을 따로 유지해야 한다.
//
// 제안만 한다. 실행하지 않는다 — 작업하러 연 세션이 리포트 생성부터 하면 안 된다.
// 주기는 HARNESS_WEEKLY_DAYS 로 조정한다(기본 7일). 끄려면 아주 큰 값을 준다.

const fs = require('fs');
const path = require('path');

const DAY_MS = 86400000;
const days = Number(process.env.HARNESS_WEEKLY_DAYS) || 7;
const dir = process.env.CLAUDE_PROJECT_DIR;

// 프로젝트 밖에서 뜬 세션이면 아무것도 하지 않는다. 훅이 세션을 깨뜨려선 안 된다.
if (!dir || !fs.existsSync(dir)) process.exit(0);

const stamp = path.join(dir, '.claude', '.harness-weekly');
const now = Date.now();

const write = (v) => {
  try {
    fs.mkdirSync(path.dirname(stamp), { recursive: true });
    fs.writeFileSync(stamp, String(v));
  } catch {
    /* 기록 못 해도 세션은 계속돼야 한다 */
  }
};

let last = NaN;
try {
  last = parseInt(fs.readFileSync(stamp, 'utf8').trim(), 10);
} catch {
  /* 없으면 아래에서 첫 실행으로 처리 */
}

// 첫 실행이거나 파일이 깨졌으면 조용히 기록만 한다.
// 설치 직후에 바로 제안하면 init 흐름을 방해한다 — 첫 안내는 days 뒤부터.
if (!Number.isFinite(last) || last <= 0) {
  write(Math.floor(now / 1000));
  process.exit(0);
}

const elapsed = Math.floor((now - last * 1000) / DAY_MS);
if (elapsed < days) process.exit(0);

// 실행 여부와 무관하게 갱신한다 — 안 돌렸으면 다음 주기에 다시 뜬다.
write(Math.floor(now / 1000));

const context = [
  `주간 점검 시기입니다 (마지막 안내: ${elapsed}일 전).`,
  '사용자가 원하면 실행하고, 아니면 그냥 진행하라 — 묻지 말고 아래 한 줄만 알려라.',
  '· /harness:improve-token-efficiency — 세션 토큰/비용 효율 분석',
  '· /harness:ai-readiness-cartography — 레포 AI-readiness 감사',
].join('\n');

process.stdout.write(JSON.stringify({
  hookSpecificOutput: { hookEventName: 'SessionStart', additionalContext: context },
}));
