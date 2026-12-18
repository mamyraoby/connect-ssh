#!/usr/bin/env bash
#
# Test suite for `connect`. Uses a fake `ssh` so no network is needed.
# Run: bash tests/run.sh

set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONNECT="$ROOT/bin/connect"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# Fake ssh: prints its arguments instead of connecting.
mkdir -p "$TMP/bin"
printf '#!/bin/sh\necho "ssh $*"\n' > "$TMP/bin/ssh"
chmod +x "$TMP/bin/ssh"
export PATH="$TMP/bin:$PATH"
export SERVER_ALIAS_FILE="$TMP/aliases"

PASS=0
FAIL=0

check() {  # check <description> <expected> <actual>
    if [[ "$2" == "$3" ]]; then
        PASS=$((PASS + 1)); echo "  ok   - $1"
    else
        FAIL=$((FAIL + 1)); echo "  FAIL - $1"
        echo "         expected: $2"
        echo "         actual:   $3"
    fi
}

check_fails() {  # check_fails <description> <command...>
    local desc="$1"; shift
    if "$@" >/dev/null 2>&1; then
        FAIL=$((FAIL + 1)); echo "  FAIL - $desc (expected non-zero exit)"
    else
        PASS=$((PASS + 1)); echo "  ok   - $desc"
    fi
}

run() { bash "$CONNECT" "$@" 2>&1; }
ssh_line() { run "$@" | grep '^ssh ' ; }

echo "version / help"
check "--version" "connect 1.1.0" "$(run --version)"
check "--help mentions usage" "1" "$(run --help | grep -c '^USAGE')"
check "no args shows help" "1" "$(run | grep -c '^USAGE')"

echo "add"
rm -f "$SERVER_ALIAS_FILE"
run --add web1 admin@192.168.1.10 >/dev/null
run --add db1 root@10.0.0.5:2222 >/dev/null
run --add db2 root@10.0.0.6 2200 >/dev/null
run --add v6 admin@'[2001:db8::1]:2200' >/dev/null
echo "legacy=10.0.0.9" >> "$SERVER_ALIAS_FILE"
check "four aliases + legacy stored" "5" "$(grep -c '=' "$SERVER_ALIAS_FILE")"
check_fails "duplicate alias rejected" bash "$CONNECT" --add web1 x@y
check_fails "port out of range rejected" bash "$CONNECT" --add bad root@host:99999
check_fails "invalid alias name rejected" bash "$CONNECT" --add 'bad name' root@host
check_fails "empty user rejected" bash "$CONNECT" --add bad @host

echo "list"
check "list shows arrow format" "web1  ->  admin@192.168.1.10" "$(run --list | head -1)"

echo "connect"
check "user@host" "ssh admin@192.168.1.10" "$(ssh_line web1)"
check "custom port" "ssh -p 2222 root@10.0.0.5" "$(ssh_line db1)"
check "port as 3rd --add arg" "ssh -p 2200 root@10.0.0.6" "$(ssh_line db2)"
check "ipv6" "ssh -p 2200 admin@2001:db8::1" "$(ssh_line v6)"
check "legacy host-only entry" "ssh 10.0.0.9" "$(ssh_line legacy)"
check "extra args pass through" "ssh admin@192.168.1.10 uptime -l" "$(ssh_line web1 uptime -l)"
check_fails "unknown alias fails" bash "$CONNECT" nope

echo "remove"
run --remove db1 >/dev/null
check "db1 removed" "0" "$(grep -c '^db1=' "$SERVER_ALIAS_FILE")"
check "others kept" "1" "$(grep -c '^web1=' "$SERVER_ALIAS_FILE")"
check_fails "removing unknown alias fails" bash "$CONNECT" --remove db1

echo "comments and whitespace"
printf '# a comment\n\n   spaced = admin@1.2.3.4:2022\n' > "$SERVER_ALIAS_FILE"
printf 'spaced2 admin@5.6.7.8\n' >> "$SERVER_ALIAS_FILE"
check "space-separated entry" "ssh admin@5.6.7.8" "$(ssh_line spaced2)"

