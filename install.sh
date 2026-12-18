#!/usr/bin/env bash
#
# install.sh - install (or uninstall) `connect` and its shell completions.
#
# Usage:
#   ./install.sh [--prefix DIR] [--name NAME] [--no-completions]
#   ./install.sh --uninstall [--prefix DIR] [--name NAME]
#
# Default prefix: ~/.local (or /usr/local when run as root).

set -euo pipefail

SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ "${EUID:-$(id -u)}" -eq 0 ]]; then
    PREFIX="/usr/local"
else
    PREFIX="$HOME/.local"
fi

ACTION="install"
NAME="connect"
COMPLETIONS=1

usage() {
    cat <<EOF
Usage: $(basename "$0") [options]

Options:
  --prefix DIR        Install under DIR (default: $PREFIX)
  --name NAME         Command name to install as (default: $NAME)
  --no-completions    Install only the command, skip shell completions
  --uninstall         Remove a previous installation
  -h, --help          Show this help

Files installed (relative to the prefix, NAME = command name):
  bin/NAME
  share/zsh/site-functions/_NAME
  share/bash-completion/completions/NAME
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --prefix)
            [[ $# -ge 2 ]] || { echo "Error: --prefix needs a directory" >&2; exit 1; }
            PREFIX="$2"; shift 2 ;;
        --prefix=*)        PREFIX="${1#*=}"; shift ;;
        --name)
            [[ $# -ge 2 ]] || { echo "Error: --name needs a value" >&2; exit 1; }
            NAME="$2"; shift 2 ;;
        --name=*)          NAME="${1#*=}"; shift ;;
        --no-completions)  COMPLETIONS=0; shift ;;
        --uninstall)       ACTION="uninstall"; shift ;;
        -h|--help)         usage; exit 0 ;;
        *) echo "Unknown option: $1" >&2; usage >&2; exit 1 ;;
    esac
done

if [[ ! "$NAME" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]]; then
    echo "Error: invalid command name '$NAME' (use letters, digits, '.', '_' and '-')." >&2
    exit 1
fi

BIN_DIR="$PREFIX/bin"
ZSH_DIR="$PREFIX/share/zsh/site-functions"
BASH_DIR="$PREFIX/share/bash-completion/completions"

do_install() {
    [[ -f "$SRC_DIR/bin/connect" ]] || { echo "Error: bin/connect not found next to install.sh" >&2; exit 1; }

    local existing
    existing="$(command -v "$NAME" 2>/dev/null || true)"
    if [[ -n "$existing" && "$existing" != "$BIN_DIR/$NAME" ]]; then
        echo "WARNING: '$NAME' already exists at $existing."
        echo "         Depending on your PATH order, one will shadow the other."
        echo "         Re-run with --name to pick a different name if that is a problem."
        echo
    fi

    mkdir -p "$BIN_DIR"
    install -m 0755 "$SRC_DIR/bin/connect" "$BIN_DIR/$NAME"
    echo "Installed: $BIN_DIR/$NAME"

    if (( COMPLETIONS )); then
        mkdir -p "$ZSH_DIR" "$BASH_DIR"
        # Rewrite the command name the completions are registered for.
        sed "s/^#compdef connect\$/#compdef $NAME/" \
            "$SRC_DIR/completions/zsh/_connect" > "$ZSH_DIR/_$NAME"
        sed "s/^complete -F _connect connect\$/complete -F _connect $NAME/" \
            "$SRC_DIR/completions/bash/connect" > "$BASH_DIR/$NAME"
        chmod 0644 "$ZSH_DIR/_$NAME" "$BASH_DIR/$NAME"
        echo "Installed: $ZSH_DIR/_$NAME"
        echo "Installed: $BASH_DIR/$NAME"
    fi

    echo
    case ":$PATH:" in
        *":$BIN_DIR:"*) ;;
        *)
            echo "NOTE: $BIN_DIR is not in your PATH. Add this to your ~/.bashrc or ~/.zshrc:"
            echo "    export PATH=\"$BIN_DIR:\$PATH\""
            echo
            ;;
    esac

    if (( COMPLETIONS )); then
        echo "Zsh completion: make sure this is in ~/.zshrc BEFORE compinit:"
        echo "    fpath=($ZSH_DIR \$fpath)"
        echo "    autoload -Uz compinit && compinit"
        echo "Then run: rm -f ~/.zcompdump*; exec zsh"
        echo
        echo "Bash completion: requires the 'bash-completion' package; open a new shell."
        echo
    fi
    echo "Done. Try: $NAME --help"
}

do_uninstall() {
    local f removed=0
    for f in "$BIN_DIR/$NAME" "$ZSH_DIR/_$NAME" "$BASH_DIR/$NAME"; do
        if [[ -e "$f" ]]; then
            rm -f "$f"
            echo "Removed: $f"
            removed=1
        fi
    done
    (( removed )) || echo "Nothing to remove under $PREFIX"
    echo "Your alias file (~/.config/server-alias) was left untouched."
}

if [[ "$ACTION" == "install" ]]; then do_install; else do_uninstall; fi
