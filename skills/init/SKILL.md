---
name: init
description: 이 프로젝트에 harness 골격(정본 docs/·CLAUDE.md 라우터·step 실행기·가드 설정)을 주입한다. 플러그인은 스킬과 훅만 줄 뿐 파일을 복사하지 않으므로, harness 워크플로우를 처음 쓰는 프로젝트에서 반드시 한 번 실행해야 한다. "harness 시작", "하니스 세팅", "골격 주입", "init" 요청 시 사용. 워크플로우 진행 자체는 harness 스킬이 담당한다.
---

플러그인은 **스킬과 훅만** 제공한다. 파일은 복사하지 않는다. 그래서 `/harness:harness` 워크플로우가
읽고 쓰는 골격(`docs/` 정본 · `CLAUDE.md` 라우터 · `scripts/execute.py`)은 이 스킬이 주입한다.

**이미 있는 파일은 절대 조용히 덮어쓰지 않는다.** 백업 → 차이 제시 → 사용자 선택 순서를 지킨다.

---

## 0. 템플릿 위치 확인

```bash
ls "${CLAUDE_PLUGIN_ROOT}/template/"
```

경로가 안 풀리면:

```bash
find ~/.claude/plugins -path "*harness*/template/CLAUDE.md" | head -1
```

찾은 디렉토리를 이하 `$TPL` 이라 한다. 못 찾으면 중단하고 플러그인 설치 상태를 확인하라
(`claude plugin list` 에서 `harness@harness-framework` 가 `✔ enabled` 여야 한다).

## 1. 현재 상태 파악

```bash
ls CLAUDE.md docs/ scripts/execute.py .claude/settings.json 2>&1
```

전부 이미 있으면 **재초기화**다. 무엇이 다른지 보여주고 진행할지 먼저 묻는다.

## 2. 복사

규칙은 하나다 — **`$TPL` 안의 것은 전부 복사, 밖의 것은 복사하지 않는다.**

| 원본 | 대상 | 없을 때 | 이미 있을 때 |
|---|---|---|---|
| `$TPL/CLAUDE.md` | `./CLAUDE.md` | 복사 | 아래 §2-1 |
| `$TPL/docs/*.md` | `./docs/` | 복사 (기본 정본 6) | 파일 단위로 §2-1 |
| `$TPL/scripts/execute.py` `test_execute.py` | `./scripts/` | 복사 | 아래 §2-1 |
| `$TPL/.claude/settings.json` | `./.claude/settings.json` | 복사 | 아래 §2-2 (병합) |

**`docs-catalog/` 는 복사하지 않는다.** 이건 `template/` 밖에 있는 **선택 정본 카탈로그**다
(`DB` · `API` · `SECURITY` · `DESIGN_GUIDE` 등). 이유: `scripts/execute.py` 가 `docs/*.md` 전부를 매 step
프롬프트에 주입하므로, 안 쓰는 정본을 깔아두면 step 마다 토큰을 먹고 빈 `{placeholder}` 가 실제 스펙으로
오독된다. 필요한 것은 `/harness:harness` **C 논의**에서 스택이 정해진 뒤 골라 꺼낸다.

`phases/` 는 만들지 않는다. 이유: 워크플로우 E 단계가 task 별로 생성한다.


### 2-1. 파일이 이미 있을 때

1. `cp <대상> <대상>.bak` 으로 백업한다.
2. `diff` 로 무엇이 다른지 **한국어로 요약**해 보여준다.
3. 선택지를 준다: **유지**(권장, 기본) · **템플릿으로 교체**(`.bak` 남음) · **병합**(사용자가 항목별로 고름).

`CLAUDE.md` 가 이미 있으면 **기본은 "유지"** 다. 이유: 프로젝트가 이미 쓰던 규칙이 템플릿보다 우선한다.
대신 템플릿에만 있는 §코드를 고쳤으면 문서도 고친다 표를 **추가**할지 물어본다.

### 2-2. `.claude/settings.json` 병합

이건 통째로 덮으면 안 된다. 프로젝트의 기존 권한·훅 설정이 날아간다.
**`permissions.deny` 항목만** 없는 것을 추가한다. 기존 `hooks` 는 건드리지 않는다.

이 파일이 필요한 이유: `.env` 차단은 `permissions.deny` 이고, 플러그인은 권한 설정을 주입할 수 없다.
TDD 가드·위험 명령 차단은 플러그인 훅이 이미 걸고 있으므로 여기 다시 쓰지 않는다.

### 2-3. `.gitignore` 에 훅 산출물 추가

주간 점검 훅(`SessionStart`)이 `.claude/.harness-weekly` 에 마지막 안내 시각을 남긴다.
머신·작업자별 상태라 공유하면 안 되는데, 안 걸어두면 **매번 untracked 로 뜬다.**

프로젝트에 `.gitignore` 가 **있으면** 아래 두 줄이 없을 때만 append 한다:

```
.claude/.harness-weekly
.claude/settings.local.json
```

**없으면 만들지 마라** — 프로젝트의 ignore 정책을 대신 정하는 셈이다. 대신 마무리 보고에서
이 두 경로를 알리고 사용자가 판단하게 한다.

