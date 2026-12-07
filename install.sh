#!/usr/bin/env bash
# Adds (or refreshes) the shell-utils block in .zshrc.
# Safe to run more than once: an existing block is replaced, so a moved repo
# folder or a changed block format gets picked up.
set -eu

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
. "$REPO_DIR/lib/common.sh"

if ! command -v zsh >/dev/null 2>&1; then
    echo "Warning: zsh is not installed. shell-utils only works in zsh." >&2
fi

touch "$ZSHRC"

if has_block; then
    remove_block
    action="Refreshed"
else
    action="Installed"
fi

write_block "$REPO_DIR"
echo "$action shell-utils in $ZSHRC. Run: source $ZSHRC"
