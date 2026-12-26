# hooks

Hooks for prek and pre-commit, shared between repositories (tested with prek). MIT licence; see
`LICENCE`.

- [check-pii](#check-pii) (`check-pii`, `check-pii-msg`, `check-pii-files`, `check-pii-history`):
  personal details in staged diffs, commit messages, files and history.
- [format-markdown and lint-markdown](#format-markdown-and-lint-markdown): Markdown formatting with
  Prettier and linting with markdownlint-cli2.
- [lint-commit-msg](#lint-commit-msg): Conventional Commits checks with commitlint.
- [sh-scripts-are-posix](#sh-scripts-are-posix): rejects `.sh` files that declare a Bash shebang.
- [check-links, gitleaks and actionlint](#check-links-gitleaks-and-actionlint) (`check-links`,
  `gitleaks`, `gitleaks-history`, `actionlint`): links, secrets and GitHub Actions workflows,
  checked with programs already on the machine.

## check-pii

Fails when personal details are about to enter a repository; use
[gitleaks](#check-links-gitleaks-and-actionlint) for secrets. The details are derived at run time,
so nothing personal is committed here or in the repositories that use it:

- anything shaped like an email address;
- each word of Git's `user.name`;
- each word of the other names in the repository's history, from `git log` (authors and committers).
  Bots, one-word names, words under three letters and words with digits or punctuation other than
  `-` and `'` are not checked;
- the OS username and the hostname, except generic ones such as `root` and `localhost`;
- any path into a user-home directory, in any spelling;
- the directory holding the checkout, in each spelling (`D:/x/y`, `D:\x\y`, `/d/x/y`), unless it is
  fewer than two levels below the root or under a home directory;
- the entries in the machine-local patterns file.

Names, usernames, hostnames, checkout paths and plain pattern entries match as case-insensitive
substrings, so a handle or identifier containing a word of a name also matches.

| Hook                | Stage        | Checks                                                                    |
| ------------------- | ------------ | ------------------------------------------------------------------------- |
| `check-pii`         | `pre-commit` | the staged diff's added lines and new paths                               |
| `check-pii-msg`     | `commit-msg` | the commit message                                                        |
| `check-pii-files`   | `manual`     | the whole content and paths of text files                                 |
| `check-pii-history` | `manual`     | every added line, new path and commit message across all refs (no merges) |

`check-pii-msg` runs at the `commit-msg` stage, which `prek install` skips unless
`default_install_hook_types` includes it. `default_stages` then keeps every hook that names no stage
out of `commit-msg`, where it would run a second time:

```yaml
default_install_hook_types: [pre-commit, commit-msg]
default_stages: [pre-commit]

repos:
  - repo: https://github.com/dconneely/hooks
    rev: <commit> # frozen: v0.5.0
    hooks:
      - id: check-pii
      - id: check-pii-msg
      - id: check-pii-files
      - id: check-pii-history
```

Run the manual hooks after adding a pattern, since earlier content was never checked against it, and
before publishing a repository. Under MSYS2 on Windows, the history hook took 15 to 55 seconds on
repositories of 12 to 480 commits (November 2026); the time follows the size of the history's diffs
more than the number of commits.

```sh
prek run --stage manual check-pii-files --all-files
prek run --stage manual check-pii-history
```

Each finding gives a location, the check, and the line as written:

```text
notes.txt:2: mentions 'Jane' (from git user.name)
    line two by Jane
```

### The patterns file

`${XDG_CONFIG_HOME:-$HOME/.config}/check-pii/patterns`, on each machine, never committed. One entry
per line; `#` lines and blank lines are ignored:

- a plain line rejects a case-insensitive fixed string;
- `regex:` and an extended regular expression rejects what it matches, ignoring case (an invalid
  expression fails the hook rather than passing silently);
- `!` and a fixed string allows it: each occurrence is removed, ignoring case, before any check
  runs, so the rest of the line is still checked. For example, a third party's handle that shares a
  word with your name.

### Options

Add these as the hook's `args`:

- `--skip-line PATH:LINE` skips a line of file content matching the extended regular expression
  `LINE`, in a file whose whole path matches `PATH`. It applies to file content in every mode, never
  to paths or commit messages, splits at the first `:`, can be repeated, and fails closed if an
  expression is invalid. Pass the same `args` to `check-pii-files` and `check-pii-history` so manual
  runs apply the same skips. For example, a dotfiles repository's own Git identity:

  ```yaml
  - id: check-pii
    args: [--skip-line, 'git/config:^[[:blank:]]*(name|email)[[:blank:]]*=']
  ```

  Three skips are built in: a `repo:` line in `.pre-commit-config.yaml` holding only an https URL
  without `@`, a `decision-makers:` line in `docs/decisions/*.md`, and a row of the decisions index
  in `docs/decisions/README.md` (a line starting `| [ADR-NNNN]`).

  Keep `"` out of an argument. On Windows, prek passes the arguments through a command line where
  `"` ends a quoted section, so the arguments after it run together (verified with prek 0.5.10). To
  match the end of a word, use `([^a-z-]|$)` rather than a bracket expression holding `"`.

  Two GitHub addresses are also allowed, because their owner's handle can contain a word of your
  name and they tell a reader nothing new: this repository's, and the checked repository's own, from
  its `origin` remote. Each counts as `OWNER/REPO` by itself or in a `github.com` URL, not inside a
  file path, and the rest of the line is still checked.

- `--no-default-skips` turns off the built-in skips and the allowed addresses.
- `--no-history-names` stops checking the names from the history.

### In CI

On a CI runner the identity and hostname are the runner's and the patterns file is missing, so few
checks mean anything there. A consumer's CI skips them:

```yaml
env:
  SKIP: check-pii,check-pii-msg
```

check-pii is a POSIX sh script, so Windows needs `sh` on `PATH`, as MSYS2 provides.

## format-markdown and lint-markdown

`format-markdown` formats Markdown with Prettier, and `lint-markdown` lints it with
markdownlint-cli2, each with the config in `config/`, so a repository needs no Markdown config of
its own:

- Prettier wraps prose at 100 columns, with 2-space indents, and leaves code blocks alone.
- markdownlint applies its default rules, with lines up to 100 columns in `stern` mode (code blocks,
  tables, headings and single-word lines such as bare URLs exempt) and the same heading allowed
  under different parents.

List `format-markdown` first, so `lint-markdown` checks what it wrote:

```yaml
- repo: https://github.com/dconneely/hooks
  rev: <commit> # frozen: v0.5.0
  hooks:
    - id: format-markdown
    - id: lint-markdown
```

prek installs this repository as a Node.js package with both tools at the versions `package.json`
pins, once per machine and release, so no commit downloads them and concurrent runs don't race to
install them, as they do with `npx`. The first run takes about 40 seconds on Windows, later runs
under two.

Exceptions:

- To skip a file, use the hook's `exclude:`. Prettier also honours a `.prettierignore`.
- To change a markdownlint rule, put it alone in a `.markdownlint-cli2.jsonc`, which merges with
  these rules, at the root or in a subdirectory: `{ "config": { "MD051": false } }`. A
  `.markdownlint.jsonc` replaces them all instead, and lines fall back to 80 columns.
- A repository's `.prettierrc.json` is ignored, and so are an `.editorconfig`'s indents.

An editor doesn't see this config. For VS Code's markdownlint extension, copy the rules from
`config/.markdownlint-cli2.jsonc` into its `markdownlint.config` setting.

## lint-commit-msg

Checks the commit message with commitlint and its Conventional Commits rules
(`@commitlint/config-conventional`), unchanged, with the config in `config/`. Among them:

- the first line is `type: subject` or `type(scope): subject`, with a lower-case type from `build`,
  `chore`, `ci`, `docs`, `feat`, `fix`, `perf`, `refactor`, `revert`, `style` and `test`;
- the subject isn't in sentence case, start case, Pascal case or upper case, so `Add a thing` fails;
- the header and each body line are up to 100 characters.

A missing blank line before the body or footer is reported as a warning and passes. Git's own merge
messages pass. A repository's commitlint config is ignored, so every repository applies the same
rules.

The hook runs at the `commit-msg` stage, which `prek install` doesn't install unless the config asks
for it. As with `check-pii-msg`, `default_stages` keeps the other hooks out of that stage:

```yaml
default_install_hook_types: [pre-commit, commit-msg]
default_stages: [pre-commit]

repos:
  - repo: https://github.com/dconneely/hooks
    rev: <commit> # frozen: v0.5.0
    hooks:
      - id: lint-commit-msg
```

prek installs commitlint as it does the Markdown tools, once per machine and release.

## sh-scripts-are-posix

Fails a `.sh` file whose shebang names Bash. ShellCheck checks a script in the dialect its shebang
names, so it would pass Bash-only syntax that `sh` then fails on. Name a Bash script `.bash`.

```yaml
- repo: https://github.com/dconneely/hooks
  rev: <commit> # frozen: v0.5.0
  hooks:
    - id: sh-scripts-are-posix
```

## check-links, gitleaks and actionlint

These run a program that must already be on `PATH`, at whatever version the machine has: install
[lychee](https://github.com/lycheeverse/lychee), [Gitleaks](https://github.com/gitleaks/gitleaks)
and [actionlint](https://github.com/rhysd/actionlint) with a package manager. A missing program
fails its hook.

| Hook               | Stage        | Checks                                                                        |
| ------------------ | ------------ | ----------------------------------------------------------------------------- |
| `check-links`      | `manual`     | the links in text files                                                       |
| `gitleaks`         | `pre-commit` | the staged changes, for secrets                                               |
| `gitleaks-history` | `manual`     | every commit, for secrets                                                     |
| `actionlint`       | `pre-commit` | `.github/workflows/`, and its `run:` steps where ShellCheck is also on `PATH` |

```yaml
- repo: https://github.com/dconneely/hooks
  rev: <commit> # frozen: v0.5.0
  hooks:
    - id: check-links
    - id: gitleaks
    - id: gitleaks-history
    - id: actionlint
```

`actionlint` names no stage, so it also needs `default_stages: [pre-commit]` where the `commit-msg`
hooks are installed. Run the manual hooks with:

```sh
prek run --stage manual check-links --all-files
prek run --stage manual gitleaks-history
```

`check-links` runs by hand because a site can fail for reasons unrelated to a commit. It asks with
GET, since some sites answer lychee's default HEAD with an error, and opens at most four connections
at once. A hook's `args` replace all of these, so repeat the ones to keep. lychee reads a
repository's `lychee.toml`, and Gitleaks its `.gitleaks.toml`.

A CI job that runs the hooks has to install these programs first, or skip the hooks with `SKIP`.

## Tests

- `sh tests/check-pii.sh` runs check-pii in a scratch repository with a made-up identity and stubbed
  commands, never the machine's own. CI runs it on Ubuntu, macOS and Windows. It takes under three
  minutes on Windows, where each run of the hook costs about three seconds under MSYS2, and much
  less elsewhere.
- `sh tests/installed-tools.sh` runs check-links, gitleaks, gitleaks-history and actionlint the same
  way as the suites below, with stubs in place of the programs. CI runs it on Ubuntu.
- `sh tests/markdown.sh`, `sh tests/lint-commit-msg.sh` and `sh tests/sh-scripts-are-posix.sh` run
  those hooks from the manifest as a consumer does, from a scratch repository whose config pins a
  scratch clone of the working tree. The first two also check that the tool versions in
  `package.json` and in `.pre-commit-config.yaml`'s local copies match, and the first that
  Prettier's width equals markdownlint's line length. CI runs them on Ubuntu. Each of the first two
  takes about a minute and a half on Windows, mostly while prek installs the tools.

Changes between releases are in `CHANGELOG.md`.
