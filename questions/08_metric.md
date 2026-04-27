# Comparison metric

This is collaborative. Do not just pick a metric — propose 2 or 3 candidates appropriate for the user's domain, explain trade-offs in one sentence each, then let the user choose, combine, or override.

For domain hints, consult `${SKILL_DIR}/references/metric_design.md`.

Ask:

> How should I score each iteration's outputs against your target results? I'll suggest 2–3 options based on your goal, but you can override.

After the goal type from `## Domain` in `tmp/answers.md`, choose a candidate set:

- **Text / transcripts** → WER (word error rate, lower is better), CER, BLEU, ROUGE, semantic similarity via embedding cosine.
- **Diarization** → DER (diarization error rate), JER, mutual-info purity.
- **Numeric / scalar outputs** → MAE, RMSE, MAPE, exact-match rate.
- **Code / programs** → test pass rate, type-check pass, line coverage, custom assertion count.
- **Images / artifacts** → pixel diff, SSIM, perceptual hash distance.
- **Custom / domain-specific** → ask the user how they evaluate manually.

Once the user picks:

1. Confirm the formula or procedure: how exactly is the score computed for one (raw, target, output) triple? What's the aggregation across all examples (mean, median, weighted)?
2. Confirm the **direction**: higher-is-better or lower-is-better.
3. Confirm the **normalization range**: what score equals "goal achieved"? What score equals "barely acceptable"?
4. If the metric requires a script (almost every non-trivial metric does), write or borrow one and store it at `projects/<name>/scripts/score.sh` (or `.py`). It must:
   - Read `$AUTOSKILL_OUTPUTS` (this iteration's outputs) and `$AUTOSKILL_TARGET`
   - Read `$AUTOSKILL_MANIFEST` for pairing
   - Print a single line: `score=<float>` (normalized to `[0, 1]` where 1 = goal met)
   - Optionally print additional lines `metric_<name>=<float>` for raw metric components

Store under `## Metric` in `tmp/answers.md`:

- Description (1–2 sentences)
- Formula or path to score script
- Direction
- Normalization (best / worst values)