echo "port forwarding"
printf 'web1=admin@192.168.1.10\ndb1=root@10.0.0.5:2222\n' > "$SERVER_ALIAS_FILE"
FO="-o ExitOnForwardFailure=yes"
check "-L before alias" "ssh $FO -L 8080:localhost:80 admin@192.168.1.10" "$(ssh_line -L 8080:localhost:80 web1)"
check "attached -L8080:..." "ssh $FO -L 8080:localhost:80 admin@192.168.1.10" "$(ssh_line -L8080:localhost:80 web1)"
check "long --local" "ssh $FO -L 8080:localhost:80 admin@192.168.1.10" "$(ssh_line --local 8080:localhost:80 web1)"
check "-R with bind address" "ssh $FO -R 0.0.0.0:9000:localhost:3000 admin@192.168.1.10" "$(ssh_line -R 0.0.0.0:9000:localhost:3000 web1)"
check "-D socks proxy" "ssh $FO -D 1080 admin@192.168.1.10" "$(ssh_line -D 1080 web1)"
check "ipv6 bracket in -L" "ssh $FO -L [::1]:8080:localhost:80 admin@192.168.1.10" "$(ssh_line -L '[::1]:8080:localhost:80' web1)"
check "multiple forwards + port" "ssh $FO -p 2222 -L 1:a:2 -D 1080 root@10.0.0.5" "$(ssh_line -L 1:a:2 -D 1080 db1)"
check "-N tunnel only" "ssh $FO -N -o ServerAliveInterval=30 -D 1080 admin@192.168.1.10" "$(ssh_line -N -D 1080 web1)"
check "forward + remote command" "ssh $FO -L 8080:localhost:80 admin@192.168.1.10 uptime" "$(ssh_line -L 8080:localhost:80 web1 uptime)"
check_fails "-N without forwards rejected" bash "$CONNECT" -N web1
check_fails "-N with remote command rejected" bash "$CONNECT" -N -D 1080 web1 uptime
check_fails "bad -L spec rejected" bash "$CONNECT" -L nonsense web1
check_fails "port out of range rejected" bash "$CONNECT" -L 99999:localhost:80 web1
check_fails "-L without argument rejected" bash "$CONNECT" -L
check_fails "missing alias rejected" bash "$CONNECT" -D 1080

echo "stored forwards"
run --add-forward web1 -L 8080:localhost:80 >/dev/null
check "stored forward used" "ssh $FO -L 8080:localhost:80 admin@192.168.1.10" "$(ssh_line web1)"
check "--list shows forward" "web1  ->  admin@192.168.1.10 -L 8080:localhost:80" "$(run --list | head -1)"
check "stored + cli forward combine" "ssh $FO -L 8080:localhost:80 -D 1080 admin@192.168.1.10" "$(ssh_line -D 1080 web1)"
check "-N uses stored forwards" "ssh $FO -N -o ServerAliveInterval=30 -L 8080:localhost:80 admin@192.168.1.10" "$(ssh_line -N web1)"
run --add-forward web1 -L 8080:localhost:80 >/dev/null
check "duplicate forward not stored twice" "1" "$(grep -c -- '-L 8080:localhost:80' "$SERVER_ALIAS_FILE")"
run --add-forward web1 -D 1080 -R 9000:localhost:3000 >/dev/null
check "several forwards added at once" "web1=admin@192.168.1.10 -L 8080:localhost:80 -D 1080 -R 9000:localhost:3000" "$(grep '^web1=' "$SERVER_ALIAS_FILE")"
check "other aliases untouched" "db1=root@10.0.0.5:2222" "$(grep '^db1=' "$SERVER_ALIAS_FILE")"
check_fails "add-forward unknown alias" bash "$CONNECT" --add-forward nope -L 1:a:2
check_fails "add-forward invalid spec" bash "$CONNECT" --add-forward web1 -L bad
run --remove-forward web1 -D 1080 >/dev/null
check "remove one forward" "web1=admin@192.168.1.10 -L 8080:localhost:80 -R 9000:localhost:3000" "$(grep '^web1=' "$SERVER_ALIAS_FILE")"
check_fails "remove forward not stored" bash "$CONNECT" --remove-forward web1 -D 1080
run --remove-forward web1 >/dev/null
check "remove all forwards" "web1=admin@192.168.1.10" "$(grep '^web1=' "$SERVER_ALIAS_FILE")"
check_fails "remove-forward with none stored" bash "$CONNECT" --remove-forward web1
check "--remove deletes alias with forwards" "0" "$(run --add-forward web1 -D 1080 >/dev/null; run --remove web1 >/dev/null; grep -c '^web1=' "$SERVER_ALIAS_FILE")"

