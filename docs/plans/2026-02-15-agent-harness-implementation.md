# Long-Running Agent Harness — Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Create a reusable harness template for long-running Claude Code agents, delivering `.harness/` directory with CLAUDE.md instructions, features.json registry, progress.txt log, init.sh script, and a setup CLI.

**Architecture:** Template-based framework — a set of convention files that can be copied into any project. A `harness-init.sh` bootstrap script creates the `.harness/` directory and populates templates. The root `CLAUDE.md` includes the harness instructions.

**Tech Stack:** Shell scripts (bash), JSON, Markdown. No external dependencies.

---

### Task 1: Create `.harness/` directory structure

**Files:**
- Create: `.harness/` directory
- Create: `.harness/.gitkeep`

**Step 1: Create the harness directory**

```bash
mkdir -p .harness
touch .harness/.gitkeep
```

**Step 2: Verify**

```bash
ls -la .harness/
```
Expected: directory exists with `.gitkeep`

**Step 3: Commit**

```bash
git add .harness/.gitkeep
git commit -m "[harness] init: create .harness directory structure"
```

---

### Task 2: Create `features.json` template

**Files:**
- Create: `.harness/features.json`

**Step 1: Write the features.json template**

```json
{
  "project": "PROJECT_NAME",
  "created_at": "YYYY-MM-DD",
  "version": "1.0",
  "features": [
    {
      "id": "F001",
      "category": "example",
      "title": "Example feature — replace with real feature",
      "description": "Detailed description of what this feature does and its acceptance criteria",
      "priority": 1,
      "dependencies": [],
      "estimated_sessions": 1,
      "status": "pending",
      "passes_smoke": false,
      "passes_e2e": false,
      "completed_at": null,
      "notes": ""
    }
  ]
}
```

**Step 2: Validate JSON is parseable**

```bash
python3 -c "import json; json.load(open('.harness/features.json')); print('VALID')"
```
Expected: `VALID`

**Step 3: Commit**

```bash
git add .harness/features.json
git commit -m "[harness] init: add features.json registry template"
```

---

### Task 3: Create `progress.txt` template

**Files:**
- Create: `.harness/progress.txt`

**Step 1: Write the progress.txt template**

```
# Project Progress Log
# Auto-maintained by harness. DO NOT manually edit unless necessary.
#
# Format per session:
#   ## Session #N (TYPE) - YYYY-MM-DD HH:MM
#   - Type: INIT | DEV | REVIEW
#   - Feature: F<id> - <title> (DEV only)
#   - Status: COMPLETED | PARTIAL | FAILED
#   - Changes:
#     - <bullet list>
#   - Commits: <hash1>, <hash2>
#   - Smoke Test: PASS | FAIL
#   - E2E Test: PASS | PARTIAL | FAIL | N/A
#   - Regressions: None | <description>
#   - Next Priority: F<id> (<title>)
#
# --- Sessions below this line ---
```

**Step 2: Verify file exists and is readable**

```bash
head -5 .harness/progress.txt
```
Expected: shows header comments

**Step 3: Commit**

```bash
git add .harness/progress.txt
git commit -m "[harness] init: add progress.txt tracking template"
```

---

### Task 4: Create `init.sh` environment bootstrap script

**Files:**
- Create: `.harness/init.sh`

**Step 1: Write init.sh**

