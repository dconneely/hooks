#!/bin/sh

set -e

# shellcheck source=tests/common.sh
. "$(dirname "$0")/common.sh"
unit_init "$0"

# The hooks that run a program installed on the machine: check-links,
# gitleaks, gitleaks-history and actionlint. Stubs stand in for the programs,
# so the suite needs neither them nor a network, and checks what this
# repository decides: the arguments, the files passed and the stage.

# .pre-commit-config.yaml's local copies must match the manifest in all that
# decides what runs
hook_def() { # hook_def <file> <id>
    awk -v id="$2" '
        $1 == "-" && $2 == "id:" { on = ($3 == id); next }
        on && /^ *- repo:/ { on = 0 }
        on && /^ *(entry|args|files|types|stages|language|pass_filenames|always_run|require_serial):/ {
            sub(/^ */, ""); print }' "$1" | sort
}
defs_match() {
    hook_def "$repo_dir/.pre-commit-hooks.yaml" "$1" > "$tmp/manifest-def"
    hook_def "$repo_dir/.pre-commit-config.yaml" "$1" > "$tmp/config-def"
    [ -s "$tmp/manifest-def" ] && diff "$tmp/manifest-def" "$tmp/config-def"
}
for id in check-links gitleaks gitleaks-history actionlint; do
    check "$id: .pre-commit-config.yaml's copy matches the manifest" defs_match "$id"
done

# The manifest's hooks, run as a consumer runs them
if manifest_init; then
    mkdir -p "$tmp/stubs"
    for tool in lychee gitleaks actionlint; do
        cat > "$tmp/stubs/$tool" <<EOF
#!/bin/sh
echo "$tool \$*" >> "$tmp/calls"
exit "\${STUB_EXIT:-0}"
EOF
        chmod +x "$tmp/stubs/$tool"
        # On Windows prek finds a program by its extension, and would pass
        # over the stub for the real one
        printf '@sh "%%~dp0%s" %%*\r\n' "$tool" > "$tmp/stubs/$tool.cmd"
    done
    PATH="$tmp/stubs:$PATH"
    export PATH
    mkdir -p "$consumer/.github/workflows"
    echo "name: CI" > "$consumer/.github/workflows/ci.yml"
    echo "x: 1" > "$consumer/other.yml"
    echo "A page" > "$consumer/page.md"
    git -C "$consumer" -c core.autocrlf=false add -A

    # run_hook <prek argument>...: the stub's calls are left in $tmp/calls
    run_hook() {
        : > "$tmp/calls"
        printf '%s\n' "==== prek run $*" >> "$tmp/prek.log"
        (cd "$consumer" && prek run "$@" >> "$tmp/prek.log" 2>&1)
    }
    called() { printf '%s\n' "$1" | cmp -s - "$tmp/calls"; }
    not_called() { [ ! -s "$tmp/calls" ]; }

    check "check-links: runs by hand" run_hook --stage manual check-links --files page.md
    check "check-links: passes its options and the file to lychee" \
        called "lychee --no-progress --method get --max-concurrency 4 page.md"

    check "gitleaks: runs on commit" run_hook gitleaks --files page.md
    check "gitleaks: scans the staged changes and redacts" \
        called "gitleaks git --pre-commit --staged --redact -v"

    check "gitleaks-history: runs by hand, given no files" \
        run_hook --stage manual gitleaks-history
    check "gitleaks-history: scans the history and redacts" \
        called "gitleaks git --redact -v"

    check "actionlint: runs on commit" \
        run_hook actionlint --files .github/workflows/ci.yml other.yml
    check "actionlint: is given only the workflow" called "actionlint .github/workflows/ci.yml"

    run_hook --stage pre-commit --all-files --skip check-pii --skip format-markdown \
        --skip lint-markdown --skip sh-scripts-are-posix || true
    check "the manual hooks do not run on commit" \
        sh -c '[ -s "$1" ] && ! grep -Eq "^lychee|^gitleaks git --redact" "$1"' sh "$tmp/calls"

    STUB_EXIT=1
    export STUB_EXIT
    for id in check-links gitleaks-history; do
        if run_hook --stage manual "$id" --files page.md; then r=passed; else r=failed; fi
        check "$id: fails when its program does" [ "$r" = failed ]
    done
    for id in gitleaks actionlint; do
        if run_hook "$id" --files .github/workflows/ci.yml; then r=passed; else r=failed; fi
        check "$id: fails when its program does" [ "$r" = failed ]
        if not_called; then r=no; else r=yes; fi
        check "$id: that failure came from the program" [ "$r" = yes ]
    done
fi

unit_finish
