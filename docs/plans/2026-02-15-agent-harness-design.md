# Long-Running Agent Harness Design

> Based on: [Effective harnesses for long-running agents](https://www.anthropic.com/engineering/effective-harnesses-for-long-running-agents) (Anthropic Engineering Blog)
>
> Date: 2026-02-15
> Target: Claude Code CLI, general-purpose framework
> Approach: Enhanced Dual-Agent with 3-Phase Pipeline + Quality Gates

## 1. Problem Statement

Long-running AI agents must work in discrete sessions with limited context windows. Each new session starts with no memory. This causes:
- **Over-ambition**: Agent tries to complete everything in one session, runs out of context
- **Premature completion**: Agent sees partial progress and falsely declares the project done
- **Regression**: Agent breaks existing features while adding new ones

## 2. Architecture Overview

### File Structure

```
.harness/
├── CLAUDE.md            # Core instructions (switches by session type)
├── features.json        # Structured feature registry (JSON, not Markdown)
├── progress.txt         # Chronological progress log
├── init.sh              # Environment setup + smoke test
└── session-history.json # Session metadata

project-root/
├── CLAUDE.md            # Includes .harness/CLAUDE.md
└── ...project code...
```

### Three-Phase Session Lifecycle

| Session Type | Trigger | Core Responsibility |
|-------------|---------|---------------------|
| **INIT** | First run on a new project | Create features.json, init.sh, first progress entry, initial commit |
| **DEV** | Regular development sessions | Read progress → pick feature → implement → test → commit → update progress |
| **REVIEW** | Every 3-5 DEV sessions or manual trigger | Run full test suite, check regressions, clean up code, update feature estimates |

### Key Rules

- Each DEV session works on exactly **1 feature**
- Must fix known regressions before starting a new feature
- Commit message format: `[harness] <type>: F<id> - <description>`
- Session must update `progress.txt` before ending

## 3. Features Registry (features.json)

```jsonc
{
  "project": "my-project",
  "created_at": "2026-02-15",
  "features": [
    {
      "id": "F001",
      "category": "auth",
      "title": "User login + JWT Token",
      "description": "Implement email/password login, return JWT access token",
      "priority": 1,              // Lower = higher priority
      "dependencies": [],         // Other feature IDs that must be done first
      "estimated_sessions": 1,    // Estimated DEV sessions needed
      "status": "pending",        // pending | in_progress | done | blocked
      "passes_smoke": false,      // Smoke test passing?
      "passes_e2e": false,        // E2E test passing?
      "completed_at": null,
      "notes": ""
    }
  ]
}
```

### Feature Registry Constraints

1. **Agent-modifiable fields only**: `status`, `passes_smoke`, `passes_e2e`, `completed_at`, `notes`
2. **Human-managed fields (read-only for agent)**: `title`, `description`, `dependencies`, `priority`
3. **State machine**: `pending → in_progress → done` (no backward transitions)
4. **Dependency check**: Feature can only be selected if all dependencies are `done`
5. **JSON format**: Reduces risk of unintended agent modifications (validated by HN community experience)

### Feature Selection Algorithm

```
1. Filter features where status == "pending" AND all dependencies are "done"
2. Check for regressions (passes_smoke/passes_e2e was true, now false)
3. If regression exists → fix it first (mandatory)
4. Otherwise sort by priority ascending, select first
```

## 4. Progress Tracking (progress.txt)

### Format

```
# Project Progress Log
# Auto-maintained by harness. DO NOT manually edit unless necessary.

## Session #1 (INIT) - 2026-02-15 14:30
- Type: INIT
- Duration: ~15 min
- Actions:
  - Created features.json with 12 features
  - Created init.sh (npm install + dev server + smoke test)
  - Initial git commit: abc1234
- Environment: Node 20, Next.js 15, PostgreSQL 16
- Smoke Test: PASS
- Next Priority: F001 (User login + JWT Token)
```

### Required Fields Per Session Block

| Field | Description |
|-------|-------------|
| Type | INIT / DEV / REVIEW |
| Feature | Feature ID and title (DEV only) |
| Status | COMPLETED / PARTIAL / FAILED |
| Changes | Bullet list of what was done |
| Commits | Git commit hashes |
| Smoke Test | PASS / FAIL |
| E2E Test | PASS / PARTIAL / FAIL / N/A |
| Regressions | None or description of what broke |
| Next Priority | Feature ID for next session |

### Session Startup Protocol

Every new session must execute in this exact order:
1. `cat .harness/progress.txt` — read project history
2. `git log --oneline -20` — review recent commits
3. Read `.harness/features.json` — check feature states
4. `bash .harness/init.sh` — validate environment + run smoke test
5. If smoke test FAIL → this session's task is to fix the regression
6. If smoke test PASS → select next feature via Feature Selection Algorithm

## 5. Quality Gate

### Per-Session Quality Gate (before ending a DEV session)

```
Feature implementation complete
        │
        ▼
   Run smoke test ──FAIL──▶ Mark FAILED, record regression
        │ PASS
        ▼
   Run E2E test ──FAIL──▶ Mark PARTIAL, record what's missing
        │ PASS
        ▼
   git tag + commit
   Update features.json
   Update progress.txt
```

### Regression Priority Rule

- If smoke test fails at session start → **must fix first, no new features allowed**
- Any `passes_smoke: true` becoming `false` → automatically flagged as regression

## 6. CLAUDE.md Instructions Template

```markdown
# Agent Harness Instructions

## Identity
You are a long-running coding agent. Your work spans multiple sessions,
each with an independent context window. You communicate with your past
and future selves through the .harness/ directory.

## Session Startup Protocol (MUST execute strictly)
1. Read `.harness/progress.txt` — understand project history
2. Run `git log --oneline -20` — review recent changes
3. Read `.harness/features.json` — check feature states
4. Run `bash .harness/init.sh` — start environment + smoke test
5. If smoke test FAIL → this session: fix regression
6. If smoke test PASS → select next feature via algorithm

## Feature Selection Algorithm
1. Filter features.json for status == "pending"
2. Exclude features with non-"done" dependencies
3. Sort by priority ascending
4. Select first

## DEV Session Rules
- Work on exactly 1 feature per session
- Do NOT delete or modify title/description/dependencies/priority in features.json
- Only modify: status, passes_smoke, passes_e2e, completed_at, notes
- Every meaningful change must be git committed
- Commit format: [harness] <type>: F<id> - <description>

## Session End Protocol (MUST execute strictly)
1. Run smoke test (bash .harness/init.sh --smoke)
2. If E2E tests exist → run them
3. Update features.json for the completed feature
4. Append this session's record to progress.txt
5. git commit all .harness/ file changes
6. git tag session-<N>

## Absolute Prohibitions
- Skipping smoke test and claiming completion
- Working on multiple features simultaneously
- Deleting or weakening existing tests
- Deleting features from features.json
- Ending session without updating progress.txt
```

## 7. REVIEW Session Template

REVIEW sessions trigger every 3-5 DEV sessions. Focus:
- Run full test suite, verify all `passes_smoke`/`passes_e2e` fields are accurate
- Code cleanup (dead code, TODO cleanup)
- Update `estimated_sessions` in features.json based on actual experience
- Generate summary report appended to progress.txt

## 8. References

- [Effective harnesses for long-running agents - Anthropic](https://www.anthropic.com/engineering/effective-harnesses-for-long-running-agents)
- [HN Discussion](https://news.ycombinator.com/item?id=46081704)
- Key insight from HN: JSON format is more resistant to unintended agent modifications than Markdown
- Key insight from HN: Single-agent self-QA outperforms multi-agent QA coordination with current technology
