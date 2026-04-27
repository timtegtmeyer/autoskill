# Changelog format

`changelog.md` is **append-only** and **persistent across runs**. Both Claude (orchestrator) and the optimization subagent read the entire file every iteration to avoid re-proposing failed changes.

## Header (written once on project creation)

```
# Changelog — <project_name>

Goal: <one-line goal from tmp/answers.md>
Started: <ISO-8601 UTC timestamp>

---
```

## Per-iteration entry (appended after every iteration)

```
## Iteration <N> — <ISO-8601 UTC timestamp>

**Score:** <new_score> (best so far: <best>; previous: <prev>)
**Status:** <done | error | goal_reached>

### Subagent suggestion
**Hypothesis:** <one-paragraph hypothesis>
**Proposed changes:**
- <bullet list of proposed changes verbatim from subagent>

**Expected impact:** <line>
**Risk:** <line>

### Decisions
**Applied:**
- <bullet list of changes that were actually applied, with concrete file edits / values>

**Rejected:**
- <change>: <reason — must reference a constraint, a prior failed attempt, or a feasibility issue>

### Metrics
- <metric_name>: <value>
- <metric_name>: <value>
- normalized_score: <0..1>

---
```

## Iteration entry on error

If the runner exited with `iter_NNNN.error`, the entry still gets written but skips scoring:

```
## Iteration <N> — <timestamp>

**Status:** error
**Error:** <one-paragraph summary from runner stderr>

### Subagent suggestion
[as usual — the subagent advises on how to recover]

### Decisions
[as usual]

---
```

## Closing entry (written when the loop ends)

```
## Run ended — <timestamp>

**Reason:** <max_iterations | threshold_met | user_stop | unrecoverable_error>
**Best iteration:** <iter_number>
**Best score:** <score>
**Total iterations:** <N>
**Total wall time:** <Xm Ys>

See `summary.md` for the full post-mortem.
```

## Rules

1. **Never overwrite.** Always read existing `changelog.md`, then append. Use `>> changelog.md` or equivalent — never `> changelog.md`.
2. **Never reorder.** Entries are strictly chronological.
3. **Never elide.** Even when the changelog grows long, the subagent receives the full file. If it ever becomes unwieldy (>100 iterations), the main agent may add a `### Tried-and-Failed Index` block at the top summarizing rejected approaches, but the per-iteration history must remain.
4. **One entry per iteration.** Even if the subagent runs but applies nothing, write the entry with `Applied: (none)` and the hypothesis.
