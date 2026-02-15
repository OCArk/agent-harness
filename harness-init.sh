#!/usr/bin/env bash
set -euo pipefail

# ============================================================
# Agent Harness Bootstrap
# Usage: bash harness-init.sh [project-name]
# Creates .harness/ directory with all template files
# ============================================================

PROJECT_NAME="${1:-$(basename "$(pwd)")}"
DATE=$(date +%Y-%m-%d)

echo "Initializing agent harness for: $PROJECT_NAME"
echo ""

# Prevent re-init
if [[ -d .harness ]]; then
    echo "ERROR: .harness/ directory already exists. Delete it first if you want to re-initialize."
    exit 1
fi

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
  "_schema_note": "Each session: {number, type (INIT|DEV|REVIEW), started_at (ISO), ended_at (ISO), feature_id (null for INIT/REVIEW), status (COMPLETED|PARTIAL|FAILED), commits[], smoke_pass (bool), e2e_pass (bool|null), regressions[]}",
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

    # === CUSTOMIZE THIS SECTION FOR YOUR PROJECT ===
    # Examples:
    #   npm test --passWithNoTests
    #   pytest tests/ -x -q
    #   go test ./...
    #   cargo test
    #
    # Default: verify features.json is valid JSON
    python3 -c "
import json, sys
with open('$HARNESS_DIR/features.json') as f:
    data = json.load(f)
    count = len(data.get('features', []))
    done = len([feat for feat in data['features'] if feat['status'] == 'done'])
    print(f'Features: {done}/{count} done')
" || fail "features.json is invalid"

    pass "Smoke test passed"
}

if [[ "${1:-}" != "--smoke" ]]; then
    info "Initializing project environment..."
    # === CUSTOMIZE: Add your project setup commands here ===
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
echo "============================================================"
echo "  Agent Harness initialized for '$PROJECT_NAME'"
echo "============================================================"
echo ""
echo "Created files:"
echo "  .harness/CLAUDE.md            — Agent instructions"
echo "  .harness/features.json        — Feature registry"
echo "  .harness/progress.txt         — Progress log"
echo "  .harness/init.sh              — Environment bootstrap"
echo "  .harness/session-history.json  — Session metadata"
echo ""
echo "Next steps:"
echo "  1. Edit .harness/features.json — add your features"
echo "  2. Edit .harness/init.sh — add project-specific setup/test commands"
echo "  3. Add 'See .harness/CLAUDE.md' to your root CLAUDE.md"
echo "  4. git add .harness/ && git commit -m '[harness] init: bootstrap harness'"
echo "  5. Start a Claude Code session — the agent will follow the harness protocol"
