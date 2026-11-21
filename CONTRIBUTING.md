# Contributing

Thanks for your interest in improving `connect`! Bug reports, fixes and
ideas are all welcome.

## Reporting bugs

Open an issue and include:

- Your OS and shell (`bash --version`, `zsh --version`)
- The output of `connect --version`
- The exact command you ran and what you expected to happen
- Relevant lines from your alias file (remove anything sensitive)

## Development setup

```bash
git clone https://github.com/YOUR_USERNAME/connect-ssh.git
cd connect-ssh
make test
make lint        # requires shellcheck
```

The tests use a fake `ssh` binary, so they need no network or real servers.

## Guidelines

- Keep the script dependency-free: Bash, `ssh`, `awk`, `sed`, `grep` only.
- Stay compatible with Bash 3.2 (the macOS default): no associative arrays,
  no `mapfile`, no `${var,,}`.
- Run `make test` and `make lint` before opening a pull request.
- Add a test in `tests/run.sh` for any new behaviour or bug fix.
- Update `README.md` and `CHANGELOG.md` when user-facing behaviour changes.
- Bump `VERSION` in `bin/connect` only when preparing a release.

## Pull requests

1. Fork the repo and create a branch (`git checkout -b fix-something`).
2. Make your change with tests.
3. Open a pull request describing what changed and why.

By contributing you agree that your contributions are licensed under the
[MIT License](LICENSE).
