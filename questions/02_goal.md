# Goal

Ask:

> In one or two sentences: what are you trying to optimize, improve, or solve? Be concrete about the desired outcome — this shapes everything downstream, including the persona of the optimization subagent.

Examples to suggest if the user is unsure:

- "Tune a Whisper-based pipeline to maximize transcription + speaker-diarization accuracy on these 20 audio files."
- "Reduce the latency of this REST endpoint below 50ms p95 without breaking existing tests."
- "Find a better algorithm for solving this constraint problem given these example inputs and expected outputs."
- "Refactor this module to maximize code-coverage scores from these test files."

After the user answers, **summarize their goal in one sentence** and store under `## Goal` in `tmp/answers.md`.

Also extract the **domain** in 3–6 words (e.g. "speech transcription and diarization", "low-latency HTTP serving", "SAT-style constraint solving") and store under `## Domain` — this becomes the subagent's expertise persona.
