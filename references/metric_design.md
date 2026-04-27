# Metric design — reference

The wizard's hardest step is defining a comparison metric the loop can compute automatically. This file gives the orchestrator concrete options to propose during question 8.

The output of metric design is a **score script** at `projects/<name>/scripts/score.sh` (or `.py`) that:

- Reads `$AUTOSKILL_OUTPUTS` (this iteration's outputs), `$AUTOSKILL_TARGET`, and `$AUTOSKILL_MANIFEST`.
- Prints **one required line**: `score=<float>` where the float is normalized to `[0, 1]` (1 = goal met).
- Optionally prints additional `metric_<name>=<float>` lines for raw component metrics, which get logged into `iterations/iter_NNNN.md`.

## Domain → candidate metrics

### Speech transcription

- **WER (word error rate).** Lower is better. `pip install jiwer` and call `jiwer.wer(ref, hyp)`. Aggregate by mean across examples. Normalize to score: `score = max(0, 1 - WER)`.
- **CER (character error rate).** Same package, more sensitive for short outputs.
- **BLEU / ROUGE.** Useful when paraphrasing is acceptable.
- **Combined.** `score = 0.7 * (1 - WER) + 0.3 * (1 - CER)` — a quick blended baseline.

### Speaker diarization

- **DER (diarization error rate).** `pip install pyannote.metrics`. Normalize as `1 - DER`.
- **JER (Jaccard error rate).** Stricter on short turns.
- **Combined transcription + diarization.** `score = 0.6 * (1 - WER) + 0.4 * (1 - DER)`.

### Numeric / scalar outputs

- **MAE / RMSE.** Normalize against an acceptable max error: `score = max(0, 1 - MAE/MAX_ACCEPTABLE_MAE)`.
- **Exact match rate.** Fraction of outputs equal to target. Trivial to implement, brittle.

### Code / programs

- **Test pass rate.** Run a test suite, score = passed / total.
- **Coverage.** Use `coverage` / `c8` / `nyc`; score = lines_covered / total_lines.
- **Type-check pass.** Binary 0/1 or fraction of files passing.

### Images / artifacts

- **SSIM (structural similarity).** Range `[-1, 1]` — clamp and rescale.
- **Pixel diff (L1 or L2).** Normalize against image area.
- **Perceptual hash distance.** Useful when minor pixel-level diffs are acceptable.

### Custom / domain-specific

If the user evaluates manually today, ask them to describe the procedure step-by-step. Translate it into shell or Python. If it requires human judgment, propose a proxy that correlates with their judgment and let them validate against a few examples.

## Score-script contract

```bash
# scripts/score.sh — required env vars: AUTOSKILL_OUTPUTS, AUTOSKILL_TARGET, AUTOSKILL_MANIFEST
# required output: a line like "score=0.812"
# optional: additional "metric_<name>=<value>" lines

set -euo pipefail

# ... compute things ...

echo "metric_wer=0.18"
echo "metric_der=0.12"
echo "score=0.79"
```

Python equivalent:

```python
#!/usr/bin/env python3
import os, sys
outputs = os.environ["AUTOSKILL_OUTPUTS"]
target  = os.environ["AUTOSKILL_TARGET"]
manifest = os.environ["AUTOSKILL_MANIFEST"]

# ... compute ...
print(f"metric_wer={wer:.4f}")
print(f"score={score:.4f}")
```

## Direction and normalization

Always make the final `score` higher-is-better and in `[0, 1]`. Lower-is-better metrics get inverted: `1 - x` (after clamping `x` to `[0, 1]`). This keeps the orchestrator's decision logic simple — bigger is always better.

If the user's natural metric has a known floor and ceiling, normalize linearly:

```python
score = max(0.0, min(1.0, (value - worst) / (best - worst)))
```

For "lower is better" metrics, swap `worst` and `best` first.

## Pre-flight check

After designing the metric, run the score script once on a dummy iteration (just copy `target/` to `outputs/iter_0000/`) to confirm:

- It exits 0.
- It prints exactly one `score=` line.
- The score is a valid float in `[0, 1]`.

If the dry-run yields `score=1.0` (or very close), that's good — it means perfect inputs produce a perfect score. If it yields anything else, the metric is misaligned and the user must fix it before iteration 1.
