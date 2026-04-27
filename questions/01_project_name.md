# Project name

Ask:

> What should we call this project? (Used as the workspace folder name. Letters, numbers, dashes, underscores. Example: `whisper-tuning`, `solver-v2`, `dashboard-perf`.)

Validate:

- Non-empty.
- Matches `^[A-Za-z0-9_-]+$`.
- No existing project with the same name (check `${SKILL_DIR}/projects/<name>/`). If a collision occurs, suggest appending a number and re-ask.

Save the chosen name as `project_name` (no summarization needed — store verbatim).