echo "add with forwards"
rm -f "$SERVER_ALIAS_FILE"
run --add app admin@h -L 5432:localhost:5432 >/dev/null
run --add app2 admin@h 2022 -D 1080 >/dev/null
check "--add with forward" "app=admin@h -L 5432:localhost:5432" "$(grep '^app=' "$SERVER_ALIAS_FILE")"
check "--add with port and forward" "app2=admin@h:2022 -D 1080" "$(grep '^app2=' "$SERVER_ALIAS_FILE")"
check "stored forward + port connects" "ssh $FO -p 2022 -D 1080 admin@h" "$(ssh_line app2)"
check_fails "--add with invalid forward" bash "$CONNECT" --add bad admin@h -L nope
check "invalid --add stored nothing" "0" "$(grep -c '^bad=' "$SERVER_ALIAS_FILE")"
printf 'broken=admin@h -L nonsense\n' >> "$SERVER_ALIAS_FILE"
check_fails "malformed stored forward rejected" bash "$CONNECT" broken

echo "installer"
PFX="$TMP/prefix"
bash "$ROOT/install.sh" --prefix "$PFX" >/dev/null
check "installs binary" "yes" "$([[ -x "$PFX/bin/connect" ]] && echo yes || echo no)"
check "installs zsh completion" "yes" "$([[ -f "$PFX/share/zsh/site-functions/_connect" ]] && echo yes || echo no)"
check "installs bash completion" "yes" "$([[ -f "$PFX/share/bash-completion/completions/connect" ]] && echo yes || echo no)"
bash "$ROOT/install.sh" --uninstall --prefix "$PFX" >/dev/null
check "uninstall removes binary" "no" "$([[ -e "$PFX/bin/connect" ]] && echo yes || echo no)"

echo "custom command name"
bash "$ROOT/install.sh" --prefix "$PFX" --name sshgo >/dev/null
check "installs under custom name" "yes" "$([[ -x "$PFX/bin/sshgo" ]] && echo yes || echo no)"
check "zsh completion renamed file" "yes" "$([[ -f "$PFX/share/zsh/site-functions/_sshgo" ]] && echo yes || echo no)"
check "zsh compdef rewritten" "#compdef sshgo" "$(head -1 "$PFX/share/zsh/site-functions/_sshgo")"
check "bash complete rewritten" "complete -F _connect sshgo" "$(tail -1 "$PFX/share/bash-completion/completions/sshgo")"
check "--version uses custom name" "sshgo 1.1.0" "$("$PFX/bin/sshgo" --version)"
check_fails "invalid name rejected" bash "$ROOT/install.sh" --prefix "$PFX" --name 'bad/name'
bash "$ROOT/install.sh" --uninstall --prefix "$PFX" --name sshgo >/dev/null
check "uninstall custom name" "no" "$([[ -e "$PFX/bin/sshgo" ]] && echo yes || echo no)"
make -C "$ROOT" install PREFIX="$PFX" NAME=mk >/dev/null
check "make NAME install" "#compdef mk" "$(head -1 "$PFX/share/zsh/site-functions/_mk")"
make -C "$ROOT" uninstall PREFIX="$PFX" NAME=mk >/dev/null

echo "bash completion"
# shellcheck disable=SC1091
source "$ROOT/completions/bash/connect"
printf 'alpha=u@h\nbeta=u@h\n' > "$SERVER_ALIAS_FILE"
COMP_WORDS=(connect a); COMP_CWORD=1; _connect
check "completes alias prefix" "alpha" "${COMPREPLY[*]}"
COMP_WORDS=(connect --re); COMP_CWORD=1; _connect
check "completes option" "--remove --remove-forward --remote" "${COMPREPLY[*]}"
COMP_WORDS=(connect --add-f); COMP_CWORD=1; _connect
check "completes --add-forward" "--add-forward" "${COMPREPLY[*]}"
COMP_WORDS=(connect --remove-forward al); COMP_CWORD=2; _connect
check "completes alias for --remove-forward" "alpha" "${COMPREPLY[*]}"
COMP_WORDS=(connect --add-forward alpha --lo); COMP_CWORD=3; _connect
check "completes forward flag" "--local" "${COMPREPLY[*]}"

echo
echo "Passed: $PASS   Failed: $FAIL"
[[ $FAIL -eq 0 ]]
