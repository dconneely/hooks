#!/bin/sh

set -e

# shellcheck source=tests/common.sh
. "$(dirname "$0")/common.sh"
unit_init "$0"

# The pins: package.json for the manifest's hook, and the local copy's
# additional_dependencies in .pre-commit-config.yaml, which must match
pkg_pin() { sed -n "s|.*\"$1\": *\"\([^\"]*\)\".*|\1|p" "$repo_dir/package.json"; }
cfg_pins() { grep -o "$1@[^],' ]*" "$repo_dir/.pre-commit-config.yaml" | sed "s|^$1@||" | sort -u; }
is_exact_version() { printf '%s\n' "$1" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$'; }
for tool in @commitlint/cli @commitlint/config-conventional; do
    pkg_version=$(pkg_pin "$tool")
    check "lint-commit-msg: package.json pins $tool exactly ($pkg_version)" is_exact_version "$pkg_version"
    check "lint-commit-msg: the local copy pins $tool at package.json's version" \
        [ "$(cfg_pins "$tool")" = "$pkg_version" ]
done

# try_msg <message>: runs the hook on a message file, as Git's commit-msg
# hook does. Output goes to $tmp/prek.log, as try_hook's does.
try_msg() {
    printf '%s\n' "$1" > "$consumer/.git/TEST_MSG"
    printf '%s\n' "==== try_msg $1" >> "$tmp/prek.log"
    (cd "$consumer" && git -c core.autocrlf=false add -A &&
        prek run lint-commit-msg --stage commit-msg --commit-msg-filename .git/TEST_MSG \
            >> "$tmp/prek.log" 2>&1)
}
fails() { if try_msg "$1"; then return 1; else return 0; fi; }

if manifest_init; then
    check "lint-commit-msg: a Conventional Commits message passes" try_msg 'feat: add a thing'
    check "lint-commit-msg: a scope and a body pass" \
        try_msg "$(printf '%s\n' 'fix(parser): handle an empty file' '' 'The body.')"
    check "lint-commit-msg: Git's merge message passes" try_msg "Merge branch 'topic'"
    check "lint-commit-msg: an upper-case type fails" fails 'Feat: add a thing'
    check "lint-commit-msg: a capitalised subject fails" fails 'build: Add a thing'
    check "lint-commit-msg: an unknown type fails" fails 'feature: add a thing'
    check "lint-commit-msg: a message without a type fails" fails 'add a thing'

    # A consumer's own commitlint config is not read
    printf '%s\n' "export default { rules: { 'subject-case': [0] } };" \
        > "$consumer/commitlint.config.mjs"
    check "lint-commit-msg: a consumer's commitlint.config.mjs is ignored" \
        fails 'build: Add a thing'
    rm "$consumer/commitlint.config.mjs"
fi

unit_finish
