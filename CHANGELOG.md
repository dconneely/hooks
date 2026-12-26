# Changelog

Changes to the hooks, by release. Versions follow [Semantic Versioning](https://semver.org/); before
1.0.0, a minor release can remove or change a hook.

## 0.6.0 - 2026-12-26

### Added

- `check-links` (lychee, by hand), `gitleaks`, `gitleaks-history` (by hand) and `actionlint`. Each
  runs the program installed on the machine, so a repository no longer needs its own copy of the
  definition, or a lychee pin, which Dependabot can't read.

## 0.5.0 - 2026-12-26

### Changed

- `format-markdown` uses Prettier 3.10.3, and `lint-markdown` markdownlint-cli2 0.25.0.

### Added

- `check-pii` allows two GitHub addresses by default, as `OWNER/REPO` or in a `github.com` URL: this
  repository's, and the checked repository's own, from its `origin` remote. A `!` entry in the
  patterns file or a `--skip-line` for either is no longer needed. `--no-default-skips` turns both
  off.

## 0.4.1 - 2026-12-20

### Changed

- `format-markdown` uses Prettier 3.10.2, and `lint-commit-msg` commitlint 21.3.0 with
  `@commitlint/config-conventional` 21.3.0.

## 0.4.0 - 2026-11-30

### Added

- `check-pii` skips a row of doc-kit's decisions index in `docs/decisions/README.md` (a line
  starting `| [ADR-NNNN]`) by default, as it already skips a decision record's `decision-makers:`
  line. `--no-default-skips` turns it off.

## 0.3.1 - 2026-11-29

### Fixed

- `check-pii` and its other modes fail on an invalid `--skip-line` expression even when no checked
  file's path matches it. Before, the line expression was compiled only once a path matched, so a
  commit touching no such file passed.

## 0.3.0 - 2026-11-28

### Added

- `lint-commit-msg`: commitlint 21.2.4 on the commit message, with `@commitlint/config-conventional`
  21.2.4 unchanged. A repository's own commitlint config is ignored. It runs at the `commit-msg`
  stage, so the repository's config needs `default_install_hook_types: [pre-commit, commit-msg]`.

## 0.2.1 - 2026-11-27

### Changed

- `format-markdown` uses Prettier 3.10.1, and `lint-markdown` markdownlint-cli2 0.24.2 (markdownlint
  0.42.2). Neither changes the output on the owner's repositories.

## 0.2.0 - 2026-11-27

### Added

- `format-markdown`: Prettier, with this repository's config: prose wrapped at 100 columns, 2-space
  indents, code blocks left alone.
- `lint-markdown`: markdownlint-cli2, with this repository's rules: the defaults, lines up to 100
  columns, the same heading allowed under different parents. A repository's own
  `.markdownlint-cli2.jsonc` merges with them.

### Removed

- `prettier`. Replace it with `format-markdown`, replace a markdownlint-cli2 hook with
  `lint-markdown`, and delete `.prettierrc.json` and `.markdownlint-cli2.jsonc`, keeping in the
  latter only rules that differ from this repository's.

## 0.1.0 - 2026-11-27

First release.

### Added

- `check-pii`, `check-pii-msg`, `check-pii-files` and `check-pii-history`: personal details in the
  staged diff, the commit message, whole files, and the history. The details come from Git's
  `user.name`, the names in the history, the OS username, the hostname, email-shaped text, home and
  checkout paths, and `~/.config/check-pii/patterns`. Options: `--skip-line`, `--no-default-skips`
  and `--no-history-names`.
- `prettier`: Prettier 3.9.6, with the repository's own config.
- `sh-scripts-are-posix`: a `.sh` file must not declare Bash.
