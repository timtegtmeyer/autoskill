#!/usr/bin/env bash
# autoskill iteration runner.
#
# Runs a single iteration of the user-defined pipeline as a subprocess. Writes status
# markers atomically into tmp/status/ so the orchestrator (Claude) can poll them.
#
# Usage: runner.sh <project_dir> <iter_number>
#
# Reads the pipeline command from <project_dir>/tmp/answers.md (## Pipeline Command section).
# Exposes these env vars to the user's pipeline:
#   AUTOSKILL_RAW       — absolute path to project's raw/ dir
#   AUTOSKILL_TARGET    — absolute path to project's target/ dir
#   AUTOSKILL_OUTPUTS   — absolute path to outputs/iter_NNNN/ for this iteration
#   AUTOSKILL_MANIFEST  — absolute path to tmp/manifest.md
#   AUTOSKILL_PROJECT   — absolute path to the project workspace
#   AUTOSKILL_ITER      — the iteration number
#
# Status markers (atomic via mv):
#   tmp/status/iter_NNNN.running  — written immediately, contains start timestamp + pid
#   tmp/status/iter_NNNN.done     — written on clean exit (rc=0)
#   tmp/status/iter_NNNN.error    — written on non-zero exit (rc>0)
#
# When .done is written, runner ALSO computes the metric by invoking
# <project_dir>/scripts/score.sh (or score.py) if present. The score-line is appended
# to the .done marker so the orchestrator can read it without re-running the metric.

set -uo pipefail

if [ "$#" -ne 2 ]; then
    echo "usage: $0 <project_dir> <iter_number>" >&2
    exit 2
fi

project_dir="$(cd "$1" && pwd)"
iter="$2"

if [[ ! "$iter" =~ ^[0-9]+$ ]]; then
    echo "iter must be a positive integer: $iter" >&2
    exit 2
fi

iter_padded="$(printf '%04d' "$iter")"
status_dir="$project_dir/tmp/status"
running_marker="$status_dir/iter_${iter_padded}.running"
done_marker="$status_dir/iter_${iter_padded}.done"
error_marker="$status_dir/iter_${iter_padded}.error"
log_file="$project_dir/iterations/iter_${iter_padded}.log"
outputs_dir="$project_dir/outputs/iter_${iter_padded}"
manifest="$project_dir/tmp/manifest.md"

mkdir -p "$status_dir" "$outputs_dir" "$(dirname "$log_file")"

start_ts="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
start_epoch="$(date +%s)"

# Drop a stale marker for this iter (re-runs).
rm -f "$running_marker" "$done_marker" "$error_marker"

# Atomic write: write to .tmp, then mv.
{
    echo "iteration: $iter"
    echo "started_utc: $start_ts"
    echo "pid: $$"
    echo "outputs: $outputs_dir"
} > "${running_marker}.tmp"
mv "${running_marker}.tmp" "$running_marker"

# Extract the pipeline command from the answers file.
# We expect a fenced bash block immediately after "## Pipeline Command".
answers="$project_dir/tmp/answers.md"
if [ ! -f "$answers" ]; then
    echo "no answers.md at $answers" > "${error_marker}.tmp"
    mv "${error_marker}.tmp" "$error_marker"
    rm -f "$running_marker"
    exit 2
fi

pipeline_cmd="$(awk '
    /^## Pipeline Command/ { capturing=1; next }
    capturing && /^```/    { fence++; next }
    capturing && fence==1  { print }
    capturing && fence==2  { exit }
' "$answers")"

if [ -z "$pipeline_cmd" ]; then
    echo "no Pipeline Command found in $answers" > "${error_marker}.tmp"
    mv "${error_marker}.tmp" "$error_marker"
    rm -f "$running_marker"
    exit 2
fi

# Export the contract env vars and run.
export AUTOSKILL_RAW="$project_dir/raw"
export AUTOSKILL_TARGET="$project_dir/target"
export AUTOSKILL_OUTPUTS="$outputs_dir"
export AUTOSKILL_MANIFEST="$manifest"
export AUTOSKILL_PROJECT="$project_dir"
export AUTOSKILL_ITER="$iter"

rc=0
{
    echo "=== runner start $start_ts iter=$iter ==="
    echo "command:"
    printf '%s\n' "$pipeline_cmd"
    echo "=== output ==="
    bash -c "$pipeline_cmd"
} > "$log_file" 2>&1 || rc=$?

end_ts="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
end_epoch="$(date +%s)"
elapsed=$((end_epoch - start_epoch))

if [ "$rc" -ne 0 ]; then
    {
        echo "iteration: $iter"
        echo "started_utc: $start_ts"
        echo "ended_utc: $end_ts"
        echo "elapsed_sec: $elapsed"
        echo "exit_code: $rc"
        echo "log: $log_file"
        echo "--- last 40 lines of log ---"
        tail -n 40 "$log_file" 2>/dev/null || true
    } > "${error_marker}.tmp"
    mv "${error_marker}.tmp" "$error_marker"
    rm -f "$running_marker"
    exit "$rc"
fi

# Pipeline succeeded — try to score.
score_line=""
score_script=""
if [ -x "$project_dir/scripts/score.sh" ]; then
    score_script="$project_dir/scripts/score.sh"
elif [ -x "$project_dir/scripts/score.py" ]; then
    score_script="$project_dir/scripts/score.py"
fi

if [ -n "$score_script" ]; then
    score_output="$("$score_script" 2>>"$log_file" || true)"
    score_line="$(printf '%s\n' "$score_output" | grep -E '^score=' | tail -n 1 || true)"
fi

{
    echo "iteration: $iter"
    echo "started_utc: $start_ts"
    echo "ended_utc: $end_ts"
    echo "elapsed_sec: $elapsed"
    echo "exit_code: 0"
    echo "log: $log_file"
    echo "outputs: $outputs_dir"
    if [ -n "$score_line" ]; then
        echo "$score_line"
        # Also surface every metric_* line from the score script.
        printf '%s\n' "$score_output" | grep -E '^metric_' || true
    else
        echo "score=unscored"
    fi
} > "${done_marker}.tmp"
mv "${done_marker}.tmp" "$done_marker"
rm -f "$running_marker"
exit 0
