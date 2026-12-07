# Core utilities
# sourcef — source vars and aliases managed by shell-utils
VARS_FILE="$HOME/.shell_vars"
ALIASES_FILE="$HOME/.shell_aliases"

sourcef() {
    [ -f "$VARS_FILE" ] && source "$VARS_FILE" && echo "Sourced $VARS_FILE"
    [ -f "$ALIASES_FILE" ] && source "$ALIASES_FILE" && echo "Sourced $ALIASES_FILE"
}

# Internal: delete every line in <file> that starts with <prefix>.
# Used instead of `sed -i`, whose syntax differs between Linux and macOS.
# The prefix is compared as plain text (not a regex), so dots etc. are safe.
_su_remove_prefix() {
    local file="$1" prefix="$2" tmp
    [ -f "$file" ] || return 0
    tmp="$(mktemp)" || return 1
    awk -v p="$prefix" 'index($0, p) != 1' "$file" > "$tmp" && cat "$tmp" > "$file"
    local rc=$?
    rm -f "$tmp"
    return $rc
}

# Internal: true if <name> is a valid shell variable/alias name.
_su_valid_name() {
    [[ "$1" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]]
}
