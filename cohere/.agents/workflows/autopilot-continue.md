---
description: Word Ark — continue with the next unfinished phase (one phase per conversation).
---
1. Read AGENTS.md, docs/progress.md, docs/decisions.md, docs/locked.md and the next unfinished phase in docs/tasks.md.
2. Follow the AUTOPILOT loop in AGENTS.md for that ONE phase only: review the previous phase first, then tests first, build, `bash scripts/verify.sh full` (max 3 fix rounds), captures, ac-matrix and progress updates, commit and tag.
3. Run verify yourself in the terminal before finishing (Antigravity has no stop hook).
4. End with the bold line from AGENTS.md step 10, or the bold failure line from step 6.