```bash
#!/usr/bin/env bash
set -euo pipefail

# ============================================================
# Agent Harness — Environment Init & Smoke Test
# Usage:
#   bash .harness/init.sh          # Full init + smoke test
#   bash .harness/init.sh --smoke  # Smoke test only
# ============================================================

HARNESS_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(dirname "$HARNESS_DIR")"

cd "$PROJECT_DIR"

# --- Color helpers ---
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

pass() { echo -e "${GREEN}[PASS]${NC} $1"; }
fail() { echo -e "${RED}[FAIL]${NC} $1"; exit 1; }
info() { echo -e "${YELLOW}[INFO]${NC} $1"; }

# --- Smoke test function (customize per project) ---
run_smoke_test() {
    info "Running smoke test..."

    # === CUSTOMIZE THIS SECTION FOR YOUR PROJECT ===
    # Examples:
    #   npm test --passWithNoTests
    #   pytest tests/ -x -q
    #   go test ./...
    #   cargo test
    #
    # Default: just verify features.json is valid JSON
    python3 -c "
import json, sys
with open('$HARNESS_DIR/features.json') as f:
    data = json.load(f)
    count = len(data.get('features', []))
    done = len([f for f in data['features'] if f['status'] == 'done'])
    print(f'Features: {done}/{count} done')
" || fail "features.json is invalid"

    pass "Smoke test passed"
}

# --- Full init (skip if --smoke) ---
if [[ "${1:-}" != "--smoke" ]]; then
    info "Initializing project environment..."

    # === CUSTOMIZE: Add your project setup commands here ===
    # Examples:
    #   npm install
    #   pip install -r requirements.txt
    #   go mod download

    info "Environment ready"
fi

# --- Always run smoke test ---
run_smoke_test

echo ""
info "Harness init complete. Ready for agent session."
```

**Step 2: Make executable**

```bash
chmod +x .harness/init.sh
```

**Step 3: Run to verify it works**

```bash
bash .harness/init.sh
```
Expected: `[PASS] Smoke test passed` and `Harness init complete`

**Step 4: Commit**

```bash
git add .harness/init.sh
git commit -m "[harness] init: add init.sh environment bootstrap + smoke test"
```

---

### Task 5: Create `session-history.json`

**Files:**
- Create: `.harness/session-history.json`

**Step 1: Write session-history.json**

```json
{
  "sessions": []
}
```

This file will be appended by the agent at session end:
```json
{
  "sessions": [
    {
      "number": 1,
      "type": "INIT",
      "started_at": "2026-02-15T14:30:00Z",
      "feature_id": null,
      "status": "COMPLETED",
      "commits": ["abc1234"],
      "smoke_pass": true,
      "e2e_pass": null,
      "regressions": []
    }
  ]
}
```

**Step 2: Validate JSON**

```bash
python3 -c "import json; json.load(open('.harness/session-history.json')); print('VALID')"
```
Expected: `VALID`

**Step 3: Commit**

```bash
git add .harness/session-history.json
git commit -m "[harness] init: add session-history.json metadata store"
```

---

### Task 6: Create `.harness/CLAUDE.md` — Core Agent Instructions

**Files:**
- Create: `.harness/CLAUDE.md`

**Step 1: Write the CLAUDE.md harness instructions**

```markdown
# Agent Harness Instructions

## Identity

You are a long-running coding agent. Your work spans multiple sessions,
each with an independent context window. You communicate with your past
and future selves through the `.harness/` directory.

**Read these files FIRST before doing anything else.**

## Session Startup Protocol (MUST execute strictly)

1. Read `.harness/progress.txt` — understand project history
2. Run `git log --oneline -20` — review recent changes
3. Read `.harness/features.json` — check feature states
4. Run `bash .harness/init.sh` — start environment + smoke test
5. If smoke test **FAIL** → this session's only task is to fix the regression
6. If smoke test **PASS** → select next feature via Feature Selection Algorithm

## Feature Selection Algorithm

1. Filter `features.json` for `status == "pending"`
2. Exclude features whose `dependencies` contain any non-`"done"` feature
3. Sort remaining by `priority` ascending
4. Select the first one
5. Set its `status` to `"in_progress"`

## DEV Session Rules

- Work on exactly **1 feature** per session
- Do NOT delete or modify `title`, `description`, `dependencies`, `priority` in features.json
- Only modify: `status`, `passes_smoke`, `passes_e2e`, `completed_at`, `notes`
- Every meaningful change must be git committed
- Commit format: `[harness] <type>: F<id> - <description>`
  - Types: `feat`, `fix`, `test`, `refactor`, `docs`

## Session End Protocol (MUST execute strictly)

1. Run smoke test: `bash .harness/init.sh --smoke`
2. If E2E tests exist → run them
3. Update `features.json`:
   - Set `status` to `"done"` (if all tests pass) or keep `"in_progress"` (if partial)
   - Set `passes_smoke` and `passes_e2e` accordingly
   - Set `completed_at` to ISO timestamp if done
4. Append this session's record to `progress.txt` (see format in file header)
5. Update `session-history.json` with session metadata
6. `git add .harness/ && git commit -m "[harness] session: update progress"`
7. `git tag session-<N>` where N = session number

## REVIEW Session (every 3-5 DEV sessions)

When instructed to run a REVIEW session:
1. Run full test suite (not just smoke)
2. Verify every `passes_smoke`/`passes_e2e` field in features.json is accurate
3. Clean up dead code and resolve TODOs
4. Update `estimated_sessions` based on actual experience
5. Append REVIEW summary to progress.txt

## Absolute Prohibitions

- Skipping smoke test and claiming completion
- Working on multiple features simultaneously
- Deleting or weakening existing tests
- Deleting features from features.json
- Ending session without updating progress.txt
- Setting `status: "done"` without passing smoke test
- Modifying human-managed fields (title, description, dependencies, priority)
```

