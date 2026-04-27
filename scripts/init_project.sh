#!/usr/bin/env bash
# Bootstrap a project workspace inside the skill directory.
# Usage: init_project.sh <project_name> [skill_dir]
#
# - Creates the workspace skeleton.
# - Writes header-only tmp/answers.md and changelog.md.
# - Refuses to clobber an existing project; caller must delete it first.
#
# Resolves the skill directory from $AUTOSKILL_SKILL_DIR if set, otherwise from
# this script's location (assumed to be ${SKILL_DIR}/scripts/init_project.sh).

set -euo pipefail

if [ "$#" -lt 1 ]; then
    echo "usage: $0 <project_name> [skill_dir]" >&2
    exit 2
fi

project_name="$1"
skill_dir="${2:-${AUTOSKILL_SKILL_DIR:-$(cd "$(dirname "$0")/.." && pwd)}}"

if [[ ! "$project_name" =~ ^[A-Za-z0-9_-]+$ ]]; then
    echo "invalid project name: $project_name" >&2
    exit 2
fi

project_dir="$skill_dir/projects/$project_name"

if [ -e "$project_dir" ]; then
    echo "project already exists: $project_dir" >&2
    echo "rename it or delete it first" >&2
    exit 1
fi

mkdir -p "$project_dir"/{tmp/status,raw,target,outputs,iterations,scripts}

ts="$(date -u +%Y-%m-%dT%H:%M:%SZ)"

cat > "$project_dir/tmp/answers.md" <<EOF
# $project_name — wizard answers

Created: $ts
EOF

cat > "$project_dir/changelog.md" <<EOF
# Changelog — $project_name

Goal: (set after wizard step 2)
Started: $ts

---
EOF

cat > "$project_dir/tmp/state.md" <<EOF
# $project_name — state

Created: $ts
Iteration: 0 / (max not yet set)
Best score: —
Last score: —
Status: wizard in progress
EOF

echo "$project_dir"
