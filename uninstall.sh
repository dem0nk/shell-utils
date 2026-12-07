#!/usr/bin/env bash
# Removes the shell-utils block from .zshrc.
# Usage: ./uninstall.sh            ask before deleting saved vars and aliases
#        ./uninstall.sh --purge    also delete ~/.shell_vars and ~/.shell_aliases
#        ./uninstall.sh --keep     keep them without asking
set -eu

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
. "$REPO_DIR/lib/common.sh"

mode="${1:-ask}"
case "$mode" in
    ask|--purge|--keep) ;;
    *) echo "Usage: $0 [--purge | --keep]" >&2; exit 1 ;;
esac

if has_block; then
    remove_block
    echo "Removed shell-utils from $ZSHRC."
else
    echo "shell-utils not found in $ZSHRC."
fi

for data_file in "$HOME/.shell_vars" "$HOME/.shell_aliases"; do
    [ -f "$data_file" ] || continue
    delete=no
    if [ "$mode" = "--purge" ]; then
        delete=yes
    elif [ "$mode" = "ask" ] && [ -t 0 ]; then
        # Only prompt when someone is at the keyboard (not in scripts or pipes).
        read -r -p "Delete $data_file? [y/N] " answer
        case "$answer" in [yY]*) delete=yes ;; esac
    fi

    if [ "$delete" = yes ]; then
        rm -f "$data_file"
        echo "Deleted $data_file"
    else
        echo "Kept $data_file"
    fi
done

# Re-sourcing .zshrc can't unload functions that are already loaded; a fresh shell can.
echo "Open a new terminal (or run: exec zsh) to unload the functions."