**Step 2: Verify file renders properly**

```bash
wc -l .harness/CLAUDE.md
```
Expected: ~60-70 lines

**Step 3: Commit**

```bash
git add .harness/CLAUDE.md
git commit -m "[harness] init: add core CLAUDE.md agent instructions"
```

---

### Task 7: Create root `CLAUDE.md` include

**Files:**
- Create or modify: `CLAUDE.md` (project root)

**Step 1: Write root CLAUDE.md**

If root `CLAUDE.md` does not exist, create it. If it does, prepend the include line.

```markdown
<!-- Import harness instructions -->
See .harness/CLAUDE.md for agent harness protocol.

# Project: PROJECT_NAME

## Quick Start
- Run `bash .harness/init.sh` to set up environment
- Read `.harness/progress.txt` for project history
- Read `.harness/features.json` for feature status
```

**Step 2: Commit**

```bash
git add CLAUDE.md
git commit -m "[harness] init: add root CLAUDE.md with harness include"
```

---

### Task 8: Create `harness-init.sh` bootstrap script

**Files:**
- Create: `harness-init.sh` (project root, one-time setup CLI)

**Step 1: Write the bootstrap script**

This is the "copy template into any project" script. It copies all `.harness/` template files and customizes placeholders.

```bash
#!/usr/bin/env bash
set -euo pipefail

# ============================================================
# Agent Harness Bootstrap
# Usage: bash harness-init.sh <project-name>
# Creates .harness/ directory with all template files
# ============================================================

PROJECT_NAME="${1:-$(basename "$(pwd)")}"
DATE=$(date +%Y-%m-%d)

echo "Initializing agent harness for: $PROJECT_NAME"

# Create directory
mkdir -p .harness

# --- features.json ---
cat > .harness/features.json << FEATURES_EOF
{
  "project": "$PROJECT_NAME",
  "created_at": "$DATE",
  "version": "1.0",
  "features": []
}
FEATURES_EOF

# --- progress.txt ---
cat > .harness/progress.txt << 'PROGRESS_EOF'
# Project Progress Log
# Auto-maintained by harness. DO NOT manually edit unless necessary.
#
# Format per session:
#   ## Session #N (TYPE) - YYYY-MM-DD HH:MM
#   - Type: INIT | DEV | REVIEW
#   - Feature: F<id> - <title> (DEV only)
#   - Status: COMPLETED | PARTIAL | FAILED
#   - Changes:
#     - <bullet list>
#   - Commits: <hash1>, <hash2>
#   - Smoke Test: PASS | FAIL
#   - E2E Test: PASS | PARTIAL | FAIL | N/A
#   - Regressions: None | <description>
#   - Next Priority: F<id> (<title>)
#
# --- Sessions below this line ---
PROGRESS_EOF

# --- session-history.json ---
cat > .harness/session-history.json << 'HISTORY_EOF'
{
  "sessions": []
}
HISTORY_EOF

# --- init.sh ---
cat > .harness/init.sh << 'INIT_EOF'
#!/usr/bin/env bash
set -euo pipefail

HARNESS_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(dirname "$HARNESS_DIR")"
cd "$PROJECT_DIR"

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

pass() { echo -e "${GREEN}[PASS]${NC} $1"; }
fail() { echo -e "${RED}[FAIL]${NC} $1"; exit 1; }
info() { echo -e "${YELLOW}[INFO]${NC} $1"; }

run_smoke_test() {
    info "Running smoke test..."
    python3 -c "
import json, sys
with open('$HARNESS_DIR/features.json') as f:
    data = json.load(f)
    count = len(data.get('features', []))
    done = len([f for f in data['features'] if f['status'] == 'done'])
    print(f'Features: {done}/{count} done')
" || fail "features.json is invalid"
    pass "Smoke test passed"
}

if [[ "${1:-}" != "--smoke" ]]; then
    info "Initializing project environment..."
    # === CUSTOMIZE: Add project setup commands here ===
    info "Environment ready"
fi

run_smoke_test
echo ""
info "Harness init complete. Ready for agent session."
INIT_EOF
chmod +x .harness/init.sh

# --- CLAUDE.md (harness instructions) ---
cat > .harness/CLAUDE.md << 'CLAUDE_EOF'
# Agent Harness Instructions

## Identity

You are a long-running coding agent. Your work spans multiple sessions,
each with an independent context window. You communicate with your past
and future selves through the `.harness/` directory.

**Read these files FIRST before doing anything else.**

## Session Startup Protocol (MUST execute strictly)

1. Read `.harness/progress.txt` — understand project history
2. Run `git log --oneline -20` — review recent changes
3. Read `.harness/features.json` — check feature states
4. Run `bash .harness/init.sh` — start environment + smoke test
5. If smoke test **FAIL** → this session's only task is to fix the regression
6. If smoke test **PASS** → select next feature via Feature Selection Algorithm

## Feature Selection Algorithm

1. Filter `features.json` for `status == "pending"`
2. Exclude features whose `dependencies` contain any non-`"done"` feature
3. Sort remaining by `priority` ascending
4. Select the first one
5. Set its `status` to `"in_progress"`

## DEV Session Rules

- Work on exactly **1 feature** per session
- Do NOT delete or modify `title`, `description`, `dependencies`, `priority` in features.json
- Only modify: `status`, `passes_smoke`, `passes_e2e`, `completed_at`, `notes`
- Every meaningful change must be git committed
- Commit format: `[harness] <type>: F<id> - <description>`
  - Types: `feat`, `fix`, `test`, `refactor`, `docs`

## Session End Protocol (MUST execute strictly)

1. Run smoke test: `bash .harness/init.sh --smoke`
2. If E2E tests exist → run them
3. Update `features.json`:
   - Set `status` to `"done"` (if all tests pass) or keep `"in_progress"` (if partial)
   - Set `passes_smoke` and `passes_e2e` accordingly
   - Set `completed_at` to ISO timestamp if done
4. Append this session's record to `progress.txt` (see format in file header)
5. Update `session-history.json` with session metadata
6. `git add .harness/ && git commit -m "[harness] session: update progress"`
7. `git tag session-<N>` where N = session number

## REVIEW Session (every 3-5 DEV sessions)

When instructed to run a REVIEW session:
1. Run full test suite (not just smoke)
2. Verify every `passes_smoke`/`passes_e2e` field in features.json is accurate
3. Clean up dead code and resolve TODOs
4. Update `estimated_sessions` based on actual experience
5. Append REVIEW summary to progress.txt

## Absolute Prohibitions

- Skipping smoke test and claiming completion
- Working on multiple features simultaneously
- Deleting or weakening existing tests
- Deleting features from features.json
- Ending session without updating progress.txt
- Setting `status: "done"` without passing smoke test
- Modifying human-managed fields (title, description, dependencies, priority)
CLAUDE_EOF

echo ""
echo "✅ Harness initialized for '$PROJECT_NAME'"
echo ""
echo "Next steps:"
echo "  1. Edit .harness/features.json — add your features"
echo "  2. Edit .harness/init.sh — add project-specific setup commands"
echo "  3. Add 'See .harness/CLAUDE.md' to your root CLAUDE.md"
echo "  4. git add .harness/ && git commit -m '[harness] init: bootstrap harness'"
echo "  5. Start a new Claude Code session — the agent will follow the harness protocol"
```

