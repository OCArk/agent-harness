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