## 3. 검증

```bash
ls docs/ | wc -l                 # 정본이 들어왔는가
python3 scripts/execute.py --help 2>&1 | head -3   # 실행기가 도는가
claude plugin list | grep -A3 harness              # ✔ enabled 인가
```

## 4. (선택) TDD 가드를 이 스택에 맞추기

플러그인 기본 가드는 `.ts/.tsx/.js/.jsx/.mjs/.py` 를 처리한다.
이 프로젝트가 다른 언어(`.go`·`.rs`·`.gd` 등)면 **`.claude/hooks/tdd-guard.js` 를 두면 그쪽이 대신 실행된다.**
`.sh` 도 인식하지만 Windows 에선 돌지 않으니, 팀에 Windows 사용자가 있으면 `.js` 로 써라.

지금 만들 필요는 없다. `/harness:harness` **C 논의**에서 스택을 합의한 뒤 **D 첫 설정 step** 에서 만드는 게 맞다.
여기서는 "그런 경로가 있다"는 것만 알린다.

## 5. (선택) CLAUDE.md 정기 감사 루틴

`CLAUDE.md` 는 코드가 움직이면 조용히 낡는다(옮겨진 경로, 사라진 명령어). 주기적으로 감사해 PR 을 올린다.
**원하는지 먼저 묻는다. 원하지 않으면 건너뛴다.**

제약을 먼저 설명한다:

- 루틴은 **Anthropic 클라우드**에서 돈다 — 로컬 파일·환경변수를 볼 수 없다. 대상은 **GitHub 레포의 `CLAUDE.md`** 다.
- GitHub 레포 접근이 필요하다. 안 되면 `/web-setup` 또는 Claude GitHub App 설치가 선행돼야 한다.
- 클라우드 세션엔 로컬 플러그인이 없다. 그래서 프롬프트에 감사 기준을 통째로 넣는다.

| 항목 | 기본값 |
|---|---|
| 대상 | 현재 프로젝트의 GitHub 레포 (`git remote get-url origin`) |
| 주기 | 주 1회, 월요일 09:00 KST = `0 0 * * 1` (UTC) |
| 결과 | 브랜치 + PR (자동 머지 안 함) |
| 모델 | `claude-sonnet-5` |

프롬프트는 `${CLAUDE_PLUGIN_ROOT}/skills/init/claude-md-audit-prompt.md` 를 읽어 `{REPO}` 만 치환해 쓴다.
**줄여 쓰지 마라** — 클라우드 세션은 맥락 없이 시작한다.

등록은 `schedule` 스킬로 한다. 못 쓰는 환경이면 로컬 스케줄(macOS `launchd`, Linux `cron`)을 안내한다:

```bash
claude -p "$(cat <프롬프트 파일 경로>)" --permission-mode acceptEdits
```

만든 뒤 루틴 URL(`https://claude.ai/code/routines/{ID}`)을 사용자에게 준다.

## 6. 마무리 보고

한국어로, **실제로 한 것만** 보고한다:

- 복사한 파일 / 유지한 파일 / 건너뛴 것과 그 이유
- `.claude/settings.json` 에 추가한 `permissions.deny` 항목
- `.gitignore` 에 추가한 줄. `.gitignore` 가 없어서 못 했으면 `.claude/.harness-weekly` 와
  `.claude/settings.local.json` 두 경로를 알리고, 무시 목록에 넣을지는 사용자가 정하게 한다.
- **`.bak` 를 남겼으면 경로를 나열하고, 내용 확인 후 지우라고 알린다.** 이유: `.gitignore` 에 안 걸려
  있으면 그대로 커밋된다 — 백업은 이 작업 한정이지 레포에 남길 것이 아니다.
- 루틴을 만들었으면 ID·주기(한국 시간)·대상 레포·URL
- 다음 단계 안내: **`/harness:harness` 로 B(준비) → C(논의)** 를 진행한다. C 논의에서
  `/harness:grilling` 으로 **이 프로젝트가 무엇을 만드는 것인지부터 하나씩** 정하고,
  그 결과로 `CLAUDE.md` placeholder(프로젝트명·제품 설명·기술 스택·아키텍처 규칙·§명령어)와
  `docs/PRD.md`·`ARCHITECTURE.md`·`RULES.md` 의 빈칸을 채우고, **필요한 선택 정본을 골라 `docs/` 로 꺼낸다.**
  `ARCHITECTURE`·`RULES` 의 `{...}` 는 **웹 예시**라 다른 스택이면 반드시 교체해야 한다.

> **이 스킬은 복사만 한다.** 프로젝트가 무엇인지 여기서 캐묻지 마라 — C 논의가 그 자리다.
> 여기서 물으면 같은 걸 두 번 묻게 되고, 파일 복사하러 온 사용자를 붙잡아 두게 된다.

선택 플러그인은 **필요할 때만** 알린다(강요하지 않는다):
- UI 프로젝트인데 화면 검증이 필요하면 → gstack `/design-review`
- C 논의에서 대안 발산을 원하면 → superpowers `brainstorming`