**Step 2: Make executable**

```bash
chmod +x harness-init.sh
```

**Step 3: Test the bootstrap**

```bash
# Test in a temp directory
TMPDIR=$(mktemp -d)
cp harness-init.sh "$TMPDIR/"
cd "$TMPDIR" && git init && bash harness-init.sh test-project
ls -la .harness/
bash .harness/init.sh
cd - && rm -rf "$TMPDIR"
```
Expected: All files created, smoke test passes

**Step 4: Commit**

```bash
git add harness-init.sh
git commit -m "[harness] init: add harness-init.sh bootstrap script"
```

---

### Task 9: Integration test — end-to-end dry run

**Files:**
- No new files

**Step 1: Run bootstrap in a temp project**

```bash
TMPDIR=$(mktemp -d)
cd "$TMPDIR"
git init
cp /path/to/harness-init.sh .
bash harness-init.sh e2e-test
```

**Step 2: Add a test feature to features.json**

```bash
python3 -c "
import json
with open('.harness/features.json', 'r+') as f:
    data = json.load(f)
    data['features'].append({
        'id': 'F001',
        'category': 'core',
        'title': 'Hello World endpoint',
        'description': 'Create GET /hello that returns {\"message\": \"world\"}',
        'priority': 1,
        'dependencies': [],
        'estimated_sessions': 1,
        'status': 'pending',
        'passes_smoke': False,
        'passes_e2e': False,
        'completed_at': None,
        'notes': ''
    })
    f.seek(0)
    json.dump(data, f, indent=2)
    f.truncate()
"
```

