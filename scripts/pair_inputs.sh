#!/usr/bin/env bash
# Auto-pair raw and target files by filename stem (everything before the first dot).
# Usage: pair_inputs.sh <raw_dir> <target_dir> <manifest_out>
#
# Exit 0 on a clean 1-to-1 pairing — manifest written.
# Exit 1 on ambiguity (orphans, duplicates, multi-match) — caller asks the user for an explicit manifest.

set -euo pipefail

if [ "$#" -ne 3 ]; then
    echo "usage: $0 <raw_dir> <target_dir> <manifest_out>" >&2
    exit 2
fi

raw_dir="$1"
target_dir="$2"
manifest_out="$3"

[ -d "$raw_dir" ] || { echo "raw_dir not found: $raw_dir" >&2; exit 2; }
[ -d "$target_dir" ] || { echo "target_dir not found: $target_dir" >&2; exit 2; }

stem() {
    local name
    name="$(basename "$1")"
    echo "${name%%.*}" | tr '[:upper:]' '[:lower:]'
}

declare -A target_by_stem
ambiguous=0
for tf in "$target_dir"/*; do
    [ -e "$tf" ] || continue
    [ -f "$tf" ] || continue
    s="$(stem "$tf")"
    if [ -n "${target_by_stem[$s]+x}" ]; then
        echo "duplicate target stem: $s ($tf vs ${target_by_stem[$s]})" >&2
        ambiguous=1
    fi
    target_by_stem["$s"]="$tf"
done

declare -A pairs
orphans=0
for rf in "$raw_dir"/*; do
    [ -e "$rf" ] || continue
    [ -f "$rf" ] || continue
    s="$(stem "$rf")"
    if [ -z "${target_by_stem[$s]+x}" ]; then
        echo "no target match for raw: $rf (stem=$s)" >&2
        orphans=1
        continue
    fi
    pairs["$rf"]="${target_by_stem[$s]}"
done

if [ "$ambiguous" -eq 1 ] || [ "$orphans" -eq 1 ]; then
    exit 1
fi

if [ "${#pairs[@]}" -eq 0 ]; then
    echo "no files to pair" >&2
    exit 1
fi

{
    echo "# Manifest (raw ↔ target)"
    echo
    echo "Auto-paired by filename stem on $(date -u +%Y-%m-%dT%H:%M:%SZ)."
    echo
    echo "| raw | target |"
    echo "|-----|--------|"
    for rf in "${!pairs[@]}"; do
        echo "| $rf | ${pairs[$rf]} |"
    done | sort
} > "$manifest_out"

echo "wrote $manifest_out (${#pairs[@]} pairs)"
exit 0
