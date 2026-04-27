# Raw / training data

Ask:

> Where is your raw input / training data? Paste an absolute path. Each input here will be processed by your pipeline; results will be compared to the corresponding target file.

Validate:

- Path exists.
- File count is greater than zero.
- Warn if the number of raw files differs from the number of target files (it does not always have to match — e.g. if a single config produces multiple outputs — but it usually does).

Action:

1. Copy files into `projects/<name>/raw/`.
2. Run the pairing helper:

   ```bash
   bash ${SKILL_DIR}/scripts/pair_inputs.sh <project_dir>/raw <project_dir>/target <project_dir>/tmp/manifest.md
   ```

   - Exit 0 → manifest written; show a 3-row preview to the user, ask "looks right?"
   - Exit 1 → ambiguous pairing; ask the user to either rename files to share stems, or paste an explicit manifest as a markdown table:

     ```
     | raw                  | target                |
     |----------------------|-----------------------|
     | audio_001.wav        | transcript_001.txt    |
     | audio_002.wav        | transcript_002.txt    |
     ```

     Save it directly as `tmp/manifest.md`.

Store under `## Raw` in `tmp/answers.md`: "N input files (.wav) copied from /home/.../audio/."
