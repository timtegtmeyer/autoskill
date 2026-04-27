# autoskill

A Claude Code skill that turns Claude into a self-improving optimization driver.

You give it:

- a **goal** (in plain English)
- a **target** (ground-truth files: transcripts, expected outputs, images, anything)
- **raw input data** to process
- a **pipeline** to run (any shell command, any tool, any model)
- a **comparison metric** (collaboratively designed during the wizard)
- a **max iteration count**

It runs a closed loop:

1. Spawns the pipeline as a **detached subprocess** so the work doesn't burn conversation tokens.
2. Polls progress at a user-chosen cadence and shows status updates with the live iteration counter (`3/50`).
3. When an iteration finishes, scores it against your targets.
4. If the goal isn't reached, it consults a **domain-expert subagent** for optimization ideas, validates the suggestions, applies the safe ones, and writes an append-only `changelog.md` so prior failed attempts are never repeated.
5. Loops until the goal is met, `max_iterations` is hit, or you say `stop`.

The "system" being optimized can be anything Claude can read and modify: a codebase, an algorithm, a transcription pipeline, a build configuration, a data-processing script, even a math problem.

## Install

```bash
git clone https://github.com/timtegtmeyer/autoskill.git
cd autoskill
bash install.sh
```

This copies the skill to `~/.claude/skills/autoskill/`. Open Claude Code in any directory and type:

```
/autoskill
```

To uninstall:

```bash
bash install.sh --uninstall
```

To overwrite an existing install:

```bash
bash install.sh --force
```

## Use

Type `/autoskill` in a Claude Code conversation. The wizard asks ~10 short questions:

1. Project name
2. Goal (in one or two sentences — this also defines the optimization subagent's domain expertise)
3. Max iterations
4. Check interval (how often Claude polls the running subprocess)
5. Path to target / ground-truth files
6. Path to raw / input data
7. Pipeline command (the shell command that runs **one** iteration)
8. Comparison metric (Claude proposes 2–3 candidates appropriate to your domain; you pick or override)
9. Convergence threshold (optional)
10. Constraints (optional)

After confirming, the loop starts. You can leave Claude Code open and watch the per-iteration status updates. The pipeline runs outside the conversation; Claude only wakes up at the check interval to evaluate results, talk to the subagent, and apply changes.

## What gets saved

Everything lives under the skill directory:

```
~/.claude/skills/autoskill/projects/<your_project>/
├── tmp/
│   ├── answers.md       summarized wizard answers (source of truth)
│   ├── state.md         current iteration, best score, sparkline
│   ├── manifest.md      raw ↔ target pairing
│   └── status/          subprocess status markers (iter_NNNN.{running,done,error})
├── raw/                 copies of your input data
├── target/              copies of your ground-truth
├── outputs/iter_NNNN/   per-iteration pipeline artifacts
├── iterations/iter_NNNN.md   per-iteration record
├── changelog.md         append-only log of every change attempted
└── summary.md           written when the run ends
```

## Resume

The subprocess is **session-bound** — closing Claude Code kills it. To pick up where you left off later:

```
/autoskill resume <project_name>
```

The full changelog is preserved across sessions, so the optimization subagent always has the complete history of what's been tried.

## Stop

Any of these stops a running loop gracefully (after the current iteration finishes):

- Type `/autoskill stop` in chat.
- Type `stop`, `halt`, or `end`.
- Create a `STOP` file: `touch ~/.claude/skills/autoskill/projects/<name>/tmp/STOP`.

## Layout of this repo

```
autoskill/
├── SKILL.md               main skill runbook (loaded when /autoskill triggers)
├── questions/             static wizard prompts (one .md per question)
├── references/            longer docs loaded into context as needed
│   ├── subagent_brief.md      template for the optimization subagent
│   ├── changelog_format.md    append-only changelog spec
│   ├── wizard_flow.md         wizard operating procedure
│   └── metric_design.md       guidance for collaborative metric design
├── scripts/               executable utilities
│   ├── init_project.sh        bootstrap a project workspace
│   ├── pair_inputs.sh         auto-pair raw ↔ target by filename stem
│   └── runner.sh              the iteration subprocess
├── install.sh
└── README.md
```

## Requirements

- Claude Code installed.
- Whatever your pipeline needs (model binaries, language runtimes, scripts, etc.) on `$PATH`.
- That's it. The skill itself has no Python, no Docker, no daemon.

## License

MIT.
