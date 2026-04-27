# Wizard flow — operating procedure

The wizard reads each file in `${SKILL_DIR}/questions/*.md` in lexicographic order, presents the prompt to the user, captures the answer, and writes a summarized version to `tmp/answers.md` in the project workspace.

## Bootstrap

Before the first question, run:

```bash
bash ${SKILL_DIR}/scripts/init_project.sh <project_name>
```

It creates the workspace skeleton:

```
projects/<project_name>/
├── tmp/
│   ├── answers.md       (header only at this point)
│   ├── status/          (empty dir)
├── raw/
├── target/
├── outputs/
├── iterations/
└── changelog.md         (header only at this point)
```

## Asking questions

For each question file:

1. Read the file. The first heading is the section name (e.g. `# Goal`); the body contains the question text and capture rules.
2. Present the question to the user verbatim (the body may contain examples — include them).
3. Wait for the user's answer in chat.
4. Apply the rules in the question file: validate, summarize, store under the section heading in `tmp/answers.md`.
5. Move to the next file.

## Summarization rule

Long user answers are **summarized** before storing. Targets:

- Free-form prose (goal, pipeline description, constraints) → 1–3 sentences.
- Lists (constraints, tools) → bullet points, one per item.
- Numeric / single-value answers (max iterations, threshold, check interval) → stored verbatim.
- Paths → stored verbatim.

The summary should preserve every constraint, value, and named tool from the original answer. If you compress and lose a detail, ask the user to re-confirm.

## Append vs overwrite

`tmp/answers.md` is built up section by section as the wizard progresses. **Each question's section is overwritten if the wizard is re-run** (e.g. the user backtracks). All other files in the workspace are append-only or write-once.

## File layout for `tmp/answers.md`

```markdown
# <project_name> — wizard answers

Created: <ISO-8601 UTC>

## Goal
<one-sentence summary>

## Domain
<3–6 word phrase>

## Max Iterations
<integer>

## Check Interval Minutes
<number>

## Target
<one-line summary>

## Raw
<one-line summary>

## Pipeline Command
```bash
<command verbatim>
```

## Pipeline Tools
- <tool>
- <tool>

## Tunable Parameters
| name | type | initial | range / choices |
|------|------|---------|-----------------|
| ... | ... | ... | ... |

## Metric
<paragraph + path to score script>

## Threshold
<float | null>

## Constraints
- <bullet>
- <bullet>
```

## After the wizard

- Show the user a clean rendering of `tmp/answers.md`.
- Run pre-flight checks: every tool resolves on `$PATH`, manifest is non-empty, score script (if any) is executable.
- Ask `Start iteration 1? [Y/n]` per `99_confirm.md`.

## Resume path

For `/autoskill resume <name>`:

1. Verify `projects/<name>/tmp/answers.md` exists.
2. Show the user the current state from `tmp/state.md`.
3. Show the last entry from `changelog.md`.
4. Ask `Continue from iteration <N+1>? [Y/n]`. Do not re-run the wizard.
