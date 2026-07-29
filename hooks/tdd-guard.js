#!/usr/bin/env node
// TDD Guard Hook — PreToolUse[Write|Edit] (hooks.json 의 matcher)
// apply_patch(Codex) 패치 형식도 파싱하지만 이 플러그인의 matcher 는 Write|Edit 뿐이라
// Claude Code 에서는 그 경로가 발화하지 않는다. 업스트림 호환용으로만 남겨둔다.
// 대응 테스트 파일이 없으면 구현 코드 편집을 차단한다(deny).
//
// Node 로 쓴 이유: mac·Ubuntu·Windows 를 한 벌로 지원해야 한다. bash 판은 Windows 에서
// 돌지 않아 가드가 조용히 무력해졌다. 이 플러그인은 ponytail 훅 때문에 이미 Node 를 요구한다.
//
// 원본 로직: https://github.com/jha0313/YOUTUBE/blob/main/harness_demo/scripts/hooks/tdd-guard.sh
// 동작은 hooks/test_tdd_guard.sh 15케이스로 고정돼 있다 — 고칠 때 반드시 같이 돌려라.

const fs = require('fs');
const path = require('path');
const { execFileSync } = require('child_process');

// --- 프로젝트 오버라이드 위임 -------------------------------------------------
// 이 가드는 플러그인이 소유하므로 프로젝트가 직접 못 고친다(고쳐도 업데이트 때 유실된다).
// 스택마다 구현 확장자·테스트 배치가 다르니, 프로젝트가 자기 가드를 두면 그쪽에 넘긴다.
// TDD_GUARD_DELEGATED: 프로젝트 가드가 이 파일의 사본일 때 서로 위임하며 무한 재귀하는 것을 막는다.
function delegate(projectRoot) {
  if (process.env.TDD_GUARD_DELEGATED) return false;
  // .js 를 먼저 본다 — Windows 에서 .sh 는 돌지 않는다.
  for (const [file, cmd] of [['tdd-guard.js', process.execPath], ['tdd-guard.sh', 'bash']]) {
    const p = path.join(projectRoot, '.claude', 'hooks', file);
    if (!fs.existsSync(p)) continue;
    if (cmd === 'bash' && process.platform === 'win32') continue;
    try {
      const out = execFileSync(cmd, [p], {
        input: RAW_INPUT,
        env: { ...process.env, TDD_GUARD_DELEGATED: '1' },
        encoding: 'utf8',
      });
      process.stdout.write(out);
    } catch {
      /* 프로젝트 가드가 죽어도 세션은 계속돼야 한다 */
    }
    return true;
  }
  return false;
}

// --- 입력 ---------------------------------------------------------------------
let RAW_INPUT = '';
try {
  RAW_INPUT = fs.readFileSync(0, 'utf8');
} catch {
  process.exit(0);
}
if (!RAW_INPUT.trim()) process.exit(0);

const projectRoot = (() => {
  if (process.env.CLAUDE_PROJECT_DIR) return process.env.CLAUDE_PROJECT_DIR;
  try {
    return execFileSync('git', ['rev-parse', '--show-toplevel'], { encoding: 'utf8' }).trim();
  } catch {
    return process.cwd();
  }
})();

if (delegate(projectRoot)) process.exit(0);

let payload;
try {
  payload = JSON.parse(RAW_INPUT);
} catch {
  process.exit(0);
}

// --- 편집 대상 경로 추출 --------------------------------------------------------
// Claude Code(Edit/Write)의 file_path 와 Codex(apply_patch)의 command 패치를 모두 지원한다.
function extractTargets(toolInput) {
  const items = [];
  for (const key of ['file_path', 'path', 'filename']) {
    const v = toolInput[key];
    if (typeof v === 'string' && v) items.push(['update', v]);
  }
  const command = toolInput.command || toolInput.cmd || '';
  if (typeof command === 'string') {
    for (const line of command.split(/\r?\n/)) {
      let m = /^\*\*\* (Add|Update|Delete) File: (.+)$/.exec(line);
      if (m) { items.push([m[1].toLowerCase(), m[2].trim()]); continue; }
      m = /^\*\*\* Move to: (.+)$/.exec(line);
      if (m) items.push(['update', m[1].trim()]);
    }
  }
  const seen = new Set();
  return items.filter(([a, p]) => {
    const k = `${a}\t${p}`;
    if (seen.has(k)) return false;
    seen.add(k);
    return true;
  });
}

// --- 테스트 탐색 ----------------------------------------------------------------
const PRUNE = new Set(['node_modules', '.git', '.next', 'dist', 'build', '.venv', '__pycache__']);
const MANIFESTS = ['package.json', 'pyproject.toml', 'Cargo.toml', 'go.mod'];

