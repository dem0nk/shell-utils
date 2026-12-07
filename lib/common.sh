# Shared helpers for install.sh, update.sh and uninstall.sh (bash, not zsh).
# This lives outside functions/ so it is never loaded into your interactive shell.

# Respect ZDOTDIR: some systems keep .zshrc somewhere other than $HOME.
ZSHRC="${ZDOTDIR:-$HOME}/.zshrc"
MARKER="# shell-utils"
END_MARKER="# end shell-utils"

# Whole-line matches. Leading/trailing whitespace is allowed because older
# versions of install.sh wrote " # shell-utils" with a leading space.
START_RE="^[[:space:]]*${MARKER}[[:space:]]*\$"
END_RE="^[[:space:]]*${END_MARKER}[[:space:]]*\$"

# True if the shell-utils block is present in .zshrc.
has_block() {
    [ -f "$ZSHRC" ] && grep -q "$START_RE" "$ZSHRC"
}

# Delete the block from .zshrc.
# Writes to a temp file, then copies it back with `cat >` instead of `sed -i`:
#   - works the same with GNU sed (Linux) and BSD sed (macOS)
#   - keeps .zshrc a symlink if a dotfiles manager made it one
remove_block() {
    if ! grep -q "$END_RE" "$ZSHRC"; then
        echo "Error: found '$MARKER' in $ZSHRC but not '$END_MARKER'." >&2
        echo "Refusing to edit (it would delete everything below the marker). Fix it by hand." >&2
        return 1
    fi

    local tmp
    tmp="$(mktemp)" || return 1
    if sed "/$START_RE/,/$END_RE/d" "$ZSHRC" > "$tmp" && cat "$tmp" > "$ZSHRC"; then
        rm -f "$tmp"
    else
        echo "Error: could not update $ZSHRC (the edited copy is at $tmp)." >&2
        return 1
    fi
}

# Append the block to .zshrc, loading functions from the given repo folder.
write_block() {
    local repo_dir="$1"

    # If .zshrc doesn't end with a newline, add one so the marker gets its own line.
    if [ -s "$ZSHRC" ] && [ -n "$(tail -c 1 "$ZSHRC")" ]; then
        echo >> "$ZSHRC"
    fi

    {
        printf '%s\n' "$MARKER"
        # %q quotes the path safely, even if it contains spaces, $ or quotes.
        printf 'SHELL_UTILS_DIR=%q\n' "$repo_dir"
        cat <<'EOF'
[ -f "$HOME/.shell_vars" ] && source "$HOME/.shell_vars"
[ -f "$HOME/.shell_aliases" ] && source "$HOME/.shell_aliases"
for _su_file in "$SHELL_UTILS_DIR"/functions/*.zsh; do
    [ -e "$_su_file" ] || continue
    source "$_su_file"
done
unset _su_file
EOF
        printf '%s\n' "$END_MARKER"
    } >> "$ZSHRC"
}
