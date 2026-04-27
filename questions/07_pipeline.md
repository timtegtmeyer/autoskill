# Pipeline definition

Ask:

> How should the pipeline produce a result for one input? Be specific. This will be executed for each iteration as a shell command (or a small bash block). It will receive these environment variables:
>
> - `AUTOSKILL_RAW` — absolute path to the raw input directory
> - `AUTOSKILL_TARGET` — absolute path to the target directory
> - `AUTOSKILL_OUTPUTS` — absolute path where outputs MUST be written for this iteration
> - `AUTOSKILL_MANIFEST` — absolute path to `tmp/manifest.md`
> - `AUTOSKILL_PROJECT` — absolute path to the project workspace
> - `AUTOSKILL_ITER` — current iteration number (1-based)
>
> Tell me:
>
> 1. The shell command (or commands) that runs **one iteration**. It must process every paired raw input and write its outputs into `$AUTOSKILL_OUTPUTS`.
> 2. Any tools, models, scripts, or environments it depends on (so I can verify they exist before iteration 1).
> 3. Any tunable parameters that should change between iterations — and their initial values.

Examples:

- "Run `whisper $infile --model large-v3 --output-dir $AUTOSKILL_OUTPUTS` for each .wav. Tunable: model size (medium / large-v3 / large-v3-turbo), beam size (default 5), temperature (default 0.0)."
- "Run `python solve.py --input $infile --out $AUTOSKILL_OUTPUTS/$basename.json`. Tunable: time limit, search heuristic (a-star / greedy / random), max depth."
- "Use my dev environment at `/home/user/myrepo` — call `make benchmark INPUT=$infile OUT=$AUTOSKILL_OUTPUTS`. Tunable: optimization level, cache size, thread count."

Action:

1. Capture the user's pipeline command verbatim and store it under `## Pipeline Command` in `tmp/answers.md`.
2. Capture the tools list under `## Pipeline Tools` and verify each one resolves on the user's `$PATH` (use `which` / `command -v`). Report any missing tools to the user before continuing.
3. Capture tunables and initial values under `## Tunable Parameters` as a markdown table. These are what the optimization subagent will be asked to adjust.

Summarize the whole pipeline in one paragraph for the answers file.
