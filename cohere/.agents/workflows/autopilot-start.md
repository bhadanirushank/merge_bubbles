---
description: Word Ark — first run. Save pack files into the repo and run Phase 0.
---
1. If the repo does not yet contain AGENTS.md and docs/tasks.md, extract every `<!-- FILE: path -->` block from APP-FACTORY-PACK-WordArk.md into the repo at exactly that path (content unchanged) and commit `chore(pack): add Word Ark factory pack`.
2. Read AGENTS.md, docs/spec.md, docs/tasks.md and docs/rules/*.md.
3. Run Phase 0 using the AUTOPILOT loop in AGENTS.md. Run `bash scripts/verify.sh full` yourself in the terminal before finishing (Antigravity has no stop hook).
4. End with the bold line from AGENTS.md step 10, or the bold failure line from step 6.
