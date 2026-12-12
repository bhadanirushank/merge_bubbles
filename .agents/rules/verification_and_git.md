---
trigger: model_decision
description: Verification commands, Movie Maker capture rules, reporting format, and Git commit/push discipline. Load when testing, capturing visuals/videos, writing reports, or committing/pushing changes.
---

# Verification, Capture & Git Discipline

## Exact Executables & Paths (Windows PowerShell 5.1)
- Godot Console: `C:\Users\rushank\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe`
- Project Path: `D:\antigravity workspace\game\merge_bubbles\cohere`
- PowerShell 5.1 syntax only (use `;` and check `$LASTEXITCODE`, never `&&` or `||`).

## Test & Capture Rules
- Always isolate test saves via `user://test_*_save.json` or `user://qa_*_save.json` and delete temp saves afterward; never modify player save data under `%APPDATA%\Godot\app_userdata\Cohere\`.
- In Movie Maker captures (`--fixed-fps 30 --write-movie out.avi`), await `process_frame` (1:1 with rendered video frames) rather than `physics_frame` (60 Hz) so video durations match wall-clock seconds cleanly, then encode to `.mp4` via `ffmpeg` and verify via `ffprobe`.
- Every `SceneTree` test runner must exit cleanly via `quit(1 if failed > 0 else 0)` even if sub-checks fail.
- Keep terminal output concise: summarize per-suite pass/fail and timing; inspect detailed logs only on failures.

## Git Commit & Push Checklist
1. Check `git status --short` from `D:\antigravity workspace\game\merge_bubbles`.
2. Keep pre-existing local edits (`cohere/scripts/services/audio_manager.gd`, `cohere/assets/audio/background_music.mp3*`, `cohere/build/`, unrelated old `.uid`s/reports) unstaged unless requested.
3. Exclude large raw captures (`*.mp4`, `*.avi`, raw frame folders) via `.gitignore`.
4. Commit staged files cleanly and run `git push origin HEAD:main` (never `--force`).
5. Report exact commit hash and observed verification output.
