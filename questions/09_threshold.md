# Convergence threshold (optional)

Ask:

> What normalized score (0–1) means "we're done — goal reached"? Leave blank to run until `max_iterations`. Recommended: 0.85–0.95.

Validate:

- Empty (= no threshold) → store as `null`.
- Otherwise: a float in `(0, 1]`. Reject `0` (would stop instantly) and `>1` (impossible).

Store under `## Threshold` in `tmp/answers.md`. Use the literal value or `null`.
