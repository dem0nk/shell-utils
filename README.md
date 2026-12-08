# shell-utils

Personal shell utilities for zsh. Built for HTB, OSCP, and general pentesting workflows.

## Install

```zsh
git clone https://github.com/dem0nk/shell-utils.git
cd shell-utils && ./install.sh
```

Works on Linux and macOS. Respects `$ZDOTDIR` if your `.zshrc` lives elsewhere.
Running `install.sh` again is safe: it refreshes the block in `.zshrc` (useful if you moved the repo folder).

## Update

```zsh
./update.sh
```

Pulls the latest version (fast-forward only, so it never creates merge commits) and refreshes the `.zshrc` block.
Refuses to run if you have local edits in the repo; `git stash` them first.

## Uninstall

```zsh
./uninstall.sh           # asks before deleting ~/.shell_vars and ~/.shell_aliases
./uninstall.sh --keep    # keep them without asking
./uninstall.sh --purge   # delete them without asking
```

Then open a new terminal (or run `exec zsh`) to unload the functions.

---

## Functions

### boxes.zsh

Utilities for target workflow (directory creation, tmux, and /etc/hosts management).

| Function  | Usage                                  | Description                                                                     |
| --------- | -------------------------------------- | ------------------------------------------------------------------------------- |
| mkbox     | mkbox [-H \| -O \| -D \<dir\>] \<box\> | Creates target directory structure, cds in, starts tmux session named after box |
| setbox    | setbox \<ip\> \<host\> [subdomain...]  | Sets the setbox entry in /etc/hosts (adds it if missing)                        |
| setbox -s | setbox -s \<subdomain\> [...]          | Appends subdomains to the setbox entry                                          |
| setbox -r | setbox -r \<domain\>                   | Removes a domain from the setbox entry (deletes the line if none are left)      |
| getports  | getports [file]                        | Extracts open ports from gnmap file, defaults to nmap/init.gnmap                |

`setbox` manages a single line in /etc/hosts tagged with `# setbox` and never touches any other line.
If you used an older version, delete the old box line from /etc/hosts by hand once.

**`mkbox` Flags:**

- `-H` : Hack The Box (Default). Creates `htb/<box>/nmap`
- `-O` : OSCP. Creates `oscp/<box>/nmap`
- `-D` : Custom directory. e.g., `mkbox -D thm <box>` creates `thm/<box>/nmap`
- `-D` without a box name opens a tmux session in that existing directory, named after it. e.g., `mkbox -D CTF` → session `CTF` in `CTF/`

### fs.zsh

Filesystem utilities.

| Function | Usage                                       | Description                                                |
| -------- | ------------------------------------------- | ---------------------------------------------------------- |
| rmexcept | rmexcept \<directory\> \<keep1\> [keep2...] | Deletes everything inside directory except specified items |

### vars.zsh

Shared variable management across all tmux tabs and shell sessions.
Variables persist across sessions and are stored in ~/.shell_vars.

| Function   | Usage                     | Description                                      |
| ---------- | ------------------------- | ------------------------------------------------ |
| setvar     | setvar \<name\> \<value\> | Set a variable and write it to ~/.shell_vars     |
| getvar     | getvar \<name\>           | Get a variable's current value                   |
| rmvar      | rmvar \<name\>            | Remove a variable from session and ~/.shell_vars |
| listvars   | listvars                  | List all currently set variables                 |
| reloadvars | reloadvars                | Reload ~/.shell_vars into current tab            |

---

## How variables work across tabs

Variables are stored in `~/.shell_vars` and loaded on every new shell startup.
When you set a variable in one tab, other open tabs won't see it until they reload:

```zsh
# Tab 1
setvar domain 10.10.10.10

# Tab 2
reloadvars
echo $domain    # 10.10.10.10
```

---

## Adding new functions

Drop a new `.zsh` file into `functions/` and push to GitHub.
Running `update.sh` will pull the changes and add it to your shell automatically.
