# Merge Bubbles (`cohere`) — Workspace Engineering Rules

## 0. Quality Override (Highest Priority)
- Never trade away correctness, visual polish, original asset quality, test coverage, or stability for token savings.
- Maintain high reasoning (`Gemini 4 Hydrogen High`) on non-trivial architecture, physics, shader, and UI tasks; use whatever context, file reads, skills, or checks a complete result requires.

## 1. Scope & Context Hygiene
- Read [PROJECT_STATE.md](./PROJECT_STATE.md) first when orienting; update it only when architecture, catalog, commands, or known issues change.
- Inspect only files directly relevant to the task and dependencies; use targeted line ranges (`read_file` with `StartLine`/`EndLine`). Never read full `cohere/data/levels/levels.json` (inspect schema/samples cleanly via `LevelRepository` or short Python/PowerShell slices).
- Exclude binaries, exports, caches, and third-party dumps (`cohere/.godot/`, `cohere/build/`, `com.games.mergebubbles/`, `rea-apk/`, `*.apk`, `*.mp4`, raw `*_frames/`) from routine searches.
- Do not re-read unchanged files, repeat planning boilerplate, assign decorative personas, or dump unfiltered terminal logs.
- Use targeted `edit_file` patches on working files; reuse existing services (`GameManager`, `SaveManager`, `ThemeCatalog`, `MascotCatalog`, `UITheme`, `AudioManager`), components (`MascotDisplay`, `ParticleManager`), shaders, and scripts (`cohere/tools/`, `cohere/tests/`).

## 2. Skills & Conditional Guides
- Load only the `gamedev_skill` (`SKILL.md`) modules required by the current task; skip unrelated skills.
- Detailed technical conventions live in on-demand rules under [.agents/rules/](./.agents/rules/):
  - [godot_visuals_and_shaders.md](./.agents/rules/godot_visuals_and_shaders.md)
  - [physics_and_gameplay_guardrails.md](./.agents/rules/physics_and_gameplay_guardrails.md)
  - [verification_and_git.md](./.agents/rules/verification_and_git.md)

## 3. Assets, Testing & Git Discipline
- **No Low-Quality Fallbacks:** Maintain original/3D asset fidelity; never silently replace rejected or quota-blocked artwork with crude geometric/SVG placeholders. Report quota blocks cleanly and preserve working assets.
- **Keep Gameplay Intact:** Preserve unrelated gameplay, physics, level progression (`2,350` levels), word/title animations, and local user files (`cohere/scripts/services/audio_manager.gd`, `cohere/assets/audio/background_music.mp3*`, `cohere/build/`, player `user://` saves).
- **Mandatory Verification:** Always run affected Godot headless suites, shader compilation checks (`compile_shaders.gd`), relevant visual renders (`--write-movie` / `qa_*.gd`), and inspect contact sheets before claiming completion; never skip tests.
- **Video Analysis:** Inspect targeted timestamps and representative frames unless full-video analysis is genuinely required.
- **Reports:** Write one concise report combining changes, verification results, visual evidence, and remaining limitations (avoid duplicate multi-file restatements unless explicitly requested).
- **Git Workflow:** After verifying each milestone, stage only task-relevant files (never sweep unrelated local changes or binary build folders), commit, and push cleanly to `origin/main` (never force-push).

## 4. Final Response Format
Report concisely: what changed, relevant clickable file links, observed test/perf results, visual evidence paths, remaining limitations (if any), and commit/push hash.
