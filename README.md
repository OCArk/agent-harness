# Agent Harness — Long-Running Agent Framework

A convention-based framework for Claude Code agents working across multiple sessions. Based on [Effective harnesses for long-running agents](https://www.anthropic.com/engineering/effective-harnesses-for-long-running-agents) by Anthropic.

## Quick Start

```bash
# 1. Copy bootstrap script to your project
cp harness-init.sh /path/to/your-project/
cd /path/to/your-project

# 2. Run bootstrap
bash harness-init.sh my-project

# 3. Add features to the registry
# Edit .harness/features.json (see Feature Registry section)

# 4. Customize the smoke test
# Edit .harness/init.sh (see Customization section)

# 5. Reference harness in your root CLAUDE.md
echo 'See .harness/CLAUDE.md for agent harness protocol.' >> CLAUDE.md

# 6. Commit
git add .harness/ CLAUDE.md
git commit -m '[harness] init: bootstrap agent harness'

# 7. Start a Claude Code session — agent follows the protocol automatically
```

## How It Works

### Three-Phase Session Lifecycle

```
INIT (first run)
  │  Creates features.json, init.sh, progress log
  │  Initial git commit
  ▼
DEV (every session)
  │  Read progress → Pick 1 feature → Implement → Test → Commit → Update progress
  │  Repeat N times...
  ▼
REVIEW (every 3-5 DEV sessions)
     Run full tests, check regressions, clean code, update estimates
```

### Session Startup Protocol

Every new agent session executes these steps in order:

1. Read `.harness/progress.txt` — understand what happened before
2. Run `git log --oneline -20` — review recent commits
3. Read `.harness/features.json` — check feature states
4. Run `bash .harness/init.sh` — validate environment + smoke test
5. If smoke test **FAIL** → fix regression (mandatory)
6. If smoke test **PASS** → select next feature by priority

### Feature Selection Algorithm

```
1. Filter features where status == "pending"
2. Exclude features with unmet dependencies
3. Sort by priority (ascending)
4. Select first available
```

Regressions always take priority over new features.

## File Structure

```
.harness/
├── CLAUDE.md            # Agent instructions (startup, rules, prohibitions)
├── features.json        # Feature registry (JSON, not Markdown)
├── progress.txt         # Chronological progress log
├── init.sh              # Environment bootstrap + smoke test
└── session-history.json # Session metadata (JSON)
```

## Feature Registry

### Adding Features

Edit `.harness/features.json`:

```json
{
  "project": "my-project",
  "created_at": "2026-02-15",
  "version": "1.0",
  "features": [
    {
      "id": "F001",
      "category": "auth",
      "title": "User login with JWT",
      "description": "POST /api/auth/login accepts email+password, returns JWT token",
      "priority": 1,
      "dependencies": [],
      "estimated_sessions": 1,
      "status": "pending",
      "passes_smoke": false,
      "passes_e2e": false,
      "completed_at": null,
      "notes": ""
    },
    {
      "id": "F002",
      "category": "auth",
      "title": "User registration",
      "description": "POST /api/auth/register with email verification",
      "priority": 2,
      "dependencies": ["F001"],
      "estimated_sessions": 2,
      "status": "pending",
      "passes_smoke": false,
      "passes_e2e": false,
      "completed_at": null,
      "notes": ""
    }
  ]
}
```

### Field Ownership

| Field | Owner | Description |
|-------|-------|-------------|
| `id` | Human | Unique feature ID (F001, F002, ...) |
| `category` | Human | Grouping category |
| `title` | Human | Short feature name |
| `description` | Human | Detailed acceptance criteria |
| `priority` | Human | Lower number = higher priority |
| `dependencies` | Human | Feature IDs that must be done first |
| `estimated_sessions` | Human (Review) | Estimated DEV sessions needed |
| `status` | Agent | `pending` → `in_progress` → `done` |
| `passes_smoke` | Agent | Smoke test passing? |
| `passes_e2e` | Agent | E2E test passing? |
| `completed_at` | Agent | ISO timestamp when done |
| `notes` | Agent | Implementation notes |

**Why JSON?** Agents are less likely to accidentally modify JSON files compared to Markdown (validated by community experience).

## Customization

### init.sh — Project-Specific Setup

Edit the `run_smoke_test()` function and the environment init section:

```bash
# Example: FastAPI + Next.js project
run_smoke_test() {
    info "Running smoke test..."

    # 1. Validate features.json
    python3 -c "..." || fail "features.json invalid"

    # 2. Check Python dependencies
    python3 -c "import fastapi, uvicorn, asyncpg" || fail "Missing Python deps"

    # 3. Run project smoke test
    python3 -m apps.api.scripts.smoke_batch_chain || fail "Smoke test failed"

    pass "Smoke test passed"
}
```

### Adding E2E Tests

If your project has browser-based E2E tests, add them to the smoke test:

```bash
# After smoke test passes
info "Running E2E tests..."
npx playwright test --reporter=list || fail "E2E tests failed"
```

## Progress Log Format

Each session appends a block to `.harness/progress.txt`:

```
## Session #3 (DEV) - 2026-02-16 10:00
- Type: DEV
- Feature: F002 - User registration
- Status: COMPLETED
- Changes:
  - Added /api/auth/register endpoint
  - Added registration form with validation
  - Added email verification flow
- Commits: abc1234, def5678
- Smoke Test: PASS
- E2E Test: PASS
- Regressions: None
- Next Priority: F003 (Dashboard overview)
```

## Quality Gate

Before ending any DEV session, the agent must:

```
Implementation complete
    │
    ▼
Run smoke test ──FAIL──▶ Mark FAILED, record regression
    │ PASS
    ▼
Run E2E test ──FAIL──▶ Mark PARTIAL, record issues
    │ PASS
    ▼
git commit + tag
Update features.json
Update progress.txt
```

## Agent Prohibitions

The agent is explicitly forbidden from:

- Skipping smoke test and claiming completion
- Working on multiple features simultaneously
- Deleting or weakening existing tests
- Deleting features from features.json
- Ending session without updating progress.txt
- Setting `status: "done"` without passing smoke test
- Modifying human-managed fields

## Commit Convention

```
[harness] feat: F001 - implement user login
[harness] fix: F001 - fix JWT token expiry
[harness] test: F001 - add login E2E test
[harness] session: update progress
```

## Tips

- **Keep features small**: 1-2 sessions per feature works best
- **Use dependencies**: Prevent agents from building on incomplete foundations
- **Run REVIEW sessions**: Every 3-5 DEV sessions to catch drift
- **JSON over Markdown**: For any file the agent modifies frequently
- **Git tags**: `session-<N>` tags provide clean rollback points
- **Don't over-specify**: Let the agent figure out implementation details

## References

- [Effective harnesses for long-running agents - Anthropic](https://www.anthropic.com/engineering/effective-harnesses-for-long-running-agents)
- [HN Discussion](https://news.ycombinator.com/item?id=46081704)
