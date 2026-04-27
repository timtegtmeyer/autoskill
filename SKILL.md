---
name: autoskill
description: This skill should be used when the user types "/autoskill", says "start autoskill", "begin auto-optimization", "iterate to a target", "auto-improve this", "self-improving loop", or asks to "optimize a system until it matches target results", "tune until it converges", "iterate this codebase against ground truth", or any variation of running a closed-loop, self-improving optimization process driven by Claude with a domain-expert subagent.
version: 0.1.0
---

# autoskill — autonomous optimization driver

Drive a closed-loop optimization where Claude orchestrates iterations of a user-defined pipeline against user-supplied target results. Every iteration runs in a detached subprocess so it does not consume the conversation's tokens. Claude polls progress at a user-chosen cadence, computes metrics, talks to a domain-expert subagent for improvement ideas, applies safe changes, appends to a persistent changelog, and continues until the goal is reached or `max_iterations` runs out.

The skill is **system-agnostic**. The "system" being optimized may be a codebase, a configuration, a transcription pipeline, an algorithm, a shell command chain, or any artifact Claude can read and modify with its tools.

## Activation

Trigger on `/autoskill` or any of the natural-language variants in the description.

When triggered:

1. Check for an existing project at `${SKILL_DIR}/projects/`. **Do not auto-resume.** If projects exist, list them but require the user to type `/autoskill resume <name>` explicitly. By default, start fresh.
2. Read the wizard questions in order from `${SKILL_DIR}/questions/` (filenames are sorted lexicographically).
3. After all questions answered, write a project workspace and ask the user `Start iteration 1? [Y/n]`.

`${SKILL_DIR}` resolves to the directory containing this `SKILL.md`.

## Wizard procedure

For each file in `${SKILL_DIR}/questions/*.md` (sorted), read it, present the question to the user, capture the answer, then **summarize the user's answer in one or two sentences** and append it to `projects/<name>/tmp/answers.md` under the question's heading. Never store the user's verbatim answer if it's long — always summarize. The summarized answer is the source of truth for the rest of the run.

After the wizard, the project workspace looks like this:

```
${SKILL_DIR}/projects/<project_name>/
├── tmp/
│   ├── answers.md             summarized wizard answers
│   ├── state.md               iteration counter, best score, sparkline
│   ├── manifest.md            raw ↔ target pairing
│   └── status/                subprocess status markers (iter_NNNN.{running,done,error})
├── raw/                        copied training/input data
├── target/                     copied target/ground-truth results
├── outputs/iter_NNNN/          per-iteration pipeline artifacts
├── iterations/iter_NNNN.md     per-iteration record (params, metrics, score, stdout digest)
├── changelog.md                cumulative log of subagent suggestions + applied changes (APPEND-ONLY)
└── summary.md                  written when the run ends
```

## Pairing raw ↔ target

After collecting raw and target file paths, attempt to auto-pair by **filename stem** (everything before the first dot, lowercased): e.g. `audio_001.wav` ↔ `transcript_001.txt`. If every raw file pairs cleanly with exactly one target, write `tmp/manifest.md` and continue silently. If pairing is ambiguous or incomplete, ask the user to provide an explicit manifest. Do not invent pairings.

Use the helper script `${SKILL_DIR}/scripts/pair_inputs.sh <raw_dir> <target_dir> <manifest_out>` — it returns exit 0 on clean auto-pair (manifest written) and exit 1 if user input is required.

## Iteration loop

After confirmation, run iterations until a stop condition fires.

### Per-iteration steps

1. **Resolve current pipeline configuration.** Read `tmp/answers.md` plus any agent-applied edits from `changelog.md`. The current pipeline definition lives in `tmp/answers.md` under `## Pipeline`.

2. **Spawn the runner as a detached subprocess.** Use:

   ```bash
   bash ${SKILL_DIR}/scripts/runner.sh <project_dir> <iter_number>
   ```

   Run it via the Bash tool with `run_in_background: true`. The runner immediately writes `tmp/status/iter_NNNN.running` and executes the pipeline command captured by the wizard. On clean exit it writes `iter_NNNN.done` with the runner's stdout/stderr summary. On non-zero exit it writes `iter_NNNN.error` with the failure detail. The pipeline command itself runs **outside the conversation** — the conversation only sees the marker files.

3. **Poll on the user-chosen cadence.** The wizard captured `check_interval_minutes` (default 2). After spawning the subprocess, schedule a re-check:
   - If running inside `/loop` dynamic mode, call `ScheduleWakeup` with `delaySeconds = check_interval_minutes * 60`, prompt = same `/autoskill` invocation.
   - Otherwise, instruct the user: "I'll wait `<N>` minutes then check. Type anything (or just wait) and I'll poll." When the user pings, poll.

4. **On each poll, read `tmp/status/iter_NNNN.*`.**
   - If `.running` only → emit a status update to the chat: `Iter N/MAX  | running  | elapsed Tm`. Schedule the next poll.
   - If `.done` → proceed to step 5.
   - If `.error` → record the error in `iterations/iter_NNNN.md`, append to `changelog.md`, then jump to step 7 (subagent advice) without scoring.

