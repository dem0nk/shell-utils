# Shared variable management
# setvar    — set a named variable and export it across all tabs
# getvar    — get a variable's value
# rmvar     — remove a variable by name
# listvars  — list all currently set vars
# reloadvars — reload vars from file into current session

VARS_FILE="$HOME/.shell_vars"

setvar() {
    if [ "$#" -lt 2 ]; then
        echo "Usage: setvar <name> <value>"
        return 1
    fi
    local name="$1"
    shift
    local value="$*"

    if ! _su_valid_name "$name"; then
        echo "Error: Invalid variable name '$name'"
        return 1
    fi

    # Drop the old line, then append the new one.
    # ${(qq)value} wraps the value in single quotes and escapes any quotes inside,
    # so values containing " $ & | \ or spaces are stored exactly as typed.
    _su_remove_prefix "$VARS_FILE" "export $name=" || return 1
    printf 'export %s=%s\n' "$name" "${(qq)value}" >> "$VARS_FILE"

    export "$name=$value"
    print -r -- "Set $name=$value"
}

rmvar() {
    if [ -z "$1" ]; then
        echo "Usage: rmvar <name>"
        return 1
    fi
    local name="$1"
    if ! _su_valid_name "$name"; then
        echo "Error: Invalid variable name '$name'"
        return 1
    fi

    _su_remove_prefix "$VARS_FILE" "export $name=" || return 1
    unset "$name"
    echo "Removed $name"
}

listvars() {
    if [ ! -f "$VARS_FILE" ] || [ ! -s "$VARS_FILE" ]; then
        echo "No variables set."
        return 0
    fi
    cat "$VARS_FILE"
}

getvar() {
    if [ -z "$1" ]; then
        echo "Usage: getvar <name>"
        return 1
    fi
    local name="$1"
    if ! _su_valid_name "$name"; then
        echo "Error: Invalid variable name '$name'"
        return 1
    fi

    if ! grep -q "^export $name=" "$VARS_FILE" 2>/dev/null; then
        echo "$name is not set."
        return 1
    fi

    # Load the file in a throwaway subshell and read the value back, so the
    # shell does the unquoting instead of us guessing with tr/cut.
    local value
    value="$(source "$VARS_FILE"; printf '%s' "${(P)name}")"
    print -r -- "$name=$value"
}

reloadvars() {
    if [ ! -f "$VARS_FILE" ] || [ ! -s "$VARS_FILE" ]; then
        echo "No variables to reload."
        return 0
    fi
    source "$VARS_FILE"
    echo "Variables reloaded."
}