**Step 3: Verify smoke test still passes**

```bash
bash .harness/init.sh --smoke
```
Expected: `[PASS] Smoke test passed`, shows `Features: 0/1 done`

**Step 4: Simulate a session completion — update feature status**

```bash
python3 -c "
import json
from datetime import datetime
with open('.harness/features.json', 'r+') as f:
    data = json.load(f)
    data['features'][0]['status'] = 'done'
    data['features'][0]['passes_smoke'] = True
    data['features'][0]['passes_e2e'] = True
    data['features'][0]['completed_at'] = datetime.now().isoformat()
    f.seek(0)
    json.dump(data, f, indent=2)
    f.truncate()
"
bash .harness/init.sh --smoke
```
Expected: `Features: 1/1 done`

**Step 5: Clean up**

```bash
cd -
rm -rf "$TMPDIR"
```

**Step 6: Final commit — tag release**

```bash
git tag v0.1.0-harness
```

---

## Summary

| Task | Deliverable | Est. Time |
|------|-------------|-----------|
| 1 | `.harness/` directory | 1 min |
| 2 | `features.json` template | 2 min |
| 3 | `progress.txt` template | 2 min |
| 4 | `init.sh` bootstrap script | 3 min |
| 5 | `session-history.json` | 1 min |
| 6 | `.harness/CLAUDE.md` instructions | 3 min |
| 7 | Root `CLAUDE.md` include | 1 min |
| 8 | `harness-init.sh` one-command setup | 5 min |
| 9 | Integration test dry run | 3 min |

**Total: 9 tasks, ~20 minutes**