5. **Score the iteration.** Compute the metric defined in `tmp/answers.md` under `## Metric` against the artifacts in `outputs/iter_NNNN/` and the truth in `target/`, paired via `tmp/manifest.md`. The metric definition is procedural — execute the steps the wizard captured. Save raw metric values plus a normalized score in `[0, 1]` (1 = goal met) to `iterations/iter_NNNN.md`.

6. **Update state and show progress.** Write `tmp/state.md` with the current iteration, best score, last score, and a sparkline of recent scores using `▁▂▃▄▅▆▇█`. Print the same to chat:

   ```
   Iter 7/50  |  score 0.742  |  best 0.768  |  target ≥ 0.90
   recent: ▂▃▅▆▆▇▆
   progress: [████████████░░░░░░░░] 82% to target
   ```

   If the user did not set an explicit target, omit the progress bar; show `iter / max` only.

7. **Decide.** Compare the score against the convergence threshold (if set):
   - **Goal reached** → write `summary.md`, stop.
   - **Goal not reached** → spawn a domain-expert subagent for ideas (next step).

8. **Spawn the optimization subagent** via the Agent tool, `subagent_type: general-purpose`. Construct the prompt by filling `${SKILL_DIR}/references/subagent_brief.md` with:
   - the goal (from `tmp/answers.md`)
   - the **domain expertise persona** derived from the goal (the brief contains a `<<DOMAIN_EXPERT>>` placeholder — replace with a one-sentence "You are an expert in <X>" derived from the user's goal)
   - the metric definition
   - the pipeline definition
   - the last 5 iterations' params + scores
   - the **full changelog** (append-only file) so the subagent does not re-propose anything that was already tried and failed
   - the current parameter / config space

   The subagent returns markdown sections: `## hypothesis`, `## proposed_changes`, `## expected_impact`, `## risk`. Parse by header.

9. **Validate and apply suggestions** as the main agent. Reject any change that:
   - violates a constraint stated in `tmp/answers.md`
   - duplicates a change already in `changelog.md` that did not improve scores
   - cannot be expressed as a concrete file edit or config update Claude can perform with its own tools

   Apply accepted changes by editing the relevant files. Capture every applied or rejected change in `changelog.md` in append-only form (never overwrite — load and append).

10. **Append to `changelog.md`.** Use the format in `references/changelog_format.md`. Print the entry to chat as the iteration's closing status update.

11. **Increment iteration counter, return to step 1.**

### Stop conditions

The loop ends when **any** of these fire (check at the top of each iteration):

- `current_iteration > max_iterations`
- score ≥ convergence threshold
- the user has typed `/autoskill stop`, "stop", "halt", or "end" in chat
- a project file `tmp/STOP` exists (written by the user manually or by `/autoskill stop`)

On stop, write `summary.md` containing: best iteration's params + score, total iterations, total wall time, and key inflection points read from `changelog.md`.

## Subprocess constraints

- The runner subprocess is **session-bound**: if Claude Code is closed, the subprocess dies. This is intentional simplicity — explain this to the user during the wizard.
- The runner writes only inside the project workspace; never to global locations.
- Status markers are atomic: write `iter_NNNN.tmp` then rename to `iter_NNNN.done` so partial writes never confuse the poller.

## Changelog conventions

`changelog.md` is **append-only and persistent across runs**. Both Claude (main agent) and the optimization subagent read it before proposing changes. Any new project session for the same workspace continues the same file. See `references/changelog_format.md` for the exact entry format.

## Resources

- **`questions/`** — static wizard prompts, one per file. Edit these to change what the wizard asks. Filenames sort lexicographically and that's the order they're presented.
- **`scripts/runner.sh`** — the subprocess runner. Spawned with `run_in_background: true` per iteration.
- **`scripts/pair_inputs.sh`** — auto-pairs raw and target files by filename stem.
- **`scripts/init_project.sh`** — sets up the project workspace skeleton on first iteration.
- **`references/subagent_brief.md`** — template for the domain-expert optimization subagent.
- **`references/changelog_format.md`** — exact append format for `changelog.md`.
- **`references/wizard_flow.md`** — detailed wizard procedure and answer-summarization rules.
- **`references/metric_design.md`** — guidance for collaboratively defining the comparison metric during the wizard.

## Quick reference

| Task                       | File / command                                              |
|----------------------------|-------------------------------------------------------------|
| Start fresh                | `/autoskill`                                                |
| Resume named project       | `/autoskill resume <name>`                                  |
| Stop a running project     | `/autoskill stop` or write `projects/<name>/tmp/STOP`        |
| Inspect changelog          | `cat ${SKILL_DIR}/projects/<name>/changelog.md`             |
| Inspect last iteration     | `cat ${SKILL_DIR}/projects/<name>/iterations/iter_NNNN.md`  |

Always show the iteration counter in the chat status line as `<current>/<max>` (e.g. `3/50`).
