# Filesystem Utilities
# rmexcept — rm -rf everything except specified directories
rmexcept() {
    if [ "$#" -lt 2 ]; then
        echo "Usage: rmexcept <dir> <keep1> [keep2] ..."
        return 1
    fi
    local target="$1"
    shift
    if [ ! -d "$target" ]; then
        echo "Error: $target is not a directory"
        return 1
    fi

    # Safety net: never wipe / or your home folder, however the path is spelled.
    local resolved home_resolved
    resolved="$(cd "$target" && pwd -P)" || return 1
    home_resolved="$(cd "$HOME" && pwd -P)"
    if [ "$resolved" = "/" ] || [ "$resolved" = "$home_resolved" ]; then
        echo "Error: refusing to run rmexcept on $resolved"
        return 1
    fi

    # Use an array to safely handle filenames with spaces/special chars
    local args=()
    local keep
    for keep in "$@"; do
        args+=(! -name "$keep")
    done

    find "$target" -mindepth 1 -maxdepth 1 "${args[@]}" -exec rm -rf {} +
}