// 편집 파일에서 위로 올라가며 가장 가까운 패키지 매니페스트를 찾는다.
// 모노레포에서 이웃 패키지의 동명 테스트를 자기 테스트로 오인하지 않게 탐색 범위를 좁힌다.
function packageRootFor(file) {
  let dir = path.dirname(file);
  for (;;) {
    if (MANIFESTS.some((m) => fs.existsSync(path.join(dir, m)))) return dir;
    if (dir === projectRoot) break;
    const parent = path.dirname(dir);
    if (parent === dir) break;
    dir = parent;
  }
  // 매니페스트를 못 찾은 경우: 레포 안이면 레포 루트, 레포 밖(플러그인·외부 경로)이면
  // 그 파일의 디렉터리 — projectRoot 로 되돌리면 옆에 둔 테스트를 못 본다.
  const rel = path.relative(projectRoot, file);
  const inside = rel && !rel.startsWith('..') && !path.isAbsolute(rel);
  return inside ? projectRoot : path.dirname(file);
}

function walk(dir, matches) {
  let entries;
  try {
    entries = fs.readdirSync(dir, { withFileTypes: true });
  } catch {
    return false;
  }
  for (const e of entries) {
    if (e.isDirectory()) {
      if (PRUNE.has(e.name)) continue;
      if (walk(path.join(dir, e.name), matches)) return true;
    } else if (matches(e.name)) {
      return true;
    }
  }
  return false;
}

// CamelCase → kebab-case (예: MomentDateDialog → moment-date-dialog)
function toKebab(s) {
  return s
    .replace(/([a-z0-9])([A-Z])/g, '$1-$2')
    .replace(/([A-Z]+)([A-Z][a-z])/g, '$1-$2')
    .toLowerCase();
}

function hasTestFor(file) {
  const base = path.basename(file).replace(/\.[^.]*$/, '');
  // 구분자는 언어마다 다르다 — 파이썬 테스트 모듈명엔 하이픈을 못 쓰므로
  // my-mod.js ↔ test_my_mod.py 조합이 표준이다. 양쪽 형태를 모두 인정한다.
  const prefixes = new Set();
  for (const n of [base, toKebab(base)]) {
    prefixes.add(n);
    prefixes.add(n.replace(/-/g, '_'));
    prefixes.add(n.replace(/_/g, '-'));
  }

  const matches = (name) => {
    for (const p of prefixes) {
      if (name.startsWith(`${p}.test.`) || name.startsWith(`${p}.spec.`)) return true;
      if (name.startsWith(`test_${p}.`) || name.startsWith(`${p}_test.`)) return true;
    }
    return false;
  };

  // 탐색 범위: 해당 패키지 + (하위 패키지일 때) 레포 루트의 중앙 tests/
  const pkgRoot = packageRootFor(file);
  const roots = [pkgRoot];
  const centralTests = path.join(projectRoot, 'tests');
  if (pkgRoot !== projectRoot && fs.existsSync(centralTests)) roots.push(centralTests);

  return roots.some((r) => walk(r, matches));
}

// --- 판정 -----------------------------------------------------------------------
// 테스트 파일 자체 — 정확한 형태만 매칭한다 (latest.ts, contest.tsx 오탐 방지)
const IS_TEST_FILE = /(\.test\.|\.spec\.|^test_|_test\.)|^conftest\.py$/;
const IN_TEST_DIR = /[\\/](__tests__|tests|test)[\\/]/;
// 설정·문서·스타일 등 비구현 파일
const NON_IMPL =
  /(\.(json|css|scss|md|ya?ml)$|\.env|\.config\.|tailwind|postcss|next\.config|tsconfig)/i;
const TYPE_FILE = /([\\/]types[\\/]|[\\/]types\.ts$|\.d\.ts$)/;
// Next.js 특수 파일 — 테스트 없이 두는 게 관례
const FRAMEWORK_FILE = /[\\/](layout|page|loading|error|not-found)\.(tsx?|jsx?)$|[\\/]globals\.css$/;
// 파이썬 관례상 테스트 없이 두는 파일
const PY_EXEMPT = new Set(['__init__.py', 'setup.py']);
const GUARDED_EXT = new Set(['.ts', '.tsx', '.js', '.jsx', '.mjs', '.py']);

function deny(reason) {
  process.stdout.write(
    JSON.stringify({
      hookSpecificOutput: {
        hookEventName: 'PreToolUse',
        permissionDecision: 'deny',
        permissionDecisionReason: reason,
      },
    })
  );
}

for (const [action, file] of extractTargets(payload.tool_input || {})) {
  if (action === 'delete') continue;

  const base = path.basename(file);
  if (IS_TEST_FILE.test(base)) continue;
  if (IN_TEST_DIR.test(file)) continue;
  if (NON_IMPL.test(file)) continue;
  if (TYPE_FILE.test(file)) continue;
  if (FRAMEWORK_FILE.test(file)) continue;
  if (PY_EXEMPT.has(base)) continue;
  if (!GUARDED_EXT.has(path.extname(file))) continue;

  if (!hasTestFor(file)) {
    const name = base.replace(/\.[^.]*$/, '');
    deny(
      `TDD GUARD: '${name}'에 대한 테스트 파일이 존재하지 않습니다. ` +
        `구현 코드를 작성하기 전에 테스트를 먼저 작성하세요. ` +
        `(예: ${name}.test.ts 또는 test_${name}.py)`
    );
    process.exit(0);
  }
}

process.exit(0);
