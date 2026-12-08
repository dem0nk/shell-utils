# Box Utilities (Generalized for HTB, OSCP, THM, etc.)
# mkbox   — create box directory structure and start tmux session
# setbox  — manage the /etc/hosts entry for the current target box
# getports— extract open ports from nmap gnmap output

mkbox() {
    local base_dir="htb" # Default to htb
    local custom_dir=0   # becomes 1 when -D is used

    # Parse flags
    local OPTIND opt
    while getopts ":HOD:" opt; do
        case ${opt} in
            H ) base_dir="htb" ;;
            O ) base_dir="oscp" ;;
            D ) base_dir="$OPTARG"; custom_dir=1 ;;
            \? ) echo "Usage: mkbox [-H | -O | -D <dir>] [box-name]"; return 1 ;;
            : ) echo "Error: -D requires a directory argument."; return 1 ;;
        esac
    done
    shift $((OPTIND -1))

    local box_name="$1"
    local box_path

    if [ -n "$box_name" ]; then
        # Road 1: new box → create base/box/nmap
        box_path="${base_dir}/${box_name}"
        mkdir -p "$box_path/nmap" || return 1
    elif [ "$custom_dir" -eq 1 ]; then
        # Road 2: only -D given → reuse that folder as it is
        if [ ! -d "$base_dir" ]; then
            echo "Error: $base_dir does not exist."
            return 1
        fi
        box_path="$base_dir"
    else
        echo "Usage: mkbox [-H | -O | -D <dir>] [box-name]"
        echo "  -H  Hack The Box (defaults to htb/)"
        echo "  -O  OSCP (uses oscp/)"
        echo "  -D  Custom directory (e.g., -D thm)"
        echo "  With -D and no box-name, opens a session in that existing directory."
        return 1
    fi

    cd "$box_path" || return 1

    if ! command -v tmux >/dev/null 2>&1; then
        echo "tmux not installed; moved into $PWD."
        return 0
    fi

    # Session is named after the folder we're now in.
    # tmux doesn't allow '.' or ':' in session names.
    local session="${PWD:t}"
    session="${session//[.:]/_}"

    if [ -n "$TMUX" ]; then
        # Already inside tmux: nesting is not allowed, so create the session
        # in the background (if needed) and switch this client to it.
        tmux has-session -t "=$session" 2>/dev/null \
            || tmux new-session -d -s "$session" -c "$PWD"
        tmux switch-client -t "=$session"
    else
        # -A attaches if the session already exists
        tmux new-session -A -s "$session"
    fi
}

# setbox keeps ONE line in /etc/hosts, marked with a trailing "# setbox" tag,
# and only ever edits that line. Other entries are never touched.
SETBOX_HOSTS_FILE="${SETBOX_HOSTS_FILE:-/etc/hosts}"
_SETBOX_TAG="# setbox"

# Internal: replace the tagged line with <new_line>. Appends it if there is no
# tagged line yet; deletes the tagged line if <new_line> is empty.
_setbox_write() {
    local new_line="$1" tmp
    tmp="$(mktemp)" || return 1
    awk -v tag="$_SETBOX_TAG" -v line="$new_line" '
        function tagged(s) { return substr(s, length(s) - length(tag) + 1) == tag }
        tagged($0) { if (!done && line != "") print line; done = 1; next }
        { print }
        END { if (!done && line != "") print line }
    ' "$SETBOX_HOSTS_FILE" > "$tmp" || { rm -f "$tmp"; return 1; }

    # tee writes into the existing file, keeping its owner and permissions.
    if [ -w "$SETBOX_HOSTS_FILE" ]; then
        tee "$SETBOX_HOSTS_FILE" < "$tmp" >/dev/null
    else
        sudo tee "$SETBOX_HOSTS_FILE" < "$tmp" >/dev/null
    fi
    local rc=$?
    rm -f "$tmp"
    return $rc
}

# Internal: warn when a hostname also appears on another (untagged) line,
# because the first matching line in /etc/hosts wins.
_setbox_warn_dupes() {
    local h
    for h in "$@"; do
        if grep -v -- "$_SETBOX_TAG\$" "$SETBOX_HOSTS_FILE" | grep -qwF -- "$h"; then
            echo "Warning: $h also appears on another line in $SETBOX_HOSTS_FILE; that line may take priority."
        fi
    done
}

setbox() {
    # Read the current tagged line, e.g. "10.10.10.5	box.htb dev.box.htb # setbox"
    local current
    current="$(grep -- "$_SETBOX_TAG\$" "$SETBOX_HOSTS_FILE" | tail -n 1)"

    # Split it on whitespace, then drop the last two words ("#" and "setbox").
    local -a parts hosts
    parts=(${=current})
    parts=(${parts[1,-3]})
    local ip="${parts[1]}"
    hosts=(${parts[2,-1]})

    if [ "$1" = "-s" ]; then
        if [ -z "$2" ]; then
            echo "Usage: setbox -s <subdomain> [subdomain...]"
            return 1
        fi
        if [ -z "$ip" ]; then
            echo "No setbox entry yet. Run: setbox <IP> <Hostname> first."
            return 1
        fi
        shift
        local h
        for h in "$@"; do
            (( ${hosts[(Ie)$h]} )) || hosts+=("$h")   # skip names already present
        done
        _setbox_warn_dupes "$@"
        _setbox_write "$ip"$'\t'"${hosts[*]} $_SETBOX_TAG" || return 1
        echo "Added $* to the setbox entry."

    elif [ "$1" = "-r" ]; then
        if [ -z "$2" ]; then
            echo "Usage: setbox -r <DomainToRemove>"
            return 1
        fi
        local target="$2"
        if [ -z "$ip" ]; then
            echo "No setbox entry to remove from."
            return 1
        fi

        # Keep every hostname that is not an exact match for the target.
        local -a kept
        local h
        for h in "${hosts[@]}"; do
            [ "$h" = "$target" ] || kept+=("$h")
        done

        if [ "${#kept[@]}" -eq "${#hosts[@]}" ]; then
            echo "$target is not in the setbox entry."
            return 1
        fi

        if [ "${#kept[@]}" -eq 0 ]; then
            _setbox_write "" || return 1
            echo "No hostnames left. Removed the setbox entry."
        else
            _setbox_write "$ip"$'\t'"${kept[*]} $_SETBOX_TAG" || return 1
            echo "Removed $target from the setbox entry."
        fi

    else
        if [ "$#" -lt 2 ]; then
            echo "Usage: setbox <IP> <Hostname> [Subdomain...]"
            echo "       setbox -s <Subdomain>"
            echo "       setbox -r <DomainToRemove>"
            return 1
        fi
        local new_ip="$1"
        shift
        if [[ ! "$new_ip" =~ ^[0-9A-Fa-f:.]+$ ]]; then
            echo "Error: '$new_ip' doesn't look like an IP address."
            return 1
        fi
        _setbox_warn_dupes "$@"
        _setbox_write "$new_ip"$'\t'"$* $_SETBOX_TAG" || return 1
        echo "Set $new_ip -> $*"
    fi
}

getports() {
    local file="${1:-nmap/init.gnmap}"
    if [ ! -f "$file" ]; then
        echo "Error: $file not found" >&2
        return 1
    fi
    # -E (not -P) works with every grep. sort -un removes duplicate ports when
    # several hosts were scanned. The trailing "-" makes macOS paste read stdin.
    grep -oE '[0-9]{1,5}/open' "$file" | cut -d/ -f1 | sort -un | paste -sd, -
}
