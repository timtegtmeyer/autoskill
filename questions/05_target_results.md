# Target results

Ask:

> Where are your target / ground-truth result files? Paste an absolute path to a directory (or to a single file). These are what the pipeline's outputs will be measured against. Examples: a folder of reference transcripts, a JSON file of expected outputs, a directory of "correct" images.

Validate:

- Path exists.
- If a directory, it is non-empty.

Action:

1. Copy (do not symlink — copies survive source moves) every file from the user's path into `projects/<name>/target/`.
2. Print the count of files copied and ask the user to confirm.

Store under `## Target` in `tmp/answers.md` as a one-line summary, e.g. "20 reference transcript files (.txt) copied from /home/user/data/transcripts/."
