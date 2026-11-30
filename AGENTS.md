# Agent guide

Orientation for coding agents working in this repository. `README.md` is the contract for each hook:
what it checks, its options and how a repository configures it. `CHANGELOG.md` records what changed
in each release, for repositories that pin one.

## Changing a hook

- Update `README.md` in the same commit when a hook's behaviour or options change.
- Add a line under `## Unreleased` in `CHANGELOG.md`, creating the heading if it is missing, when a
  consuming repository can see the change. Tests, CI and rewording need none.
- Add a test with each change, and check that it fails without the change. Each hook's tests are in
  `tests/`, run with `sh tests/<name>.sh`; prek runs a suite when its hook or tests change.
- Tests use made-up identities, such as `Jane Example`, never the machine's own.
- `.sh` files are POSIX sh, checked by ShellCheck with `-s sh`. check-pii runs on Linux, macOS and
  Windows under MSYS2, and CI tests it on all three.
- The tool versions are in `package.json` and again in `.pre-commit-config.yaml`'s local hooks.
  Change both; the tests check that they match.
- This repository runs its own hooks as local hooks from the working tree, because prek can't take
  its own manifest. A change to a hook in `.pre-commit-hooks.yaml` needs the same change to its
  local copy.

## Cutting a release

Versions follow Semantic Versioning; before 1.0.0, a minor release can remove or change a hook.

1. Run `prek run --stage manual check-pii-files --all-files` and
   `prek run --stage manual check-pii-history`.
2. Rename `## Unreleased` to `## X.Y.Z - YYYY-MM-DD`, change every `# frozen: v...` example in
   `README.md` to the new version, and commit as `docs: add the X.Y.Z changelog entry`.
3. Push, and wait for CI to pass.
4. Tag the commit with a signed tag, `git tag -s vX.Y.Z -m vX.Y.Z`, and push the tag. No GitHub
   release is made.

## Conventions

British spelling in prose we write. Prose wraps at 100 columns, as `format-markdown` applies. Commit
subjects follow Conventional Commits and start in lower case, as `lint-commit-msg` requires.
