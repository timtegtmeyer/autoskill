# Confirmation

After all prior questions are answered:

1. Echo the contents of `tmp/answers.md` back to the user as a clean summary.
2. Verify pipeline tools resolve on `$PATH`. Report any missing.
3. Verify `tmp/manifest.md` is non-empty.
4. Ask: `Start iteration 1? [Y/n]`

Behavior:

- `Y` (default) → spawn the runner subprocess for iteration 1, then begin the polling loop per `SKILL.md`.
- `n` → leave the project workspace in place. Tell the user they can come back later with `/autoskill resume <project_name>`.
