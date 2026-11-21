# connect

> SSH into your servers with a single short command: `connect my-server`.

`connect` is a tiny, dependency-free Bash script. You store a server once
(username, host and port) under a short alias, then connect with just the alias.
It ships with tab completion for **zsh** and **bash**, and works with
[zsh-autosuggestions](https://github.com/zsh-users/zsh-autosuggestions).

```console
$ connect --add web1 admin@192.168.1.10
$ connect --add db1  root@10.0.0.5:2222
$ connect web1
Connecting to admin@192.168.1.10...
```

## Table of contents

- [Features](#features)
- [Requirements](#requirements)
- [Installation](#installation)
  - [Option 1: install script (recommended)](#option-1-install-script-recommended)
  - [Option 2: make](#option-2-make)
  - [Option 3: manual](#option-3-manual)
  - [Choosing a different command name](#choosing-a-different-command-name)
- [Shell completion setup](#shell-completion-setup)
  - [Zsh](#zsh)
  - [Bash](#bash)
  - [zsh-autosuggestions](#zsh-autosuggestions)
- [Usage](#usage)
- [Alias file format](#alias-file-format)
- [Configuration](#configuration)
- [Upgrading](#upgrading)
- [Uninstalling](#uninstalling)
- [Troubleshooting](#troubleshooting)
- [Development](#development)
- [License](#license)

## Features

- One command per server: `connect <alias>`
- Stores **user, host and port** together; both user and port are optional
- IPv4, IPv6 and hostnames
- Extra arguments pass straight through to `ssh` (`connect web1 uptime`)
- Add, remove, list and edit aliases from the command line
- Tab completion for zsh and bash, driven by your saved aliases
- Choose your own command name at install time (`sj`, `go`, `s`, ...)
- Plain-text alias file, easy to back up and sync (`~/.config/server-alias`)
- No dependencies beyond Bash, `ssh`, `awk` and `sed`

## Requirements

| Requirement | Notes |
|---|---|
| Bash | 3.2 or newer (the default macOS bash is fine) |
| OpenSSH client | `ssh` must be in your `PATH` |
| `awk`, `sed`, `grep`, `mktemp` | Present on any Linux or macOS system |
| zsh 5+ or bash-completion | Only needed for tab completion |

Tested on Linux with Bash 5.2. macOS and zsh are supported by design, but check
the [Troubleshooting](#troubleshooting) section if something misbehaves, and
please open an issue so it can be fixed.

## Installation

First, get the code:

```bash
git clone https://github.com/YOUR_USERNAME/connect-ssh.git
cd connect-ssh
```

### Option 1: install script (recommended)

```bash
./install.sh
```

By default this installs for the **current user** under `~/.local`:

| File | Location |
|---|---|
| Command | `~/.local/bin/connect` |
| Zsh completion | `~/.local/share/zsh/site-functions/_connect` |
| Bash completion | `~/.local/share/bash-completion/completions/connect` |

Run as root (or with `sudo ./install.sh`) to install system-wide under
`/usr/local` instead. To choose another location:

```bash
./install.sh --prefix /opt/connect
./install.sh --no-completions        # command only
./install.sh --help
```

The installer prints any follow-up steps (such as adding `~/.local/bin` to
your `PATH`). Then continue with [Shell completion setup](#shell-completion-setup).

### Option 2: make

Handy for packagers; supports `PREFIX` and `DESTDIR`.

```bash
sudo make install                    # installs under /usr/local
make install PREFIX=$HOME/.local     # per-user install
make install PREFIX=/usr DESTDIR=/tmp/pkgroot   # staged install for packaging
```

### Option 3: manual

If you only want the script:

```bash
mkdir -p ~/.local/bin
cp bin/connect ~/.local/bin/connect
chmod +x ~/.local/bin/connect
```

Make sure `~/.local/bin` is in your `PATH`. Add this to `~/.bashrc` or `~/.zshrc`
if it is not:

```bash
export PATH="$HOME/.local/bin:$PATH"
```

Verify the installation:

```bash
connect --version
connect --help
```

### Choosing a different command name

`connect` is just the default. You can install the command under any name, and
the completions are rewritten to match:

```bash
./install.sh --name sj                    # installs as `sj`
make install PREFIX=$HOME/.local NAME=sj  # same, with make
```

Now you type `sj web1`, `sj --add ...` and so on. Tab completion and the
`--help` / `--version` output use the new name too. The name may contain
letters, digits, `.`, `_` and `-`, and must start with a letter or digit.

Things to know:

- **Use the same `--name` to upgrade or uninstall**:
  `./install.sh --uninstall --name sj`.
- **You can install several names side by side**, e.g. run the installer twice
  with different `--name` values.
- **The installer warns** if the name already exists on your system (for
  example `ls` or `ssh`), because one command would shadow the other. Pick a
  name that is not already taken. Check with `command -v NAME`.
- **The alias file is shared** between names, since it is still
  `~/.config/server-alias` unless you set `SERVER_ALIAS_FILE`.

**Already installed as `connect` and just want a second name?** A shell alias
is enough. Add this to `~/.zshrc` or `~/.bashrc`:

```bash
alias sj=connect
```

In zsh, add `compdef _connect sj` after `compinit` so Tab completion works for
the alias as well. In bash, add `complete -F _connect sj` after sourcing the
completion file.

## Shell completion setup

Completion is optional but makes `connect` much nicer: pressing Tab after
`connect ` lists your saved aliases.

### Zsh

The installer put `_connect` (or `_NAME` if you chose a custom name) in a `site-functions` directory. Zsh must have that
directory in its `fpath` **before** `compinit` runs. Add this to `~/.zshrc`
(adjust the path if you used a different prefix):

```zsh
fpath=("$HOME/.local/share/zsh/site-functions" $fpath)
autoload -Uz compinit && compinit
```

Then rebuild the completion cache and restart your shell:

```zsh
rm -f ~/.zcompdump*
exec zsh
```

Notes for common setups:

- **Installed system-wide (`/usr/local`)**: that directory is usually already in
  `fpath`, so you may not need to change anything. Just run the two commands above.
- **Oh My Zsh**: Oh My Zsh already calls `compinit` for you, so add only the
  `fpath=(...)` line, placed **before** the `source $ZSH/oh-my-zsh.sh` line in
  `~/.zshrc`. Alternatively, copy `completions/zsh/_connect` into
  `~/.oh-my-zsh/custom/completions/` (create the folder if needed).
- **Prezto / zinit / other managers**: put `_connect` in any directory that is in
  your `fpath`.

What you get:

| You type | Tab completes |
|---|---|
| `connect <TAB>` | saved aliases, with `user@host:port` shown beside each |
| `connect --<TAB>` | `--add --remove --list --edit --version --help` |
| `connect --remove <TAB>` | saved aliases |

### Bash

Bash completion needs the `bash-completion` package (on Debian/Ubuntu:
`sudo apt install bash-completion`; on macOS with Homebrew:
`brew install bash-completion@2`). The installer places the script in
`~/.local/share/bash-completion/completions/connect`, which bash-completion
loads automatically. Open a new terminal to pick it up.

If it does not load, source it directly from `~/.bashrc`:

```bash
source ~/.local/share/bash-completion/completions/connect
```

### zsh-autosuggestions

[zsh-autosuggestions](https://github.com/zsh-users/zsh-autosuggestions) works
out of the box from your command history: once you have run `connect web1`,
typing `connect w` will suggest it in grey.

To also suggest from the completion system, add this to `~/.zshrc` (after the
plugin is loaded):

```zsh
ZSH_AUTOSUGGEST_STRATEGY=(history completion)
```

History suggestions come first; completion fills in when history has no match.
The `completion` strategy can add a small delay on slow machines; remove it if
you notice lag.

## Usage

```text
connect <alias> [ssh-args...]
connect --add <alias> <user@host[:port]> [port]
connect --remove <alias>
connect --list
connect --edit
connect --version
connect --help
```

| Command | What it does |
|---|---|
| `connect web1` | SSH to the server stored as `web1` |
| `connect web1 uptime` | Run a remote command (extra args go to `ssh`) |
| `connect --add web1 admin@192.168.1.10` | Save an alias |
| `connect --add db1 root@10.0.0.5:2222` | Save an alias with a custom port |
| `connect --add db1 root@10.0.0.5 2222` | Same, port as a separate argument |
| `connect --remove db1` | Delete an alias |
| `connect --list` | Show all aliases |
| `connect --edit` | Open the alias file in `$EDITOR` |

Alias names may contain letters, digits, `.`, `_` and `-`.

## Alias file format

Aliases live in `~/.config/server-alias`, one per line:

```text
# alias=user@host[:port]
web1=admin@192.168.1.10
db1=root@10.0.0.5:2222
v6=admin@[2001:db8::1]:2200
legacy=10.0.0.9
```

- **user** is optional. Without it, `ssh` uses its normal default.
- **port** is optional. Without it, `connect` does not pass `-p`, so `ssh` uses
  port 22 or whatever your `~/.ssh/config` says.
- **IPv6** addresses must be written in brackets.
- The separator after the alias can be `=` or whitespace.
- Lines starting with `#` and blank lines are ignored.

Because the file is plain text, you can keep it in a dotfiles repo or sync it
between machines. It contains no passwords. Authentication is handled entirely
by `ssh` (keys, agent, `~/.ssh/config`).

## Configuration

| Variable | Default | Purpose |
|---|---|---|
| `SERVER_ALIAS_FILE` | `~/.config/server-alias` | Path to the alias file |
| `EDITOR` / `VISUAL` | `vi` | Editor used by `connect --edit` |

Example: use a different file for work servers.

```bash
SERVER_ALIAS_FILE=~/.config/work-aliases connect web1
```

## Upgrading

```bash
cd connect-ssh
git pull
./install.sh          # use the same --prefix as before
rm -f ~/.zcompdump*; exec zsh
```

Your alias file is never modified by the installer.

## Uninstalling

```bash
./install.sh --uninstall                 # same --prefix as you installed with
# or
make uninstall PREFIX=$HOME/.local
```

This removes the command and completions. Your alias file
(`~/.config/server-alias`) is left in place; delete it manually if you want.
Also remove the `fpath` line from `~/.zshrc` if you added one.

## Troubleshooting

**`connect: command not found`** (or your custom name)
`~/.local/bin` is not in your `PATH`. Add `export PATH="$HOME/.local/bin:$PATH"`
to your shell config and open a new terminal.

**Tab completion does nothing in zsh**
1. Confirm the `fpath=(...)` line comes *before* `compinit` in `~/.zshrc`.
2. Confirm the file exists: `ls ~/.local/share/zsh/site-functions/_connect`.
3. Rebuild the cache: `rm -f ~/.zcompdump*; exec zsh`.
4. Check that completion is registered: `print -l $fpath | grep site-functions`.

**Tab completion does nothing in bash**
Install the `bash-completion` package, or source the completion file from
`~/.bashrc` as shown above.

**`Unknown alias 'x'`**
Run `connect --list` to see what is stored, or `connect --edit` to fix the file.

**`Invalid entry for 'x' in ...`**
The line is malformed. Use `alias=user@host[:port]`, port 1-65535, and
brackets around IPv6 addresses.

**Edits to the alias file are not picked up**
They are read on every run, so no restart is needed. Check that you are editing
the file `connect` uses: `echo "${SERVER_ALIAS_FILE:-$HOME/.config/server-alias}"`.

## Development

```bash
make test      # runs tests/run.sh (uses a fake ssh, no network needed)
make lint      # runs shellcheck (install it first)
```

Project layout:

```text
connect-ssh/
├── bin/connect                    # the command
├── completions/
│   ├── zsh/_connect               # zsh completion
│   └── bash/connect               # bash completion
├── tests/run.sh                   # test suite
├── install.sh                     # installer / uninstaller
├── Makefile                       # install, uninstall, test, lint
├── .github/workflows/ci.yml       # CI: lint + tests on Linux and macOS
├── CHANGELOG.md
├── CONTRIBUTING.md
└── LICENSE
```

See [CONTRIBUTING.md](CONTRIBUTING.md) for how to send changes.

## License

[MIT](LICENSE)
