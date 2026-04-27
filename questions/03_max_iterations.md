# Max iterations

Ask:

> What is the maximum number of iterations? The loop stops here even if the goal hasn't been reached. Pick a number you're willing to wait for, given how long a single iteration of your pipeline takes.

Validate:

- Positive integer.
- Warn (don't reject) if `max_iterations > 200` — that's a lot of subprocess runs.

Store as `## Max Iterations` in `tmp/answers.md`. No summarization (single integer).
