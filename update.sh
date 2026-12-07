#!/usr/bin/env bash
# Pulls the latest shell-utils and refreshes the .zshrc block.
set -eu

# Everything lives inside main() on purpose: bash reads a script a piece at a
# time, so if `git pull` rewrites this file mid-run the rest would be garbage.
# Wrapping it in a function makes bash read the whole thing before it runs.
main() {
    local repo_dir before after
    repo_dir="$(cd "$(dirname "$0")" && pwd)"

    if ! command -v git >/dev/null 2>&1; then
        echo "Error: git is not installed." >&2
        exit 1
    fi

    cd "$repo_dir"

    if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
        echo "Error: $repo_dir is not a git clone. Re-clone it to get updates." >&2
        exit 1
    fi

    if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
        echo "Error: you have local changes in $repo_dir." >&2
        echo "Save them with 'git stash' (restore later with 'git stash pop'), then retry." >&2
        exit 1
    fi

    echo "Updating shell-utils..."
    before="$(git rev-parse HEAD)"

    # --ff-only: only move forward to the remote version. Never create a merge
    # commit or leave the repo half-merged with conflicts.
    if ! git pull --ff-only; then
        echo "Update failed. Your copy has diverged from GitHub; fix it with git, then retry." >&2
        exit 1
    fi

    after="$(git rev-parse HEAD)"
    if [ "$before" != "$after" ]; then
        echo "Changes:"
        git log --oneline "$before..$after"
    fi

    # Refresh the .zshrc block in case its format or the repo path changed.
    bash "$repo_dir/install.sh"
}

main "$@"
