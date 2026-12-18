# Changelog

All notable changes to this project are documented here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and
this project uses [Semantic Versioning](https://semver.org/).

## [Unreleased]

### Added
- SSH port forwarding: `-L`/`--local`, `-R`/`--remote` and `-D`/`--dynamic`
  options before the alias (`connect -L 8080:localhost:80 web1`). Specs are
  validated before `ssh` is started.
- `-N`/`--no-shell` for tunnel-only connections (adds `ServerAliveInterval`).
- Forwards can be stored on an alias and are applied on every connect:
  `--add-forward`, `--remove-forward`, and forward options on `--add`.
- Stored forwards live on the alias line:
  `db1=root@10.0.0.5:2222 -L 5432:localhost:5432`. Existing alias files keep
  working unchanged.
- `ExitOnForwardFailure=yes` is set whenever forwards are used, so a busy port
  fails loudly instead of silently connecting without the tunnel.
- Zsh and bash completion for the new options.

### Fixed
- `completions/bash/connect` now has a `shellcheck shell=bash` directive so
  `make lint` passes.

## [1.1.0] - 2026-11-21

### Added
- `--name NAME` option for `install.sh` and `NAME=` variable for `make` to
  install the command under a custom name. Zsh and bash completions are
  rewritten to match.
- Installer warns when the chosen name already exists on the system.
- `--version` and error messages use the name the command was invoked as.

## [1.0.0] - 2026-11-21

### Added
- `connect <alias>` connects using a stored `user@host[:port]` entry.
- `--add`, `--remove`, `--list`, `--edit`, `--version` and `--help` options.
- Extra arguments after the alias are passed through to `ssh`.
- IPv4, IPv6 (bracketed) and hostname support.
- Zsh and bash tab completion based on saved aliases.
- `install.sh` installer/uninstaller and a `Makefile` with `PREFIX`/`DESTDIR`.
- Test suite (`tests/run.sh`) and GitHub Actions CI.
