# Agent Harness Template

See `.harness/CLAUDE.md` for the complete agent harness protocol.

## Quick Start

1. Run `bash .harness/init.sh` to set up environment
2. Read `.harness/progress.txt` for project history
3. Read `.harness/features.json` for feature status

## Project Structure

```
.harness/
├── CLAUDE.md            # Core agent instructions
├── features.json        # Feature registry (JSON)
├── progress.txt         # Chronological progress log
├── init.sh              # Environment bootstrap + smoke test
└── session-history.json # Session metadata
```
