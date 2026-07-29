#!/usr/bin/env node
// ponytail — Claude Code SessionStart activation hook
//
// Runs on every session start:
//   1. Writes flag file at $CLAUDE_CONFIG_DIR/.ponytail-active (defaults to ~/.claude)
//   2. Emits ponytail ruleset as hidden SessionStart context
//
// LOCAL EDIT (harness): upstream step 3 nudged the user to register
// hooks/ponytail-statusline.{sh,ps1} as a statusLine command. This harness does
// not vendor those two files (scripts/update-vendored.sh skips them — no bash at
// runtime, Windows), so the nudge pointed at a path that does not exist. Removed
// along with its now-orphaned fs/path/claudeDir/isShellSafe deps.
// update-vendored.sh overwrites this file — restore from git after updating.
// Fixed by hooks/test_ponytail-activate.py.

const { getDefaultMode } = require('./ponytail-config');
const { getPonytailInstructions } = require('./ponytail-instructions');
const {
  clearMode,
  isCodex,
  isCopilot,
  setMode,
  writeHookOutput,
} = require('./ponytail-runtime');

const mode = getDefaultMode();

// "off" mode — skip activation entirely, don't write flag or emit rules
if (mode === 'off') {
  clearMode();
  const hookOutput = (isCodex || isCopilot) ? '' : 'OK';
  writeHookOutput('SessionStart', 'off', hookOutput);
  process.exit(0);
}

// 1. Write flag file
try {
  setMode(mode);
} catch (e) {
  // Silent fail -- flag is best-effort, don't block the hook
}

// 2. Emit the ponytail ruleset, filtered to the active intensity level.
const output = getPonytailInstructions(mode);

try {
  writeHookOutput('SessionStart', mode, output);
} catch (e) {
  // Silent fail — stdout closed/EPIPE at hook exit must not surface as a hook failure
}
