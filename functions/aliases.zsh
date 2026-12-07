# Alias management
# setalias  — add or update an alias
# rmalias   — remove an alias
# listalias — list all aliases
ALIASES_FILE="$HOME/.shell_aliases"

setalias() {
    if [ "$#" -lt 2 ]; then
        echo "Usage: setalias <name> <command>"
        return 1
    fi
    local name="$1"
    shift
    local cmd="$*"

    if ! _su_valid_name "$name"; then
        echo "Error: Invalid alias name '$name'"
        return 1
    fi

    # Drop the old line, then append the new one.
    # ${(qq)cmd} single-quotes the command and escapes quotes inside it, so
    # commands with && | \ or ' are saved exactly as typed.
    _su_remove_prefix "$ALIASES_FILE" "alias $name=" || return 1
    printf 'alias %s=%s\n' "$name" "${(qq)cmd}" >> "$ALIASES_FILE"

    alias "$name=$cmd"
    print -r -- "Set alias $name='$cmd'"
}

rmalias() {
    if [ -z "$1" ]; then
        echo "Usage: rmalias <name>"
        return 1
    fi
    local name="$1"
    if ! _su_valid_name "$name"; then
        echo "Error: Invalid alias name '$name'"
        return 1
    fi
    _su_remove_prefix "$ALIASES_FILE" "alias $name=" || return 1
    unalias "$name" 2>/dev/null
    echo "Removed alias $name"
}

listalias() {
    if [ ! -f "$ALIASES_FILE" ] || [ ! -s "$ALIASES_FILE" ]; then
        echo "No aliases set."
        return 0
    fi
    cat "$ALIASES_FILE"
}
