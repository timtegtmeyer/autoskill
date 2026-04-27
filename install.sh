#!/usr/bin/env bash
# Install autoskill as a Claude Code skill at ~/.claude/skills/autoskill/.
#
# Usage:
#   bash install.sh           # install (refuse to clobber)
#   bash install.sh --force   # overwrite existing install
#   bash install.sh --uninstall

set -euo pipefail

SKILL_NAME="autoskill"
TARGET_ROOT="${HOME}/.claude/skills"
TARGET_DIR="${TARGET_ROOT}/${SKILL_NAME}"
SOURCE_DIR="$(cd "$(dirname "$0")" && pwd)"

force=0
uninstall=0
for arg in "$@"; do
    case "$arg" in
        --force) force=1 ;;
        --uninstall) uninstall=1 ;;
        -h|--help)
            sed -n '2,/^$/p' "$0" | sed 's/^# \?//'
            exit 0
            ;;
        *) echo "unknown option: $arg" >&2; exit 2 ;;
    esac
done

if [ "$uninstall" -eq 1 ]; then
    if [ -d "$TARGET_DIR" ]; then
        rm -rf "$TARGET_DIR"
        echo "removed $TARGET_DIR"
    else
        echo "not installed: $TARGET_DIR"
    fi
    exit 0
fi

mkdir -p "$TARGET_ROOT"

if [ -e "$TARGET_DIR" ] && [ "$force" -ne 1 ]; then
    echo "autoskill is already installed at $TARGET_DIR" >&2
    echo "re-run with --force to overwrite, or --uninstall first" >&2
    exit 1
fi

# Copy everything except projects/ (which is per-user state) and meta files.
rm -rf "$TARGET_DIR"
mkdir -p "$TARGET_DIR"

cp -r \
    "$SOURCE_DIR/SKILL.md" \
    "$SOURCE_DIR/questions" \
    "$SOURCE_DIR/references" \
    "$SOURCE_DIR/scripts" \
    "$TARGET_DIR/"

if [ -d "$SOURCE_DIR/assets" ]; then
    cp -r "$SOURCE_DIR/assets" "$TARGET_DIR/"
fi

mkdir -p "$TARGET_DIR/projects"

chmod -R u+rwX "$TARGET_DIR"
find "$TARGET_DIR/scripts" -type f -name '*.sh' -exec chmod +x {} +

echo "installed: $TARGET_DIR"
echo
echo "next:"
echo "  open Claude Code in any directory, type /autoskill"
echo
echo "uninstall:  bash $SOURCE_DIR/install.sh --uninstall"
